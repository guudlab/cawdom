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


func _ready() -> void:
	match LaunchOptions.mode:
		LaunchArgs.MODE_SERVER:
			start_server(LaunchOptions.port)
		LaunchArgs.MODE_CLIENT:
			start_client(LaunchOptions.host, LaunchOptions.port)

	if LaunchOptions.quit_after > 0.0:
		get_tree().create_timer(LaunchOptions.quit_after).timeout.connect(_quit)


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


func start_client(host: String, port: int) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(host, port)
	if err != OK:
		_fail("%s:%d adresine bağlanılamadı (hata %d)" % [host, port, err])
		return err
	peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.multiplayer_peer = peer
	if not multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.connect(_on_connection_failed)
	print("[session] bağlanılıyor: %s:%d" % [host, port])
	started.emit(LaunchArgs.MODE_CLIENT)
	return OK


func stop() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	stopped.emit()


func is_active() -> bool:
	var peer := multiplayer.multiplayer_peer
	return peer != null and not (peer is OfflineMultiplayerPeer)


func _on_connection_failed() -> void:
	_fail("Sunucuya bağlanılamadı")
	stop()


func _fail(reason: String) -> void:
	push_warning("[session] " + reason)
	failed.emit(reason)


func _quit() -> void:
	stop()
	get_tree().quit()
