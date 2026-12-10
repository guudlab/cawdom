class_name GearPage
extends UiPage
## Ekipman sayfası (tam sayfa; eski Ekipman, Eşya üret ve Yetenekler
## pencerelerinin yerine). Solda sayfanın yıldızı olan 3B kahraman, takılı
## silahı elinde; üç sekme sağ tarafı değiştirir:
##   Kuşan   - üç yuva, nadirlik renkli çanta ızgarası ve seçili eşyanın paneli
##             (bonus, takılıyla karşılaştırma, yan etkiler, Yükselt, Tak, Erit).
##   Yetenek - yetenek dallarına puan ver ya da geri al, sonra kaydet.
##   Üret    - bu kahramana uyan her şablon için üretilebilen nadirlikler.
## Takma, yükseltme, eritme, üretme ve yetenek isteği backend'e gider; eşyanın
## oyuncuya ait olduğunu, yuvaya uyduğunu ve maliyeti backend doğrular.
## Bonusları oyun sunucusu odaya girişte kendisi okur, bu sayfa yalnızca gösterir.

const TABS: Array[String] = ["Kuşan", "Yetenek", "Üret"]
const TAB_BAG: int = 0
const TAB_SKILLS: int = 1
const TAB_CRAFT: int = 2
## Sayfanın rengi: [ışığın ortası, orta ton, kenar].
const COLORS: Array = [Color("6fa8ff"), Color("2f55c8"), Color("141a52")]
## Kahraman sütununun en dar hali.
const HERO_MIN: float = 240.0
## Kahramanın görüş alanının sütundan yanlara taşması.
const HERO_BLEED: float = 60.0
const DETAIL_WIDTH: float = 326.0
## Seçili eşya panelinin üstündeki sahnenin yüksekliği.
const ART_HEIGHT: float = 94.0
const SLOT_TILE: float = 100.0
const GRID_TILE: float = 96.0
const GRID_GAP: int = 8
## Izgaranın iç boşluğu: seçili halka ve tik işareti kırpılmasın.
const GRID_PAD: int = 6
const GAP: int = 18
## Çanta süzgeçleri: "all" ya da bir yuva.
const FILTERS: Array[String] = ["all", "weapon", "armor", "charm"]
## Özelliklerin kısa Türkçe adları.
const STAT_WORDS: Dictionary = {
	"damage": "hasar",
	"health": "can",
	"defense": "savunma",
	"elemental": "element gücü",
	"skill_cooldown": "bekleme süresi",
}

var _hero: int = 0
var _progress: Dictionary = {}
var _busy: bool = false
## Seçili eşyanın kimliği; sağdaki panel bu eşyayı gösterir.
var _selected: String = ""
## Çanta süzgeci (FILTERS'tan biri).
var _filter: String = "all"
## Eritme iki dokunuşla olur: ilk dokunuş bu kimliği işaretler, ikincisi eritir.
var _salvage_armed: String = ""
## Yetenek sekmesinde kaydedilmemiş dağılım ({dal: puan}).
var _skill_draft: Dictionary = {}
var _columns: int = 5

var _stage: Control
var _hero_view: ModelView
var _hero_shown: int = -1
var _hero_name: HBoxContainer
var _hero_stats: HFlowContainer
var _status: Label
var _slots: VBoxContainer
var _bag: VBoxContainer
var _filters: HBoxContainer
var _bag_count: Label
var _scroll: ScrollContainer
var _grid: GridContainer
var _detail_plate: UiPlate
var _detail: VBoxContainer
var _skills: VBoxContainer
var _craft: ScrollContainer
var _craft_list: VBoxContainer


func _init() -> void:
	super._init("Ekipman", COLORS)
	name = "GearPage"
	set_tabs(TABS)
	tab_changed.connect(func(_index: int) -> void: _show_tab())

	var row := Ui.hbox(GAP)
	row.name = "Row"
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.add_child(row)

	# Kahraman: sayfanın yıldızı. Altında adı, seviyesi ve toplam bonusları.
	var hero_column := Ui.vbox(8)
	hero_column.name = "Hero"
	hero_column.custom_minimum_size = Vector2(HERO_MIN, 0)
	hero_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(hero_column)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.item_rect_changed.connect(_aim_light)
	hero_column.add_child(_stage)
	_hero_name = Ui.hbox(10)
	_hero_name.name = "HeroName"
	hero_column.add_child(_hero_name)
	_hero_stats = HFlowContainer.new()
	_hero_stats.name = "Stats"
	_hero_stats.add_theme_constant_override("h_separation", 6)
	_hero_stats.add_theme_constant_override("v_separation", 6)
	_hero_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_column.add_child(_hero_stats)
	_status = PageSkin.text("", Ui.TEXT_MIN, Color("ffd9a0"), false)
	_status.name = "Status"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.visible = false
	hero_column.add_child(_status)

	# Kuşan sekmesi: yuvalar, çanta, seçili eşya.
	_slots = Ui.vbox(14)
	_slots.name = "Slots"
	_slots.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(_slots)

	_bag = Ui.vbox(10)
	_bag.name = "Bag"
	row.add_child(_bag)
	var filter_row := Ui.hbox(8)
	_bag.add_child(filter_row)
	_filters = Ui.hbox(8)
	_filters.name = "Filters"
	filter_row.add_child(_filters)
	_bag_count = PageSkin.text("", Ui.TEXT_MIN, PageSkin.TEXT_SOFT)
	_bag_count.name = "BagCount"
	_bag_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bag_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	filter_row.add_child(_bag_count)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bag.add_child(_scroll)
	var pad := MarginContainer.new()
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		pad.add_theme_constant_override(side, GRID_PAD)
	_scroll.add_child(pad)
	_grid = GridContainer.new()
	_grid.name = "Grid"
	_grid.add_theme_constant_override("h_separation", GRID_GAP)
	_grid.add_theme_constant_override("v_separation", GRID_GAP)
	pad.add_child(_grid)

	# Seçili eşya: sayfadaki tek panel.
	_detail_plate = PageSkin.plate(PageSkin.PANEL, 28.0, 8.0, 0.08).set_padding(14, 14, 14, 12)
	_detail_plate.name = "DetailPanel"
	_detail_plate.custom_minimum_size = Vector2(DETAIL_WIDTH, 0)
	row.add_child(_detail_plate)
	_detail = Ui.vbox(6)
	_detail.name = "Detail"
	_detail_plate.add_child(_detail)

	# Yetenek sekmesi.
	_skills = Ui.vbox(10)
	_skills.name = "Skills"
	_skills.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skills.size_flags_stretch_ratio = 2.6
	row.add_child(_skills)

	# Üret sekmesi.
	_craft = ScrollContainer.new()
	_craft.name = "Craft"
	_craft.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_craft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_craft.size_flags_stretch_ratio = 2.6
	row.add_child(_craft)
	_craft_list = Ui.vbox(10)
	_craft_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_craft.add_child(_craft_list)

	body.resized.connect(_fit_columns)
	_fit_columns()
	_show_tab()


func _ready() -> void:
	Backend.progress_changed.connect(func(progress: Dictionary) -> void:
		if visible:
			show_progress(progress, _hero))


## Sayfayı açar ve kaydı backend'den yeniler.
func open_for(hero: int) -> void:
	_salvage_armed = ""
	select_tab(TAB_BAG, false)
	show_progress(Backend.progress, hero)
	if _selected == "":
		_select_default()
	_show_tab()
	open()
	_say("")
	if not await Backend.refresh_progress():
		_say("Bağlantı yok. Değişiklikler şu an kaydedilemiyor.")


## Çantayı bir yuvaya göre süzer ("all": hepsi).
func set_filter(filter: String) -> void:
	_filter = filter if FILTERS.has(filter) else "all"
	if not _progress.is_empty():
		show_progress(_progress, _hero)


## Bir eşyayı seçer (sağdaki panel onu gösterir).
func select(uid: String) -> void:
	if uid != _selected:
		_salvage_armed = ""
	_selected = uid
	show_progress(_progress, _hero)


## Kaydı gösterir (testlerde ve ekran görüntülerinde doğrudan çağrılır).
func show_progress(progress: Dictionary, hero: int) -> void:
	_progress = progress
	_hero = hero
	if not _inventory_by_uid().has(_selected):
		_selected = ""
	_skill_draft = SkillRules.allocation(_progress, HeroCatalog.id_of(_hero))
	_fill_wallet()
	_fill_hero()
	_fill_slots()
	_fill_filters()
	_fill_grid()
	_fill_detail()
	_fill_skills()
	_fill_craft()
	set_tab_badge(TAB_SKILLS, _free_skill_points())


static func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _say(message: String) -> void:
	_status.text = message
	_status.visible = message != ""


## Açılışta panel boş kalmasın: takılı silah, yoksa çantadaki ilk uygun eşya.
func _select_default() -> void:
	var hero_id := HeroCatalog.id_of(_hero)
	var equipped := _equipped_uids(hero_id)
	var by_uid := _inventory_by_uid()
	for slot in GearRules.SLOTS:
		var uid := str(equipped.get(slot, ""))
		if by_uid.has(uid) and GearRules.fits(by_uid[uid], slot, hero_id):
			_selected = uid
			break
	if _selected == "":
		for item: Dictionary in _sorted_inventory():
			if GearRules.fits(item, GearRules.slot_of(item), hero_id):
				_selected = str(item.get("uid", ""))
				break
	if _selected != "":
		show_progress(_progress, _hero)


func _show_tab() -> void:
	_slots.visible = tab == TAB_BAG
	_bag.visible = tab == TAB_BAG
	_detail_plate.visible = tab == TAB_BAG
	_skills.visible = tab == TAB_SKILLS
	_craft.visible = tab == TAB_CRAFT


## Zemindeki ışık kahramanın arkasından yayılır.
func _aim_light() -> void:
	if not is_inside_tree():
		return
	var rect := _stage.get_global_rect()
	set_light(rect.position + rect.size * Vector2(0.5, 0.56) - global_position)


## Dar ekranda (16:9) çanta dört sütuna iner ki kahramana yer kalsın.
func _fit_columns() -> void:
	var free := body.size.x - HERO_MIN - SLOT_TILE - DETAIL_WIDTH - GAP * 3.0 - GRID_PAD * 2.0 - 10.0
	_columns = clampi(int(floor((free + GRID_GAP) / (GRID_TILE + GRID_GAP))), 4, 5) if body.size.x > 0.0 else 5
	_grid.columns = _columns
	_scroll.custom_minimum_size.x = _columns * GRID_TILE + (_columns - 1) * GRID_GAP + GRID_PAD * 2.0 + 10.0


# --- Üst çubuk ---


func _fill_wallet() -> void:
	var entries: Array = []
	if Backend.gold >= 0:
		entries.append({"icon": ItemIcons.named("coin"), "text": Ui.number(Backend.gold), "name": "Gold", "tip": "Altın"})
	var materials := LootRules.materials_of(_progress)
	for id: String in LootRules.material_ids():
		entries.append({"icon": ItemIcons.for_material(id), "text": Ui.number(int(materials.get(id, 0))),
			"name": "Material_" + id, "tip": LootRules.material_name(id)})
	set_wallet(entries)


# --- Kahraman ---


func _fill_hero() -> void:
	var hero_id := HeroCatalog.id_of(_hero)
	if _hero_shown != _hero:
		_hero_shown = _hero
		_clear(_stage)
		_hero_view = ModelView.new(HeroCatalog.model_path(_hero), Vector2(HERO_MIN, 300), {
			"scale": HeroCatalog.MODEL_SCALE, "fill": 0.62, "pitch": 0.1, "lift": 0.04, "yaw": 14.0, "tall": true,
			"rim": Color("9fd0ff")})
		_hero_view.name = "HeroView"
		_hero_view.set_anchors_preset(Control.PRESET_FULL_RECT)
		# Silah ve kalkan sütunun dışına taşabilsin diye görüş alanı yanlardan geniştir.
		_hero_view.offset_left = -HERO_BLEED
		_hero_view.offset_right = HERO_BLEED
		_stage.add_child(_hero_view)
		if not _hero_view.has_model():
			# Ekransız süreçte (test) ya da model yoksa hazır portre.
			var portrait := PageSkin.picture(Ui.portrait(hero_id + "_full"), 200.0)
			portrait.name = "HeroPortrait"
			portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
			_stage.add_child(portrait)
	if _hero_view.has_model():
		# Kahraman takılı silahını ve kostümünü taşır.
		var weapon := _worn_in("weapon")
		WeaponLook.apply(_hero_view.model, str(weapon.get("template", "")))
		CostumeLook.apply(_hero_view.model, CostumeRules.equipped_of(_progress, hero_id))

	_clear(_hero_name)
	var medal := Ui.panel(Ui.padded(Ui.box(Color("ffb81e"), Color("ffe58a"), 20.0, 3.0), 10, 0, 10, 0))
	medal.name = "Level"
	medal.custom_minimum_size = Vector2(40, 40)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	medal.tooltip_text = "Seviye"
	var level := Ui.text(str(_hero_level()), 22, Color.WHITE, true)
	level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	medal.add_child(level)
	_hero_name.add_child(medal)
	_hero_name.add_child(PageSkin.text(HeroCatalog.given_name_of(_hero), 32))
	var role := PageSkin.text(HeroCatalog.name_of(_hero), Ui.TEXT_MIN, PageSkin.TEXT_SOFT, false)
	role.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hero_name.add_child(role)

	# Güç ve takılı eşyaların toplam bonusu: ikon + yüzde, yalnızca sıfır olmayanlar.
	_clear(_hero_stats)
	var power := PageSkin.pill(ItemIcons.named("star"), "Güç " + Ui.number(PowerRules.hero_power(_progress, hero_id)), 20, 40.0)
	power.name = "Power"
	_hero_stats.add_child(power)
	var totals := GearRules.totals(GearRules.equipped_items(_progress, hero_id))
	for stat: String in GearRules.STATS:
		var value := float(totals.get(stat, 0.0))
		if value <= 0.0:
			continue
		var chip := PageSkin.pill(ItemIcons.for_stat(stat), stat_value_text(stat, value), 20, 40.0)
		chip.tooltip_text = STAT_WORDS.get(stat, stat)
		_hero_stats.add_child(chip)


func _fill_slots() -> void:
	_clear(_slots)
	var hero_id := HeroCatalog.id_of(_hero)
	var by_uid := _inventory_by_uid()
	var equipped := _equipped_uids(hero_id)
	for slot in GearRules.SLOTS:
		var item: Dictionary = by_uid.get(str(equipped.get(slot, "")), {})
		if not item.is_empty() and not GearRules.fits(item, slot, hero_id):
			item = {}
		_slots.add_child(_slot_button(slot, item))


## Yuva: takılı eşyanın karosu ya da soluk yuva ikonu. Dokununca takılı eşya
## seçilir; yuva boşsa çanta o yuvaya süzülür.
func _slot_button(slot: String, item: Dictionary) -> Control:
	var texture := ItemIcons.for_slot(slot) if item.is_empty() \
			else ItemIcons.for_template(str(item.get("template", "")))
	var uid := str(item.get("uid", ""))
	var button := _tile_button(texture, str(item.get("rarity", "")), SLOT_TILE)
	button.name = "Slot_" + slot
	button.tooltip_text = GearRules.SLOT_NAMES[slot]
	if not item.is_empty():
		_decorate(button, item, false, uid == _selected)
	button.pressed.connect(func() -> void:
		if uid != "":
			select(uid)
		else:
			set_filter(slot))
	return button


# --- Çanta ---


func _fill_filters() -> void:
	_clear(_filters)
	for filter in FILTERS:
		var on := filter == _filter
		var button := Button.new()
		button.name = "Filter_" + filter
		button.focus_mode = Control.FOCUS_NONE
		button.tooltip_text = "Tümü" if filter == "all" else GearRules.SLOT_NAMES[filter]
		button.custom_minimum_size = Vector2(74, 60)
		var fill := Color.WHITE if on else PageSkin.CHIP
		var style := Ui.box(fill, fill, 22.0, 0.0)
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			button.add_theme_stylebox_override(state, style)
		var art := PageSkin.picture(ItemIcons.named("backpack") if filter == "all" else ItemIcons.for_slot(filter), 42.0)
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.offset_top = 8.0
		art.offset_bottom = -8.0
		button.add_child(art)
		PressFeel.attach(button, &"ui_toggle")
		button.pressed.connect(set_filter.bind(filter))
		_filters.add_child(button)


func _fill_grid() -> void:
	_clear(_grid)
	var hero_id := HeroCatalog.id_of(_hero)
	var equipped := _equipped_uids(hero_id)
	var total := 0
	var shown := 0
	for item: Dictionary in _sorted_inventory():
		total += 1
		var slot := GearRules.slot_of(item)
		if not GearRules.fits(item, slot, hero_id):
			continue
		if _filter != "all" and slot != _filter:
			continue
		var uid := str(item.get("uid", ""))
		var worn := str(equipped.get(slot, "")) == uid
		var button := _tile_button(ItemIcons.for_template(str(item.get("template", ""))),
				str(item.get("rarity", "common")), GRID_TILE)
		button.name = "Item_" + uid
		button.tooltip_text = GearRules.display_name(item)
		_decorate(button, item, worn, uid == _selected)
		button.pressed.connect(select.bind(uid))
		_grid.add_child(button)
		shown += 1
	_bag_count.text = "%d / %d" % [total, GearRules.max_inventory()]
	_grid.columns = _columns if shown > 0 else 1
	if shown == 0:
		_grid.add_child(_empty_state(total == 0))


## Boş çanta: soluk çanta resmi, kısa başlık ve eşyanın nereden geleceği.
## `bag_empty` false ise çantada eşya var ama seçili süzgeçte yok.
func _empty_state(bag_empty: bool) -> Control:
	var box := Ui.vbox(6)
	box.name = "Empty"
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.custom_minimum_size = Vector2(_columns * GRID_TILE + (_columns - 1) * GRID_GAP, 300.0)
	var art := PageSkin.picture(ItemIcons.named("backpack"), 96.0)
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	art.modulate = Color(1.0, 1.0, 1.0, 0.55)
	box.add_child(art)
	var title := PageSkin.text("Çanta boş" if bag_empty else "Bu yuvada eşya yok", 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var note := PageSkin.text("Boss sandıklarından düşer ya da Üret ile yapılır.", Ui.TEXT_MIN,
			PageSkin.TEXT_SOFT, false)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 320.0
	note.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(note)
	return box


# --- Seçili eşya ---


func _fill_detail() -> void:
	_clear(_detail)
	var item: Dictionary = _inventory_by_uid().get(_selected, {})
	if item.is_empty():
		var hint := Ui.vbox(12)
		hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
		hint.alignment = BoxContainer.ALIGNMENT_CENTER
		_detail.add_child(hint)
		var bag := PageSkin.picture(ItemIcons.named("backpack"), 96.0)
		bag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		bag.modulate = Color(1, 1, 1, 0.45)
		hint.add_child(bag)
		var label := PageSkin.text("Bir eşyaya dokun", 24, PageSkin.TEXT_SOFT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.add_child(label)
		return

	var template_id := str(item.get("template", ""))
	var rarity_id := str(item.get("rarity", "common"))
	var rarity_info := GearRules.rarity(rarity_id)
	var stat := GearRules.stat_of(item)
	var slot := GearRules.slot_of(item)
	var worn := _is_equipped(_selected)

	_detail.add_child(_item_art(template_id, rarity_id))

	var heading := Ui.vbox(-10)
	_detail.add_child(heading)
	var tag := Ui.text("%s  ·  %s" % [PageSkin.upper(str(rarity_info.get("name", ""))),
			PageSkin.upper(str(GearRules.SLOT_NAMES.get(slot, "")))], Ui.TEXT_MIN, PageSkin.rarity_text(rarity_id), true)
	tag.name = "Rarity"
	heading.add_child(tag)
	var title := PageSkin.text(str(GearRules.template(template_id).get("name", "?")), 28)
	title.name = "ItemName"
	title.clip_text = true
	heading.add_child(title)

	# Seviye: sayı ve çubuk.
	var level := int(item.get("level", 1))
	var max_level := maxi(1, int(rarity_info.get("max_level", 1)))
	var level_box := Ui.vbox(0)
	_detail.add_child(level_box)
	var level_row := Ui.hbox(8)
	level_box.add_child(level_row)
	var level_text := Ui.text("Seviye %d" % level, Ui.TEXT_MIN, PageSkin.TEXT, true)
	level_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_row.add_child(level_text)
	level_row.add_child(Ui.text("/ %d" % max_level, Ui.TEXT_MIN, PageSkin.TEXT_SOFT, true))
	var bar := UiBar.new(10.0, PageSkin.rarity(rarity_id)[0])
	bar.back_color = Color(1, 1, 1, 0.16)
	bar.ratio = float(level) / float(max_level)
	level_box.add_child(bar)

	# Bonus ve takılı eşyayla karşılaştırma.
	var stat_row := Ui.hbox(8)
	stat_row.name = "StatRow"
	_detail.add_child(stat_row)
	stat_row.add_child(PageSkin.picture(ItemIcons.for_stat(stat), 30.0))
	var word := Ui.text(str(STAT_WORDS.get(stat, stat)).capitalize(), Ui.TEXT_MIN, PageSkin.TEXT_SOFT)
	word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	word.clip_text = true
	stat_row.add_child(word)
	var value := Ui.text(stat_value_text(stat, GearRules.bonus(item)), 28, PageSkin.TEXT, true)
	value.name = "Bonus"
	stat_row.add_child(value)
	var compare := compare_text(item, _worn_in(slot))
	if compare != "":
		var delta := Ui.text(compare, Ui.TEXT_MIN, PageSkin.BETTER if compare.begins_with("▲") else PageSkin.WORSE)
		delta.name = "Compare"
		stat_row.add_child(delta)

	# Yan etkiler; uzun olursa kaydırılır ki düğmeler yerinden oynamasın.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail.add_child(scroll)
	var perks := Ui.vbox(6)
	perks.name = "Perks"
	perks.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(perks)
	for id in GearRules.item_perks(item):
		var perk := GearRules.perk(id)
		var row := Ui.hbox(6)
		var bolt := Ui.icon_rect("bolt", 20.0, Color("ffd24a"))
		bolt.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(bolt)
		var words := Ui.vbox(-6)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		words.add_child(Ui.text(str(perk.get("name", id)), Ui.TEXT_MIN, PageSkin.TEXT, true))
		var desc := Ui.text(str(perk.get("desc", "")), Ui.TEXT_MIN, PageSkin.TEXT_SOFT, false, true)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_constant_override("line_spacing", -4)
		words.add_child(desc)
		perks.add_child(row)

	# Yükselt: maliyet düğmenin üstünde yazar.
	# Krallık: Demirci altın maliyetini düşürür (kayıtta krallık yoksa etkisiz).
	var cost := KingdomRules.discounted(EconomyRules.upgrade_cost(item), KingdomRules.effect(
			KingdomRules.state_of(_progress, int(Time.get_unix_time_from_system())), "upgrade_discount"))
	var materials := LootRules.materials_of(_progress)
	# Sayfada tek parlak düğme: takılı eşyada Yükselt, takılı olmayanda Tak.
	var upgrade: Button
	if cost.is_empty():
		upgrade = Ui.button("En yüksek seviye", ButtonSkin.Role.QUIET, 22)
		upgrade.disabled = true
	else:
		upgrade = _cost_button("Yükselt", cost, ButtonSkin.Role.PRIMARY if worn else ButtonSkin.Role.LIGHT, 24)
		upgrade.disabled = not EconomyRules.can_afford(cost, Backend.gold, materials)
		upgrade.tooltip_text = EconomyRules.describe(cost)
	upgrade.name = "UpgradeButton"
	upgrade.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	upgrade.pressed.connect(func() -> void: _run("upgrade_item", {"uid": _selected}))
	_detail.add_child(upgrade)

	var actions := Ui.hbox(8)
	_detail.add_child(actions)
	var equip := Ui.button("Çıkar" if worn else "Tak",
			ButtonSkin.Role.LIGHT if worn else ButtonSkin.Role.PRIMARY, 26)
	equip.name = "EquipButton"
	equip.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	equip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var equip_uid := "" if worn else _selected
	equip.pressed.connect(func() -> void: _equip(slot, equip_uid))
	actions.add_child(equip)
	var armed := _salvage_armed == _selected
	var salvage := Ui.button("Emin misin?" if armed else "Erit",
			ButtonSkin.Role.DANGER if armed else ButtonSkin.Role.LIGHT, 22)
	salvage.name = "SalvageButton"
	salvage.custom_minimum_size = Vector2(170 if armed else 104, Ui.TOUCH_MIN)
	salvage.disabled = worn
	salvage.tooltip_text = "Erit: +" + EconomyRules.describe(EconomyRules.salvage_value(item))
	salvage.pressed.connect(func() -> void:
		if _salvage_armed == _selected:
			_salvage_armed = ""
			_run("salvage_item", {"uid": _selected})
		else:
			_salvage_armed = _selected
			_fill_detail())
	actions.add_child(salvage)


## Panelin üstündeki sahne: nadirlik renginde zemin, ışık hüzmeleri ve eşyanın
## dönen 3B modeli (modeli olmayan eşyada ikonu).
func _item_art(template_id: String, rarity_id: String) -> Control:
	var art := Control.new()
	art.name = "Art"
	art.custom_minimum_size = Vector2(0, ART_HEIGHT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := PageSkin.plate(PageSkin.rarity(rarity_id), 20.0, 0.0, 0.1).set_glow(0.5)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.add_child(back)
	var rays := SunRays.new(Color(1, 1, 1, 0.22), 50.0)
	rays.count = 14
	rays.glow = 0.0
	rays.set_anchors_preset(Control.PRESET_CENTER)
	art.add_child(rays)
	var file := str(WeaponLook.MODELS.get(template_id, ""))
	var view: ModelView = null
	if file != "":
		# Silah modelleri yatık durur (ucu -Z): dikleştirilir, yana yatırılır, döner.
		view = ModelView.new(WeaponLook.DIR % file, Vector2(DETAIL_WIDTH - 28.0, ART_HEIGHT), {
			"fill": 1.0, "pitch": 0.0, "spin": 40.0, "yaw": 30.0, "recentre": true,
			"tilt": Vector3(-90, 0, 0), "lean": -52.0, "ambient": 0.75, "key": 1.1, "idle": false})
	if view != null and view.has_model():
		view.name = "Model"
		view.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.add_child(view)
	else:
		if view != null:
			view.free()
		var icon := PageSkin.picture(ItemIcons.for_template(template_id), 88.0)
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.offset_top = 8.0
		icon.offset_bottom = -8.0
		art.add_child(icon)
	return art


# --- Ortak parçalar ---


## Dokunulabilir eşya karosu (çanta ızgarası ve yuvalar). `rarity_id` boşsa boş yuva.
func _tile_button(texture: Texture2D, rarity_id: String, side: float) -> Button:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(side, side)
	# Kaydırılan ızgarada sürükleme kaydırmaya da ulaşsın.
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var tile := PageSkin.item_tile(texture, rarity_id, side)
	tile.name = "Tile"
	tile.set_anchors_preset(Control.PRESET_FULL_RECT)
	button.add_child(tile)
	PressFeel.attach(button)
	return button


## Karonun köşe işaretleri: takılıysa yeşil tik, seviye, yan etki yıldızları
## ve seçiliyse beyaz halka.
func _decorate(button: Button, item: Dictionary, worn: bool, selected: bool) -> void:
	var side := button.custom_minimum_size.x
	var perks := GearRules.item_perks(item).size()
	for i in perks:
		var star := PageSkin.picture(ItemIcons.named("star"), 15.0)
		star.name = "Perk%d" % i
		star.position = Vector2(side - 22 - 13 * i, 6)
		star.size = Vector2(15, 15)
		button.add_child(star)
	var level := Ui.panel(Ui.padded(Ui.box(Color(PageSkin.INK, 0.86), PageSkin.INK, 12.0, 0.0), 8, 0, 8, 0))
	level.add_child(Ui.text(str(int(item.get("level", 1))), 18, Color.WHITE, true))
	level.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	level.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	level.grow_vertical = Control.GROW_DIRECTION_BEGIN
	level.offset_right = -6.0
	level.offset_bottom = -12.0
	level.name = "Level"
	button.add_child(level)
	if worn:
		var mark := Ui.panel(Ui.padded(Ui.box(Color("3ecb5a"), Color.WHITE, 14.0, 2.0), 5, 5, 5, 5))
		mark.name = "Worn"
		mark.add_child(Ui.icon_rect("check", 16, Color.WHITE))
		mark.position = Vector2(-4, -4)
		button.add_child(mark)
	if selected:
		var plate := button.get_node_or_null(^"Tile/Plate") as UiPlate
		if plate != null:
			plate.set_ring(4.0)


## "Yazı + maliyet" düğmesi: altın ve gereken malzemeler ikonlarıyla.
func _cost_button(label: String, cost: Dictionary, role: ButtonSkin.Role, size: int) -> Button:
	var made := PageSkin.price_button(label, ItemIcons.named("coin"), Ui.number(int(cost.get("gold", 0))), role, size)
	var row := made.get_node(^"Content").get_child(0) as HBoxContainer
	var needed: Dictionary = cost.get("materials", {})
	for id: String in needed:
		row.add_child(PageSkin.picture(ItemIcons.for_material(id), float(size) + 6.0))
		var count := Ui.text(str(int(needed[id])), size, ButtonSkin.text_color(role), true, true)
		row.add_child(count)
	return made


## Bu yuvada şu an takılı eşya (yoksa boş sözlük).
func _worn_in(slot: String) -> Dictionary:
	var uid := str(_equipped_uids(HeroCatalog.id_of(_hero)).get(slot, ""))
	return _inventory_by_uid().get(uid, {})


func _hero_level() -> int:
	return ProgressionRules.level_for_xp(LootRules.hero_xp(_progress, HeroCatalog.id_of(_hero)))


## Harcanmamış yetenek puanı.
func _free_skill_points() -> int:
	var hero_id := HeroCatalog.id_of(_hero)
	return maxi(0, ProgressionRules.skill_points(_hero_level())
			- SkillRules.spent(SkillRules.allocation(_progress, hero_id)))


# --- Yetenek sekmesi ---


## Yetenek dalları: her dala puan ver ya da geri al, sonra kaydet.
## Geri almak ücretsizdir. Doğrulamayı backend yapar.
func _fill_skills() -> void:
	_clear(_skills)
	var hero_id := HeroCatalog.id_of(_hero)
	var total := ProgressionRules.skill_points(_hero_level())
	var left := total - SkillRules.spent(_skill_draft)
	var head := Ui.hbox(12)
	_skills.add_child(head)
	var title := PageSkin.text(SkillStats.for_hero(_hero).name, 30)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	head.add_child(title)
	var points := PageSkin.pill(Ui.icon("bolt"), "Kalan puan %d" % left, 22, 44.0)
	points.name = "PointsLeft"
	points.tooltip_text = "Kalan puan"
	head.add_child(points)
	if total == 0:
		_skills.add_child(PageSkin.text("İlk yetenek puanı 2. seviyede açılır.", Ui.TEXT_MIN, PageSkin.TEXT_SOFT, false))
	var list := ScrollContainer.new()
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_skills.add_child(list)
	var rows := Ui.vbox(10)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_child(rows)
	for entry in SkillRules.branches(hero_id):
		var id := str(entry["id"])
		var spent := int(_skill_draft.get(id, 0))
		var plate := PageSkin.plate(PageSkin.ROW, 22.0, 5.0, 0.0).set_padding(18, 10, 12, 10)
		plate.name = "Branch_" + id
		rows.add_child(plate)
		var row := Ui.hbox(12)
		plate.add_child(row)
		var column := Ui.vbox(2)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(column)
		var name_row := Ui.hbox(12)
		column.add_child(name_row)
		name_row.add_child(Ui.text(str(entry.get("name", id)), 24, PageSkin.TEXT, true))
		name_row.add_child(_pips(spent, SkillRules.max_points()))
		var desc := Ui.text(str(entry.get("desc", "")), Ui.TEXT_MIN, PageSkin.TEXT_SOFT, false, true)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(desc)
		var minus := Ui.icon_button("minus", ButtonSkin.Role.LIGHT, Ui.TOUCH_MIN, 30.0)
		minus.name = "Minus_" + id
		minus.disabled = spent <= 0
		minus.pressed.connect(_change_skill.bind(id, -1))
		row.add_child(minus)
		var plus := Ui.icon_button("plus", ButtonSkin.Role.LIGHT, Ui.TOUCH_MIN, 30.0)
		plus.name = "Plus_" + id
		plus.disabled = left <= 0 or spent >= SkillRules.max_points()
		plus.pressed.connect(_change_skill.bind(id, 1))
		row.add_child(plus)
	var buttons := Ui.hbox(12)
	buttons.alignment = BoxContainer.ALIGNMENT_END
	_skills.add_child(buttons)
	var reset := Ui.button("Sıfırla", ButtonSkin.Role.LIGHT, 22)
	reset.name = "ResetSkills"
	reset.custom_minimum_size = Vector2(160, Ui.TOUCH_MIN)
	reset.disabled = SkillRules.spent(_skill_draft) == 0
	reset.pressed.connect(func() -> void:
		_skill_draft = {}
		_fill_skills())
	buttons.add_child(reset)
	var save := Ui.button("Kaydet", ButtonSkin.Role.PRIMARY, 26)
	save.name = "SaveSkills"
	save.custom_minimum_size = Vector2(200, Ui.TOUCH_MIN)
	save.disabled = _skill_draft == SkillRules.allocation(_progress, hero_id)
	save.pressed.connect(func() -> void:
		_run("set_skills", {"hero": hero_id, "skills": _skill_draft.duplicate()}))
	buttons.add_child(save)


## Dala verilen puanlar: dolu ve boş noktalar.
func _pips(filled: int, total: int) -> Control:
	var row := Ui.hbox(5)
	row.name = "Pips"
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for index in total:
		var on := index < filled
		var fill := Color("ffd24a") if on else Color(1, 1, 1, 0.2)
		var dot := Ui.panel(Ui.box(fill, fill, 8.0, 0.0))
		dot.custom_minimum_size = Vector2(16, 16)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(dot)
	return row


func _change_skill(id: String, step: int) -> void:
	var points := clampi(int(_skill_draft.get(id, 0)) + step, 0, SkillRules.max_points())
	if points == 0:
		_skill_draft.erase(id)
	else:
		_skill_draft[id] = points
	_fill_skills()


func _is_equipped(uid: String) -> bool:
	var all: Variant = _progress.get("equipped", {})
	if all is Dictionary:
		for slots: Variant in (all as Dictionary).values():
			if slots is Dictionary and (slots as Dictionary).values().has(uid):
				return true
	return false


# --- Üret sekmesi ---


## Bu kahramana uyan her şablon için üretilebilen nadirlikler. Düğmede altın
## ve malzeme maliyeti yazar; karşılanamayan düğme kapalıdır.
func _fill_craft() -> void:
	_clear(_craft_list)
	var hero_id := HeroCatalog.id_of(_hero)
	var materials := LootRules.materials_of(_progress)
	for tpl: Dictionary in GameData.table("items").get("templates", []):
		var owner_id := str(tpl.get("hero", ""))
		if owner_id != "" and owner_id != hero_id:
			continue
		var template_id := str(tpl["id"])
		var plate := PageSkin.plate(PageSkin.ROW, 22.0, 5.0, 0.0).set_padding(12, 8, 12, 8)
		plate.name = "Recipe_" + template_id
		_craft_list.add_child(plate)
		var row := Ui.hbox(12)
		plate.add_child(row)
		var tile := PageSkin.item_tile(ItemIcons.for_template(template_id), "common", 76.0)
		tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(tile)
		var names := Ui.vbox(0)
		names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(names)
		var title := Ui.text(str(tpl["name"]), 24, PageSkin.TEXT, true)
		title.clip_text = true
		names.add_child(title)
		var stat_line := Ui.hbox(6)
		stat_line.add_child(PageSkin.picture(ItemIcons.for_stat(str(tpl.get("stat", ""))), 24.0))
		stat_line.add_child(Ui.text(str(STAT_WORDS.get(str(tpl.get("stat", "")), "")).capitalize(),
				Ui.TEXT_MIN, PageSkin.TEXT_SOFT))
		names.add_child(stat_line)
		for rarity_id in EconomyRules.craft_rarities():
			var cost := EconomyRules.craft_cost(template_id, rarity_id)
			var button := _recipe_button(rarity_id, cost)
			button.name = "Craft_%s_%s" % [template_id, rarity_id]
			button.tooltip_text = EconomyRules.describe(cost)
			button.disabled = not EconomyRules.can_afford(cost, Backend.gold, materials)
			var payload := {"template": template_id, "rarity": rarity_id}
			button.pressed.connect(func() -> void: _craft_item(payload))
			row.add_child(button)


## Üretim düğmesi: üstte nadirliğin adı (kendi renginde), altta maliyet.
func _recipe_button(rarity_id: String, cost: Dictionary) -> Button:
	var made := Ui.button("", ButtonSkin.Role.LIGHT, 20)
	made.custom_minimum_size = Vector2(168, Ui.TOUCH_MIN + 6.0)
	var center := CenterContainer.new()
	center.name = "Content"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.offset_bottom = -ButtonSkin.DROP
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_child(center)
	var column := Ui.vbox(-4)
	center.add_child(column)
	var title := Ui.text(str(GearRules.rarity(rarity_id).get("name", rarity_id)), 22, PageSkin.rarity(rarity_id)[2], true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var price := Ui.hbox(4)
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(price)
	price.add_child(PageSkin.picture(ItemIcons.named("coin"), 24.0))
	price.add_child(Ui.text(Ui.number(int(cost.get("gold", 0))), Ui.TEXT_MIN, PageSkin.INK, true, true))
	var needed: Dictionary = cost.get("materials", {})
	for id: String in needed:
		price.add_child(PageSkin.picture(ItemIcons.for_material(id), 24.0))
		price.add_child(Ui.text(str(int(needed[id])), Ui.TEXT_MIN, PageSkin.INK, true, true))
	made.draw.connect(func() -> void: center.modulate.a = 0.55 if made.disabled else 1.0)
	# Üç kalem maliyet (altın + iki malzeme) de sığsın.
	made.custom_minimum_size.x = maxf(made.custom_minimum_size.x, column.get_combined_minimum_size().x + 32.0)
	return made


## Üretir; yeni eşya gelince Kuşan sekmesine dönüp onu seçer.
func _craft_item(payload: Dictionary) -> void:
	var before := _inventory_by_uid()
	if not await _run("craft_item", payload):
		return
	for uid: String in _inventory_by_uid():
		if not before.has(uid):
			_selected = uid
			break
	select_tab(TAB_BAG, false)
	_show_tab()
	show_progress(_progress, _hero)


## Backend'e ekonomi isteği yollar; başarılıysa true döner.
func _run(rpc_name: String, payload: Dictionary) -> bool:
	if _busy:
		return false
	_busy = true
	_say("")
	var error := await Backend.economy(rpc_name, payload)
	_busy = false
	if error != "":
		_say("Yapılamadı: " + error)
		return false
	return true


## Eşyanın yan etkilerinin (perk) adları: "Kor Vuruş · Dev Avcısı". Yoksa "".
static func perk_names(item: Dictionary) -> String:
	var names: PackedStringArray = []
	for id in GearRules.item_perks(item):
		names.append(str(GearRules.perk(id).get("name", id)))
	return " · ".join(names)


## Eşyanın bonusunu okunur yazar: "+%11 hasar" (Türkçede yüzde işareti önce).
static func bonus_text(item: Dictionary) -> String:
	var stat := GearRules.stat_of(item)
	return "%s %s" % [stat_value_text(stat, GearRules.bonus(item)), STAT_WORDS.get(stat, stat)]


## Bir özelliğin değeri: "+%11"; bekleme süresi azaldığı için "-%7".
static func stat_value_text(stat: String, value: float) -> String:
	return "%s%%%d" % ["-" if stat == "skill_cooldown" else "+", int(round(value * 100.0))]


## Eşyanın aynı yuvadaki takılı eşyaya göre farkı: aynı özellikse yüzde farkı
## ("▲ %3", "▼ %2"), değilse güç puanı farkı ("▲ 12 güç"). Takılı eşya yoksa,
## eşyanın kendisiyse ya da fark yoksa "".
static func compare_text(item: Dictionary, worn: Dictionary) -> String:
	if worn.is_empty() or str(worn.get("uid", "")) == str(item.get("uid", "")):
		return ""
	if GearRules.stat_of(item) == GearRules.stat_of(worn):
		var diff := int(round(GearRules.bonus(item) * 100.0)) - int(round(GearRules.bonus(worn) * 100.0))
		if diff == 0:
			return ""
		return "%s %%%d" % ["▲" if diff > 0 else "▼", absi(diff)]
	var power := PowerRules.item_power(item) - PowerRules.item_power(worn)
	if power == 0:
		return ""
	return "%s %d güç" % ["▲" if power > 0 else "▼", absi(power)]


func _equip(slot: String, uid: String) -> void:
	if _busy:
		return
	_busy = true
	_say("")
	var error := await Backend.equip(HeroCatalog.id_of(_hero), slot, uid)
	_busy = false
	if error != "":
		_say("Takılamadı: " + error)


func _equipped_uids(hero_id: String) -> Dictionary:
	var all: Variant = _progress.get("equipped", {})
	if not all is Dictionary:
		return {}
	var mine: Variant = (all as Dictionary).get(hero_id, {})
	return mine if mine is Dictionary else {}


func _inventory_by_uid() -> Dictionary:
	var result := {}
	for item: Dictionary in _sorted_inventory():
		result[str(item.get("uid", ""))] = item
	return result


## Geçerli eşyalar, en nadir ve en yüksek seviyeli önce.
func _sorted_inventory() -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	var raw: Variant = _progress.get("inventory", [])
	if raw is Array:
		for entry: Variant in raw:
			if entry is Dictionary and GearRules.is_valid_item(entry):
				items.append(entry)
	var order := GearRules.rarity_ids()
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra := order.find(str(a["rarity"]))
		var rb := order.find(str(b["rarity"]))
		if ra != rb:
			return ra > rb
		return int(a["level"]) > int(b["level"]))
	return items
