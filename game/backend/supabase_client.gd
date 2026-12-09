class_name SupabaseClient
extends Node
## Supabase (GUUDLAB ID) REST API için küçük istemci: giriş (Auth / GoTrue) ve
## veritabanı fonksiyonları (PostgREST RPC). Yalnızca ihtiyaç duyulan çağrıları
## içerir; oyun bunu doğrudan değil, Account autoload'ı üzerinden kullanır.
##
## Adres ve `anon` (ya da yeni adıyla "publishable") anahtarı
## res://data/supabase.json'dadır. Bu anahtar gizli değildir (her istemcide bulunur); yetkiyi veritabanındaki satır güvenliği
## (RLS) ve fonksiyonlar verir. `service_role` anahtarı ASLA buraya girmez.
##
## Dönen her sonuç {"ok": bool, "error": String, "code": String, "data": Variant}.
## "code" Supabase'in ya da fonksiyonun hata kodudur (ör. "stale", "blocked").

const REQUEST_TIMEOUT_SECONDS: float = 10.0

var url: String = ""
var anon_key: String = ""

## Oturum. `expires_at` Unix saniyesi.
## Yalnızca geliştirme araçları için (ör. vekil sunucu arkasındaki deneme):
## boşsa doğrudan bağlanılır, null ise Godot'nun kendi sertifikaları kullanılır.
var proxy_host: String = ""
var proxy_port: int = 0
var tls_options: TLSOptions = null

var access_token: String = ""
var refresh_token: String = ""
var expires_at: int = 0


func _init() -> void:
	apply_config(GameData.table("supabase"))


func apply_config(config: Dictionary) -> void:
	url = str(config.get("url", "")).strip_edges().trim_suffix("/")
	anon_key = str(config.get("anon_key", "")).strip_edges()


## Adres ve anahtar girilmiş mi? Girilmemişse hesap yalnızca bu cihazda tutulur.
func configured() -> bool:
	return url != "" and anon_key != ""


func has_session() -> bool:
	return refresh_token != ""


func set_session(data: Dictionary) -> void:
	access_token = str(data.get("access_token", ""))
	refresh_token = str(data.get("refresh_token", ""))
	expires_at = int(data.get("expires_at", 0))
	if expires_at == 0 and data.has("expires_in"):
		expires_at = int(Time.get_unix_time_from_system()) + int(data.get("expires_in", 0))


func clear_session() -> void:
	access_token = ""
	refresh_token = ""
	expires_at = 0


# --- Giriş ---

## Misafir: anonim hesap açar (Supabase'te "Anonymous sign-ins" açık olmalı).
func sign_in_anonymously() -> Dictionary:
	return await _session_call("/auth/v1/signup", {"data": {}})


## E-postaya 6 haneli giriş kodu gönderir; hesap yoksa açılır.
func send_email_code(email: String) -> Dictionary:
	return await _request(HTTPClient.METHOD_POST, "/auth/v1/otp",
			{"email": email, "create_user": true}, false)


## E-postaya gelen kodla giriş yapar.
func verify_email_code(email: String, code: String) -> Dictionary:
	return await _session_call("/auth/v1/verify", {"type": "email", "email": email, "token": code})


## Misafir hesaba e-posta bağlamayı başlatır: e-postaya kod gider. Hesap ve
## ilerleme aynı kalır (kullanıcı kimliği değişmez).
func start_link_email(email: String) -> Dictionary:
	return await _request(HTTPClient.METHOD_PUT, "/auth/v1/user", {"email": email})


## Bağlama kodunu doğrular; başarılıysa misafir hesap artık e-postalı hesaptır.
func verify_link_email(email: String, code: String) -> Dictionary:
	return await _session_call("/auth/v1/verify", {"type": "email_change", "email": email, "token": code})


## Oturumu yeniler. Süresi dolmamışsa bir şey yapmaz.
func ensure_fresh() -> Dictionary:
	if refresh_token == "":
		return _error("Oturum yok", "no_session")
	if access_token != "" and Time.get_unix_time_from_system() < expires_at - 60:
		return {"ok": true, "error": "", "code": "", "data": {}}
	var refreshed := await _request(HTTPClient.METHOD_POST,
			"/auth/v1/token?grant_type=refresh_token", {"refresh_token": refresh_token}, false)
	if refreshed["ok"] and refreshed["data"] is Dictionary:
		set_session(refreshed["data"])
	elif refreshed["code"] in ["refresh_token_not_found", "refresh_token_already_used", "user_not_found", "session_not_found"]:
		# Hesap silinmiş ya da oturum başka yerden kapatılmış.
		clear_session()
	return refreshed


## Oturumdaki kullanıcı (kimlik, e-posta, misafir mi).
func get_user() -> Dictionary:
	var fresh := await ensure_fresh()
	if not fresh["ok"]:
		return fresh
	return await _request(HTTPClient.METHOD_GET, "/auth/v1/user", null)


# --- Veritabanı fonksiyonları ---

## `public.<name>` fonksiyonunu çağırır (bkz. supabase/migrations).
func call_function(name: String, args: Dictionary = {}) -> Dictionary:
	var fresh := await ensure_fresh()
	if not fresh["ok"]:
		return fresh
	return await _request(HTTPClient.METHOD_POST, "/rest/v1/rpc/" + name.uri_encode(), args)


# --- İç ---

func _session_call(path: String, body: Dictionary) -> Dictionary:
	var result := await _request(HTTPClient.METHOD_POST, path, body, false)
	if result["ok"] and result["data"] is Dictionary and (result["data"] as Dictionary).has("access_token"):
		set_session(result["data"])
	return result


func _request(method: HTTPClient.Method, path: String, body: Variant, with_token: bool = true) -> Dictionary:
	if not configured():
		return _error("GUUDLAB ID henüz bağlı değil", "not_configured")
	var http := HTTPRequest.new()
	http.timeout = REQUEST_TIMEOUT_SECONDS
	if proxy_host != "":
		http.set_https_proxy(proxy_host, proxy_port)
	if tls_options != null:
		http.set_tls_options(tls_options)
	add_child(http)
	var headers := PackedStringArray(["apikey: " + anon_key, "Content-Type: application/json"])
	# Oturum yoksa yalnızca `apikey` gider: yeni "publishable" anahtarlar
	# (sb_publishable_...) JWT değildir, Authorization başlığına konmaz.
	if with_token and access_token != "":
		headers.append("Authorization: Bearer " + access_token)
	var payload := "" if body == null else JSON.stringify(body)
	var err := http.request(url + path, headers, method, payload)
	if err != OK:
		http.queue_free()
		return _error("İstek başlatılamadı (hata %d)" % err, "request")
	var response: Array = await http.request_completed
	http.queue_free()
	var transport: int = response[0]
	var status: int = response[1]
	var raw: PackedByteArray = response[3]
	if transport != HTTPRequest.RESULT_SUCCESS:
		return _error("İnternete bağlanılamadı", "offline")
	var text := raw.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(text) if text != "" else null
	if status < 200 or status >= 300:
		return _error_from(status, parsed)
	return {"ok": true, "error": "", "code": "", "data": parsed}


## Supabase hata yanıtını okunur hale getirir. GoTrue {"error_code","msg"},
## PostgREST {"code","message"} döner; fonksiyonların `raise exception 'kod'`
## hataları "message" alanında gelir.
static func _error_from(status: int, parsed: Variant) -> Dictionary:
	var code := "http_%d" % status
	var message := "Sunucu hatası (%d)" % status
	if parsed is Dictionary:
		var info: Dictionary = parsed
		if info.has("error_code"):
			code = str(info["error_code"])
		elif info.has("message") and str(info.get("code", "")) == "P0001":
			code = str(info["message"])
		elif info.has("code"):
			code = str(info["code"])
		for key: String in ["msg", "message", "error_description"]:
			if info.has(key):
				message = str(info[key])
				break
	return _error(message, code)


static func _error(message: String, code: String = "") -> Dictionary:
	return {"ok": false, "error": message, "code": code, "data": {}}
