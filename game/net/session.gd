extends Node
## Autoload: ağ oturumunun yaşam döngüsü (sunucu açma, bağlanma, kapatma).
##
## Oyun mantığı ENet'i doğrudan bilmez; yalnızca bu sınıfı ve netfox'un
## NetworkEvents sinyallerini kullanır. Taşıma katmanı değişirse (ör. WebRTC)
## değişiklik burada kalır.

signal started(mode: String)
signal failed(reason: String)
signal stopped()

## Bir odadaki en fazla oyuncu sayısı (co-op: 2-4).
const MAX_PLAYERS: int = 4

## Bu süreç sunucuyken aynı zamanda oyuncu mu? (Tek başına deneme ve yerel ağda
## oda kurma.) Dedicated server'da her zaman false'tur.
##
## PLACEHOLDER: Bu modda sunucu oyuncunun cihazıdır, yani hileye karşı korumalı
## değildir. Yalnızca geliştirme ve his testi içindir; ödül veren hiçbir akış
## bu modu kullanmayacak.
var host_plays: bool = false

## İstemci: backend'den alınan giriş bileti. Bağlanınca sunucuya gönderilir.
var ticket: String = ""


func _ready() -> void:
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


func is_active() -> bool:
	var peer := multiplayer.multiplayer_peer
	return peer != null and not (peer is OfflineMultiplayerPeer)


func _on_connection_failed() -> void:
	_fail("Sunucuya bağlanılamadı")
	stop()


func _on_server_disconnected() -> void:
	# Ölü ENet peer'ı bırakılırsa her kare hata üretir; çevrimdışı duruma dön.
	print("[session] sunucu bağlantıyı kapattı")
	stop()


func _fail(reason: String) -> void:
	push_warning("[session] " + reason)
	failed.emit(reason)


func _quit() -> void:
	stop()
	get_tree().quit()
