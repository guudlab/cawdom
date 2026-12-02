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

-- grant_hunt_reward: Oyun sunucusunun av sonunda çağırdığı ödül RPC'si.
--
-- Yalnızca sunucudan sunucuya (http_key ile) çağrılabilir; oyuncu oturumuyla
-- gelen çağrı reddedilir. Böylece istemci kendi kendine ödül yazamaz.
-- Aynı av (hunt_id) için aynı oyuncuya ikinci kez ödül verilmez; oyun sunucusu
-- ağ hatasında isteği güvenle yeniden gönderebilir.
--
-- İstek:  { "hunt_id": "...", "grants": [ { "user_id": "...", "gold": 50 } ] }
-- Yanıt:  { "granted": n, "skipped": m }

-- PLACEHOLDER: Tek avda verilebilecek en yüksek altın. Ödül tabloları gelince
-- sunucu tarafındaki tanımlardan doğrulanacak.
local MAX_GOLD_PER_HUNT = 1000

local function grant_hunt_reward(context, payload)
  if context.user_id ~= nil and context.user_id ~= "" then
    error({ "bu işlemi yalnızca oyun sunucusu yapabilir", 7 })
  end

  local ok, request = pcall(nk.json_decode, payload)
  if not ok or type(request) ~= "table" then
    error({ "geçersiz istek", 3 })
  end
  local hunt_id = request.hunt_id
  if type(hunt_id) ~= "string" or #hunt_id < 16 or #hunt_id > 64 or not string.match(hunt_id, "^[%w%-]+$") then
    error({ "geçersiz hunt_id", 3 })
  end
  if type(request.grants) ~= "table" or #request.grants == 0 or #request.grants > 8 then
    error({ "geçersiz grants", 3 })
  end

  local granted = 0
  local skipped = 0
  for _, grant in ipairs(request.grants) do
    local user_id = grant.user_id
    local gold = grant.gold
    if type(user_id) ~= "string" or type(gold) ~= "number" or gold ~= math.floor(gold)
        or gold <= 0 or gold > MAX_GOLD_PER_HUNT then
      error({ "geçersiz ödül kaydı", 3 })
    end

    -- version "*": kayıt yalnızca daha önce yoksa yazılır (tek seferlik kilit).
    local fresh = pcall(nk.storage_write, {
      {
        collection = "hunt_rewards",
        key = hunt_id,
        user_id = user_id,
        value = { gold = gold },
        version = "*",
        permission_read = 1,
        permission_write = 0,
      },
    })
    if fresh then
      nk.wallet_update(user_id, { gold = gold }, { source = "hunt", hunt_id = hunt_id }, true)
      granted = granted + 1
    else
      skipped = skipped + 1
    end
  end

  nk.logger_info(string.format("av ödülü: hunt=%s verilen=%d atlanan=%d", hunt_id, granted, skipped))
  return nk.json_encode({ granted = granted, skipped = skipped })
end

nk.register_rpc(grant_hunt_reward, "grant_hunt_reward")
