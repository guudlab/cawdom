extends SceneTree
## Geliştirme aracı: Eğitim Avı'nın öğreticisini baştan sona sahte dokunuşlarla
## oynar (koş, canavara vur, ulti, donan saldırıdan atıl) ve her adımda ekran
## görüntüsü alır. Adımların gerçekten ilerlediğini ve kilitlerin çalıştığını
## telefona yüklemeden görmek içindir; dışa aktarılan oyuna girmez.
##
## Kullanım (ekran gerekir; sunucuda `xvfb-run` ile):
##   godot --path game --resolution 1560x720 -s tools/tutorial_walkthrough.gd -- \
##       --solo --touch --tutorial-hunt --shot-dir=/tmp/egitim [--frames]
## `--frames`: her 0,1 saniyede bir kare de kaydeder (video için).
## Başarıyla biterse "[egitim] TAMAM" yazar ve 0 ile çıkar.

const LIMIT_SECONDS: float = 90.0

var _dir: String = "."
var _frames: bool = false
var _elapsed: float = 0.0
var _frame_left: float = 0.0
var _frame_index: int = 0
var _coach: Node
var _touch: Control
var _hunt: Node
var _step: String = ""
var _step_time: float = 0.0
var _stick_down: bool = false
var _tap_left: float = 0.0
var _shots_taken: Dictionary = {}
var _busy: bool = false
var _done_time: float = -1.0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot-dir="):
			_dir = arg.substr(11)
		elif arg == "--frames":
			_frames = true
	(load("res://ui/studio_intro.gd") as Script).set("skip", true)
	(load("res://ui/onboarding/first_launch.gd") as Script).set("skip", true)
	(load("res://ui/lobby/lobby_screen.gd") as Script).set("auto_calendar", false)
	DirAccess.make_dir_recursive_absolute(_dir + "/frames")
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene


func _process(delta: float) -> bool:
	_elapsed += delta
	if _elapsed > LIMIT_SECONDS:
		print("[egitim] HATA: süre doldu, adım '%s'" % _step)
		quit(1)
		return false
	if _frames:
		_frame_left -= delta
		if _frame_left <= 0.0:
			_frame_left = 0.1
			_save_frame("frames/f_%04d" % _frame_index)
			_frame_index += 1
	if _coach == null:
		_coach = _find_script(root, "res://ui/hud/tutorial_coach.gd")
		_touch = _find_script(root, "res://ui/touch_controls.gd") as Control
		_hunt = _find_script(root, "res://server/hunt_director.gd")
		return false
	var step: String = _coach.call("current_step")
	if step != _step:
		print("[egitim] %.1f sn: adım '%s' -> '%s' (kilit: '%s')" % [_elapsed, _step, step, _touch.get("allowed")])
		if _step == "monsters" or (_step != "" and step == ""):
			_done_time = _elapsed
		_step = step
		_step_time = 0.0
	_step_time += delta
	if _done_time >= 0.0:
		_release_stick()
		if _elapsed - _done_time > 1.5 and not _busy:
			print("[egitim] TAMAM")
			quit(0)
		return false
	_tap_left -= delta
	match _step:
		"move":
			_shot_once("1-kos", 2.5)
			# Kilitliyken saldırı düğmesi çalışmamalı.
			if _step_time < 0.3:
				_tap(_touch.call("attack_center"), 7)
			_hold_stick(Vector2(0.0, -1.0))
		"attack":
			_shot_once("2-canavara-vur", 0.4)
			var enemy: Node3D = _hunt.call("tutorial_enemy") if _hunt != null else null
			var me := _local_player()
			if enemy != null and me != null and me.position.distance_to(enemy.position) > 2.2:
				var to := enemy.position - me.position
				_hold_stick(Vector2(to.x, to.z).normalized())
			else:
				_release_stick()
				if _tap_left <= 0.0:
					_tap_left = 0.5
					_tap(_touch.call("attack_center"), 2)
		"skill":
			_shot_once("3-ulti", 0.4)
			_release_stick()
			if _step_time > 0.8 and _tap_left <= 0.0:
				_tap_left = 0.6
				_tap(_touch.call("skill_center"), 3)
		"dash":
			_release_stick()
			_shot_once("4a-dikkat", 0.3)
			if (_coach.get_script() as Script).call("enemy_held", _hunt.call("tutorial_enemy")):
				_shot_once("4b-atil", 0.5)
				if _shots_taken.has("4b-atil") and _tap_left <= 0.0 and not _busy:
					_tap_left = 0.6
					# Kenara kaçmak için çubuğu yana it, sonra ATIL'a dokun.
					_hold_stick(Vector2(1.0, 0.0))
					_tap(_touch.call("dodge_center"), 4)
		"monsters":
			_release_stick()
			_shot_once("5-canavarlar", 0.6)
	return false


func _local_player() -> Node3D:
	var me := root.multiplayer.get_unique_id()
	return _find(root, func(n: Node) -> bool:
		return _script_is(n, "res://gameplay/player/player.gd") and int(n.get("peer_id")) == me) as Node3D


func _find_script(node: Node, path: String) -> Node:
	return _find(node, func(n: Node) -> bool: return _script_is(n, path))


func _script_is(node: Node, path: String) -> bool:
	var script := node.get_script() as Script
	return script != null and script.resource_path == path


func _hold_stick(direction: Vector2) -> void:
	var rest: Vector2 = _touch.call("stick_rest")
	if not _stick_down:
		_stick_down = true
		_send_touch(rest, 0, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = _screen(rest + direction * float((_touch.get_script() as Script).get_script_constant_map()["JOYSTICK_RADIUS"]))
	Input.parse_input_event(drag)


func _release_stick() -> void:
	if _stick_down:
		_stick_down = false
		_send_touch(_touch.call("stick_rest"), 0, false)


## Dokun-bırak: dokunuş bir sonraki karede bırakılır (bırakınca ateşler).
func _tap(point: Vector2, index: int) -> void:
	_send_touch(point, index, true)
	await process_frame
	await process_frame
	_send_touch(point, index, false)


func _send_touch(point: Vector2, index: int, pressed: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = index
	touch.pressed = pressed
	touch.position = _screen(point)
	Input.parse_input_event(touch)


func _screen(local_point: Vector2) -> Vector2:
	return _touch.get_global_transform_with_canvas() * local_point


func _shot_once(shot_name: String, after: float) -> void:
	if _shots_taken.has(shot_name) or _step_time < after or _busy or not (_coach as CanvasItem).visible:
		return
	_shots_taken[shot_name] = true
	_save(shot_name)


func _save(file_name: String) -> void:
	_busy = true
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_dir, file_name])
	_busy = false


func _save_frame(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_dir, file_name])


func _find(node: Node, test: Callable) -> Node:
	if test.call(node):
		return node
	for child in node.get_children():
		var found := _find(child, test)
		if found != null:
			return found
	return null
