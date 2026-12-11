extends SceneTree
## Geliştirme aracı: lütuf seçimini gerçek bir avda açar ve ekran görüntüsü alır.
## `--cards=` verilirse kartlar bu kimliklerle yeniden kurulur (yalnızca görüntü;
## kural değişmez). Örnek:
##   xvfb-run -a godot --path game --resolution 1560x720 -s tools/boon_preview.gd -- \
##       --solo --touch --hunt-bot --boon-hold --boons=kor_alevi=1;kor_izi=1;ayaz_dokunusu=1 \
##       --cards=kor_izi,demir_girdap,ayaz_zirhi --shot=/tmp/aileler.png
##   ... --boon-deal --cards=kan_emici:1,keskin_celik,kuzgun_pazarligi --shot=/tmp/pazarlik.png

var _shot: String = "lutuf.png"
var _cards: Array = []
var _elapsed: float = 0.0
var _applied_at: float = -1.0
var _done: bool = false
var _picker: Control


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot = arg.substr(7)
		elif arg.begins_with("--cards="):
			for part in arg.substr(8).split(",", false):
				var pair := part.split(":")
				_cards.append([pair[0], int(pair[1]) if pair.size() > 1 else 0])
	(load("res://ui/studio_intro.gd") as Script).set("skip", true)
	(load("res://ui/onboarding/first_launch.gd") as Script).set("skip", true)
	(load("res://ui/lobby/lobby_screen.gd") as Script).set("auto_calendar", false)
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene


func _process(delta: float) -> bool:
	_elapsed += delta
	if _applied_at < 0.0:
		if _picker == null:
			_picker = _find_picker(root)
		if _picker != null and _picker.visible and (_picker.get("_center") as Control).visible \
				and (_picker.get("_cards") as Control).get_child_count() > 0:
			_apply()
			_applied_at = _elapsed
	elif not _done and _elapsed >= _applied_at + 2.5:
		_done = true
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_shot)
		print("[boon_preview] kaydedildi: ", _shot)
		quit()
	if _elapsed > 110.0 and not _done:
		_done = true
		push_error("[boon_preview] lütuf seçimi gelmedi")
		quit(1)
	return false


func _find_picker(node: Node) -> Control:
	var script := node.get_script() as Script
	if script != null and script.resource_path.ends_with("ui/hud/boon_picker.gd"):
		return node as Control
	for child in node.get_children():
		var found := _find_picker(child)
		if found != null:
			return found
	return null


func _apply() -> void:
	_hide_wave_banner()
	if _cards.is_empty():
		return
	_picker.set_process(false)
	var cards := _picker.get("_cards") as Control
	for child in cards.get_children():
		cards.remove_child(child)
		child.queue_free()
	for index in _cards.size():
		cards.add_child(_picker.call("_make_card", str(_cards[index][0]), int(_cards[index][1]), index) as Control)


## Başlığın arkasında kalan dalga duyurusunu önizlemede gizler.
func _hide_wave_banner() -> void:
	var hud := root.get_node_or_null(^"Arena/HUD/Hud")
	if hud == null:
		return
	for child in hud.get_children():
		if child is VBoxContainer and (child as Control).get_global_rect().grow(4.0).has_point(Vector2(780, 150)):
			(child as Control).visible = false
