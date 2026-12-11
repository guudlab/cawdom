extends SceneTree
## Geliştirme aracı: Dükkân sayfası taslağını açar ve ekran görüntüsü alır.
##   godot --path game --resolution 1560x720 -s tools/shop_preview.gd -- \
##       --tab=0 --safe-area=108,0,108,38 --shot=/tmp/dukkan.png

var _shot: String = "dukkan.png"
var _tab: int = 0
var _elapsed: float = 0.0
var _done: bool = false
var _safe: Vector4 = Vector4.ZERO
var _page: Node


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot = arg.substr(7)
		elif arg.begins_with("--tab="):
			_tab = int(arg.substr(6))
		elif arg.begins_with("--safe-area="):
			var parts := arg.substr(12).split(",")
			if parts.size() == 4:
				_safe = Vector4(float(parts[0]), float(parts[1]), float(parts[2]), float(parts[3]))
	var backdrop := ColorRect.new()
	backdrop.color = Color("3d6b8c")
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)
	_page = (load("res://ui/lobby/shop_page.gd") as GDScript).new()
	root.add_child(_page)
	_show.call_deferred()


func _show() -> void:
	if _safe != Vector4.ZERO:
		(load("res://ui/theme/safe_area.gd") as GDScript).refresh(root, _safe)
	_page.call("open")
	if _tab != 0:
		_page.call("select_tab", _tab)


func _process(delta: float) -> bool:
	_elapsed += delta
	if not _done and _elapsed >= 1.6:
		_done = true
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_shot)
		print("[shop_preview] kaydedildi: ", _shot)
		quit()
	return false
