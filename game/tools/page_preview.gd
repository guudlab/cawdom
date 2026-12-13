extends SceneTree
## Geliştirme aracı: Günün Avı, Karga Kulesi ya da Sezon Yolu sayfasını örnek bir kayıtla
## açar ve ekran görüntüsü alır. Oyunu oynamadan sayfanın görünüşünü kontrol
## etmek içindir; dışa aktarılan oyuna girmez (bkz. export_presets.cfg).
##
## Kullanım (ekran gerekir; sunucuda `xvfb-run` ile):
##   godot --path game --resolution 1560x720 -s tools/page_preview.gd -- \
##       --page=daily --score=5420 --shot=/tmp/gunun-avi.png
##
## --page=daily|tower|season   Sayfa.
## --points=N           Sezon Yolu: YP (her 100 YP bir basamak).
## --royal              Sezon Yolu: Kraliyet Yolu açık.
## --tab=N              Sezon Yolu: 0 Ödüller, 1 Görevler.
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
var _points: int = 630
var _royal: bool = false
var _tab: int = 0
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
		elif arg.begins_with("--points="):
			_points = int(arg.substr(9))
		elif arg == "--royal":
			_royal = true
		elif arg.begins_with("--tab="):
			_tab = int(arg.substr(6))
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
	var script: String = {"tower": "res://ui/lobby/tower_page.gd", "season": "res://ui/lobby/season_page.gd"}.get(
		_page_name, "res://ui/lobby/daily_page.gd")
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
		"season": {"index": (load("res://core/season_rules.gd") as GDScript).call("season_index", _day),
			"points": _points, "royal": _royal, "claimed_free": _claimed, "claimed_royal": []},
		"wallet": {"feathers": 60, "gems": 25, "level_points": 90},
	}
	if _page_name == "season":
		_page.call("open_tab", _tab)
	else:
		_page.call("open")
	# Backend açılışta kendi kaydını yükleyip sayfayı yeniler; örnek kayıt ondan sonra konur.
	await create_timer(0.7).timeout
	_page.call("show_progress", progress, _day)
	if _page_name == "season":
		await process_frame
		_page.call("scroll_to_current")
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
		for part: String in ["Boss", "Tower", "Side", "Star", "SeasonTrack"]:
			var node := _page.find_child(part, true, false) as Control
			if node != null:
				print("[page_preview] %s: en az %s, şimdi %s" % [part, node.get_combined_minimum_size(), node.size])
		print("[page_preview] kaydedildi: ", _shot)
		quit()
	return false
