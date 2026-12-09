extends SceneTree
## Geliştirme aracı: GUUDLAB ID (Supabase) akışını gerçek projeye karşı dener.
## Misafir hesap açar, takma ad alır, kaydı yazar/okur, eski kopyayı reddettirir
## ve hesabı siler (arkasında çöp bırakmaz). E-posta kodu denenmez.
##
##   godot --headless --path game -s tools/account_live_check.gd

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("ok    " if ok else "HATA  ") + label)
	if not ok:
		_failures += 1


## Bulut deneme ortamı gibi vekil sunucu (HTTPS_PROXY) arkasındaysa onu ve
## CA_BUNDLE sertifikalarını kullan.
func _use_proxy_from_env(client: Node) -> void:
	var proxy := OS.get_environment("HTTPS_PROXY")
	if proxy == "":
		return
	var address := proxy.trim_prefix("http://").trim_suffix("/")
	address = address.substr(address.rfind("@") + 1)
	client.proxy_host = address.get_slice(":", 0)
	client.proxy_port = int(address.get_slice(":", 1))
	var bundle := OS.get_environment("CA_BUNDLE")
	if bundle != "":
		var cert := X509Certificate.new()
		if cert.load(bundle) == OK:
			client.tls_options = TLSOptions.client(cert)


func _run() -> void:
	var account: Node = root.get_node("/root/Account")
	# Ad yerine yükleme: bu betik derlenirken autoload'lar henüz tanımlı değildir.
	var test_save_script := load("res://backend/test_save.gd") as Script
	test_save_script.set("force", 1)
	var save: RefCounted = test_save_script.call("shared")
	save.path = "user://account_live_check.json"
	save.data = {"gold": 120, "trophies": 3}
	save._normalize()

	_check(account.client.configured(), "Supabase adresi ve anahtarı var")
	_use_proxy_from_env(account.client)
	# Bu cihazda önceden kalmış hesap bilgisi denemeyi etkilemesin.
	account.sign_out()
	var guest: Dictionary = await account.play_as_guest()
	_check(guest["ok"] and account.online(), "misafir (anonim) hesap açıldı: %s" % str(guest.get("code", "")))
	if not account.online():
		quit(1)
		return
	_check(account.is_guest, "hesap misafir görünüyor")

	var named: Dictionary = await account.set_nickname("  Test   Varis ")
	_check(named["ok"] and account.nickname == "Test Varis" and account.tag >= 1000, "takma ad + etiket: %s" % account.full_name())
	var bad: Dictionary = await account.set_nickname("aq kral")
	_check(not bad["ok"] and bad["code"] == "blocked", "küfür süzgeci (%s)" % bad["code"])

	_check(account.synced_rev >= 1, "ilk kayıt buluta taşındı (rev %d)" % account.synced_rev)
	save.data["gold"] = 300
	var pushed: Dictionary = await account.push_progress()
	_check(pushed["ok"], "kayıt yazıldı (rev %d)" % account.synced_rev)
	var info: Dictionary = await account.client.call_function("get_my_account", {"p_game": "cawdom"})
	var cloud_gold := int(((info["data"] as Dictionary).get("progress", {}) as Dictionary).get("gold", -1))
	_check(cloud_gold == 300, "buluttaki altın 300 (%d)" % cloud_gold)
	var stale: Dictionary = await account.client.call_function("push_progress",
			{"p_data": {"gold": 1}, "p_base_rev": 0, "p_game": "cawdom"})
	_check(not stale["ok"] and stale["code"] == "stale", "eski kopya reddedildi (%s)" % stale["code"])
	var greedy: Dictionary = await account.client.call_function("push_progress",
			{"p_data": {"gold": 999999}, "p_base_rev": account.synced_rev, "p_game": "cawdom"})
	_check(not greedy["ok"] and greedy["code"] == "too_much", "altın tavanı (%s)" % greedy["code"])

	var deleted: Dictionary = await account.delete_account()
	_check(deleted["ok"] and not account.signed_in(), "hesap silindi")
	print("SONUÇ: " + ("BAŞARILI" if _failures == 0 else "%d HATA" % _failures))
	quit(0 if _failures == 0 else 1)
