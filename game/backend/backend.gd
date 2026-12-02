extends Node
## Autoload: backend (Nakama) ile konuşan tek yer. Misafir girişi yapar ve oyun
## sunucusuna giriş bileti alır.
##
## Backend isteğe bağlıdır: adres verilmezse oyun yerel ağ ve tek başına deneme
## modlarıyla çalışmaya devam eder.

signal status_changed(text: String)

const GUEST_ID_PATH: String = "user://guest_device_id.txt"

var client: NakamaClient
var status: String = ""


func _ready() -> void:
	client = NakamaClient.new()
	client.base_url = LaunchOptions.backend
	add_child(client)
	if LaunchOptions.login:
		play_as_guest.call_deferred()


func set_url(url: String) -> void:
	url = url.strip_edges().trim_suffix("/")
	if url != "" and not url.contains("://"):
		url = "http://" + url
	if url != client.base_url:
		client.logout()
	client.base_url = url


## Misafir girişi yapar, bilet alır ve biletin gösterdiği oyun sunucusuna bağlanır.
func play_as_guest() -> bool:
	if not client.is_logged_in():
		_set_status("Giriş yapılıyor...")
		var login := await client.authenticate_device(_guest_device_id())
		if not login["ok"]:
			return _fail(login["error"])
		print("[backend] misafir girişi yapıldı, oyuncu=%s" % client.user_id)

	_set_status("Oda bileti alınıyor...")
	var response := await client.call_rpc("issue_match_ticket")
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
