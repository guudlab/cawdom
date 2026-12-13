class_name CostumeModal
extends UiModal
## Kostüm penceresi: solda seçili kostümün büyük önizlemesi, sağda kahramanın
## kostümleri. Sahip olunan kostüm "Giy" ile giyilir; satılan kostüm Mavi
## Elmas ile alınır (Kaan 2026-12-13: kostüm hiçbir zaman ücretsiz, Mavi Tüy ya
## da sandıkla gelmez; sezon kostümleri Kraliyet Yolu'ndan). Kostüm yalnızca
## görünüştür, güç vermez.
##
## Kaydı Backend.season yazar (şimdilik test modunda cihaz kaydı).

const WIDTH: float = 1120.0
const TILE: Vector2 = Vector2(150, 168)
const PREVIEW: float = 250.0

## Sekme sırası: kahramanlar, sonra Karga.
const PET_TAB: int = 99
var _hero: int = 0
var _selected: String = ""
var _progress: Dictionary = {}
var _busy: bool = false
var _tabs: HBoxContainer
var _preview: TextureRect
var _name: Label
var _rarity: Label
var _grid: GridContainer
var _gems: Label
var _wear: Button
var _craft: Button
var _status: Label


func _init() -> void:
	super._init("Kostümler", WIDTH, "shirt")
	name = "CostumeModal"
	var body := Ui.hbox(20)
	content.add_child(body)

	var left := Ui.panel(Ui.padded(WindowSkin.card_box(22.0), 12, 10, 12, 12))
	left.custom_minimum_size = Vector2(PREVIEW + 24, 0)
	body.add_child(left)
	var left_column := Ui.vbox(4)
	left.add_child(left_column)
	_name = Ui.text("", 30, Ui.CREAM, true)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left_column.add_child(_name)
	_rarity = Ui.text("", 20, Ui.MUTED, true)
	_rarity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left_column.add_child(_rarity)
	_preview = TextureRect.new()
	_preview.name = "Preview"
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview.custom_minimum_size = Vector2(PREVIEW, PREVIEW)
	left_column.add_child(_preview)
	var note := Ui.text("Sadece görünüş, güç vermez. Maçta herkes görür.", 17, Ui.MUTED, false, true)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left_column.add_child(note)

	var right := Ui.vbox(12)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	_tabs = Ui.hbox(8)
	_tabs.name = "Heroes"
	right.add_child(_tabs)
	for hero in HeroCatalog.count():
		var tab := Ui.button(HeroCatalog.name_of(hero), ButtonSkin.Role.QUIET, 22)
		tab.name = "Hero%d" % hero
		tab.custom_minimum_size = Vector2(150, Ui.TOUCH_MIN - 8)
		tab.pressed.connect(func() -> void:
			_selected = CostumeRules.equipped_of(_progress, HeroCatalog.id_of(hero))
			show_for(hero, _progress))
		_tabs.add_child(tab)
	# Karga Yoldaş görünüşleri ayrı sekmede.
	var pet_tab := Ui.button("Karga", ButtonSkin.Role.QUIET, 22)
	pet_tab.name = "PetTab"
	pet_tab.custom_minimum_size = Vector2(130, Ui.TOUCH_MIN - 8)
	pet_tab.pressed.connect(func() -> void:
		_selected = PetRules.equipped(_progress, LootRules.today_utc())
		show_for(PET_TAB, _progress))
	_tabs.add_child(pet_tab)
	_grid = GridContainer.new()
	_grid.name = "Grid"
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	right.add_child(_grid)

	var footer := Ui.hbox(14)
	right.add_child(footer)
	var chip := Ui.panel(Ui.padded(Ui.dark_box(20.0, 1.0), 10, 4, 16, 6))
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(chip)
	var chip_row := Ui.hbox(6)
	chip.add_child(chip_row)
	chip_row.add_child(ItemIcons.small(load(WalletRules.texture_path("gems")) as Texture2D, 30.0))
	_gems = Ui.text("", 20, Color("fff8e8"), true)
	_gems.name = "Gems"
	chip_row.add_child(_gems)
	_status = Ui.text("", 18, WindowSkin.color("warn"), false, true)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_child(_status)
	_craft = Ui.button("", ButtonSkin.Role.NEUTRAL, 22)
	_craft.name = "Buy"
	_craft.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	_craft.pressed.connect(_buy_selected)
	footer.add_child(_craft)
	_wear = Ui.button("Giy", ButtonSkin.Role.PRIMARY, 28)
	_wear.name = "Wear"
	_wear.custom_minimum_size = Vector2(150, Ui.TOUCH_MIN)
	_wear.pressed.connect(_wear_selected)
	footer.add_child(_wear)

	Backend.progress_changed.connect(func(progress: Dictionary) -> void:
		if is_open():
			show_for(_hero, progress))


func open_for(hero: int) -> void:
	_progress = Backend.progress
	_selected = CostumeRules.equipped_of(_progress, HeroCatalog.id_of(hero))
	show_for(hero, _progress)
	open()


func show_for(hero: int, progress: Dictionary) -> void:
	if hero == PET_TAB:
		_show_pets(progress)
		return
	_hero = hero
	_progress = progress
	var hero_id := HeroCatalog.id_of(hero)
	if _selected != "" and CostumeRules.hero_of(_selected) != hero_id:
		_selected = ""
	var state := CostumeRules.state_of(progress)
	var owned: Array = state["owned"]
	var equipped := CostumeRules.equipped_of(progress, hero_id)
	for i in _tabs.get_child_count():
		Ui.set_button_role(_tabs.get_child(i) as Button,
			ButtonSkin.Role.PRIMARY if i == hero else ButtonSkin.Role.QUIET)
	for child in _grid.get_children():
		child.queue_free()
	var ids: Array[String] = [""]
	for entry in CostumeRules.of_hero(hero_id):
		ids.append(str(entry["id"]))
	for id in ids:
		_grid.add_child(_tile(hero_id, id, id == "" or owned.has(id), id == equipped))

	_preview.texture = Ui.portrait(hero_id + "_full")
	_preview.material = CostumeLook.portrait_material(_selected)
	_name.text = CostumeRules.display_name(_selected)
	var rarity_id := CostumeRules.rarity_of(_selected)
	_rarity.text = str(GearRules.rarity(rarity_id).get("name", "")) if _selected != "" else "Temel görünüş"
	_rarity.add_theme_color_override("font_color", WindowSkin.rarity_ink(rarity_id))
	_gems.text = Ui.number(WalletRules.amount(progress, "gems"))

	var have := _selected == "" or owned.has(_selected)
	_wear.visible = have
	_wear.disabled = _selected == equipped
	_wear.text = "Giyili" if _selected == equipped else "Giy"
	var price := CostumeRules.price(_selected)
	_craft.visible = not have and price > 0
	_craft.text = "%s Mavi Elmas ile al" % Ui.number(price)
	_craft.disabled = WalletRules.amount(progress, "gems") < price
	if not have:
		_status.text = _source_text(_selected)
	elif not Backend.test_mode():
		_status.text = "Kostüm seçimin sunucu açılınca kaydedilecek."
	else:
		_status.text = ""


func _tile(hero_id: String, id: String, have: bool, worn: bool) -> Control:
	var button := Button.new()
	button.name = "Costume_" + (id if id != "" else "klasik")
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = TILE
	var colors: Array = ItemIcons.TILE_COLORS.get(CostumeRules.rarity_of(id), ItemIcons.TILE_COLORS["common"])
	var style := Ui.box(colors[0], Ui.INK, 18.0, 4.0)
	style.shadow_color = Ui.INK
	style.shadow_size = 1
	style.shadow_offset = Vector2(0, 4)
	if id == _selected:
		style.border_color = Color("ffffff")
		style.shadow_color = Ui.GOLD
		style.shadow_size = 7
		style.shadow_offset = Vector2.ZERO
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, style)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.pressed.connect(func() -> void:
		_selected = id
		show_for(_hero, _progress))
	PressFeel.attach(button, &"ui_tap")

	var column := Ui.vbox(2)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_top = 6
	column.offset_bottom = -6
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(column)
	var picture := TextureRect.new()
	picture.texture = Ui.portrait(hero_id + "_full")
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(0, 112)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.material = CostumeLook.portrait_material(id)
	if not have:
		picture.modulate = Color(0.35, 0.35, 0.42)
	column.add_child(picture)
	var label := Ui.text(CostumeRules.display_name(id), 18, Ui.INK, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.clip_text = true
	column.add_child(label)
	if worn:
		button.add_child(_badge("check", Color("7ee0a1"), Vector2(TILE.x - 38, 4)))
	elif not have:
		button.add_child(_badge("lock", Ui.INK, Vector2(TILE.x - 38, 4)))
	return button


func _badge(icon_name: String, fill: Color, at: Vector2) -> Control:
	var badge := Ui.panel(Ui.box(fill, Ui.INK, 17.0, 3.0))
	badge.custom_minimum_size = Vector2(34, 34)
	badge.position = at
	var picture := Ui.icon_rect(icon_name, 18.0, Color.WHITE if icon_name == "lock" else Ui.INK)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_child(picture)
	return badge


static func _source_text(id: String) -> String:
	match str(CostumeRules.costume(id).get("source", "")):
		"season":
			return "Sezon Yolu'nun Kraliyet şeridinde."
		"shop":
			return "Mavi Elmas ile alınır. Mavi Elmas Platin ve Elmas sandıklardan, Sezon Yolu'ndan gelir."
	return ""


func _wear_selected() -> void:
	if _hero == PET_TAB:
		await _act("equip_pet", {"pet": _selected})
		return
	await _act("equip_costume", {"hero": HeroCatalog.id_of(_hero), "costume": _selected})


## Karga sekmesi: görünüşler, hangisinin açık olduğu ve giyilen.
func _show_pets(progress: Dictionary) -> void:
	_hero = PET_TAB
	_progress = progress
	var today := LootRules.today_utc()
	var owned := PetRules.owned(progress, today)
	var worn := PetRules.equipped(progress, today)
	if not PetRules.ids().has(_selected):
		_selected = worn
	for i in _tabs.get_child_count():
		Ui.set_button_role(_tabs.get_child(i) as Button,
			ButtonSkin.Role.PRIMARY if i == HeroCatalog.count() else ButtonSkin.Role.QUIET)
	for child in _grid.get_children():
		child.queue_free()
	for id in PetRules.ids():
		_grid.add_child(_pet_tile(id, owned.has(id), id == worn))
	_preview.texture = _pet_texture(_selected)
	_preview.material = null
	_name.text = PetRules.display_name(_selected)
	_rarity.text = "Karga Yoldaş"
	_rarity.add_theme_color_override("font_color", Ui.MUTED)
	_gems.text = Ui.number(WalletRules.amount(progress, "gems"))
	var have := owned.has(_selected)
	_wear.visible = have
	_wear.disabled = _selected == worn
	_wear.text = "Seçili" if _selected == worn else "Seç"
	_craft.visible = false
	if not have:
		_status.text = "Sezon Yolu'nda %d. basamağa ulaşınca açılır." % PetRules.unlock_tier(_selected)
	elif not Backend.test_mode():
		_status.text = "Karga seçimin sunucu açılınca kaydedilecek."
	else:
		_status.text = "Karga avda yere düşen altını toplar."


static func _pet_texture(id: String) -> Texture2D:
	var path := "res://assets/ui/pets/crow_%s.png" % id
	return load(path) if ResourceLoader.exists(path) else null


func _pet_tile(id: String, have: bool, worn: bool) -> Control:
	var button := Button.new()
	button.name = "Pet_" + id
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = TILE
	var style := Ui.box(Color("d9efff"), Ui.INK, 18.0, 4.0)
	style.shadow_color = Ui.INK
	style.shadow_size = 1
	style.shadow_offset = Vector2(0, 4)
	if id == _selected:
		style.border_color = Color("ffffff")
		style.shadow_color = Ui.GOLD
		style.shadow_size = 7
		style.shadow_offset = Vector2.ZERO
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, style)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.pressed.connect(func() -> void:
		_selected = id
		_show_pets(_progress))
	PressFeel.attach(button, &"ui_tap")
	var column := Ui.vbox(2)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_top = 6
	column.offset_bottom = -6
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(column)
	var picture := TextureRect.new()
	picture.texture = _pet_texture(id)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(0, 112)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not have:
		picture.modulate = Color(0.35, 0.35, 0.42)
	column.add_child(picture)
	var label := Ui.text(PetRules.display_name(id), 18, Ui.INK, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.clip_text = true
	column.add_child(label)
	if worn:
		button.add_child(_badge("check", Color("7ee0a1"), Vector2(TILE.x - 38, 4)))
	elif not have:
		button.add_child(_badge("lock", Ui.INK, Vector2(TILE.x - 38, 4)))
	return button


func _buy_selected() -> void:
	await _act("buy_costume", {"costume": _selected})


func _act(action: String, payload: Dictionary) -> void:
	if _busy:
		return
	_busy = true
	var result: Dictionary = await Backend.season(action, payload)
	_busy = false
	var error := str(result.get("error", ""))
	if error != "":
		_status.text = error
