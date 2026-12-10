extends "res://tools/capture.gd"
## Geliştirme aracı: capture.gd gibi oyunu açar, `--do` adımlarını oynatır ve
## HITCH_MS'ten uzun süren her kareyi saniyesiyle yazar. Takılmaların
## (gölgelendirici derleme, ilk yükleme) nerede olduğunu bulmak içindir.
## Yazılımla çizen sunucuda olağan kare de yavaştır: eşik, son karelerin
## ortancasının HITCH_FACTOR katı ile HITCH_MS'in büyüğüdür. Her 5 saniyede
## ortalama kare süresini yazar. Ortam değişkenleri: PROBE_ALL=1 her kareyi
## yazar; PROBE_CENSUS=1 20. saniyede kare başına iş yapan düğümleri sayar.
##
##   xvfb-run godot --path game -s tools/hitch_probe.gd -- --solo --shots=20 \
##       --do=3:press:HeroesButton

const HITCH_MS: float = 50.0
const HITCH_FACTOR: float = 2.5

var _recent: Array[float] = []
var _last_nodes: int = 0
var _proc_sum: float = 0.0
var _frames: int = 0

var _t: float = 0.0
var _last_usec: int = 0


func _process(delta: float) -> bool:
	var now := Time.get_ticks_usec()
	if _last_usec > 0:
		var ms := (now - _last_usec) / 1000.0
		var sorted := _recent.duplicate()
		sorted.sort()
		var median: float = sorted[sorted.size() / 2] if not sorted.is_empty() else ms
		if OS.has_environment("PROBE_ALL") or ms > maxf(HITCH_MS, median * HITCH_FACTOR):
			var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
			var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			print("[hitch] t=%.2f %d ms (olağan %d ms) düğüm %d (%+d) çizim %d" % [
				_t, roundi(ms), roundi(median), nodes, nodes - _last_nodes, draws])
		_last_nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		_recent.append(ms)
		if _recent.size() > 30:
			_recent.pop_front()
	_last_usec = now
	_t += delta
	_proc_sum += Performance.get_monitor(Performance.TIME_PROCESS)
	_frames += 1
	if int(_t / 5.0) != int((_t - delta) / 5.0):
		print("[kare] t=%.0f ort. işlem %.1f ms, kare %.1f ms, düğüm %d, çizim %d, nesne %d" % [_t,
			_proc_sum / _frames * 1000.0, 5000.0 / _frames,
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))])
		if OS.has_environment("PROBE_CENSUS") and int(_t) == 20:
			_census()
		_proc_sum = 0.0
		_frames = 0
	return super(delta)


## Kare başına iş yapan düğümleri türüne göre sayar (en kalabalık 25).
func _census() -> void:
	var counts: Dictionary = {}
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		var key := ""
		var scr := n.get_script() as Script
		var label: String = scr.resource_path.get_file() if scr != null else n.get_class()
		if n.is_processing() or n.is_physics_processing():
			key = "process " + label
		elif n is AnimationPlayer and (n as AnimationPlayer).is_playing():
			key = "anim " + label
		elif n is CPUParticles3D and (n as CPUParticles3D).emitting:
			key = "cpuparticles"
		elif n is Skeleton3D:
			key = "skeleton"
		if key != "":
			counts[key] = int(counts.get(key, 0)) + 1
	var keys := counts.keys()
	keys.sort_custom(func(a, b): return counts[a] > counts[b])
	for k in keys.slice(0, 25):
		print("[sayım] %4d %s" % [counts[k], k])
	print("[sayım] tween: %d" % get_processed_tweens().size())

