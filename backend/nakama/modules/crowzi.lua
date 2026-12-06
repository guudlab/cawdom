-- Crowzi Nakama modülü.
--
-- issue_match_ticket: Giriş yapmış oyuncuya, oyun sunucusunun doğrulayacağı kısa
-- ömürlü ve imzalı bir bilet verir. İmza anahtarı (CROWZI_TICKET_SECRET) yalnızca
-- Nakama'da ve oyun sunucusunda bulunur; istemciye hiçbir zaman gönderilmez.
--
-- Bilet biçimi: base64url(json) .. "." .. base64url(hmac_sha256(json_b64, secret))
-- Oyun tarafındaki karşılığı: game/core/match_ticket.gd

local nk = require("nakama")

local TICKET_TTL_SECONDS = 60

local function issue_match_ticket(context, _payload)
  if context.user_id == nil or context.user_id == "" then
    error({ "oturum gerekli", 16 })
  end
  local secret = context.env["CROWZI_TICKET_SECRET"]
  if secret == nil or secret == "" then
    nk.logger_error("CROWZI_TICKET_SECRET tanımlı değil")
    error({ "sunucu yapılandırması eksik", 13 })
  end

  local body = nk.base64url_encode(nk.json_encode({
    uid = context.user_id,
    exp = os.time() + TICKET_TTL_SECONDS,
    nonce = nk.uuid_v4(),
  }), false)
  local signature = nk.base64url_encode(nk.hmac_sha256_hash(body, secret), false)

  return nk.json_encode({
    ticket = body .. "." .. signature,
    expires_in = TICKET_TTL_SECONDS,
    -- PLACEHOLDER: Tek bir sabit oyun sunucusu adresi. Eşleştirme (matchmaking)
    -- ve sunucu filosu geldiğinde adres oda başına atanacak.
    server = context.env["CROWZI_GAME_SERVER"] or "",
  })
end

nk.register_rpc(issue_match_ticket, "issue_match_ticket")

-- Oyuncu ilerlemesi (Faz 4A): kahraman XP'si, malzemeler ve günlük boss sandığı
-- sayacı "progress/profile" kaydında tutulur. Kaydı yalnızca sunucu yazar
-- (permission_write = 0); oyuncu yalnızca kendi kaydını okuyabilir.
-- Oyun tarafındaki karşılığı: game/core/loot_rules.gd, game/data/*.json

local PROGRESS_COLLECTION = "progress"
local PROGRESS_KEY = "profile"

-- Oyun tarafındaki HeroCatalog ve data/materials.json ile aynı kimlikler.
local HERO_IDS = { hero_knight = true, hero_archer = true, hero_mage = true }
-- Oyun verisi (game/data/*.json) Nakama'ya "gamedata" klasörü olarak bağlanır
-- (bkz. docker-compose.yml); oyun ve backend aynı dosyaları okur, sayılar
-- iki yerde ayrı ayrı yazılmaz.
local function read_data(name)
  local ok, text = pcall(nk.file_read, "gamedata/" .. name .. ".json")
  if not ok or text == nil then
    error("oyun verisi okunamadı: gamedata/" .. name .. ".json (" .. tostring(text) .. ")")
  end
  return nk.json_decode(text)
end

local ITEMS_DATA = read_data("items")
local PROGRESSION = read_data("progression")
local SKILLS = read_data("skills")
local ECONOMY = read_data("economy")

local MATERIAL_IDS = {}
for _, entry in ipairs(read_data("materials").materials) do
  MATERIAL_IDS[entry.id] = true
end
-- Şablon: yuva, (silahsa) sahibi kahraman ve kullandığı malzeme.
local ITEM_TEMPLATES = {}
for _, entry in ipairs(ITEMS_DATA.templates) do
  ITEM_TEMPLATES[entry.id] = { slot = entry.slot, hero = entry.hero, material = entry.material }
end
local RARITIES = {}
for _, entry in ipairs(ITEMS_DATA.rarities) do
  RARITIES[entry.id] = { max_level = entry.max_level, perks = entry.perks or 0 }
end
-- Yan etkiler (perk): yuva -> kimlik listesi.
local PERKS_BY_SLOT = {}
for _, entry in ipairs(ITEMS_DATA.perks or {}) do
  PERKS_BY_SLOT[entry.slot] = PERKS_BY_SLOT[entry.slot] or {}
  table.insert(PERKS_BY_SLOT[entry.slot], entry.id)
end

-- Eşyanın yan etkileri geçerli mi: sayı nadirliğe uyar, hepsi yuvanın listesinde ve tekrarsız.
local function valid_perks(perks, slot, rarity_id)
  perks = perks or {}
  if type(perks) ~= "table" or #perks ~= RARITIES[rarity_id].perks then
    return false
  end
  local seen = {}
  for _, id in ipairs(perks) do
    local known = false
    for _, allowed in ipairs(PERKS_BY_SLOT[slot] or {}) do
      if allowed == id then
        known = true
      end
    end
    if not known or seen[id] then
      return false
    end
    seen[id] = true
  end
  return true
end

-- Üretimde yan etki seçimi (tekrarsız).
local function roll_perks(slot, rarity_id)
  local pool = {}
  for _, id in ipairs(PERKS_BY_SLOT[slot] or {}) do
    table.insert(pool, id)
  end
  local result = {}
  for _ = 1, math.min(RARITIES[rarity_id].perks, #pool) do
    local index = math.random(#pool)
    table.insert(result, table.remove(pool, index))
  end
  return result
end
local GEAR_SLOTS = { weapon = true, armor = true, charm = true }
local MAX_INVENTORY = ITEMS_DATA.max_inventory or 60

-- PLACEHOLDER: Tek avda verilebilecek üst sınırlar. Bozuk ya da ele geçirilmiş
-- bir oyun sunucusunun ekonomiyi şişirmesini sınırlar.
local MAX_GOLD_PER_HUNT = 1000
local MAX_XP_PER_HUNT = 2000
local MAX_MATERIAL_PER_HUNT = 20
-- Bölüm sırası için üst sınır (bkz. game/data/chapters.json).
local MAX_CHAPTERS = 50

local function empty_progress()
  return { heroes = {}, materials = {}, daily = { day = "", boss_chests = 0 },
           inventory = {}, equipped = {}, pity = { since_epic = 0 } }
end

local function today_utc()
  return os.date("!%Y-%m-%d")
end

local function require_server(context)
  if context.user_id ~= nil and context.user_id ~= "" then
    error({ "bu işlemi yalnızca oyun sunucusu yapabilir", 7 })
  end
end

local function decode(payload)
  local ok, request = pcall(nk.json_decode, payload)
  if not ok or type(request) ~= "table" then
    error({ "geçersiz istek", 3 })
  end
  return request
end

local function is_count(value, max)
  return type(value) == "number" and value == math.floor(value) and value >= 0 and value <= max
end

-- { user_id = { value = progress, version = "..." | nil } }
local function read_progress(user_ids)
  local reads = {}
  for _, user_id in ipairs(user_ids) do
    table.insert(reads, { collection = PROGRESS_COLLECTION, key = PROGRESS_KEY, user_id = user_id })
  end
  local result = {}
  for _, user_id in ipairs(user_ids) do
    result[user_id] = { value = empty_progress(), version = nil }
  end
  if #reads > 0 then
    for _, object in ipairs(nk.storage_read(reads)) do
      local value = object.value
      value.heroes = value.heroes or {}
      value.materials = value.materials or {}
      value.daily = value.daily or { day = "", boss_chests = 0 }
      value.inventory = value.inventory or {}
      value.equipped = value.equipped or {}
      value.pity = value.pity or { since_epic = 0 }
      result[object.user_id] = { value = value, version = object.version }
    end
  end
  return result
end

-- get_progress: oyuncunun kendi ilerlemesi (lobi ve kahraman ekranı için).
local function get_progress(context, _payload)
  if context.user_id == nil or context.user_id == "" then
    error({ "oturum gerekli", 16 })
  end
  local progress = read_progress({ context.user_id })[context.user_id].value
  return nk.json_encode({ progress = progress, today = today_utc() })
end

nk.register_rpc(get_progress, "get_progress")

-- server_get_progress: Oyun sunucusu düşüşü atmadan önce oyuncuların günlük
-- boss sandığı sayısını ve XP'sini okur. Yalnızca http_key ile çağrılır.
-- İstek: { "user_ids": ["..."] }   Yanıt: { "today": "2026-12-03", "progress": { user_id: {...} } }
local function server_get_progress(context, payload)
  require_server(context)
  local request = decode(payload)
  if type(request.user_ids) ~= "table" or #request.user_ids == 0 or #request.user_ids > 8 then
    error({ "geçersiz user_ids", 3 })
  end
  for _, user_id in ipairs(request.user_ids) do
    if type(user_id) ~= "string" or #user_id > 64 then
      error({ "geçersiz user_id", 3 })
    end
  end
  local progress = {}
  for user_id, entry in pairs(read_progress(request.user_ids)) do
    progress[user_id] = entry.value
  end
  return nk.json_encode({ today = today_utc(), progress = progress })
end

nk.register_rpc(server_get_progress, "server_get_progress")

-- grant_hunt_reward: Oyun sunucusunun av sonunda çağırdığı ödül RPC'si.
--
-- Yalnızca sunucudan sunucuya (http_key ile) çağrılabilir; oyuncu oturumuyla
-- gelen çağrı reddedilir. Böylece istemci kendi kendine ödül yazamaz.
-- Aynı av (hunt_id) için aynı oyuncuya ikinci kez ödül verilmez; oyun sunucusu
-- ağ hatasında isteği güvenle yeniden gönderebilir.
--
-- İstek:  { "hunt_id": "...", "grants": [ { "user_id": "...", "gold": 120,
--           "hero": "hero_knight", "xp": 250, "materials": { "diken_lifi": 3 },
--           "boss_chest": true } ] }
--         hero, xp, materials, boss_chest ve chapter_cleared (bossu yenilen
--         bölümün sırası, 0'dan) isteğe bağlıdır (eski biçim de geçerli).
-- Yanıt:  { "granted": n, "skipped": m }

local function validate_grant(grant)
  if type(grant.user_id) ~= "string" or #grant.user_id > 64 then
    error({ "geçersiz ödül kaydı", 3 })
  end
  if not is_count(grant.gold, MAX_GOLD_PER_HUNT) then
    error({ "geçersiz altın", 3 })
  end
  if grant.xp ~= nil and (not is_count(grant.xp, MAX_XP_PER_HUNT) or not HERO_IDS[grant.hero]) then
    error({ "geçersiz XP ya da kahraman", 3 })
  end
  if grant.materials ~= nil then
    if type(grant.materials) ~= "table" then
      error({ "geçersiz malzeme", 3 })
    end
    for id, count in pairs(grant.materials) do
      if not MATERIAL_IDS[id] or not is_count(count, MAX_MATERIAL_PER_HUNT) then
        error({ "geçersiz malzeme", 3 })
      end
    end
  end
  if grant.chapter_cleared ~= nil and not is_count(grant.chapter_cleared, MAX_CHAPTERS) then
    error({ "geçersiz bölüm", 3 })
  end
  if grant.boss_chest ~= nil and type(grant.boss_chest) ~= "boolean" then
    error({ "geçersiz boss_chest", 3 })
  end
  if grant.item ~= nil then
    local item = grant.item
    local template = type(item) == "table" and ITEM_TEMPLATES[item.template] or nil
    if template == nil or not RARITIES[item.rarity] or item.level ~= 1
        or (template.hero ~= "" and template.hero ~= grant.hero)
        or not valid_perks(item.perks, template.slot, item.rarity) then
      error({ "geçersiz eşya", 3 })
    end
  end
end

local function lock_exists(hunt_id, user_id)
  local objects = nk.storage_read({ { collection = "hunt_rewards", key = hunt_id, user_id = user_id } })
  return #objects > 0
end

-- Tek oyuncunun ödülünü kilit, ilerleme ve cüzdanla birlikte tek işlemde yazar.
-- Dönüş: true (verildi), false (bu av için zaten verilmiş).
local function apply_grant(hunt_id, grant)
  for _ = 1, 3 do
    local current = read_progress({ grant.user_id })[grant.user_id]
    local progress = current.value
    if grant.xp ~= nil and grant.xp > 0 then
      local hero = progress.heroes[grant.hero] or { xp = 0 }
      hero.xp = (hero.xp or 0) + grant.xp
      progress.heroes[grant.hero] = hero
    end
    for id, count in pairs(grant.materials or {}) do
      progress.materials[id] = (progress.materials[id] or 0) + count
    end
    local item_added = nil
    if grant.item ~= nil then
      if #progress.inventory < MAX_INVENTORY then
        item_added = { uid = nk.uuid_v4(), template = grant.item.template,
                       rarity = grant.item.rarity, level = 1, perks = grant.item.perks or {} }
        table.insert(progress.inventory, item_added)
      else
        -- PLACEHOLDER: Çanta dolu. Eritme gelince fazla eşya malzemeye dönecek.
        nk.logger_info(string.format("çanta dolu, eşya atlandı: user=%s", grant.user_id))
      end
    end
    if grant.chapter_cleared ~= nil then
      -- Bölümler sırayla açılır: yalnızca açık bir bölümün bossu sayılır
      -- (bkz. HuntChapters.cleared_after).
      local cleared = progress.chapters_cleared or 0
      if grant.chapter_cleared <= cleared and grant.chapter_cleared + 1 > cleared then
        progress.chapters_cleared = grant.chapter_cleared + 1
      end
    end
    if grant.path_cleared ~= nil then
      -- Av Yolu: sırayı oyun sunucusu doğrular (HuntPath.cleared_after); burada
      -- yalnızca büyüyen değer yazılır, ilerleme geri gitmez.
      local path = tonumber(grant.path_cleared) or 0
      if path > (progress.path_cleared or 0) then
        progress.path_cleared = math.floor(path)
      end
    end
    if grant.boss_chest then
      -- Şanssızlık koruması sayacı: Destansı ya da Efsanevi düşünce sıfırlanır.
      local rarity = grant.item and grant.item.rarity or ""
      if rarity == "epic" or rarity == "legendary" then
        progress.pity.since_epic = 0
      else
        progress.pity.since_epic = (progress.pity.since_epic or 0) + 1
      end
      local today = today_utc()
      if progress.daily.day ~= today then
        progress.daily = { day = today, boss_chests = 0 }
      end
      progress.daily.boss_chests = (progress.daily.boss_chests or 0) + 1
    end

    local writes = {
      -- version "*": kayıt yalnızca daha önce yoksa yazılır (tek seferlik kilit).
      { collection = "hunt_rewards", key = hunt_id, user_id = grant.user_id,
        value = { gold = grant.gold, xp = grant.xp or 0, materials = grant.materials or {},
                  item = item_added },
        version = "*", permission_read = 1, permission_write = 0 },
      { collection = PROGRESS_COLLECTION, key = PROGRESS_KEY, user_id = grant.user_id,
        value = progress, version = current.version or "*",
        permission_read = 1, permission_write = 0 },
    }
    local wallets = {}
    if grant.gold > 0 then
      wallets = { { user_id = grant.user_id, changeset = { gold = grant.gold },
                    metadata = { source = "hunt", hunt_id = hunt_id } } }
    end
    -- multi_update(hesaplar, kayıt yazımları, kayıt silmeleri, cüzdanlar, defter)
    local ok, err = pcall(nk.multi_update, {}, writes, {}, wallets, true)
    if ok then
      return true
    end
    if lock_exists(hunt_id, grant.user_id) then
      return false
    end
    -- İlerleme kaydı arada değişti (aynı anda iki av); yeniden oku ve dene.
    nk.logger_warn(string.format("ödül yazımı yineleniyor: hunt=%s hata=%s", hunt_id, tostring(err)))
  end
  error({ "ödül yazılamadı", 10 })
end

local function grant_hunt_reward(context, payload)
  require_server(context)
  local request = decode(payload)
  local hunt_id = request.hunt_id
  if type(hunt_id) ~= "string" or #hunt_id < 16 or #hunt_id > 64 or not string.match(hunt_id, "^[%w%-]+$") then
    error({ "geçersiz hunt_id", 3 })
  end
  if type(request.grants) ~= "table" or #request.grants == 0 or #request.grants > 8 then
    error({ "geçersiz grants", 3 })
  end
  for _, grant in ipairs(request.grants) do
    validate_grant(grant)
  end

  local granted = 0
  local skipped = 0
  for _, grant in ipairs(request.grants) do
    if apply_grant(hunt_id, grant) then
      granted = granted + 1
    else
      skipped = skipped + 1
    end
  end

  nk.logger_info(string.format("av ödülü: hunt=%s verilen=%d atlanan=%d", hunt_id, granted, skipped))
  return nk.json_encode({ granted = granted, skipped = skipped })
end

nk.register_rpc(grant_hunt_reward, "grant_hunt_reward")

-- equip_item: Oyuncu kendi kahramanına çantasındaki bir eşyayı takar (uid boşsa
-- yuvayı boşaltır). Kayıt yine yalnızca bu sunucu kodu tarafından yazılır; eşyanın
-- oyuncuya ait olduğu ve yuvaya/kahramana uyduğu burada doğrulanır.
-- İstek: { "hero": "hero_knight", "slot": "weapon", "uid": "..." }
-- Yanıt: { "equipped": { slot: uid } }
local function equip_item(context, payload)
  if context.user_id == nil or context.user_id == "" then
    error({ "oturum gerekli", 16 })
  end
  local request = decode(payload)
  if not HERO_IDS[request.hero] or not GEAR_SLOTS[request.slot] or type(request.uid) ~= "string" then
    error({ "geçersiz istek", 3 })
  end
  for _ = 1, 3 do
    local current = read_progress({ context.user_id })[context.user_id]
    local progress = current.value
    if request.uid ~= "" then
      local found = nil
      for _, item in ipairs(progress.inventory) do
        if item.uid == request.uid then
          found = item
        end
      end
      local template = found and ITEM_TEMPLATES[found.template] or nil
      if template == nil or template.slot ~= request.slot
          or (template.hero ~= "" and template.hero ~= request.hero) then
        error({ "eşya bu yuvaya takılamaz", 3 })
      end
    end
    local mine = progress.equipped[request.hero] or {}
    if request.uid == "" then
      mine[request.slot] = nil
    else
      mine[request.slot] = request.uid
    end
    progress.equipped[request.hero] = mine
    local ok = pcall(nk.storage_write, { {
      collection = PROGRESS_COLLECTION, key = PROGRESS_KEY, user_id = context.user_id,
      value = progress, version = current.version or "*",
      permission_read = 1, permission_write = 0,
    } })
    if ok then
      return nk.json_encode({ equipped = mine })
    end
  end
  error({ "kayıt yazılamadı", 10 })
end

nk.register_rpc(equip_item, "equip_item")

-- --- Ekonomi: eşya seviyesi yükseltme, eritme ve üretim (Faz 4A) ---
-- Maliyetler game/data/economy.json'dan gelir; oyundaki karşılığı
-- game/core/economy_rules.gd. Hepsi oyuncu oturumuyla çağrılır ama kaydı ve
-- cüzdanı yalnızca bu kod değiştirir; maliyet ve sahiplik burada doğrulanır.

local function wallet_gold(user_id)
  local account = nk.account_get_id(user_id)
  local wallet = account.wallet
  if type(wallet) == "string" then
    wallet = nk.json_decode(wallet)
  end
  return (wallet and wallet.gold) or 0
end

local function find_item(progress, uid)
  for index, item in ipairs(progress.inventory) do
    if item.uid == uid then
      return item, index
    end
  end
  return nil, nil
end

local function is_equipped(progress, uid)
  for _, slots in pairs(progress.equipped) do
    for _, equipped_uid in pairs(slots) do
      if equipped_uid == uid then
        return true
      end
    end
  end
  return false
end

-- cost: { gold, materials = { id = adet } }. Yetersizse hata verir.
local function require_cost(user_id, progress, cost)
  if wallet_gold(user_id) < cost.gold then
    error({ "altın yetersiz", 9 })
  end
  for id, count in pairs(cost.materials) do
    if (progress.materials[id] or 0) < count then
      error({ "malzeme yetersiz", 9 })
    end
  end
end

local function cost_of(entry, material)
  local materials = {}
  if (entry.material or 0) > 0 then
    materials[material] = entry.material
  end
  if (entry.boss or 0) > 0 then
    materials[ECONOMY.boss_material] = (materials[ECONOMY.boss_material] or 0) + entry.boss
  end
  return { gold = entry.gold or 0, materials = materials }
end

-- change(progress) kaydı değiştirir ve { gold = +/-n, result = tablo } döner.
-- Kayıt ve cüzdan tek işlemde yazılır; arada kayıt değiştiyse yeniden denenir.
local function apply_economy(user_id, reason, change)
  for _ = 1, 3 do
    local current = read_progress({ user_id })[user_id]
    local progress = current.value
    local outcome = change(progress)
    local writes = { { collection = PROGRESS_COLLECTION, key = PROGRESS_KEY, user_id = user_id,
                       value = progress, version = current.version or "*",
                       permission_read = 1, permission_write = 0 } }
    local wallets = {}
    if outcome.gold ~= 0 then
      wallets = { { user_id = user_id, changeset = { gold = outcome.gold },
                    metadata = { source = reason } } }
    end
    local ok, err = pcall(nk.multi_update, {}, writes, {}, wallets, true)
    if ok then
      return nk.json_encode(outcome.result)
    end
    nk.logger_warn(string.format("%s yineleniyor: %s", reason, tostring(err)))
  end
  error({ "kayıt yazılamadı", 10 })
end

local function require_user(context)
  if context.user_id == nil or context.user_id == "" then
    error({ "oturum gerekli", 16 })
  end
  return context.user_id
end

-- upgrade_item: { "uid": "..." } -> { "item": {...} }
local function upgrade_item(context, payload)
  local user_id = require_user(context)
  local request = decode(payload)
  return apply_economy(user_id, "upgrade", function(progress)
    local item = find_item(progress, request.uid)
    if item == nil then
      error({ "eşya bulunamadı", 5 })
    end
    local rarity = RARITIES[item.rarity]
    local template = ITEM_TEMPLATES[item.template]
    if rarity == nil or template == nil or item.level >= rarity.max_level then
      error({ "eşya en yüksek seviyede", 9 })
    end
    local cost = cost_of(ECONOMY.upgrade[item.rarity][item.level], template.material)
    require_cost(user_id, progress, cost)
    for id, count in pairs(cost.materials) do
      progress.materials[id] = progress.materials[id] - count
    end
    item.level = item.level + 1
    return { gold = -cost.gold, result = { item = item } }
  end)
end

nk.register_rpc(upgrade_item, "upgrade_item")

-- salvage_item: { "uid": "..." } -> { "gold": n, "materials": {...} }
-- Takılı eşya eritilemez.
local function salvage_item(context, payload)
  local user_id = require_user(context)
  local request = decode(payload)
  return apply_economy(user_id, "salvage", function(progress)
    local item, index = find_item(progress, request.uid)
    if item == nil then
      error({ "eşya bulunamadı", 5 })
    end
    if is_equipped(progress, item.uid) then
      error({ "takılı eşya eritilemez", 9 })
    end
    local entry = ECONOMY.salvage[item.rarity]
    local template = ITEM_TEMPLATES[item.template]
    if entry == nil or template == nil then
      error({ "eşya eritilemez", 9 })
    end
    local gained = cost_of(entry, template.material)
    gained.materials[template.material] = (gained.materials[template.material] or 0)
        + (item.level - 1) * (ECONOMY.salvage_level_material or 0)
    table.remove(progress.inventory, index)
    for id, count in pairs(gained.materials) do
      progress.materials[id] = (progress.materials[id] or 0) + count
    end
    return { gold = gained.gold, result = { gold = gained.gold, materials = gained.materials } }
  end)
end

nk.register_rpc(salvage_item, "salvage_item")

-- craft_item: { "template": "...", "rarity": "rare" } -> { "item": {...} }
local function craft_item(context, payload)
  local user_id = require_user(context)
  local request = decode(payload)
  local template = ITEM_TEMPLATES[request.template]
  local entry = ECONOMY.craft[request.rarity]
  if template == nil or entry == nil then
    error({ "bu eşya üretilemez", 3 })
  end
  return apply_economy(user_id, "craft", function(progress)
    if #progress.inventory >= MAX_INVENTORY then
      error({ "çanta dolu", 9 })
    end
    local cost = cost_of(entry, template.material)
    require_cost(user_id, progress, cost)
    for id, count in pairs(cost.materials) do
      progress.materials[id] = progress.materials[id] - count
    end
    local item = { uid = nk.uuid_v4(), template = request.template, rarity = request.rarity, level = 1,
                   perks = roll_perks(template.slot, request.rarity) }
    table.insert(progress.inventory, item)
    return { gold = -cost.gold, result = { item = item } }
  end)
end

nk.register_rpc(craft_item, "craft_item")

-- --- Yetenek dalları (Faz 4A) ---
-- Kurallar game/data/skills.json ve progression.json'dan; oyundaki karşılığı
-- game/core/skill_rules.gd ve progression_rules.gd. Puanlar ücretsiz geri
-- alınır: istemci dağılımın tamamını gönderir, doğrulanırsa yerine yazılır.

local function round(x)
  return math.floor(x + 0.5)
end

local function level_for_xp(xp)
  local level = 1
  local needed = 0
  while level < PROGRESSION.max_level do
    needed = needed + round(PROGRESSION.xp_first_level * PROGRESSION.xp_growth ^ (level - 1))
    if xp < needed then
      break
    end
    level = level + 1
  end
  return level
end

local function skill_points(level)
  return math.floor(math.min(level, PROGRESSION.max_level) / (PROGRESSION.levels_per_skill_point or 2))
end

-- set_skills: { "hero": "hero_knight", "skills": { "koruma": 1 } } -> { "skills": {...} }
local function set_skills(context, payload)
  local user_id = require_user(context)
  local request = decode(payload)
  local branches = SKILLS.heroes[request.hero]
  if branches == nil or type(request.skills) ~= "table" then
    error({ "geçersiz istek", 3 })
  end
  local allowed = {}
  for _, entry in ipairs(branches) do
    allowed[entry.id] = true
  end
  local clean, total = {}, 0
  for id, points in pairs(request.skills) do
    if not allowed[id] or not is_count(points, SKILLS.max_points) then
      error({ "geçersiz yetenek dağılımı", 3 })
    end
    if points > 0 then
      clean[id] = points
      total = total + points
    end
  end
  for _ = 1, 3 do
    local current = read_progress({ user_id })[user_id]
    local progress = current.value
    local hero = progress.heroes[request.hero] or { xp = 0 }
    if total > skill_points(level_for_xp(hero.xp or 0)) then
      error({ "yetenek puanı yetersiz", 9 })
    end
    hero.skills = clean
    progress.heroes[request.hero] = hero
    local ok = pcall(nk.storage_write, { {
      collection = PROGRESS_COLLECTION, key = PROGRESS_KEY, user_id = user_id,
      value = progress, version = current.version or "*",
      permission_read = 1, permission_write = 0,
    } })
    if ok then
      return nk.json_encode({ skills = clean })
    end
  end
  error({ "kayıt yazılamadı", 10 })
end

nk.register_rpc(set_skills, "set_skills")
