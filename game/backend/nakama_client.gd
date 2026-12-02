class_name NakamaClient
extends Node
## Nakama REST API için küçük istemci. Yalnızca ihtiyaç duyulan çağrıları içerir:
## cihaz kimliğiyle giriş ve RPC. Oyun mantığı Nakama'yı doğrudan bilmez;
## Backend autoload'ı üzerinden konuşur.

const REQUEST_TIMEOUT_SECONDS: float = 8.0

var base_url: String = ""
## Nakama "server key". İstemciye gömülür, gizli sayılmaz; yalnızca hangi
## uygulamanın bağlandığını belirtir.
## PLACEHOLDER: Nakama'nın varsayılan değeri. Yayına çıkmadan önce değiştirilecek.
var server_key: String = "defaultkey"

var token: String = ""
var user_id: String = ""


func is_logged_in() -> bool:
	return token != ""


func logout() -> void:
	token = ""
	user_id = ""


## Cihaz kimliğiyle (misafir) giriş. Hesap yoksa oluşturulur.
func authenticate_device(device_id: String) -> Dictionary:
	var auth := "Basic " + Marshalls.utf8_to_base64(server_key + ":")
	var result := await _request(
		"/v2/account/authenticate/device?create=true",
		["Authorization: " + auth],
		JSON.stringify({"id": device_id}))
	if not result["ok"]:
		return result
	var data: Dictionary = result["data"]
	token = str(data.get("token", ""))
	user_id = _user_id_from_token(token)
	if token == "" or user_id == "":
		logout()
		return _error("Backend geçersiz oturum döndürdü")
	return result


## Sunucu tarafındaki bir RPC'yi çağırır. Dönen "data", RPC'nin JSON yanıtıdır.
func call_rpc(id: String, payload: Dictionary = {}) -> Dictionary:
	if not is_logged_in():
		return _error("Önce giriş yapılmalı")
	var result := await _request(
		"/v2/rpc/" + id.uri_encode(),
		["Authorization: Bearer " + token],
		JSON.stringify(JSON.stringify(payload)))
	if not result["ok"]:
		return result
	var inner: Variant = JSON.parse_string(str((result["data"] as Dictionary).get("payload", "")))
	if typeof(inner) != TYPE_DICTIONARY:
		return _error("Backend yanıtı okunamadı")
	result["data"] = inner
	return result


## Oyuncunun cüzdanındaki altın. Dönen "data": {"gold": int}.
func fetch_gold() -> Dictionary:
	if not is_logged_in():
		return _error("Önce giriş yapılmalı")
	var result := await _request("/v2/account", ["Authorization: Bearer " + token], "",
			HTTPClient.METHOD_GET)
	if not result["ok"]:
		return result
	var wallet: Variant = JSON.parse_string(str((result["data"] as Dictionary).get("wallet", "{}")))
	var gold := 0
	if typeof(wallet) == TYPE_DICTIONARY:
		gold = int((wallet as Dictionary).get("gold", 0))
	result["data"] = {"gold": gold}
	return result


func _request(path: String, headers: Array, body: String,
		method: HTTPClient.Method = HTTPClient.METHOD_POST) -> Dictionary:
	if base_url == "":
		return _error("Backend adresi tanımlı değil")
	var http := HTTPRequest.new()
	http.timeout = REQUEST_TIMEOUT_SECONDS
	add_child(http)
	var all_headers := PackedStringArray(headers)
	all_headers.append("Content-Type: application/json")
	var err := http.request(base_url + path, all_headers, method, body)
	if err != OK:
		http.queue_free()
		return _error("Backend isteği başlatılamadı (hata %d)" % err)
	var response: Array = await http.request_completed
	http.queue_free()

	var transport: int = response[0]
	var status: int = response[1]
	var raw: PackedByteArray = response[3]
	if transport != HTTPRequest.RESULT_SUCCESS:
		return _error("Backend'e ulaşılamadı (%d)" % transport)
	var parsed: Variant = JSON.parse_string(raw.get_string_from_utf8())
	if status == 401 and token != "":
		# Oturumun süresi dolmuş; çağıran yeniden giriş yapabilsin.
		logout()
	if status < 200 or status >= 300:
		var message := "HTTP %d" % status
		if typeof(parsed) == TYPE_DICTIONARY and (parsed as Dictionary).has("message"):
			message = str((parsed as Dictionary)["message"])
		return _error("Backend hatası: " + message)
	if typeof(parsed) != TYPE_DICTIONARY:
		return _error("Backend yanıtı okunamadı")
	return {"ok": true, "error": "", "data": parsed}


static func _error(message: String) -> Dictionary:
	return {"ok": false, "error": message, "data": {}}


## Oturum belirtecindeki (JWT) oyuncu kimliği. Yalnızca gösterim içindir;
## yetki kararlarını her zaman sunucu verir.
static func _user_id_from_token(jwt: String) -> String:
	var parts := jwt.split(".")
	if parts.size() != 3:
		return ""
	var body := parts[1].replace("-", "+").replace("_", "/")
	while body.length() % 4 != 0:
		body += "="
	var parsed: Variant = JSON.parse_string(Marshalls.base64_to_utf8(body))
	if typeof(parsed) != TYPE_DICTIONARY:
		return ""
	return str((parsed as Dictionary).get("uid", ""))
