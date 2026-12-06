class_name GearModal
extends UiModal
## Ekipman penceresi. Üç sütun, yazı yerine ikon:
##   1. Kahraman: portre, üç yuva (Silah, Zırh, Tılsım), güç ve toplam bonuslar.
##   2. Çanta: yuvaya göre süzülen nadirlik renkli ikon ızgarası, malzemeler.
##   3. Seçili eşya: adı, bonusu, takılı eşyayla karşılaştırma, yan etkiler,
##      Tak/Çıkar, Yükselt ve Erit.
## Eşya takma, yükseltme, eritme ve üretme isteği backend'e gider; eşyanın
## oyuncuya ait olduğunu, yuvaya uyduğunu ve maliyeti backend doğrular.
## Bonusları oyun sunucusu odaya girişte kendisi okur, bu pencere yalnızca gösterir.
##
## Backend'e bağlı değilken (tek başına deneme, hosting yok) bunu açıkça söyler.

## Pencere genişliği. 1280x720 tuvaline yanlardan boşluk bırakarak sığar.
const WIDTH: float = 1220.0
## Sütunların yüksekliği (pencere 720 yüksekliğe sığsın diye sabit).
const BODY_HEIGHT: float = 520.0
const HERO_WIDTH: float = 330.0
const DETAIL_WIDTH: float = 290.0
## Kahraman sütunundaki yuva kutusu.
const SLOT_ICON: float = 84.0
## Çanta ızgarasındaki eşya kutusu.
const GRID_ICON: float = 84.0
const GRID_GAP: int = 8
## Izgaranın iç boşluğu: seçili halka ve tik işareti kırpılmasın.
const GRID_PAD: int = 6
const GRID_COLUMNS: int = 5
## Seçili eşya kartındaki büyük kutu.
const DETAIL_ICON: float = 96.0
## Malzeme ve altın çiplerindeki ikon.
const MATERIAL_ICON: float = 34.0
## Çanta süzgeçleri: "all" ya da bir yuva.
const FILTERS: Array[String] = ["all", "weapon", "armor", "charm"]
## Karşılaştırmada olumlu ve olumsuz fark renkleri (açık zeminde okunur tonlar).
const BETTER: Color = Color("2f8a3c")
const WORSE: Color = Color("b8322a")
## Koyu çiplerdeki yazı. Bilerek Ui.CREAM değil: pencere CREAM'i mürekkebe çevirir.
const CHIP_TEXT: Color = Color("fff8e8")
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
var _status: Label
var _busy: bool = false
## Seçili eşyanın kimliği; sağdaki kart bu eşyayı gösterir.
var _selected: String = ""
## Çanta süzgeci (FILTERS'tan biri).
var _filter: String = "all"
## Eritme iki dokunuşla olur: ilk dokunuş bu kimliği işaretler, ikincisi eritir.
var _salvage_armed: String = ""
var _hero_column: VBoxContainer
var _tabs: HBoxContainer
var _bag_count: Label
var _grid: GridContainer
var _materials: HBoxContainer
var _detail: VBoxContainer
var _craft_modal: UiModal
var _craft_list: VBoxContainer
var _skill_modal: UiModal
var _skill_list: VBoxContainer
## Yetenek penceresinde kaydedilmemiş dağılım ({dal: puan}).
var _skill_draft: Dictionary = {}


func _init() -> void:
	super._init("Ekipman", WIDTH, "shield")
	name = "GearModal"
	var body := Ui.hbox(16)
	body.custom_minimum_size = Vector2(0, BODY_HEIGHT)
	content.add_child(body)

	# 1. Kahraman sütunu.
	var hero_card := Ui.panel(Ui.padded(WindowSkin.card_box(22.0), 14, 12, 14, 14))
	hero_card.custom_minimum_size = Vector2(HERO_WIDTH, 0)
	body.add_child(hero_card)
	_hero_column = Ui.vbox(8)
	_hero_column.name = "Hero"
	hero_card.add_child(_hero_column)

	# 2. Çanta sütunu.
	var bag := Ui.vbox(10)
	bag.name = "Bag"
	bag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(bag)
	var tab_row := Ui.hbox(8)
	bag.add_child(tab_row)
	_tabs = Ui.hbox(8)
	_tabs.name = "Tabs"
	tab_row.add_child(_tabs)
	_bag_count = Ui.text("", Ui.TEXT_MIN, WindowSkin.color("ink_soft"))
	_bag_count.name = "BagCount"
	_bag_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bag_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tab_row.add_child(_bag_count)
	var well := Ui.panel(Ui.padded(WindowSkin.card_box(22.0), 6, 6, 4, 6))
	well.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bag.add_child(well)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(GRID_COLUMNS * GRID_ICON + (GRID_COLUMNS - 1) * GRID_GAP
			+ GRID_PAD * 2 + 14, 0)
	well.add_child(scroll)
	var pad := MarginContainer.new()
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		pad.add_theme_constant_override(side, GRID_PAD)
	scroll.add_child(pad)
	_grid = GridContainer.new()
	_grid.name = "Grid"
	_grid.columns = GRID_COLUMNS
	_grid.add_theme_constant_override("h_separation", GRID_GAP)
	_grid.add_theme_constant_override("v_separation", GRID_GAP)
	pad.add_child(_grid)
	_materials = Ui.hbox(10)
	_materials.name = "Materials"
	bag.add_child(_materials)
	_status = Ui.text("", Ui.TEXT_MIN, WindowSkin.color("warn"))
	_status.name = "Status"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bag.add_child(_status)

	# 3. Seçili eşya kartı.
	var detail_card := Ui.panel(Ui.padded(WindowSkin.card_box(22.0), 14, 14, 14, 14))
	detail_card.custom_minimum_size = Vector2(DETAIL_WIDTH, 0)
	body.add_child(detail_card)
	_detail = Ui.vbox(10)
	_detail.name = "Detail"
	detail_card.add_child(_detail)


func _ready() -> void:
	Backend.progress_changed.connect(func(progress: Dictionary) -> void:
		if visible:
			show_progress(progress, _hero))
	_craft_modal = UiModal.new("Eşya üret", 1000.0, "hammer")
	_craft_modal.name = "CraftModal"
	add_sibling.call_deferred(_craft_modal)
	var craft_scroll := ScrollContainer.new()
	craft_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	craft_scroll.custom_minimum_size = Vector2(0, 470)
	_craft_modal.content.add_child(craft_scroll)
	_craft_list = Ui.vbox(10)
	_craft_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_scroll.add_child(_craft_list)
	_skill_modal = UiModal.new("Yetenekler", 940.0, "bolt")
	_skill_modal.name = "SkillModal"
	add_sibling.call_deferred(_skill_modal)
	_skill_list = Ui.vbox(10)
	_skill_modal.content.add_child(_skill_list)


## Pencereyi açar ve kaydı backend'den yeniler.
func open_for(hero: int) -> void:
	_hero = hero
	_salvage_armed = ""
	show_progress(Backend.progress, hero)
	open()
	_status.text = "Yükleniyor..."
	if not await Backend.refresh_progress():
		_status.text = "Ekipman hesabına kayıtlı. Şu an backend'e bağlı değilsin; " \
				+ "sunucu barındırma (hosting) gelince burada görünecek."
	else:
		_status.text = ""


## Çantayı bir yuvaya göre süzer ("all": hepsi).
func set_filter(filter: String) -> void:
	_filter = filter if FILTERS.has(filter) else "all"
	if not _progress.is_empty():
		show_progress(_progress, _hero)


## Bir eşyayı seçer (sağdaki kart onu gösterir).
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
	_fill_hero()
	_fill_tabs()
	_fill_grid()
	_fill_materials()
	_fill_detail()


static func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


# --- 1. Kahraman sütunu ---


func _fill_hero() -> void:
	_clear(_hero_column)
	var hero_id := HeroCatalog.id_of(_hero)
	var ink := WindowSkin.color("ink")
	var soft := WindowSkin.color("ink_soft")

	# Ad ve seviye.
	var head := Ui.hbox(8)
	_hero_column.add_child(head)
	var names := Ui.vbox(0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(names)
	names.add_child(Ui.text(HeroCatalog.name_of(_hero), 24, ink, true))
	names.add_child(Ui.text("Seviye %d" % _hero_level(), Ui.TEXT_MIN, soft))
	# Güç, pencerenin başlık bandında durur.
	_clear(header)
	var power := _chip(ItemIcons.named("star"), "Güç " + Ui.number(PowerRules.hero_power(_progress, hero_id)), Ui.NIGHT)
	power.name = "Power"
	power.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(power)

	# Portre ve üç yuva.
	var middle := Ui.hbox(10)
	_hero_column.add_child(middle)
	var portrait := TextureRect.new()
	portrait.texture = Ui.portrait(hero_id + "_full")
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(portrait)
	var slots := Ui.vbox(8)
	slots.name = "Slots"
	middle.add_child(slots)
	var by_uid := _inventory_by_uid()
	var equipped := _equipped_uids(hero_id)
	for slot in GearRules.SLOTS:
		var item: Dictionary = by_uid.get(str(equipped.get(slot, "")), {})
		if not item.is_empty() and not GearRules.fits(item, slot, hero_id):
			item = {}
		slots.add_child(_slot_button(slot, item))

	# Takılı eşyaların toplam bonusu: ikon + yüzde, yalnızca sıfır olmayanlar.
	# Üç yuvada en fazla üç farklı özellik olur; tek satıra sığar.
	var stats := Ui.hbox(6)
	stats.name = "Stats"
	_hero_column.add_child(stats)
	var totals := GearRules.totals(GearRules.equipped_items(_progress, hero_id))
	var any := false
	for stat: String in GearRules.STATS:
		var value := float(totals.get(stat, 0.0))
		if value <= 0.0:
			continue
		any = true
		var chip := _chip(ItemIcons.for_stat(stat), stat_value_text(stat, value), Ui.NIGHT, true)
		chip.tooltip_text = STAT_WORDS.get(stat, stat)
		stats.add_child(chip)
	if not any:
		stats.add_child(Ui.text("Eşya takınca bonuslar burada görünür.", Ui.TEXT_MIN, soft))

	var filler := Control.new()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hero_column.add_child(filler)

	var buttons := Ui.hbox(8)
	_hero_column.add_child(buttons)
	var free := _free_skill_points()
	var skills := Ui.button("Yetenek", ButtonSkin.Role.NEUTRAL, 22)
	skills.name = "SkillsButton"
	skills.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	skills.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skills.pressed.connect(_open_skills)
	buttons.add_child(skills)
	if free > 0:
		# Harcanmamış puan: lobideki gibi köşede kırmızı sayı rozeti.
		var badge := Ui.panel(Ui.padded(Ui.box(Color("ff5a5a"), Ui.INK, 16.0, 3.0), 8, 0, 8, 1))
		badge.name = "SkillBadge"
		badge.custom_minimum_size = Vector2(32, 32)
		var count := Ui.text(str(free), 18, Color.WHITE, true)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.add_child(count)
		skills.add_child(badge)
		var place := func() -> void: badge.position = Vector2(skills.size.x - badge.size.x + 8.0, -10.0)
		skills.resized.connect(place)
		badge.resized.connect(place)
	var craft := Ui.button("Üret", ButtonSkin.Role.NEUTRAL, 22)
	craft.name = "CraftButton"
	craft.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	craft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft.pressed.connect(_open_craft)
	buttons.add_child(craft)


## Kahraman sütunundaki yuva: takılı eşyanın kutusu ya da soluk yuva ikonu.
## Dokununca takılı eşya seçilir; yuva boşsa çanta o yuvaya süzülür.
func _slot_button(slot: String, item: Dictionary) -> Control:
	var texture := ItemIcons.for_slot(slot) if item.is_empty() \
			else ItemIcons.for_template(str(item.get("template", "")))
	var uid := str(item.get("uid", ""))
	var button := _tile_button(texture, str(item.get("rarity", "")), SLOT_ICON, item.is_empty())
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


# --- 2. Çanta ---


func _fill_tabs() -> void:
	_clear(_tabs)
	for filter in FILTERS:
		var texture := ItemIcons.named("backpack") if filter == "all" else ItemIcons.for_slot(filter)
		var tab := Ui.button("", ButtonSkin.Role.PRIMARY if filter == _filter else ButtonSkin.Role.QUIET, 20)
		tab.name = "Tab_" + filter
		tab.tooltip_text = "Tümü" if filter == "all" else GearRules.SLOT_NAMES[filter]
		tab.icon = texture
		tab.expand_icon = true
		tab.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tab.custom_minimum_size = Vector2(Ui.TOUCH_MIN + 8, Ui.TOUCH_MIN)
		Ui.set_button_margins(tab, Vector4(22, 12, 22, 12 + ButtonSkin.DROP))
		tab.pressed.connect(set_filter.bind(filter))
		_tabs.add_child(tab)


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
				str(item.get("rarity", "")), GRID_ICON)
		button.name = "Item_" + uid
		button.tooltip_text = GearRules.display_name(item)
		_decorate(button, item, worn, uid == _selected)
		button.pressed.connect(select.bind(uid))
		_grid.add_child(button)
		shown += 1
	_bag_count.text = "%d / %d" % [total, GearRules.max_inventory()]
	if shown == 0:
		_grid.add_child(_empty_state(total == 0))


## Boş çanta: ortada soluk çanta resmi, kısa başlık ve nereden eşya geleceği.
## `bag_empty` false ise çantada eşya var ama seçili sekmede yok.
func _empty_state(bag_empty: bool) -> Control:
	var box := Ui.vbox(6)
	box.name = "Empty"
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.custom_minimum_size = Vector2(GRID_COLUMNS * GRID_ICON + (GRID_COLUMNS - 1) * GRID_GAP, 300.0)
	var picture := ItemIcons.small(ItemIcons.named("backpack"), 96.0)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	picture.modulate = Color(1.0, 1.0, 1.0, 0.55)
	box.add_child(picture)
	var title := Ui.text("Çanta boş" if bag_empty else "Bu sekmede eşya yok", 24,
			WindowSkin.color("ink"), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var note := Ui.text("Eşyalar boss sandıklarından düşer ya da Üret ile yapılır." if bag_empty
			else "Başka bir sekmeye bak ya da Üret ile yap.", Ui.TEXT_MIN, WindowSkin.color("ink_soft"))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 360.0
	note.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(note)
	return box


func _fill_materials() -> void:
	_clear(_materials)
	var materials := LootRules.materials_of(_progress)
	for id: String in LootRules.material_ids():
		var chip := _chip(ItemIcons.for_material(id), Ui.number(int(materials.get(id, 0))), Ui.NIGHT)
		chip.tooltip_text = LootRules.material_name(id)
		_materials.add_child(chip)
	if Backend.gold >= 0:
		var gold := _chip(ItemIcons.named("coin"), Ui.number(Backend.gold), Ui.NIGHT)
		gold.tooltip_text = "Altın"
		_materials.add_child(gold)


# --- 3. Seçili eşya ---


func _fill_detail() -> void:
	_clear(_detail)
	var ink := WindowSkin.color("ink")
	var soft := WindowSkin.color("ink_soft")
	var item: Dictionary = _inventory_by_uid().get(_selected, {})
	if item.is_empty():
		var hint := Ui.vbox(12)
		hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
		hint.alignment = BoxContainer.ALIGNMENT_CENTER
		_detail.add_child(hint)
		var bag := ItemIcons.tile(ItemIcons.named("backpack"), "", DETAIL_ICON, true)
		bag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		hint.add_child(bag)
		var label := Ui.text("Bir eşyaya dokun", 24, soft, true)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.add_child(label)
		return

	var rarity_id := str(item.get("rarity", ""))
	var rarity_info := GearRules.rarity(rarity_id)
	var stat := GearRules.stat_of(item)
	var slot := GearRules.slot_of(item)
	var worn := _is_equipped(_selected)

	# Kutu, ad, nadirlik ve seviye.
	var head := Ui.hbox(12)
	_detail.add_child(head)
	head.add_child(ItemIcons.tile(ItemIcons.for_template(str(item.get("template", ""))), rarity_id, DETAIL_ICON))
	var names := Ui.vbox(2)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(names)
	var title := Ui.text(str(GearRules.template(str(item.get("template", ""))).get("name", "?")), 24,
			WindowSkin.rarity_ink(rarity_id), true)
	title.name = "ItemName"
	title.add_theme_constant_override("line_spacing", -10)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	names.add_child(title)
	names.add_child(Ui.text(str(rarity_info.get("name", "")), Ui.TEXT_MIN, WindowSkin.rarity_ink(rarity_id)))
	names.add_child(Ui.text("Sv %d / %d" % [int(item.get("level", 1)), int(rarity_info.get("max_level", 1))],
			Ui.TEXT_MIN, soft))

	# Bonus, karşılaştırma ve yan etkiler; uzun açıklamalar kaydırılır ki
	# pencere ekrandan taşmasın.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail.add_child(scroll)
	var info := Ui.vbox(8)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(info)
	var stat_row := Ui.hbox(8)
	stat_row.name = "StatRow"
	info.add_child(stat_row)
	stat_row.add_child(ItemIcons.small(ItemIcons.for_stat(stat), 30))
	var value := Ui.text(bonus_text(item), Ui.TEXT_MIN, ink, true)
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stat_row.add_child(value)
	var compare := compare_text(item, _worn_in(slot))
	if compare != "":
		var delta := Ui.text(compare, 22, BETTER if compare.begins_with("▲") else WORSE)
		delta.name = "Compare"
		stat_row.add_child(delta)

	# Yan etkiler.
	for id in GearRules.item_perks(item):
		var perk := GearRules.perk(id)
		var row := Ui.vbox(0)
		row.add_child(Ui.text("✦ " + str(perk.get("name", id)), Ui.TEXT_MIN, WindowSkin.color("heading")))
		var desc := Ui.text(str(perk.get("desc", "")), Ui.TEXT_MIN, soft, false, true)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(desc)
		info.add_child(row)

	# Yükseltme maliyeti: altın ve malzeme ikonları.
	# Krallık: Demirci altın maliyetini düşürür (kayıtta krallık yoksa etkisiz).
	var cost := KingdomRules.discounted(EconomyRules.upgrade_cost(item), KingdomRules.effect(
			KingdomRules.state_of(_progress, int(Time.get_unix_time_from_system())), "upgrade_discount"))
	var materials := LootRules.materials_of(_progress)
	var cost_row := Ui.hbox(10)
	cost_row.name = "UpgradeCost"
	_detail.add_child(cost_row)
	if cost.is_empty():
		cost_row.add_child(Ui.text("En yüksek seviyede", Ui.TEXT_MIN, soft))
	else:
		cost_row.add_child(Ui.icon_rect("arrow_up", 24, BETTER))
		cost_row.add_child(_cost_chip(ItemIcons.named("coin"), int(cost.get("gold", 0)), Backend.gold))
		var needed: Dictionary = cost.get("materials", {})
		for id: String in needed:
			cost_row.add_child(_cost_chip(ItemIcons.for_material(id), int(needed[id]), int(materials.get(id, 0))))

	var actions := Ui.hbox(8)
	_detail.add_child(actions)
	var upgrade := Ui.button("Yükselt", ButtonSkin.Role.NEUTRAL, 22)
	upgrade.name = "UpgradeButton"
	upgrade.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	upgrade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upgrade.disabled = not EconomyRules.can_afford(cost, Backend.gold, materials)
	upgrade.pressed.connect(func() -> void: _run("upgrade_item", {"uid": _selected}))
	actions.add_child(upgrade)
	var armed := _salvage_armed == _selected
	var salvage := Ui.button("Emin misin?" if armed else "Erit", ButtonSkin.Role.DANGER, 22)
	salvage.name = "SalvageButton"
	salvage.custom_minimum_size = Vector2(170 if armed else 110, Ui.TOUCH_MIN)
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

	var equip := Ui.button("Çıkar" if worn else "Tak",
			ButtonSkin.Role.QUIET if worn else ButtonSkin.Role.PRIMARY, 26)
	equip.name = "EquipButton"
	equip.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	var equip_uid := "" if worn else _selected
	equip.pressed.connect(func() -> void: _equip(slot, equip_uid))
	_detail.add_child(equip)


# --- Ortak parçalar ---


## Dokunulabilir eşya kutusu (çanta ızgarası ve kahraman yuvaları).
func _tile_button(texture: Texture2D, rarity_id: String, side: float, faded: bool = false) -> Button:
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(side, side)
	# Kaydırılan ızgarada sürükleme kaydırmaya da ulaşsın.
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var tile := ItemIcons.tile(texture, rarity_id, side, faded)
	tile.set_anchors_preset(Control.PRESET_FULL_RECT)
	button.add_child(tile)
	PressFeel.attach(button)
	return button


## Kutunun köşe işaretleri: takılıysa yeşil tik, seviye, yan etki yıldızları
## ve seçiliyse kalın halka.
func _decorate(button: Button, item: Dictionary, worn: bool, selected: bool) -> void:
	var side := button.custom_minimum_size.x
	var perks := GearRules.item_perks(item).size()
	if perks > 0:
		for i in perks:
			var star := ItemIcons.small(ItemIcons.named("star"), 20)
			star.name = "Perk%d" % i
			star.position = Vector2(side - 25 - 17 * i, 4)
			star.size = Vector2(20, 20)
			button.add_child(star)
	var level := Ui.panel(Ui.padded(Ui.box(Ui.NIGHT, Ui.INK, 10.0, 2.0), 6, 0, 6, 0))
	level.add_child(Ui.text(str(int(item.get("level", 1))), Ui.TEXT_MIN, CHIP_TEXT, true))
	level.position = Vector2(side - 32, side - 30)
	level.name = "Level"
	button.add_child(level)
	if worn:
		var mark := Ui.panel(Ui.padded(Ui.box(Color("3fa35a"), Ui.INK, 14.0, 2.0), 3, 3, 3, 3))
		mark.name = "Worn"
		mark.add_child(Ui.icon_rect("check", 18, Color.WHITE))
		mark.position = Vector2(3, 3)
		button.add_child(mark)
	if selected:
		var ring := Panel.new()
		ring.name = "Ring"
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := Ui.box(Color(0, 0, 0, 0), WindowSkin.color("heading"), button.custom_minimum_size.x * 0.24, 5.0)
		style.expand_margin_left = 5
		style.expand_margin_top = 5
		style.expand_margin_right = 5
		style.expand_margin_bottom = 5
		ring.add_theme_stylebox_override("panel", style)
		ring.set_anchors_preset(Control.PRESET_FULL_RECT)
		button.add_child(ring)


## Koyu çip: ikon + yazı (güç, toplam bonus, malzeme).
## `compact`: kahraman sütunundaki küçük bonus çipi.
func _chip(texture: Texture2D, label: String, fill: Color, compact: bool = false) -> PanelContainer:
	var chip := Ui.panel(Ui.padded(Ui.box(Color(fill, 1.0), Ui.INK, 16.0, 3.0),
			6 if compact else 8, 2, 10 if compact else 12, 2))
	chip.mouse_filter = Control.MOUSE_FILTER_PASS
	var row := Ui.hbox(4 if compact else 6)
	chip.add_child(row)
	row.add_child(ItemIcons.small(texture, 26.0 if compact else MATERIAL_ICON) if texture != null else Control.new())
	var text := Ui.text(label, Ui.TEXT_MIN if compact else 22, CHIP_TEXT, true)
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(text)
	return chip


## Maliyet çipi: ikon + gereken adet; yetmiyorsa adet kırmızı.
func _cost_chip(texture: Texture2D, needed: int, have: int) -> Control:
	var row := Ui.hbox(4)
	row.add_child(ItemIcons.small(texture, 28))
	var label := Ui.text(Ui.number(needed), Ui.TEXT_MIN, WindowSkin.color("ink") if have >= needed else WORSE, true)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return row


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


## Yetenek dalları penceresi: her dala puan ver ya da geri al, sonra kaydet.
## Geri almak ücretsizdir. Doğrulamayı backend yapar.
func _open_skills() -> void:
	_skill_draft = SkillRules.allocation(_progress, HeroCatalog.id_of(_hero))
	_fill_skills()
	_skill_modal.open()


func _fill_skills() -> void:
	for child in _skill_list.get_children():
		_skill_list.remove_child(child)
		child.queue_free()
	var hero_id := HeroCatalog.id_of(_hero)
	var total := ProgressionRules.skill_points(_hero_level())
	var left := total - SkillRules.spent(_skill_draft)
	var skill := SkillStats.for_hero(_hero)
	var head := Ui.text("%s  ·  Kalan puan %d / %d" % [skill.name, left, total], 24, Ui.GOLD)
	_skill_list.add_child(head)
	for entry in SkillRules.branches(hero_id):
		var id := str(entry["id"])
		var points := int(_skill_draft.get(id, 0))
		var row := Ui.hbox(12)
		var column := Ui.vbox(2)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_child(Ui.text("%s   %s" % [entry.get("name", id),
				"●".repeat(points) + "○".repeat(SkillRules.max_points() - points)], 24, Ui.CREAM))
		var desc := Ui.text(str(entry.get("desc", "")), Ui.TEXT_MIN, Ui.MUTED)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(desc)
		row.add_child(column)
		var minus := Ui.button("−", ButtonSkin.Role.QUIET, 26)
		minus.custom_minimum_size = Vector2(Ui.TOUCH_MIN, Ui.TOUCH_MIN)
		minus.disabled = points <= 0
		minus.pressed.connect(func() -> void: _change_skill(id, -1))
		row.add_child(minus)
		var plus := Ui.button("+", ButtonSkin.Role.NEUTRAL, 26)
		plus.name = "Plus_" + id
		plus.custom_minimum_size = Vector2(Ui.TOUCH_MIN, Ui.TOUCH_MIN)
		plus.disabled = left <= 0 or points >= SkillRules.max_points()
		plus.pressed.connect(func() -> void: _change_skill(id, 1))
		row.add_child(plus)
		_skill_list.add_child(row)
	if total == 0:
		_skill_list.add_child(Ui.text("İlk yetenek puanı 2. seviyede açılır.", Ui.TEXT_MIN, Ui.MUTED))
	var buttons := Ui.hbox(12)
	buttons.alignment = BoxContainer.ALIGNMENT_END
	var reset := Ui.button("Sıfırla", ButtonSkin.Role.QUIET, 22)
	reset.custom_minimum_size = Vector2(150, Ui.TOUCH_MIN)
	reset.disabled = SkillRules.spent(_skill_draft) == 0
	reset.pressed.connect(func() -> void:
		_skill_draft = {}
		_fill_skills())
	buttons.add_child(reset)
	var save := Ui.button("Kaydet", ButtonSkin.Role.PRIMARY, 22)
	save.name = "SaveSkills"
	save.custom_minimum_size = Vector2(150, Ui.TOUCH_MIN)
	save.disabled = _skill_draft == SkillRules.allocation(_progress, hero_id)
	save.pressed.connect(func() -> void:
		_skill_modal.close()
		_run("set_skills", {"hero": hero_id, "skills": _skill_draft.duplicate()}))
	buttons.add_child(save)
	_skill_list.add_child(buttons)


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


## Üretim penceresi: bu kahramana uyan her şablon için üretilebilen nadirlikler.
## Düğmede maliyetin altını yazar; malzemesi yetmeyen düğme kapalıdır.
func _open_craft() -> void:
	_clear(_craft_list)
	var hero_id := HeroCatalog.id_of(_hero)
	var materials := LootRules.materials_of(_progress)
	for tpl: Dictionary in GameData.table("items").get("templates", []):
		var owner := str(tpl.get("hero", ""))
		if owner != "" and owner != hero_id:
			continue
		var template_id := str(tpl["id"])
		var row := Ui.hbox(10)
		row.add_child(ItemIcons.tile(ItemIcons.for_template(template_id), "common", 72))
		var names := Ui.vbox(0)
		names.custom_minimum_size = Vector2(250, 0)
		names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		names.add_child(Ui.text(str(tpl["name"]), 22, WindowSkin.color("ink"), true))
		var stat_line := Ui.hbox(6)
		stat_line.add_child(ItemIcons.small(ItemIcons.for_stat(str(tpl.get("stat", ""))), 24))
		stat_line.add_child(Ui.text(STAT_WORDS.get(str(tpl.get("stat", "")), ""), Ui.TEXT_MIN,
				WindowSkin.color("ink_soft")))
		stat_line.add_child(ItemIcons.small(ItemIcons.for_material(EconomyRules.material_of(template_id)), 24))
		names.add_child(stat_line)
		row.add_child(names)
		for rarity_id in EconomyRules.craft_rarities():
			var cost := EconomyRules.craft_cost(template_id, rarity_id)
			var button := Ui.button("%s\n%s altın" % [GearRules.rarity(rarity_id).get("name", rarity_id),
					Ui.number(int(cost.get("gold", 0)))], ButtonSkin.Role.NEUTRAL, 20)
			button.name = "Craft_%s_%s" % [template_id, rarity_id]
			button.tooltip_text = EconomyRules.describe(cost)
			button.custom_minimum_size = Vector2(150, Ui.TOUCH_MIN)
			button.disabled = not EconomyRules.can_afford(cost, Backend.gold, materials)
			var payload := {"template": template_id, "rarity": rarity_id}
			button.pressed.connect(func() -> void:
				_craft_modal.close()
				_run("craft_item", payload))
			row.add_child(button)
		_craft_list.add_child(row)
	var costs: Array[String] = []
	for rarity_id in EconomyRules.craft_rarities():
		costs.append("%s: %s" % [GearRules.rarity(rarity_id).get("name", ""),
			EconomyRules.describe(EconomyRules.craft_cost("kilic_diken", rarity_id)).replace("Diken Lifi", "şablon malzemesi")])
	var note := Ui.text("\n".join(costs), Ui.TEXT_MIN, WindowSkin.color("ink_soft"))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_craft_list.add_child(note)
	_craft_modal.open()


func _run(rpc_name: String, payload: Dictionary) -> void:
	if _busy:
		return
	_busy = true
	_status.text = ""
	var error := await Backend.economy(rpc_name, payload)
	_busy = false
	if error != "":
		_status.text = "Yapılamadı: " + error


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
	_status.text = ""
	var error := await Backend.equip(HeroCatalog.id_of(_hero), slot, uid)
	_busy = false
	if error != "":
		_status.text = "Takılamadı: " + error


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
