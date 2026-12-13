extends SceneTree
## Geliştirme aracı: Dükkân sayfasını örnek kayıtla açar ve ekran görüntüsü alır.
##   xvfb-run -a godot --path game --resolution 1560x720 -s tools/shop_preview.gd -- \
##       --tab=0 --day=2026-12-11 --safe-area=108,0,108,38 --shot=/tmp/dukkan.png
## --tab=1 kostüm vitrini, --costume=N seçili kostüm, --bought ilk teklifi ve
## hediyeyi alınmış gösterir.
## Animasyon: --frames=KLASÖR açılıştan --seconds=S boyunca her kareyi PNG yazar
## (--fixed-fps 30 ile), --buy=KİMLİK 2,2 sn sonra o teklifi satın alır
## ("gift" Günün Sandığı'nı açar). --odds=SANDIK o sandığın "Ne çıkar?"
## penceresini açık gösterir (wood, gold, platinum, diamond).

var _shot: String = "dukkan.png"
var _tab: int = 0
var _costume: int = 0
var _day: String = "2026-12-11"
var _bought: bool = false
var _elapsed: float = 0.0
var _done: bool = false
var _safe: Vector4 = Vector4.ZERO
var _page: Node
var _frames: String = ""
var _seconds: float = 5.0
var _buy: String = ""
var _odds: String = ""
var _frame: int = 0
var _shown_at: float = -1.0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot = arg.substr(7)
		elif arg.begins_with("--tab="):
			_tab = int(arg.substr(6))
		elif arg.begins_with("--costume="):
			_costume = int(arg.substr(10))
		elif arg.begins_with("--day="):
			_day = arg.substr(6)
		elif arg.begins_with("--frames="):
			_frames = arg.substr(9)
		elif arg.begins_with("--seconds="):
			_seconds = float(arg.substr(10))
		elif arg.begins_with("--buy="):
			_buy = arg.substr(6)
		elif arg.begins_with("--odds="):
			_odds = arg.substr(7)
		elif arg == "--bought":
			_bought = true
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
	# Backend açılışta test kaydını okur; örnek kayıt ondan sonra yazılsın.
	await create_timer(0.3).timeout
	if _safe != Vector4.ZERO:
		(load("res://ui/theme/safe_area.gd") as GDScript).refresh(root, _safe)
	var backend: Node = root.get_node(^"/root/Backend")
	backend.set(&"gold", 3265)
	var offers: Array = (load("res://core/shop_rules.gd") as GDScript).call("offers", _day)
	var progress := {"wallet": {"feathers": 85, "gems": 12, "level_points": 0},
		"costumes": {"owned": []}}
	if _bought:
		progress["shop"] = {"day": _day, "bought": [str(offers[offers.size() - 1]["id"])], "gift_day": ""}
	var showcase: Array = (load("res://core/shop_rules.gd") as GDScript).call("costumes", _day)
	if showcase.size() > 2:
		progress["costumes"] = {"owned": [str(showcase[2]["id"])]}
	backend.set(&"progress", progress)
	_page.call("open")
	_page.set("_intro", true)
	_page.call("show_progress", progress, _day)
	_shown_at = _elapsed
	if _tab != 0:
		_page.call("select_tab", _tab)
		if _costume > 0:
			_page.call("select_costume", _costume)
	if _odds != "":
		_page.call("open_odds", _odds)


func _process(delta: float) -> bool:
	_elapsed += delta
	if _frames != "":
		if _shown_at < 0.0 or _done:
			return false
		if _buy != "" and _elapsed >= _shown_at + 2.2:
			# Kayda dokunmadan: uçuş oynar, sonra kart alınmış olarak yeniden kurulur.
			var button := _page.find_child("Gift" if _buy == "gift" else "Buy_" + _buy, true, false) as Control
			var gold := _page.find_child("Gold", true, false) as Control
			var card: Control = _page.call("_card_of", button)
			_page.call("_celebrate", _buy == "gift", gold.get_global_rect().get_center(),
					button.get_global_rect().get_center(), card)
			var id := _buy
			create_timer(0.35).timeout.connect(func() -> void:
				var backend: Node = root.get_node(^"/root/Backend")
				backend.set(&"gold", 2865)
				var progress: Dictionary = (backend.get(&"progress") as Dictionary).duplicate(true)
				progress["shop"] = {"day": _day, "bought": [] if id == "gift" else [id], "gift_day": _day if id == "gift" else ""}
				if id == "tuy_5":
					progress["wallet"]["feathers"] = 90
				backend.set(&"progress", progress)
				_page.set("_just_bought", id)
				_page.call("show_progress", progress, _day))
			_buy = ""
		# Await burada olmaz (SceneTree._process bool döndürmeli); doku son çizilen karedir.
		root.get_texture().get_image().save_png("%s/f%04d.png" % [_frames, _frame])
		_frame += 1
		if _elapsed >= _shown_at + _seconds:
			_done = true
			quit()
		return false
	if not _done and _elapsed >= 1.6:
		_done = true
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_shot)
		print("[shop_preview] kaydedildi: ", _shot)
		quit()
	return false
