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
## Sahnedeki karakter yuvası sayısı. Ağdan en fazla MAX_PLAYERS gerçek oyuncu
## gelir; fazlası yalnızca Kuzgun Kapışı'nın yapay zekâ rakipleri içindir.
const SLOTS: int = 10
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
## Sunucu: avın zorluk kademesi (bkz. DifficultyRules). Lobide bölüm kartından
## seçilir (ya da `--tier`); istemciler HuntDirector.tier'dan öğrenir.
var tier: int = 0

## Sunucu: bu odada Karga Kulesi oynanır (bkz. TowerRules). Lobi ya da `--tower`.
var tower: bool = false
## Sunucu: kule koşusunun başladığı kat (1'den). Koşu bitince geçilen son boss
## katının üstüne çıkar (HuntDirector).
var tower_start: int = 1

## Sunucu: bu odada Günün Avı oynanır (bkz. DailyRules). Lobi ya da `--daily`.
var daily: bool = false

## Sunucu: ilk açılıştaki Eğitim Avı (Bölüm 1'in kısa sürümü, bkz.
## HuntChapters.tutorial). İlk açılış akışı (FirstLaunch) ya da `--tutorial-hunt`.
var tutorial: bool = false
## Bu cihazda geçiş perdesi (ModeCurtain) açık: oyunu kuran bu cihazsa 3-2-1
## geri sayımı perde açılana kadar başlamaz (oyuncu sayımı baştan görsün).
var curtain_up: bool = false

## Sunucu: Kuzgun Kapışı, 10 kişilik tekli kapışma (bkz. ShowdownRules). Lobi,
## ilk açılış akışı ya da `--showdown`. Yalnızca cihazda tek başına açılır;
## rakipler yapay zekâdır ve gerçek oyuncu gibi görünür.
var showdown: bool = false
## Sunucu: ilk açılıştaki ilk kapışma; rakipler daha yavaş ve temkinli oynar.
var showdown_first: bool = false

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
## Sunucu: dinlenen port (0: bu süreç sunucu değil) ve bağlı peer'lar.
var _server_port: int = 0
var _server_peers: Array[int] = []


func _ready() -> void:
	duel = LaunchOptions.duel
	duel_size = LaunchOptions.duel_size
	chapter = LaunchOptions.chapter
	tier = LaunchOptions.tier
	tower = LaunchOptions.tower_floor > 0
	tower_start = maxi(LaunchOptions.tower_floor, 1)
	daily = LaunchOptions.daily
	tutorial = LaunchOptions.tutorial_hunt
	showdown = LaunchOptions.showdown
	room_wait = LaunchOptions.room_start > 0.0
	guest_token = Crypto.new().generate_random_bytes(16).hex_encode()
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	if LaunchOptions.test_reconnect_at > 0.0:
		get_tree().create_timer(LaunchOptions.test_reconnect_at).timeout.connect(_test_drop)
	if LaunchOptions.test_rejoin_at > 0.0:
		get_tree().create_timer(LaunchOptions.test_rejoin_at).timeout.connect(_test_rejoin)
	if LaunchOptions.test_socket_loss_at > 0.0:
		get_tree().create_timer(LaunchOptions.test_socket_loss_at).timeout.connect(_test_socket_loss)
	if LaunchOptions.test_resume_at > 0.0:
		get_tree().create_timer(LaunchOptions.test_resume_at).timeout.connect(_test_resume)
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
	_server_port = port
	_server_peers.clear()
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
	_server_port = 0
	_server_peers.clear()
	stopped.emit()


func _notification(what: int) -> void:
	# Telefonda uygulama arka plandayken işletim sistemi ağ soketini kapatır.
	# Geri gelince ilk iş soket yenilenir; yoksa oda sessizce ölür ve oyuncu
	# kendi odasında "Bağlanılıyor..." yazısında kalırdı.
	if what == NOTIFICATION_APPLICATION_RESUMED:
		refresh_server_socket()


func _process(_delta: float) -> void:
	# Soket yine de sessizce kapandıysa (hiçbir sinyal gelmez) oturum açık
	# görünmeye devam etmesin: lobiye dönülür.
	var peer := multiplayer.multiplayer_peer
	if peer == null or peer is OfflineMultiplayerPeer:
		return
	if peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		_fail("Bağlantı koptu, oda kapandı")
		stop()


## Sunucu: odayı kapatmadan dinleme soketini yenisiyle değiştirir. Av, kadro
## ve oda sahibinin karakteri olduğu gibi kalır. Bağlı oyuncular düşer;
## yuvaları tutulur ve kendiliğinden geri bağlanırlar (bkz. PlayerRoster).
## Sunucu değilse hiçbir şey yapmaz. Yenilenemezse oda kapanır.
func refresh_server_socket() -> bool:
	var old := multiplayer.multiplayer_peer
	if _server_port == 0 or old == null or old is OfflineMultiplayerPeer:
		return false
	var port := _server_port
	var dropped := _server_peers.duplicate()
	# Port boşalsın diye önce eski soket kapanır.
	old.close()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PLAYERS)
	if err != OK:
		_fail("Oda yeniden açılamadı (hata %d)" % err)
		stop()
		return false
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	# Aynı kare içinde değiştiği için netfox sunucunun durduğunu görmez.
	multiplayer.multiplayer_peer = peer
	_server_peers.clear()
	for id in dropped:
		NetworkEvents.on_peer_leave.emit(id)
	print("[session] sunucu soketi yenilendi, port=%d, düşen oyuncu=%d" % [port, dropped.size()])
	return true


func _on_peer_connected(id: int) -> void:
	if _server_port != 0 and not _server_peers.has(id):
		_server_peers.append(id)


func _on_peer_disconnected(id: int) -> void:
	_server_peers.erase(id)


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


## Yalnızca test (`--test-rejoin-at`): oda sahibi "Avdan ayrıl" der, lobiye
## döner ve bir saniye sonra yeniden "Ava çık" der.
func _test_rejoin() -> void:
	print("[session] test: avdan ayrılıp yeniden giriliyor")
	var hosting := host_plays
	var host := _last_host
	stop()
	await get_tree().create_timer(1.0).timeout
	if hosting:
		start_host_and_play(LaunchOptions.port)
	else:
		start_client(host, LaunchOptions.port)


## Yalnızca test (`--test-socket-loss-at`): soket, uygulama arka plandayken
## işletim sistemi kapatmış gibi sessizce kapanır (hiçbir sinyal gelmez).
func _test_socket_loss() -> void:
	if not is_active():
		return
	print("[session] test: soket kapatılıyor")
	multiplayer.multiplayer_peer.close()


## Yalnızca test (`--test-resume-at`): uygulama arka plandan geri gelmiş gibi
## davranır (telefonda işletim sisteminin gönderdiği bildirim).
func _test_resume() -> void:
	print("[session] test: uygulama arka plandan döndü")
	notification(NOTIFICATION_APPLICATION_RESUMED)


func _fail(reason: String) -> void:
	push_warning("[session] " + reason)
	failed.emit(reason)


func _quit() -> void:
	stop()
	get_tree().quit()
