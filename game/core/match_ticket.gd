class_name MatchTicket
extends RefCounted
## Oyun sunucusuna giriş bileti: backend (Nakama) imzalar, oyun sunucusu doğrular.
##
## Biçim: base64url(json) + "." + base64url(hmac_sha256(json_b64, secret))
## JSON alanları: uid (oyuncu kimliği), exp (unix saniye), nonce (tek kullanım).
## İmza anahtarı yalnızca backend'de ve oyun sunucusunda bulunur. Saf
## fonksiyonlardır; ağ ya da sahne bilmez.
## Backend karşılığı: backend/nakama/modules/crowzi.lua

const ERR_FORMAT: String = "bilet biçimi geçersiz"
const ERR_SIGNATURE: String = "bilet imzası geçersiz"
const ERR_EXPIRED: String = "biletin süresi dolmuş"
const ERR_FIELDS: String = "bilet alanları eksik"


## Bilet üretir. Oyunda yalnızca testler kullanır; gerçek biletleri backend imzalar.
static func sign(user_id: String, expires_at: int, nonce: String, secret: String) -> String:
	var json := JSON.stringify({"uid": user_id, "exp": expires_at, "nonce": nonce})
	var body := _to_base64url(json.to_utf8_buffer())
	return body + "." + _to_base64url(_hmac(body, secret))


## Bileti doğrular. Dönen sözlük: ok (bool), error (String), user_id, nonce, expires_at.
static func verify(ticket: String, secret: String, now: int) -> Dictionary:
	var result := {"ok": false, "error": "", "user_id": "", "nonce": "", "expires_at": 0}
	if secret == "":
		result["error"] = ERR_SIGNATURE
		return result
	var parts := ticket.split(".")
	if parts.size() != 2 or parts[0] == "" or parts[1] == "" or ticket.length() > 1024:
		result["error"] = ERR_FORMAT
		return result

	# Önce imza: imzası tutmayan içerik hiç ayrıştırılmaz.
	var expected := _hmac(parts[0], secret)
	var given := _from_base64url(parts[1])
	if not _constant_time_equal(expected, given):
		result["error"] = ERR_SIGNATURE
		return result

	var parsed: Variant = JSON.parse_string(_from_base64url(parts[0]).get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		result["error"] = ERR_FORMAT
		return result
	var data: Dictionary = parsed
	var uid: Variant = data.get("uid")
	var exp: Variant = data.get("exp")
	var nonce: Variant = data.get("nonce")
	if typeof(uid) != TYPE_STRING or uid == "" or typeof(nonce) != TYPE_STRING or nonce == "" \
			or (typeof(exp) != TYPE_FLOAT and typeof(exp) != TYPE_INT):
		result["error"] = ERR_FIELDS
		return result
	if int(exp) <= now:
		result["error"] = ERR_EXPIRED
		return result

	result["ok"] = true
	result["user_id"] = uid
	result["nonce"] = nonce
	result["expires_at"] = int(exp)
	return result


static func _hmac(message: String, secret: String) -> PackedByteArray:
	return Crypto.new().hmac_digest(
		HashingContext.HASH_SHA256, secret.to_utf8_buffer(), message.to_utf8_buffer())


static func _constant_time_equal(a: PackedByteArray, b: PackedByteArray) -> bool:
	if a.size() != b.size() or a.is_empty():
		return false
	return Crypto.new().constant_time_compare(a, b)


static func _to_base64url(bytes: PackedByteArray) -> String:
	return Marshalls.raw_to_base64(bytes).replace("+", "-").replace("/", "_").trim_suffix("=").trim_suffix("=")


static func _from_base64url(text: String) -> PackedByteArray:
	for i in text.length():
		var c := text.unicode_at(i)
		var valid := (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) \
				or c == 45 or c == 95
		if not valid:
			return PackedByteArray()
	var padded := text.replace("-", "+").replace("_", "/")
	while padded.length() % 4 != 0:
		padded += "="
	return Marshalls.base64_to_raw(padded)
