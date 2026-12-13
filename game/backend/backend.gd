extends Node
## Autoload: backend (Nakama) ile konuşan tek yer. Misafir girişi yapar ve oyun
## sunucusuna giriş bileti alır.
##
## Backend isteğe bağlıdır: adres verilmezse oyun yerel ağ ve tek başına deneme
## modlarıyla çalışmaya devam eder.

signal status_changed(text: String)
signal gold_changed(gold: int)
## Oyuncunun ilerleme kaydı (XP, malzeme, çanta, takılı ekipman) değişti.
signal progress_changed(progress: Dictionary)

const GUEST_ID_PATH: String = "user://guest_device_id.txt"

var client: NakamaClient
var status: String = ""
## Cüzdandaki altın; bilinmiyorsa -1. Yalnızca gösterim içindir, doğrusu backend'dedir.
var gold: int = -1
## Son okunan ilerleme kaydı (bkz. crowzi.lua get_progress); bilinmiyorsa boş.
## Yalnızca gösterim içindir; sunucu odaya girişte kendi kopyasını okur.
var progress: Dictionary = {}


func _ready() -> void:
	client = NakamaClient.new()
	client.base_url = LaunchOptions.backend
	add_child(client)
	if LaunchOptions.login:
		play_as_guest.call_deferred()
	elif TestSave.enabled():
		refresh_gold.call_deferred()
		# Lobi seviye ve yetenek puanını ilk açılışta da göstersin.
		refresh_progress.call_deferred()


## PLACEHOLDER (TEST MODU): backend yokken ilerleme cihazdaki test kaydındadır
## (bkz. TestSave). Hileye açıktır; sunucu barındırma gelince kaldırılacak.
func test_mode() -> bool:
	return TestSave.enabled()


func set_url(url: String) -> void:
	url = url.strip_edges().trim_suffix("/")
	if url != "" and not url.contains("://"):
		url = "http://" + url
	if url != client.base_url:
		client.logout()
	client.base_url = url


## Misafir girişi yapar, bilet alır ve biletin gösterdiği oyun sunucusuna bağlanır.
func play_as_guest() -> bool:
	_set_status("Giriş yapılıyor...")
	if not await _ensure_logged_in():
		return _fail("Backend'e giriş yapılamadı")
	refresh_gold()

	_set_status("Oda bileti alınıyor...")
	var response := await client.call_rpc("issue_match_ticket")
	if not response["ok"] and not client.is_logged_in() and await _ensure_logged_in():
		response = await client.call_rpc("issue_match_ticket")
	if not response["ok"]:
		return _fail(response["error"])
	var data: Dictionary = response["data"]
	var ticket := str(data.get("ticket", ""))
	if ticket == "":
		return _fail("Backend bilet vermedi")

	var host := LaunchOptions.host
	var port := LaunchOptions.port
	var server := str(data.get("server", ""))
	var colon := server.rfind(":")
	if colon > 0 and server.substr(colon + 1).is_valid_int():
		host = server.substr(0, colon)
		port = int(server.substr(colon + 1))

	_set_status("")
	return Session.start_client(host, port, ticket) == OK


## Cüzdandaki altını backend'den yeniden okur.
func refresh_gold() -> void:
	if test_mode():
		gold = TestSave.shared().gold()
		gold_changed.emit(gold)
		return
	if not await _ensure_logged_in():
		return
	var result := await client.fetch_gold()
	if not result["ok"] and not client.is_logged_in():
		# Oturum süresi dolmuştu; bir kez yeniden giriş yapıp tekrar dene.
		if await _ensure_logged_in():
			result = await client.fetch_gold()
	if result["ok"]:
		gold = (result["data"] as Dictionary)["gold"]
		print("[backend] cüzdan: %d altın" % gold)
		gold_changed.emit(gold)


## İlerleme kaydını backend'den yeniden okur.
func refresh_progress() -> bool:
	if test_mode():
		progress = TestSave.shared().progress()
		progress_changed.emit(progress)
		return true
	if not await _ensure_logged_in():
		return false
	var result := await client.call_rpc("get_progress")
	if not result["ok"]:
		return false
	var data: Variant = (result["data"] as Dictionary).get("progress", {})
	progress = data if data is Dictionary else {}
	progress_changed.emit(progress)
	return true


## Çantadaki eşyayı kahramanın yuvasına takar (`uid` boşsa yuvayı boşaltır).
## Doğrulama backend'dedir; başarısızlıkta hata metni döner, başarıda "".
func equip(hero_id: String, slot: String, uid: String) -> String:
	if test_mode():
		var error := TestSave.shared().equip(hero_id, slot, uid)
		await refresh_progress()
		return error
	if not await _ensure_logged_in():
		return "Backend'e bağlanılamadı"
	var result := await client.call_rpc("equip_item", {"hero": hero_id, "slot": slot, "uid": uid})
	if not result["ok"]:
		return str(result.get("error", "Takılamadı"))
	await refresh_progress()
	return ""


## Ekonomi ve kayıt işlemi (upgrade_item, salvage_item, craft_item, set_skills). Maliyeti ve
## sahipliği backend doğrular. Başarıda "" döner ve kayıt ile altın yenilenir.
func economy(rpc_name: String, payload: Dictionary) -> String:
	if test_mode():
		var error := _test_economy(rpc_name, payload)
		refresh_gold()
		await refresh_progress()
		return error
	if not await _ensure_logged_in():
		return "Backend'e bağlanılamadı"
	var result := await client.call_rpc(rpc_name, payload)
	if not result["ok"]:
		return str(result.get("error", "İşlem yapılamadı"))
	refresh_gold()
	await refresh_progress()
	return ""


## Sezon Yolu, sandık ve kostüm işlemleri: "claim_tier" {track, tier, hero},
## "unlock_royal", "unlock_hero" {hero}, "equip_costume" {hero, costume}, "buy_costume" {costume},
## "claim_league" {league, hero}, "claim_quest" {kind, id, hero}, "claim_daily_chest" {hero}, "equip_pet" {pet},
## "claim_tower" {floor, hero}, "kingdom_upgrade" {building}, "kingdom_collect" {building},
## "shop_buy" {offer, hero}, "shop_gift" {hero}, "shop_costume" {costume} (Altın Dükkânı, bkz. ShopRules).
## Döner: {error, ...} (claim_tier'da ayrıca cards, reward, chest).
##
## PLACEHOLDER: Bu kayıtlar şimdilik yalnızca test modunda (cihazdaki kayıt)
## vardır. Nakama tarafı ve gerçek satın alma doğrulaması hosting ile gelecek.
func season(action: String, payload: Dictionary = {}) -> Dictionary:
	if not test_mode():
		return {"error": "Sezon Yolu sunucu açılınca gelecek"}
	var save := TestSave.shared()
	var result := {}
	match action:
		"claim_tier":
			result = save.claim_tier(str(payload.get("track", "")), int(payload.get("tier", 0)),
				str(payload.get("hero", "")))
		"unlock_royal":
			result = {"error": save.unlock_royal()}
		"unlock_hero":
			result = {"error": save.unlock_hero(int(payload.get("hero", -1)))}
		"equip_costume":
			result = {"error": save.equip_costume(str(payload.get("hero", "")), str(payload.get("costume", "")))}
		"claim_league":
			result = save.claim_league(str(payload.get("league", "")), str(payload.get("hero", "")))
		"buy_costume":
			result = save.buy_costume(str(payload.get("costume", "")))
		"equip_pet":
			result = {"error": save.equip_pet(str(payload.get("pet", "")))}
		"claim_quest":
			result = save.claim_quest(str(payload.get("kind", "")), str(payload.get("id", "")),
				str(payload.get("hero", "")))
		"claim_daily_chest":
			result = save.claim_daily_chest(str(payload.get("hero", "")))
		"kingdom_upgrade":
			result = save.kingdom_upgrade(str(payload.get("building", "")))
		"kingdom_collect":
			result = save.kingdom_collect(str(payload.get("building", "")))
		"daily_start":
			result = save.start_daily()
		"claim_daily_hunt":
			result = save.claim_daily_hunt(int(payload.get("threshold", 0)), str(payload.get("hero", "")))
		"claim_login":
			result = save.claim_login(str(payload.get("hero", "")))
		"claim_bestiary":
			result = save.claim_bestiary(str(payload.get("kind", "")), int(payload.get("tier", -1)),
				str(payload.get("hero", "")))
		"claim_tower":
			result = save.claim_tower(int(payload.get("floor", 0)), str(payload.get("hero", "")))
		"shop_buy":
			result = save.shop_buy(str(payload.get("offer", "")), "", str(payload.get("hero", "")))
		"shop_gift":
			result = save.shop_gift("", str(payload.get("hero", "")))
		"shop_costume":
			result = save.shop_costume(str(payload.get("costume", "")))
		_:
			result = {"error": "Bilinmeyen işlem"}
	refresh_gold()
	await refresh_progress()
	return result


func _test_economy(rpc_name: String, payload: Dictionary) -> String:
	var save := TestSave.shared()
	match rpc_name:
		"upgrade_item":
			return save.upgrade(str(payload.get("uid", "")))
		"salvage_item":
			return save.salvage(str(payload.get("uid", "")))
		"craft_item":
			return save.craft(str(payload.get("template", "")), str(payload.get("rarity", "")))
		"set_skills":
			var skills: Variant = payload.get("skills", {})
			return save.set_skills(str(payload.get("hero", "")), skills if skills is Dictionary else {})
	return "Bilinmeyen işlem"


## Giriş yapılmamışsa (ya da oturum düşmüşse) misafir girişi yapar.
func _ensure_logged_in() -> bool:
	if client.is_logged_in():
		return true
	if client.base_url == "":
		return false
	var login := await client.authenticate_device(_guest_device_id())
	if not login["ok"]:
		push_warning("[backend] " + str(login["error"]))
		return false
	print("[backend] misafir girişi yapıldı, oyuncu=%s" % client.user_id)
	return true


## Bu kurulumun misafir kimliği. İlk açılışta rastgele üretilir ve saklanır.
##
## PLACEHOLDER: Kimlik düz dosyada durur ve uygulama silinince kaybolur. Hesabı
## Apple/Google ile bağlama (kalıcı hesap) sonraki bir fazda eklenecek.
func _guest_device_id() -> String:
	if LaunchOptions.guest_id != "":
		return LaunchOptions.guest_id
	if FileAccess.file_exists(GUEST_ID_PATH):
		var saved := FileAccess.get_file_as_string(GUEST_ID_PATH).strip_edges()
		if saved.length() >= 16:
			return saved
	var id := Crypto.new().generate_random_bytes(16).hex_encode()
	var file := FileAccess.open(GUEST_ID_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(id)
	return id


func _fail(reason: String) -> bool:
	push_warning("[backend] " + reason)
	_set_status(reason)
	return false


func _set_status(text: String) -> void:
	status = text
	status_changed.emit(text)
