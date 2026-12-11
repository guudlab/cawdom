extends SceneTree
## Geliştirme aracı: "Derinlik Paketi" TASLAĞININ önizlemesi (Kaan'ın onayı
## bekleniyor, 2026-12-11). Oyunu gerçek bir avda açar, lütuf seçimi gelince
## kartları taslak içerikle yeniden kurar ve ekran görüntüsü alır. Oyunun
## kurallarına dokunmaz; yalnızca görüntü içindir.
##
##   godot --path game --resolution 1560x720 -s tools/depth_preview.gd -- \
##       --solo --touch --hunt-bot --boon-hold --mode=families --shot=/tmp/a.png
##
## --mode=families  Lütuf aileleri, kahramana özel lütuf, aile şeridi.
## --mode=deal      Üç karttan biri "Kuzgun Pazarlığı" fırsat kartı.
## --mode=paths     Yol Ayrımı: iki yoldan birini seç.

const FAMILIES: Dictionary = {
	"kor": {"name": "KOR", "icon": "meteor", "color": Color("f0642e")},
	"ayaz": {"name": "AYAZ", "icon": "snowflake", "color": Color("3d9be8")},
	"firtina": {"name": "FIRTINA", "icon": "bolt", "color": Color("8a5be0")},
	"kan": {"name": "KAN", "icon": "heart_fill", "color": Color("d83a5c")},
}
const EXTRA: Array = [
	{"id": "kor_izi", "name": "Kor İzi", "rarity": "rare", "icon": "staff", "max": 3, "stat": "damage",
		"per": 0.15, "text": "Yanan düşmana %{v} fazla hasar verirsin.", "family": "kor"},
	{"id": "demir_girdap", "name": "Demir Girdap", "rarity": "epic", "icon": "armor_golden", "max": 1,
		"stat": "none", "per": 0.0, "text": "Dönen Darbe bir tur daha atar. Dönerken hasar almazsın.",
		"hero": "ŞÖVALYE"},
	{"id": "ayaz_zirhi", "name": "Ayaz Zırhı", "rarity": "common", "icon": "armor_black", "max": 2,
		"stat": "none", "per": 0.0, "text": "Sana vuran düşman 1 saniye yavaşlar.", "family": "ayaz"},
	{"id": "kuzgun_pazarligi", "name": "Kuzgun Pazarlığı", "rarity": "epic", "icon": "crown", "max": 1,
		"stat": "none", "per": 0.0,
		"text": "Canının %20'sini ver, destansı bir lütuf al."},
	{"id": "yol_lutuf", "name": "Lütuf Yolu", "rarity": "rare", "icon": "book_red", "max": 1,
		"stat": "none", "per": 0.0, "text": "Sıradaki dalgadan sonra üç lütuftan birini seçersin."},
	{"id": "yol_elit", "name": "Elit Yolu", "rarity": "epic", "icon": "crown", "max": 1,
		"stat": "none", "per": 0.0,
		"text": "Sıradaki dalgaya bir elit katılır. Yenersen ödül büyük."},
	{"id": "yol_sifa", "name": "Şifa Yolu", "rarity": "common", "icon": "heart", "max": 1,
		"stat": "none", "per": 0.0, "text": "Hemen canının %40'ı dolar. Bu dalgada lütuf yok."},
]
const EXISTING_FAMILY: Dictionary = {"kan_emici": "kan", "keskin_celik": "", "kor_alevi": "kor"}

var _shot: String = "derinlik.png"
var _mode: String = "families"
var _elapsed: float = 0.0
var _applied_at: float = -1.0
var _done: bool = false
var _picker: Control


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot = arg.substr(7)
		elif arg.begins_with("--mode="):
			_mode = arg.substr(7)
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
	elif not _done and _elapsed >= _applied_at + 4.5:
		_done = true
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_shot)
		print("[depth_preview] kaydedildi: ", _shot)
		quit()
	if _elapsed > 110.0 and not _done:
		_done = true
		push_error("[depth_preview] lütuf seçimi gelmedi")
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
	_picker.set_process(false)
	_debug(root)
	var game_data := load("res://core/game_data.gd") as GDScript
	var table: Dictionary = (game_data.call("table", "boons") as Dictionary).duplicate(true)
	(table["boons"] as Array).append_array(EXTRA.duplicate(true))
	game_data.call("override", "boons", table)

	var cards := _picker.get("_cards") as Control
	for child in cards.get_children():
		cards.remove_child(child)
		child.queue_free()
	var offer: Array = []
	match _mode:
		"deal":
			offer = [["kan_emici", 1], ["keskin_celik", 0], ["kuzgun_pazarligi", 0]]
		"paths":
			offer = [["yol_lutuf", 0], ["yol_sifa", 0], ["yol_elit", 0]]
		_:
			offer = [["kor_izi", 0], ["demir_girdap", 0], ["ayaz_zirhi", 0]]
	for index in offer.size():
		var id := str(offer[index][0])
		var card := _picker.call("_make_card", id, int(offer[index][1]), index) as Control
		cards.add_child(card)
		_dress(card, id)

	var title := _picker.get("_title") as Label
	var book := _picker.get("_book") as Control
	var reroll := _picker.get("_reroll") as Button
	if _mode == "paths":
		title.text = "Yolunu seç"
		reroll.visible = false
		book.visible = false
	elif _mode == "families":
		book.visible = false
		(_picker.get("_center") as Control).add_child(_family_strip())


## Karta taslak süslerini ekler: aile ya da kahraman çipi, özel kurdele ve alt çip.
func _dress(card: Control, id: String) -> void:
	var content := card.get_child(1) as Control
	var entry: Dictionary = {}
	for extra: Dictionary in EXTRA:
		if extra["id"] == id:
			entry = extra
	var family := str(entry.get("family", EXISTING_FAMILY.get(id, "")))
	if _mode != "paths" and family != "":
		var info: Dictionary = FAMILIES[family]
		content.add_child(_chip(str(info["name"]), str(info["icon"]), info["color"], Vector2(12, 22)))
	if entry.has("hero"):
		var chip := _chip(str(entry["hero"]), "", Color("e0892b"), Vector2(12, 22))
		var portrait := TextureRect.new()
		portrait.texture = (load("res://ui/theme/ui.gd") as GDScript).call("portrait", "hero_knight")
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.custom_minimum_size = Vector2(24, 24)
		var row := chip.get_child(0)
		row.add_child(portrait)
		row.move_child(portrait, 0)
		content.add_child(chip)
	match id:
		"kuzgun_pazarligi":
			_ribbon(content, "PAZARLIK", Color("3a2a55"))
			_foot(content, "-%20 CAN", Color("e0473c"), Color.WHITE)
		"yol_lutuf":
			_ribbon(content, "GÜVENLİ", Color("4c7bd9"))
			_foot(content, "1 LÜTUF", Color("ffd43b"), Color("2b1d44"))
		"yol_sifa":
			_ribbon(content, "DİNLEN", Color("38b44a"))
			_foot(content, "+%40 CAN", Color("7ee0a1"), Color("2b1d44"))
		"yol_elit":
			_ribbon(content, "RİSKLİ", Color("e0473c"))
			_foot(content, "DESTANSI + 150 ALTIN", Color("ffd43b"), Color("2b1d44"))


func _ui() -> GDScript:
	return load("res://ui/theme/ui.gd") as GDScript


func _chip(text: String, icon: String, color: Color, at: Vector2) -> PanelContainer:
	var ui := _ui()
	var style: StyleBoxFlat = ui.call("padded", ui.call("box", color, color, 13.0, 0.0), 8, 1, 10, 2)
	var chip := ui.call("panel", style) as PanelContainer
	chip.position = at
	var row := ui.call("hbox", 4) as HBoxContainer
	chip.add_child(row)
	if icon != "":
		row.add_child(ui.call("icon_rect", icon, 18.0, Color.WHITE))
	row.add_child(ui.call("text", text, 15, Color.WHITE, true))
	return chip


func _ribbon(content: Control, text: String, color: Color) -> void:
	var ui := _ui()
	var ribbon := content.get_child(content.get_child_count() - 1) as PanelContainer
	ribbon.add_theme_stylebox_override("panel",
			ui.call("padded", ui.call("box", color, Color("2b1d44"), 14.0, 3.0), 14, 1, 14, 3))
	(ribbon.get_child(0) as Label).text = text


func _foot(content: Control, text: String, fill: Color, ink: Color) -> void:
	var ui := _ui()
	var old := content.get_child(content.get_child_count() - 2) as Control
	var top := old.offset_top
	content.remove_child(old)
	old.queue_free()
	var chip := ui.call("panel", ui.call("padded", ui.call("box", fill, Color("2b1d44"), 14.0, 3.0), 14, 0, 14, 2)) as PanelContainer
	chip.add_child(ui.call("text", text, 17, ink, true))
	content.add_child(chip)
	content.move_child(chip, content.get_child_count() - 2)
	_picker.call("_pin_center", chip, top, 28.0)


## Lütuf Defteri şeridinin yerine: dört ailenin ilerlemesi (3 lütuf = aile gücü).
func _family_strip() -> Control:
	var ui := _ui()
	var panel := ui.call("panel", ui.call("padded", ui.call("cream_card", 20.0), 18, 8, 18, 8)) as PanelContainer
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := ui.call("hbox", 18) as HBoxContainer
	panel.add_child(row)
	var words := ui.call("vbox", 0) as VBoxContainer
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	words.add_child(ui.call("text", "Lütuf Aileleri", 22, Color("2b1d44"), true))
	words.add_child(ui.call("text", "Aynı aileden 3 lütuf: aile gücü", 16, Color("7a6a9a"), true))
	var owned := {"kor": 2, "ayaz": 1, "firtina": 0, "kan": 0}
	for family: String in FAMILIES:
		var info: Dictionary = FAMILIES[family]
		var cell := ui.call("hbox", 6) as HBoxContainer
		cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var color: Color = info["color"]
		var bubble := ui.call("panel", ui.call("box", color, Color("2b1d44"), 21.0, 3.0)) as PanelContainer
		bubble.custom_minimum_size = Vector2(42, 42)
		var icon := ui.call("icon_rect", str(info["icon"]), 22.0, Color.WHITE) as TextureRect
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bubble.add_child(icon)
		cell.add_child(bubble)
		var pips := ui.call("hbox", 4) as HBoxContainer
		pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for i in 3:
			var dot := Panel.new()
			dot.custom_minimum_size = Vector2(16, 16)
			var fill: Color = color if i < int(owned[family]) else Color("e6dcc4")
			dot.add_theme_stylebox_override("panel", ui.call("box", fill, Color("2b1d44"), 8.0, 3.0))
			pips.add_child(dot)
		cell.add_child(pips)
		row.add_child(cell)
	return panel


## Başlığın arkasında kalan HUD yazısını (dalga duyurusu) önizlemede gizler.
func _debug(node: Node) -> void:
	var hud := root.get_node_or_null(^"Arena/HUD/Hud")
	if hud == null:
		return
	for child in hud.get_children():
		if child is VBoxContainer and (child as Control).get_global_rect().grow(4.0).has_point(Vector2(780, 150)):
			(child as Control).visible = false
