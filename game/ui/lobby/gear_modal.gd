class_name GearModal
extends UiModal
## Ekipman penceresi: seçili kahramanın üç yuvası (Silah, Zırh, Tılsım), çantadaki
## uygun eşyalar ve malzemeler. Eşya takma isteği backend'e gider; eşyanın
## oyuncuya ait olduğunu ve yuvaya uyduğunu backend doğrular. Bonusları oyun
## sunucusu odaya girişte kendisi okur, bu pencere yalnızca gösterir.
##
## Backend'e bağlı değilken (tek başına deneme, hosting yok) bunu açıkça söyler.

## Çantadaki eşya listesinin en fazla yüksekliği (sonrası kaydırılır).
const LIST_HEIGHT: float = 200.0

var _hero: int = 0
var _progress: Dictionary = {}
var _header: Label
var _slots_row: HBoxContainer
var _list: VBoxContainer
var _materials: Label
var _status: Label
var _busy: bool = false


func _init() -> void:
	super._init("Ekipman", 1000.0)
	name = "GearModal"
	_header = Ui.text("", 24, Ui.GOLD)
	content.add_child(_header)
	_slots_row = Ui.hbox(16)
	content.add_child(_slots_row)
	content.add_child(Ui.text("Çanta", 21, Ui.GOLD))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	_list = Ui.vbox(8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_materials = Ui.text("", Ui.TEXT_MIN, Ui.MUTED)
	_materials.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_materials)
	_status = Ui.text("", Ui.TEXT_MIN, Color("ff8d7d"))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_status)


func _ready() -> void:
	Backend.progress_changed.connect(func(progress: Dictionary) -> void:
		if visible:
			show_progress(progress, _hero))


## Pencereyi açar ve kaydı backend'den yeniler.
func open_for(hero: int) -> void:
	_hero = hero
	show_progress(Backend.progress, hero)
	open()
	_status.text = "Yükleniyor..."
	if not await Backend.refresh_progress():
		_status.text = "Ekipman hesabına kayıtlı. Şu an backend'e bağlı değilsin; " \
				+ "sunucu barındırma (hosting) gelince burada görünecek."
	else:
		_status.text = ""


## Kaydı gösterir (testlerde ve ekran görüntülerinde doğrudan çağrılır).
func show_progress(progress: Dictionary, hero: int) -> void:
	_progress = progress
	_hero = hero
	var hero_id := HeroCatalog.id_of(hero)
	var level := ProgressionRules.level_for_xp(LootRules.hero_xp(progress, hero_id))
	_header.text = "%s  ·  Seviye %d" % [HeroCatalog.name_of(hero), level]

	var equipped := _equipped_uids(hero_id)
	for child in _slots_row.get_children():
		_slots_row.remove_child(child)
		child.queue_free()
	var by_uid := _inventory_by_uid()
	for slot in GearRules.SLOTS:
		var item: Dictionary = by_uid.get(str(equipped.get(slot, "")), {})
		if not item.is_empty() and not GearRules.fits(item, slot, hero_id):
			item = {}
		_slots_row.add_child(_slot_card(slot, item))

	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var shown := 0
	for item: Dictionary in _sorted_inventory():
		var slot := str(GearRules.template(str(item.get("template", ""))).get("slot", ""))
		if not GearRules.fits(item, slot, hero_id):
			continue
		var worn := str(equipped.get(slot, "")) == str(item.get("uid", ""))
		_list.add_child(_item_row(item, slot, worn))
		shown += 1
	if shown == 0:
		_list.add_child(Ui.text("Bu kahramana uyan eşya yok. Boss sandıklarından eşya düşer.",
				Ui.TEXT_MIN, Ui.MUTED))

	var parts: Array[String] = []
	var materials := LootRules.materials_of(progress)
	for id: String in LootRules.material_ids():
		parts.append("%s %d" % [LootRules.material_name(id), int(materials.get(id, 0))])
	_materials.text = "Malzemeler:  " + "   ·   ".join(parts)


func _slot_card(slot: String, item: Dictionary) -> Control:
	var panel := Ui.panel(Ui.padded(Ui.box(Color(Ui.NAVY, 0.6), Color(Ui.CREAM, 0.15), 22.0), 14, 10, 14, 12))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := Ui.vbox(4)
	panel.add_child(column)
	column.add_child(Ui.text(GearRules.SLOT_NAMES[slot], Ui.TEXT_MIN, Ui.MUTED))
	if item.is_empty():
		column.add_child(Ui.text("Boş", 24, Ui.MUTED))
		column.add_child(Ui.text(" ", Ui.TEXT_MIN))
	else:
		var name_label := Ui.text(GearRules.display_name(item), 24,
				ResultsScreen.rarity_color(str(item.get("rarity", ""))))
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(name_label)
		column.add_child(Ui.text(bonus_text(item), Ui.TEXT_MIN, Ui.CREAM))
	return panel


func _item_row(item: Dictionary, slot: String, worn: bool) -> Control:
	var row := Ui.hbox(14)
	var name_label := Ui.text(GearRules.display_name(item), 24,
			ResultsScreen.rarity_color(str(item.get("rarity", ""))))
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	row.add_child(Ui.text("Sv %d   %s" % [int(item.get("level", 1)), bonus_text(item)], Ui.TEXT_MIN, Ui.MUTED))
	var button := Ui.button("Çıkar" if worn else "Tak",
			ButtonSkin.Role.QUIET if worn else ButtonSkin.Role.POSITIVE, 22)
	button.custom_minimum_size = Vector2(150, Ui.TOUCH_MIN)
	var uid := "" if worn else str(item.get("uid", ""))
	button.pressed.connect(func() -> void: _equip(slot, uid))
	row.add_child(button)
	return row


## Eşyanın bonusunu okunur yazar: "+%11 hasar" (Türkçede yüzde işareti önce).
static func bonus_text(item: Dictionary) -> String:
	var stat := str(GearRules.template(str(item.get("template", ""))).get("stat", ""))
	var words := {"damage": "hasar", "health": "can", "skill_cooldown": "özel güç bekleme"}
	var sign := "-" if stat == "skill_cooldown" else "+"
	return "%s%%%d %s" % [sign, int(round(GearRules.bonus(item) * 100.0)), words.get(stat, stat)]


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
