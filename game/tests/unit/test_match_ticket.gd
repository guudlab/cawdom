extends GutTest

const SECRET := "test-secret"
const NOW := 1_800_000_000


func _ticket(exp: int = NOW + 60) -> String:
	return MatchTicket.sign("user-1", exp, "nonce-1", SECRET)


func test_valid_ticket_is_accepted() -> void:
	var result := MatchTicket.verify(_ticket(), SECRET, NOW)
	assert_true(result["ok"])
	assert_eq(result["user_id"], "user-1")
	assert_eq(result["nonce"], "nonce-1")
	assert_eq(result["expires_at"], NOW + 60)


func test_wrong_secret_is_rejected() -> void:
	var result := MatchTicket.verify(_ticket(), "other-secret", NOW)
	assert_false(result["ok"])
	assert_eq(result["error"], MatchTicket.ERR_SIGNATURE)


func test_empty_secret_never_accepts() -> void:
	# Anahtarı tanımlanmamış bir sunucu hiçbir bileti kabul etmemeli.
	assert_false(MatchTicket.verify(_ticket(), "", NOW)["ok"])


func test_expired_ticket_is_rejected() -> void:
	var result := MatchTicket.verify(_ticket(NOW), SECRET, NOW)
	assert_false(result["ok"])
	assert_eq(result["error"], MatchTicket.ERR_EXPIRED)


func test_tampered_payload_is_rejected() -> void:
	var parts := _ticket().split(".")
	var other := MatchTicket.sign("admin", NOW + 60, "nonce-1", "attacker").split(".")
	var result := MatchTicket.verify(other[0] + "." + parts[1], SECRET, NOW)
	assert_false(result["ok"])
	assert_eq(result["error"], MatchTicket.ERR_SIGNATURE)


func test_malformed_tickets_are_rejected() -> void:
	for bad: String in ["", "abc", "a.b.c", ".", "a.", ".b", "!!.??"]:
		assert_false(MatchTicket.verify(bad, SECRET, NOW)["ok"], "'%s' reddedilmeli" % bad)


func test_ticket_signed_by_nakama_module_is_accepted() -> void:
	# Gerçek Nakama modülünün (crowzi.lua) "testsecret" ile ürettiği bilet.
	# Lua ve GDScript tarafındaki biçimin aynı kaldığını sabitler.
	var ticket := "eyJleHAiOjE3OTYyMjU2MTUsIm5vbmNlIjoiMGE1MzY5MGQtMWZkOC00MTUwLTg2ODYtYjQ4YzkzMjYyNGQzIiwidWlkIjoiZjFiOTIxNmYtZDEwMi00ZDgwLWE5NjktNjg0NDlhNzU4YWJhIn0.I4_IegN11PQ-vZKHJcJqnp2xKtTJtQebsfVUtsCSGJA"
	var result := MatchTicket.verify(ticket, "testsecret", 1796225600)
	assert_true(result["ok"], result["error"])
	assert_eq(result["user_id"], "f1b9216f-d102-4d80-a969-68449a758aba")
