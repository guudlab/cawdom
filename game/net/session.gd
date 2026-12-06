extends Node
## Autoload: ağ oturumunun yaşam döngüsü (sunucu açma, bağlanma, kapatma).
##
## Oyun mantığı ENet'i doğrudan bilmez; yalnızca bu sınıfı ve netfox'un
## NetworkEvents sinyallerini kullanır. Taşıma katmanı değişirse (ör. WebRTC)
## değişiklik burada kalır.

signal started(mode: String)
signal failed(reason: String)
signal stopped()
## İstemci: bağlantı beklenmedik şekilde koptu, yeniden bağlanma deneniyor.
signal reconnecting(attempt: int, attempts: int)

## Bir odadaki en fazla oyuncu sayısı (co-op: 2-4).
const MAX_PLAYERS: int = 4
## Bağlantı koparsa yeniden bağlanma denemesi sayısı ve aralığı. Sunucu
## oyuncunun yerini RECONNECT_HOLD_SECONDS boyunca tutar (bkz. PlayerRoster).
const RECONNECT_ATTEMPTS: int = 6
const RECONNECT_INTERVAL_SECONDS: float = 3.0
const RECONNECT_HOLD_SECONDS: float = 60.0

## Bu süreç sunucuyken aynı zamanda oyuncu mu? (Tek başına deneme ve yerel ağda
## oda kurma.) Dedicated server'da her zaman false'tur.
##
## PLACEHOLDER: Bu modda sunucu oyuncunun cihazıdır, yani hileye karşı korumalı
## değildir. Yalnızca geliştirme ve his testi içindir; ödül veren hiçbir akış
## bu modu kullanmayacak.
var host_plays: bool = false

## Sunucu: bu odada av yerine Dost Düellosu oynanır. Oda açılmadan önce
## ayarlanır (lobi ya da `--duel`); istemciler DuelDirector'dan öğrenir.
var duel: bool = false
## Sunucu: düelloda takım başına oyuncu (1: 1v1, 2: 2v2). Boş yuvalara bot gelir.
var duel_size: int = 1

## Sunucu: oynanacak av bölümü (bkz. HuntChapters). Oda açılmadan önce
## ayarlanır (lobi ya da `--chapter`); istemciler HuntDirector'dan öğrenir.
var chapter: int = 0
## Sunucu: Av Yolu'nun oynanacak noktası (bkz. HuntPath); -1 ise bölümün tamamı
## (eski davranış, `--chapter`). Lobi ve harita seçer; bölüm noktadan gelir.
var path_node: int = -1

## Sunucu: bu odada Karga Kulesi oynanır (bkz. TowerRules). Lobi ya da `--tower`.
var tower: bool = false
## Sunucu: kule koşusunun başladığı kat (1'den). Koşu bitince geçilen son boss
## katının üstüne çıkar (HuntDirector).
var tower_start: int = 1

## Sunucu: oda "Oda oluştur" ile açıldı; oyun oda sahibi başlatana kadar
## bekler (bkz. RoomGate). Tek başına "Ava çık" ve düelloda false'tur.
var room_wait: bool = false
## Sunucu: bekleme odası "Botlarla başla" ile başladı; boş yerlere bot gelir.
var room_bots: bool = false

## İstemci: backend'den alınan giriş bileti. Bağlanınca sunucuya gönderilir.
var ticket: String = ""

## İstemci: bu uygulama açıkken sabit kalan rastgele kimlik. Biletsiz (yerel ağ)
## odalarda sunucu, kopup geri gelen oyuncuyu bununla tanır. Kaydedilmez.
var guest_token: String = ""
## Yeniden bağlanma kapalıysa false (ör. sunucu bizi reddetti).
var allow_reconnect: bool = true

var _last_host: String = ""
var _last_port: int = 0
var _via_backend: bool = false
var _reconnect_left: int = 0
var _was_connected: bool = false


func _ready() -> void:
	duel = LaunchOptions.duel
	duel_size = LaunchOptions.duel_size
	chapter = LaunchOptions.chapter
	path_node = LaunchOptions.path_node
	if path_node >= 0:
		chapter = HuntPath.chapter_of(path_node)
	tower = LaunchOptions.tower_floor > 0
	tower_start = maxi(LaunchOptions.tower_floor, 1)
	room_wait = LaunchOptions.room_start > 0.0
	guest_token = Crypto.new().generate_random_bytes(16).hex_encode()
	multiplayer.connected_to_server.connect(_on_connected)
	if LaunchOptions.test_reconnect_at > 0.0:
		get_tree().create_timer(LaunchOptions.test_reconnect_at).timeout.connect(_test_drop)
	match LaunchOptions.mode:
		LaunchArgs.MODE_SERVER:
			start_server(LaunchOptions.port)
		LaunchArgs.MODE_CLIENT:
			start_client(LaunchOptions.host, LaunchOptions.port)
		LaunchArgs.MODE_SOLO:
			start_host_and_play(LaunchOptions.port)

	if LaunchOptions.quit_after > 0.0:
		get_tree().create_timer(LaunchOptions.quit_after).timeout.connect(_quit)


## Sunucuyu açar ve bu cihazdaki oyuncuyu da odaya alır.
func start_host_and_play(port: int) -> Error:
	host_plays = true
	var err := start_server(port)
	if err != OK:
		host_plays = false
	return err


func start_server(port: int) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PLAYERS)
	if err != OK:
		_fail("Sunucu %d portunda açılamadı (hata %d)" % [port, err])
		return err
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = peer
	print("[session] sunucu dinliyor, port=%d, en fazla %d oyuncu" % [port, MAX_PLAYERS])
	started.emit(LaunchArgs.MODE_SERVER)
	return OK


func start_client(host: String, port: int, match_ticket: String = "") -> Error:
	ticket = match_ticket
	_last_host = host
	_last_port = port
	_via_backend = match_ticket != ""
	_was_connected = false
	if _reconnect_left == 0:
		allow_reconnect = true
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(host, port)
	if err != OK:
		_fail("%s:%d adresine bağlanılamadı (hata %d)" % [host, port, err])
		return err
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = peer
	if not multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.connect(_on_connection_failed)
	if not multiplayer.server_disconnected.is_connected(_on_server_disconnected):
		multiplayer.server_disconnected.connect(_on_server_disconnected)
	print("[session] bağlanılıyor: %s:%d" % [host, port])
	started.emit(LaunchArgs.MODE_CLIENT)
	return OK


func stop() -> void:
	_reconnect_left = 0
	_was_connected = false
	_stop_peer()


func _stop_peer() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	host_plays = false
	ticket = ""
	stopped.emit()


## Bu cihazın yerel ağdaki IPv4 adresleri (başkaları bağlanabilsin diye gösterilir).
func local_addresses() -> PackedStringArray:
	var result := PackedStringArray()
	for address in IP.get_local_addresses():
		if address.contains(":") or address.begins_with("127.") or address.begins_with("169.254."):
			continue
		result.append(address)
	return result


## Bu cihazın yerel ağ oda kodları (adreslerden, bkz. RoomCode).
func room_codes() -> PackedStringArray:
	var result := PackedStringArray()
	for address in local_addresses():
		var code := RoomCode.encode(address)
		if code != "" and not result.has(code):
			result.append(code)
	return result


## İstemci: bağlanılan oda sahibinin adresi (oda kodunu göstermek için).
func joined_host() -> String:
	return _last_host


func is_active() -> bool:
	var peer := multiplayer.multiplayer_peer
	return peer != null and not (peer is OfflineMultiplayerPeer)


func is_reconnecting() -> bool:
	return _reconnect_left > 0


func _on_connected() -> void:
	_was_connected = true
	if _reconnect_left > 0:
		print("[session] yeniden bağlandı")
	_reconnect_left = 0


func _on_connection_failed() -> void:
	if _reconnect_left > 0:
		_stop_peer()
		_schedule_reconnect()
		return
	_fail("Sunucuya bağlanılamadı")
	stop()


func _on_server_disconnected() -> void:
	# Ölü ENet peer'ı bırakılırsa her kare hata üretir; çevrimdışı duruma dön.
	print("[session] sunucu bağlantıyı kapattı")
	var retry := _was_connected and allow_reconnect and _last_host != ""
	stop()
	if retry:
		_reconnect_left = RECONNECT_ATTEMPTS
		# Kısa bekleme: kadro ve netfox eski bağlantıyı bırakabilsin.
		get_tree().create_timer(0.5).timeout.connect(_try_reconnect)


## Kopan bağlantıyı yeniden kurmayı dener. Backend'le girildiyse yeni bilet
## alınır (aynı bilet ikinci kez kabul edilmez); sunucu oyuncuyu hesabından tanır.
func _try_reconnect() -> void:
	if _reconnect_left <= 0:
		return
	var attempt := RECONNECT_ATTEMPTS - _reconnect_left + 1
	print("[session] yeniden bağlanma denemesi %d/%d" % [attempt, RECONNECT_ATTEMPTS])
	reconnecting.emit(attempt, RECONNECT_ATTEMPTS)
	var ok := false
	if _via_backend:
		ok = await Backend.play_as_guest()
	else:
		ok = start_client(_last_host, _last_port) == OK
	if not ok:
		_schedule_reconnect()


func _schedule_reconnect() -> void:
	_reconnect_left -= 1
	if _reconnect_left <= 0:
		_reconnect_left = 0
		_fail("Bağlantı koptu ve geri gelmedi")
		return
	get_tree().create_timer(RECONNECT_INTERVAL_SECONDS).timeout.connect(_try_reconnect)


## Yalnızca test (`--test-reconnect-at`): bağlantı kopmuş gibi davranır.
func _test_drop() -> void:
	if multiplayer.multiplayer_peer == null or multiplayer.is_server() or not _was_connected:
		return
	print("[session] test: bağlantı koparılıyor")
	_on_server_disconnected()


func _fail(reason: String) -> void:
	push_warning("[session] " + reason)
	failed.emit(reason)


func _quit() -> void:
	stop()
	get_tree().quit()
