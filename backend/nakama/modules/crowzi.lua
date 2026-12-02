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
