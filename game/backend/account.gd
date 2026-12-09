extends Node
## Autoload: oyuncunun GUUDLAB ID hesabı (Supabase). Giriş, takma ad + gizli
## etiket (Kaan#3447), ilk açılış akışının bitip bitmediği ve cihazdaki kaydın
## (TestSave) bulutla eşitlenmesi buradadır.
##
## Supabase adresi girilmemişse (res://data/supabase.json boş) hesap yalnızca
## bu cihazda tutulur: misafir girişi ve takma ad çalışır, etiket geçicidir ve
## e-posta girişi "henüz bağlı değil" der. Adres girilince bir sonraki açılışta
## misafir hesap buluta açılır ve kayıt taşınır.
##
## PLACEHOLDER: Av hâlâ telefonda simüle edildiği için ilerlemeyi telefon
## bildiriyor; bulut tavanlarla kaba hileyi sınırlar (bkz. push_progress).
## Godot sunucusu barındırılınca ilerlemeyi sunucu yazacak.

signal changed

const PATH: String = "user://guudlab_account.json"
## Kayıt değiştikten sonra buluta yazmadan önce beklenen süre (art arda
## kayıtlar tek yazmada toplanır).
const PUSH_DELAY_SECONDS: float = 4.0

## Testler için: -1 otomatik, 0 akışı hiç gösterme, 1 her zaman göster.
static var force_onboarding: int = -1

var client: SupabaseClient

var user_id: String = ""
var email: String = ""
## Misafir (anonim) hesap mı? Bağlanınca false olur.
var is_guest: bool = true
var nickname: String = ""
## Gizli etiket (1000-9999); 0 = henüz yok.
var tag: int = 0
## Etiket yalnızca bu cihazda üretildi (bulut bağlı değil); bulutta değişebilir.
var tag_local: bool = false
## İlk açılış akışı (giriş, takma ad) bitti mi?
var onboarded: bool = false
## İlk açılıştaki Eğitim Avı oynandı (ya da yarıda bırakıldı) mı?
var tutorial_done: bool = false
## İlk açılıştaki ilk Kuzgun Kapışı oynandı (ya da bırakıldı) mı?
var showdown_done: bool = false
## Buluttaki kaydın bu cihazın en son gördüğü sürümü.
var synced_rev: int = 0

var _push_left: float = -1.0
var _pushing: bool = false
var _path: String = PATH


func _ready() -> void:
	client = SupabaseClient.new()
	client.name = "Supabase"
	add_child(client)
	_load()
	# Daha önce giriş yapılmışsa oturumu tazele ve kaydı eşitle.
	if client.configured() and not _headless():
		_resume.call_deferred()


func _process(delta: float) -> void:
	if _push_left < 0.0:
		return
	_push_left -= delta
	if _push_left <= 0.0:
		_push_left = -1.0
		push_progress()


func _notification(what: int) -> void:
	# Uygulama arka plana alınırken bekleyen kaydı hemen yaz.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if _push_left >= 0.0:
			_push_left = -1.0
			push_progress()


# --- Durum ---

func signed_in() -> bool:
	return user_id != ""


## Bulut bağlı mı (Supabase adresi var ve oturum açık)?
func online() -> bool:
	return client.configured() and client.has_session()


## İlk açılış akışı gösterilmeli mi?
func needs_onboarding() -> bool:
	if force_onboarding >= 0:
		return force_onboarding == 1
	return not onboarded


## Profilde görünen tam ad: "Kaan#3447".
func full_name() -> String:
	if nickname == "":
		return ""
	return nickname + ("#%d" % tag if tag > 0 else "")


## Ayarlarda görünen kısa hesap durumu.
func status_text() -> String:
	if not signed_in():
		return "Giriş yapılmadı"
	if is_guest:
		return "Misafir hesap" + ("" if online() else " · bu cihazda")
	return email if email != "" else "GUUDLAB ID"


# --- Giriş ---

## "Giriş yapmadan oyna": misafir hesap. Bulut bağlıysa anonim Supabase hesabı
## açılır ve bu cihazdaki kayıt buluta taşınır.
func play_as_guest() -> Dictionary:
	if signed_in():
		return _ok()
	if not client.configured():
		user_id = "local-" + _random_hex(16)
		is_guest = true
		_save()
		changed.emit()
		return _ok()
	var result := await client.sign_in_anonymously()
	if not result["ok"]:
		if not str(result["code"]) in ["offline", "anonymous_provider_disabled"]:
			return result
		# İnternet yok (ya da sunucuda misafir girişi kapalı): şimdilik bu cihazda
		# misafir; sonraki açılışta buluta taşınır.
		user_id = "local-" + _random_hex(16)
		is_guest = true
		_save()
		changed.emit()
		return _ok()
	_take_user((result["data"] as Dictionary).get("user", {}))
	_save()
	await sync()
	changed.emit()
	return _ok()


## E-postaya giriş kodu gönderir. Misafir hesap açıksa e-posta o hesaba bağlanır
## (ilerleme korunur); değilse e-postayla giriş yapılır.
func send_email_code(address: String) -> Dictionary:
	address = address.strip_edges().to_lower()
	if not _valid_email(address):
		return _fail("E-posta adresi geçersiz görünüyor", "bad_email")
	if not client.configured():
		return _fail("E-posta girişi, GUUDLAB ID sunucusu bağlanınca açılacak", "not_configured")
	if _linking():
		return await client.start_link_email(address)
	return await client.send_email_code(address)


## E-postaya gelen 6 haneli kodu doğrular.
func verify_email_code(address: String, code: String) -> Dictionary:
	address = address.strip_edges().to_lower()
	code = code.strip_edges()
	if code.length() < 6 or not code.is_valid_int():
		return _fail("Kod 6 rakamdan oluşur", "bad_code")
	var linking := _linking()
	var result: Dictionary
	if linking:
		result = await client.verify_link_email(address, code)
	else:
		result = await client.verify_email_code(address, code)
	if not result["ok"]:
		return result
	var previous := user_id
	_take_user((result["data"] as Dictionary).get("user", {}))
	if not linking and previous != "" and previous != user_id:
		# Başka bir hesaba girildi: o hesabın adı ve kaydı geçerli.
		nickname = ""
		tag = 0
		synced_rev = 0
	_save()
	await sync(not linking)
	changed.emit()
	return _ok()


func _linking() -> bool:
	return online() and is_guest


# --- Takma ad ---

## Takma adı ayarlar; bulut bağlıysa sunucu etiketi verir.
## Hata kodları: bad_length, bad_chars, blocked, name_change_used.
func set_nickname(raw: String) -> Dictionary:
	var clean := NicknameRules.clean(raw)
	var problem := NicknameRules.problem(clean)
	if problem != "":
		return _fail(NicknameRules.message(problem), problem)
	if online():
		var result := await client.call_function("claim_nickname", {"p_name": clean})
		if not result["ok"]:
			result["error"] = NicknameRules.message(str(result["code"]), str(result["error"]))
			return result
		var rows: Variant = result["data"]
		if rows is Array and not (rows as Array).is_empty():
			var row: Dictionary = (rows as Array)[0]
			nickname = str(row.get("nickname", clean))
			tag = int(row.get("tag", 0))
			tag_local = false
	else:
		nickname = clean
		if tag == 0:
			tag = randi_range(1000, 9999)
			tag_local = true
	LocalProfile.player_name = ProfileRules.clean_name(nickname)
	LocalProfile.save()
	_save()
	changed.emit()
	return _ok()


## Eğitim Avı bitti ya da bırakıldı: ilk açılış akışı takma ada geçer.
func finish_tutorial() -> void:
	tutorial_done = true
	_save()


## İlk Kuzgun Kapışı bitti ya da bırakıldı: ilk açılış akışı takma ada geçer.
func finish_showdown() -> void:
	showdown_done = true
	_save()


func finish_onboarding() -> void:
	onboarded = true
	_save()
	changed.emit()


# --- Kayıt eşitleme ---

## Cihazdaki kayıt değişti (TestSave.save_file çağırır): kısa süre sonra yaz.
func progress_saved() -> void:
	if online():
		_push_left = PUSH_DELAY_SECONDS


## Profili ve kaydı buluttan okur. Bulutta daha yeni kayıt varsa (ya da
## `prefer_cloud` ise) cihazdakini onunla değiştirir; yoksa cihazdakini yazar.
func sync(prefer_cloud: bool = false) -> Dictionary:
	if not online():
		return _fail("Bulut bağlı değil", "offline")
	var result := await client.call_function("get_my_account", {"p_game": "cawdom"})
	if not result["ok"]:
		return result
	var info: Dictionary = result["data"] if result["data"] is Dictionary else {}
	if info.get("nickname") != null:
		nickname = str(info["nickname"])
		tag = int(info.get("tag", 0))
		tag_local = false
		LocalProfile.player_name = ProfileRules.clean_name(nickname)
		LocalProfile.save()
	elif nickname != "":
		# Bulut sonradan bağlandı: cihazdaki adı buluta taşı (etiket orada verilir).
		await set_nickname(nickname)
	var cloud_rev := int(info.get("rev", 0))
	var cloud: Variant = info.get("progress")
	if cloud is Dictionary and (prefer_cloud or cloud_rev > synced_rev):
		var save := TestSave.shared()
		save.data = (cloud as Dictionary).duplicate(true)
		save._normalize()
		save.save_file(false)
		synced_rev = cloud_rev
		_save()
		Backend.refresh_gold()
		Backend.refresh_progress()
	else:
		synced_rev = cloud_rev
		await push_progress()
	return _ok()


## Cihazdaki kaydı buluta yazar.
func push_progress() -> Dictionary:
	if not online() or _pushing:
		return _fail("Bulut bağlı değil", "offline")
	_pushing = true
	var result := await client.call_function("push_progress",
			{"p_data": TestSave.shared().data, "p_base_rev": synced_rev, "p_game": "cawdom"})
	_pushing = false
	if result["ok"]:
		synced_rev = int(result["data"])
		_save()
	elif str(result["code"]) == "stale":
		# Başka cihazda oynanmış: buluttakini al.
		await sync(true)
	else:
		push_warning("[hesap] kayıt buluta yazılamadı: %s (%s)" % [result["error"], result["code"]])
	return result


# --- Hesap ---

## Bu cihazdan çıkış: hesap bulutta kalır, cihaz ilk açılış ekranına döner.
func sign_out() -> void:
	client.clear_session()
	_reset()
	changed.emit()


## Hesabı ve buluttaki kaydı kalıcı olarak siler (App Store kuralı).
func delete_account() -> Dictionary:
	if online():
		var result := await client.call_function("delete_my_account")
		if not result["ok"]:
			return result
	client.clear_session()
	_reset()
	var save := TestSave.shared()
	save.data = {}
	save._normalize()
	save.save_file(false)
	LocalProfile.player_name = ""
	LocalProfile.save()
	changed.emit()
	return _ok()


# --- İç ---

func _resume() -> void:
	if client.has_session():
		var fresh := await client.ensure_fresh()
		if not client.has_session():
			# Hesap silinmiş ya da oturum geçersiz: ilk açılışa dön.
			_reset()
			changed.emit()
			return
		if fresh["ok"]:
			await sync()
			changed.emit()
	elif signed_in() and user_id.begins_with("local-"):
		# Bulut sonradan bağlandı: cihazdaki misafiri buluta taşı.
		user_id = ""
		var result := await play_as_guest()
		if not result["ok"]:
			user_id = "local-" + _random_hex(16)


func _take_user(user: Variant) -> void:
	if not user is Dictionary:
		return
	var info: Dictionary = user
	user_id = str(info.get("id", user_id))
	email = str(info.get("email", "")) if info.get("email") != null else ""
	is_guest = bool(info.get("is_anonymous", email == ""))


func _reset() -> void:
	user_id = ""
	email = ""
	is_guest = true
	nickname = ""
	tag = 0
	tag_local = false
	onboarded = false
	tutorial_done = false
	showdown_done = false
	synced_rev = 0
	_push_left = -1.0
	_save()


func _load() -> void:
	if not FileAccess.file_exists(_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_path))
	if not parsed is Dictionary:
		return
	var data: Dictionary = parsed
	user_id = str(data.get("user_id", ""))
	email = str(data.get("email", ""))
	is_guest = bool(data.get("is_guest", true))
	nickname = str(data.get("nickname", ""))
	tag = int(data.get("tag", 0))
	tag_local = bool(data.get("tag_local", false))
	onboarded = bool(data.get("onboarded", false))
	tutorial_done = bool(data.get("tutorial_done", false))
	showdown_done = bool(data.get("showdown_done", false))
	synced_rev = int(data.get("synced_rev", 0))
	client.set_session(data.get("session", {}) if data.get("session") is Dictionary else {})


func _save() -> void:
	if _headless():
		return
	var file := FileAccess.open(_path, FileAccess.WRITE)
	if file == null:
		push_warning("[hesap] yazılamadı: %s" % _path)
		return
	file.store_string(JSON.stringify({
		"user_id": user_id, "email": email, "is_guest": is_guest,
		"nickname": nickname, "tag": tag, "tag_local": tag_local,
		"onboarded": onboarded, "tutorial_done": tutorial_done,
		"showdown_done": showdown_done, "synced_rev": synced_rev,
		"session": {"access_token": client.access_token, "refresh_token": client.refresh_token,
			"expires_at": client.expires_at},
	}))


static func _headless() -> bool:
	return DisplayServer.get_name() == "headless"


static func _valid_email(address: String) -> bool:
	var at := address.find("@")
	return at > 0 and address.find(".", at) > at + 1 and not address.contains(" ") and address.length() <= 254


static func _random_hex(length: int) -> String:
	var out := ""
	for i in length:
		out += "0123456789abcdef"[randi() % 16]
	return out


static func _ok() -> Dictionary:
	return {"ok": true, "error": "", "code": "", "data": {}}


static func _fail(message: String, code: String) -> Dictionary:
	return {"ok": false, "error": message, "code": code, "data": {}}
