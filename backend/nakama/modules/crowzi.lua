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
local MATERIAL_IDS = { diken_lifi = true, yosun_kabugu = true, bogurtlen_taci_parcasi = true }

-- PLACEHOLDER: Tek avda verilebilecek üst sınırlar. Bozuk ya da ele geçirilmiş
-- bir oyun sunucusunun ekonomiyi şişirmesini sınırlar.
local MAX_GOLD_PER_HUNT = 1000
local MAX_XP_PER_HUNT = 2000
local MAX_MATERIAL_PER_HUNT = 20

local function empty_progress()
  return { heroes = {}, materials = {}, daily = { day = "", boss_chests = 0 } }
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
--         hero, xp, materials ve boss_chest isteğe bağlıdır (eski biçim de geçerli).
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
  if grant.boss_chest ~= nil and type(grant.boss_chest) ~= "boolean" then
    error({ "geçersiz boss_chest", 3 })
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
    if grant.boss_chest then
      local today = today_utc()
      if progress.daily.day ~= today then
        progress.daily = { day = today, boss_chests = 0 }
      end
      progress.daily.boss_chests = (progress.daily.boss_chests or 0) + 1
    end

    local writes = {
      -- version "*": kayıt yalnızca daha önce yoksa yazılır (tek seferlik kilit).
      { collection = "hunt_rewards", key = hunt_id, user_id = grant.user_id,
        value = { gold = grant.gold, xp = grant.xp or 0, materials = grant.materials or {} },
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
