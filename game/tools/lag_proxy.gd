extends SceneTree
## Geliştirme aracı: UDP trafiğine yapay gecikme ve paket kaybı ekleyen vekil.
## İstemci vekile bağlanır, vekil paketleri gecikmeyle gerçek sunucuya iletir.
##
## Kullanım:
##   godot --headless -s tools/lag_proxy.gd -- --listen=24566 \
##       --target=127.0.0.1:24565 --delay=75 --loss=2
## `--delay` tek yön gecikmedir (ms); ping bunun iki katı artar.
## `--jitter=30`: her pakete 0-30 ms arası rastgele ek gecikme (mobil ağdaki
## gibi düzensiz geliş; paketler sırası bozulmadan iletilir).

var _listen_port: int = 24566
var _target_host: String = "127.0.0.1"
var _target_port: int = 24565
var _delay_ms: int = 75
var _loss_percent: float = 0.0
var _jitter_ms: int = 0
## Her yönde son paketin gönderim anı: titreme paket sırasını bozmasın.
var _last_at: Dictionary = {}

var _server: UDPServer = UDPServer.new()
var _links: Array[Dictionary] = []
var _queue: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		var value := parts[1] if parts.size() > 1 else ""
		match parts[0]:
			"--listen":
				_listen_port = int(value)
			"--target":
				var hp := value.split(":")
				_target_host = hp[0]
				if hp.size() > 1:
					_target_port = int(hp[1])
			"--delay":
				_delay_ms = maxi(0, int(value))
			"--loss":
				_loss_percent = clampf(float(value), 0.0, 100.0)
			"--jitter":
				_jitter_ms = maxi(0, int(value))
	_rng.seed = 1234
	Engine.max_fps = 1000
	var err := _server.listen(_listen_port, "127.0.0.1")
	if err != OK:
		push_error("lag_proxy: %d portu dinlenemedi (hata %d)" % [_listen_port, err])
		quit(1)
		return
	print("[lag_proxy] dinliyor=%d hedef=%s:%d gecikme=%dms titreme=%dms kayıp=%.1f%%" % [
		_listen_port, _target_host, _target_port, _delay_ms, _jitter_ms, _loss_percent
	])


func _process(_delta: float) -> bool:
	_server.poll()
	while _server.is_connection_available():
		var client := _server.take_connection()
		var upstream := PacketPeerUDP.new()
		upstream.connect_to_host(_target_host, _target_port)
		_links.append({"client": client, "upstream": upstream})

	var now := Time.get_ticks_msec()
	for link in _links:
		_pump(link["client"], link["upstream"], now)
		_pump(link["upstream"], link["client"], now)

	var i := 0
	while i < _queue.size():
		var entry: Dictionary = _queue[i]
		if entry["at"] <= now:
			(entry["to"] as PacketPeerUDP).put_packet(entry["data"])
			_queue.remove_at(i)
		else:
			i += 1
	return false


func _pump(from: PacketPeerUDP, to: PacketPeerUDP, now: int) -> void:
	while from.get_available_packet_count() > 0:
		var data := from.get_packet()
		if _loss_percent > 0.0 and _rng.randf() * 100.0 < _loss_percent:
			continue
		var at := now + _delay_ms
		if _jitter_ms > 0:
			at += _rng.randi_range(0, _jitter_ms)
			# Aynı yönde önceki paketten önce çıkmasın (sıra korunur).
			at = maxi(at, int(_last_at.get(to, 0)))
			_last_at[to] = at
		_queue.append({"at": at, "to": to, "data": data})
