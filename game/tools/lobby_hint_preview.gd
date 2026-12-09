extends SceneTree
## TASLAK aracı: oyunu açar, lobide Sezon Yolu karosunu gösteren öğretici el
## ipucunu ekler ve ekran görüntüsü alır.
##   xvfb-run godot --path game --resolution 2532x1170 -s tools/lobby_hint_preview.gd -- <el svg> <çıktı.png>

var _elapsed: float = 0.0
var _done: bool = false


func _initialize() -> void:
	(load("res://ui/studio_intro.gd") as Script).set("skip", true)
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene


func _process(delta: float) -> bool:
	_elapsed += delta
	if not _done and _elapsed > 4.0:
		_done = true
		_shoot()
	return false


func _shoot() -> void:
	var args := OS.get_cmdline_user_args()
	var tile := root.find_child("Season", true, false) as Control
	var rect := tile.get_global_rect()
	var layer := CanvasLayer.new()
	layer.layer = 50
	root.add_child(layer)
	var hint := (load("res://tools/lobby_hint_overlay.gd") as GDScript).new() as Control
	layer.add_child(hint)
	hint.call("setup", rect, args[0])
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[1])
	print("[lobi] ", args[1])
	quit()
