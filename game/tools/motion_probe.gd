extends "res://tools/capture.gd"
## Geliştirme aracı: başka oyuncunun karakteri ekranda ne kadar akıcı hareket
## ediyor? Her karede rakibin çizilen konumunu kaydeder; sonunda hareketli
## karelerde hız sıçramasını (ortalama |Δhız| / ortalama hız) ve "duraklama"
## (hareket ederken hızın ortalamanın %25'inin altına düştüğü kare) sayısını
## yazar. Küçük olan daha akıcıdır. Kapatmak için oyuna `--no-remote-smooth`.
##
##   xvfb-run godot --path game -s tools/motion_probe.gd -- --connect=127.0.0.1 \
##       --port=24566 --hunt-bot --shots=30

var _last: Vector3 = Vector3.INF
var _speeds: Array[float] = []
var _probe_left: float = 0.0
var _report_at: float = -1.0


func _initialize() -> void:
	super()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			var parts := arg.substr(8).split(",", false)
			_report_at = float(parts[parts.size() - 1]) - 0.2


func _process(delta: float) -> bool:
	_probe_left += delta
	var target := _opponent()
	if target != null and _probe_left > 6.0 and delta > 0.0:
		var position := target.global_position
		if _last.is_finite():
			var step := position.distance_to(_last)
			# Doğuş ışınlanması hız sayılmaz.
			_speeds.append(step / delta if step < 2.0 else -1.0)
		_last = position
	if _report_at > 0.0 and _probe_left >= _report_at:
		_report_at = -1.0
		_report()
	return super(delta)


func _opponent() -> Node3D:
	# Player türü adıyla anılmaz: bu betik derlenirken autoload'lar henüz yok.
	for node in root.get_tree().get_nodes_in_group(&"players"):
		var player := node as Node3D
		if player != null and int(player.get("peer_id")) != 0 and not bool(player.call(&"is_local")) \
				and player.visible:
			return player
	return null


func _report() -> void:
	var jumps := 0.0
	var total := 0.0
	var frames := 0
	var stalls := 0
	for i in range(8, _speeds.size()):
		var window := _speeds.slice(i - 8, i)
		if window.has(-1.0) or _speeds[i] < 0.0 or _speeds[i - 1] < 0.0:
			continue
		var mean := 0.0
		for v in window:
			mean += v
		mean /= window.size()
		if mean < 1.0:
			continue
		frames += 1
		total += _speeds[i]
		jumps += absf(_speeds[i] - _speeds[i - 1])
		if _speeds[i] < mean * 0.25:
			stalls += 1
	var score := jumps / total if total > 0.0 else 0.0
	print("[akıcılık] hareketli kare %d, hız sıçraması %.3f, duraklama %d" % [frames, score, stalls])
