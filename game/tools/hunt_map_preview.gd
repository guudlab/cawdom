extends SceneTree
## Geliştirme aracı: Av Yolu haritasını örnek ilerlemeyle açar ve ekran
## görüntüsü alır. Dışa aktarılan oyuna girmez (bkz. export_presets.cfg).
##
## Kullanım (ekran gerekir; sunucuda `xvfb-run` ile):
##   godot --path game --resolution 1560x720 -s tools/hunt_map_preview.gd -- \
##       --cleared=9 --select=10 --shot=/tmp/harita.png
##
## --cleared=N     Yolda geçilmiş nokta sayısı ("path_cleared").
## --chests=a,b    Açılmış sandık noktalarının sıraları (1'den).
## --select=N      Bu noktanın (1'den) kartını aç.
## --scroll=N      Bu noktayı (1'den) ortala (seçmeden).
## --from=N        Animasyon: önce N geçilmiş gibi görünür, sonra --cleared'a ilerler.
## --at=<sn>       Görüntünün alınacağı an (varsayılan 1.5).
## --safe-area=L,T,R,B  Çentikli telefon taklidi.

var _shot: String = "hunt_map.png"
var _at: float = 2.0
var _elapsed: float = 0.0
var _done: bool = false
var _cleared: int = 0
var _chests: Array = []
var _select: int = -1
var _scroll: int = -1
var _from: int = -1
var _safe: Vector4 = Vector4.ZERO
## Türsüz: sınıf adları bu betik derlenirken henüz yok.
var _screen: Control


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot = arg.substr(7)
		elif arg.begins_with("--at="):
			_at = float(arg.substr(5))
		elif arg.begins_with("--cleared="):
			_cleared = int(arg.substr(10))
		elif arg.begins_with("--select="):
			_select = int(arg.substr(9)) - 1
		elif arg.begins_with("--scroll="):
			_scroll = int(arg.substr(9)) - 1
		elif arg.begins_with("--from="):
			_from = int(arg.substr(7))
		elif arg.begins_with("--chests="):
			for part in arg.substr(9).split(",", false):
				_chests.append(int(part) - 1)
		elif arg.begins_with("--safe-area="):
			var parts := arg.substr(12).split(",")
			if parts.size() == 4:
				_safe = Vector4(float(parts[0]), float(parts[1]), float(parts[2]), float(parts[3]))
	_screen = (load("res://ui/hunt_map/hunt_map_screen.gd") as GDScript).new()
	root.add_child(_screen)
	# Backend'in açılıştaki kayıt yenilemesi bitsin, örnek ilerleme üstüne yazılsın.
	create_timer(0.4).timeout.connect(_show)


func _show() -> void:
	if _safe != Vector4.ZERO:
		(load("res://ui/theme/safe_area.gd") as GDScript).refresh(root, _safe)
	var path_script := load("res://core/hunt_path.gd") as GDScript
	var ids: Array = []
	for index: int in _chests:
		ids.append(str(path_script.call("node", index).get("id", "")))
	var backend := root.get_node("Backend")
	backend.set("progress", {"path_cleared": _cleared, "path_chests": ids, "heroes": {}})
	var screen_script := _screen.get_script() as GDScript
	screen_script.set("seen_cleared", _from if _from >= 0 else -1)
	_screen.call("open")
	if _select >= 0:
		_screen.call("select", _select)
	elif _scroll >= 0:
		_screen.call("_jump_to", _scroll)


func _process(delta: float) -> bool:
	_elapsed += delta
	if not _done and _elapsed >= _at:
		_done = true
		var image := root.get_texture().get_image()
		image.save_png(_shot)
		print("[harita] görüntü: %s" % _shot)
		return true
	return false
