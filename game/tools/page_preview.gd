extends SceneTree
## Geliştirme aracı: Günün Avı ya da Karga Kulesi sayfasını örnek bir kayıtla
## açar ve ekran görüntüsü alır. Oyunu oynamadan sayfanın görünüşünü kontrol
## etmek içindir; dışa aktarılan oyuna girmez (bkz. export_presets.cfg).
##
## Kullanım (ekran gerekir; sunucuda `xvfb-run` ile):
##   godot --path game --resolution 1560x720 -s tools/page_preview.gd -- \
##       --page=daily --score=5420 --shot=/tmp/gunun-avi.png
##
## --page=daily|tower   Sayfa.
## --day=YYYY-AA-GG     Gün (boss, kural ve lütuflar tarihten türetilir).
## --score=N            Günün Avı: bugünkü en iyi puan.
## --used=N             Günün Avı: kullanılan hak.
## --best=N             Kule: bu hafta geçilen en yüksek kat.
## --claimed=a,b        Alınmış sandıklar (puan eşikleri ya da katlar).
## --boon=N             Günün Avı: N. lütfun açıklaması açık.
## --safe-area=L,T,R,B  Çentikli telefon taklidi (bkz. capture.gd).

var _shot: String = "sayfa.png"
var _page_name: String = "daily"
var _day: String = "2026-12-10"
var _score: int = 5420
var _used: int = 0
var _best: int = 7
var _claimed: Array = []
var _boon: int = -1
var _elapsed: float = 0.0
var _done: bool = false
var _safe: Vector4 = Vector4.ZERO
## Türsüz: autoload'lar bu betik derlenirken henüz yok.
var _page: Node


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot = arg.substr(7)
		elif arg.begins_with("--page="):
			_page_name = arg.substr(7)
		elif arg.begins_with("--day="):
			_day = arg.substr(6)
		elif arg.begins_with("--score="):
			_score = int(arg.substr(8))
		elif arg.begins_with("--used="):
			_used = int(arg.substr(7))
		elif arg.begins_with("--best="):
			_best = int(arg.substr(7))
		elif arg.begins_with("--boon="):
			_boon = int(arg.substr(7))
		elif arg.begins_with("--claimed="):
			for part in arg.substr(10).split(",", false):
				_claimed.append(int(part))
		elif arg.begins_with("--safe-area="):
			var parts := arg.substr(12).split(",")
			if parts.size() == 4:
				_safe = Vector4(float(parts[0]), float(parts[1]), float(parts[2]), float(parts[3]))
	var backdrop := ColorRect.new()
	backdrop.color = Color("3d6b8c")
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)
	var script := "res://ui/lobby/tower_page.gd" if _page_name == "tower" else "res://ui/lobby/daily_page.gd"
	_page = (load(script) as GDScript).new()
	root.add_child(_page)
	_show.call_deferred()


func _show() -> void:
	if _safe != Vector4.ZERO:
		(load("res://ui/theme/safe_area.gd") as GDScript).refresh(root, _safe)
	root.get_node("/root/Backend").set("gold", 3265)
	var week: String = (load("res://core/quest_rules.gd") as GDScript).call("week_of", _day)
	var progress := {
		"daily_hunt": {"day": _day, "used": _used, "best": _score, "claimed": _claimed,
			"week": week, "week_total": _score + 6880},
		"tower": {"week": week, "best": _best, "best_ever": maxi(_best, 23), "claimed": _claimed},
	}
	_page.call("open")
	# Backend açılışta kendi kaydını yükleyip sayfayı yeniler; örnek kayıt ondan sonra konur.
	await create_timer(0.7).timeout
	_page.call("show_progress", progress, _day)
	if _boon >= 0:
		var chips := (_page.find_child("DailyBoons", true, false) as Node).get_children()
		if _boon < chips.size():
			(chips[_boon] as Button).pressed.emit()


func _process(delta: float) -> bool:
	_elapsed += delta
	if not _done and _elapsed >= 1.4:
		_done = true
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_shot)
		for part: String in ["Boss", "Tower", "Side"]:
			var node := _page.find_child(part, true, false) as Control
			if node != null:
				print("[page_preview] %s: en az %s, şimdi %s" % [part, node.get_combined_minimum_size(), node.size])
		print("[page_preview] kaydedildi: ", _shot)
		quit()
	return false
