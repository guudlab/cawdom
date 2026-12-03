class_name GearModal
extends UiModal
## Ekipman penceresi: seçili kahramanın üç yuvası (Silah, Zırh, Tılsım), çantadaki
## uygun eşyalar ve malzemeler. Eşya takma isteği backend'e gider; eşyanın
## oyuncuya ait olduğunu ve yuvaya uyduğunu backend doğrular. Bonusları oyun
## sunucusu odaya girişte kendisi okur, bu pencere yalnızca gösterir.
##
## Backend'e bağlı değilken (tek başına deneme, hosting yok) bunu açıkça söyler.

## Çantadaki eşya listesinin en fazla yüksekliği (sonrası kaydırılır).
const LIST_HEIGHT: float = 150.0
## Yuva kartındaki eşya ikonunun kutusu.
const SLOT_ICON: float = 84.0
## Çanta satırındaki eşya ikonunun kutusu.
const ROW_ICON: float = 64.0
## Malzeme ve altın satırındaki ikon.
const MATERIAL_ICON: float = 38.0

var _hero: int = 0
var _progress: Dictionary = {}
var _header: Label
var _slots_row: HBoxContainer
var _list: VBoxContainer
var _materials: HBoxContainer
var _status: Label
var _busy: bool = false
## Seçili eşyanın kimliği; altındaki işlem satırı bu eşya için.
var _selected: String = ""
var _detail: HBoxContainer
var _craft_modal: UiModal
var _craft_list: VBoxContainer
var _skill_modal: UiModal
var _skill_list: VBoxContainer
## Yetenek penceresinde kaydedilmemiş dağılım ({dal: puan}).
var _skill_draft: Dictionary = {}


func _init() -> void:
	super._init("Ekipman", 1040.0)
	name = "GearModal"
	# Üst satır: solda kahraman ve seviye, sağda malzemeler ve altın.
	var top_row := Ui.hbox(16)
	content.add_child(top_row)
	_header = Ui.text("", 24, Ui.GOLD)
	_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_row.add_child(_header)
	_materials = Ui.hbox(16)
	_materials.name = "Materials"
	top_row.add_child(_materials)
	_slots_row = Ui.hbox(16)
	content.add_child(_slots_row)
	content.add_child(Ui.text("Çanta", 21, Ui.GOLD))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	_list = Ui.vbox(6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_detail = Ui.hbox(12)
	content.add_child(_detail)
	_status = Ui.text("", Ui.TEXT_MIN, Color("ff8d7d"))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(_status)


func _ready() -> void:
	Backend.progress_changed.connect(func(progress: Dictionary) -> void:
		if visible:
			show_progress(progress, _hero))
	_craft_modal = UiModal.new("Eşya üret", 900.0)
	_craft_modal.name = "CraftModal"
	add_sibling.call_deferred(_craft_modal)
	_craft_list = Ui.vbox(10)
	_craft_modal.content.add_child(_craft_list)
	_skill_modal = UiModal.new("Yetenekler", 940.0)
	_skill_modal.name = "SkillModal"
	add_sibling.call_deferred(_skill_modal)
	_skill_list = Ui.vbox(10)
	_skill_modal.content.add_child(_skill_list)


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
	_header.text = "%s  ·  Seviye %d  ·  Güç %d" % [HeroCatalog.name_of(hero), level,
			PowerRules.hero_power(progress, hero_id)]
	if Backend.test_mode():
		# PLACEHOLDER (TEST MODU): kayıt bu cihazda (bkz. TestSave), hileye açık.
		_header.text += "  ·  Test modu"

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
	if not _inventory_by_uid().has(_selected):
		_selected = ""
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

	# Malzemeler ve altın: ikon + adet.
	for child in _materials.get_children():
		_materials.remove_child(child)
		child.queue_free()
	var materials := LootRules.materials_of(progress)
	for id: String in LootRules.material_ids():
		_materials.add_child(_count_chip(ItemIcons.for_material(id), int(materials.get(id, 0)),
				LootRules.material_name(id)))
	if Backend.gold >= 0:
		_materials.add_child(_count_chip(ItemIcons.named("coin"), Backend.gold, "Altın"))
	_fill_detail()


## İkon ve adet (ör. kristal 12). Adı, uzun basınca ipucu olarak görünür.
func _count_chip(texture: Texture2D, count: int, title: String) -> Control:
	var chip := Ui.hbox(6)
	chip.tooltip_text = title
	chip.mouse_filter = Control.MOUSE_FILTER_PASS
	chip.add_child(ItemIcons.small(texture, MATERIAL_ICON))
	var label := Ui.text(Ui.number(count), 22, Ui.CREAM, true)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_child(label)
	return chip


func _slot_card(slot: String, item: Dictionary) -> Control:
	var panel := Ui.panel(Ui.padded(Ui.box(Color(Ui.NAVY, 0.6), Color(Ui.CREAM, 0.15), 22.0), 12, 10, 14, 10))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var card := Ui.hbox(12)
	panel.add_child(card)
	var rarity := str(item.get("rarity", ""))
	var texture := ItemIcons.for_slot(slot) if item.is_empty() \
			else ItemIcons.for_template(str(item.get("template", "")))
	card.add_child(ItemIcons.tile(texture, rarity, SLOT_ICON, item.is_empty()))
	var column := Ui.vbox(2)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(column)
	column.add_child(Ui.text(GearRules.SLOT_NAMES[slot], Ui.TEXT_MIN, Ui.MUTED))
	if item.is_empty():
		column.add_child(Ui.text("Boş", 24, Ui.MUTED))
		column.add_child(Ui.text(" ", Ui.TEXT_MIN))
	else:
		var name_label := Ui.text(GearRules.display_name(item), 24, WindowSkin.rarity_ink(rarity))
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(name_label)
		column.add_child(Ui.text(bonus_text(item), Ui.TEXT_MIN, Ui.CREAM))
		var perks := perk_names(item)
		if perks != "":
			var perk_label := Ui.text("✦ " + perks, Ui.TEXT_MIN, Ui.GOLD)
			perk_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			column.add_child(perk_label)
	return panel


func _item_row(item: Dictionary, slot: String, worn: bool) -> Control:
	var uid := str(item.get("uid", ""))
	var rarity := str(item.get("rarity", ""))
	# Satır bir kart; seçili eşyanın kartı vurgulu çerçeve taşır.
	var card_style := WindowSkin.card_box(18.0)
	if uid == _selected:
		card_style.border_color = WindowSkin.color("heading")
		card_style.set_border_width_all(4)
	var card := Ui.panel(Ui.padded(card_style, 8, 6, 10, 6))
	var row := Ui.hbox(14)
	card.add_child(row)
	row.add_child(ItemIcons.tile(ItemIcons.for_template(str(item.get("template", ""))), rarity, ROW_ICON))
	# Ada dokununca eşya seçilir; yükseltme ve eritme seçili eşya için aşağıda.
	var pick := Button.new()
	pick.flat = true
	pick.focus_mode = Control.FOCUS_NONE
	pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
	pick.text = ("▶ " if uid == _selected else "") + GearRules.display_name(item)
	pick.add_theme_font_size_override("font_size", 24)
	var color := WindowSkin.rarity_ink(rarity)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		pick.add_theme_color_override(state, color)
	pick.custom_minimum_size = Vector2(0, Ui.TOUCH_MIN)
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.pressed.connect(func() -> void:
		_selected = uid
		show_progress(_progress, _hero))
	row.add_child(pick)
	var marks := " ✦".repeat(GearRules.item_perks(item).size())
	var stats := Ui.text("Sv %d   %s%s" % [int(item.get("level", 1)), bonus_text(item), marks], Ui.TEXT_MIN, Ui.MUTED)
	stats.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(stats)
	var button := Ui.button("Çıkar" if worn else "Tak",
			ButtonSkin.Role.QUIET if worn else ButtonSkin.Role.POSITIVE, 22)
	button.custom_minimum_size = Vector2(150, Ui.TOUCH_MIN)
	var equip_uid := "" if worn else uid
	button.pressed.connect(func() -> void: _equip(slot, equip_uid))
	row.add_child(button)
	return card


## Seçili eşyanın yükseltme ve eritme düğmeleri ile üretim düğmesi.
func _fill_detail() -> void:
	for child in _detail.get_children():
		_detail.remove_child(child)
		child.queue_free()
	var item: Dictionary = _inventory_by_uid().get(_selected, {})
	var materials := LootRules.materials_of(_progress)
	var info := Ui.text("Yükseltmek ya da eritmek için bir eşya seç." if item.is_empty() else "",
			Ui.TEXT_MIN, Ui.MUTED)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_child(info)
	if not item.is_empty():
		var cost := EconomyRules.upgrade_cost(item)
		info.text = "Yükselt: " + (EconomyRules.describe(cost) if not cost.is_empty() else "en yüksek seviyede") \
				+ "\nErit: +" + EconomyRules.describe(EconomyRules.salvage_value(item))
		for id in GearRules.item_perks(item):
			var perk := GearRules.perk(id)
			info.text += "\n✦ %s: %s" % [perk.get("name", id), perk.get("desc", "")]
		var upgrade := Ui.button("Yükselt", ButtonSkin.Role.POSITIVE, 22)
		upgrade.custom_minimum_size = Vector2(160, Ui.TOUCH_MIN)
		upgrade.disabled = not EconomyRules.can_afford(cost, Backend.gold, materials)
		upgrade.pressed.connect(func() -> void: _run("upgrade_item", {"uid": _selected}))
		_detail.add_child(upgrade)
		var salvage := Ui.button("Erit", ButtonSkin.Role.DANGER, 22)
		salvage.custom_minimum_size = Vector2(130, Ui.TOUCH_MIN)
		salvage.disabled = _is_equipped(_selected)
		salvage.pressed.connect(func() -> void: _run("salvage_item", {"uid": _selected}))
		_detail.add_child(salvage)
	var craft := Ui.button("Üret", ButtonSkin.Role.NEUTRAL, 22)
	craft.custom_minimum_size = Vector2(130, Ui.TOUCH_MIN)
	craft.pressed.connect(_open_craft)
	_detail.add_child(craft)
	var free := _free_skill_points()
	var skills := Ui.button("Yetenek" + (" (%d)" % free if free > 0 else ""),
			ButtonSkin.Role.POSITIVE if free > 0 else ButtonSkin.Role.NEUTRAL, 22)
	skills.name = "SkillsButton"
	skills.custom_minimum_size = Vector2(170, Ui.TOUCH_MIN)
	skills.pressed.connect(_open_skills)
	_detail.add_child(skills)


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
		var plus := Ui.button("+", ButtonSkin.Role.POSITIVE, 26)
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
	var save := Ui.button("Kaydet", ButtonSkin.Role.POSITIVE, 22)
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
func _open_craft() -> void:
	for child in _craft_list.get_children():
		_craft_list.remove_child(child)
		child.queue_free()
	var hero_id := HeroCatalog.id_of(_hero)
	var materials := LootRules.materials_of(_progress)
	for tpl: Dictionary in GameData.table("items").get("templates", []):
		var owner := str(tpl.get("hero", ""))
		if owner != "" and owner != hero_id:
			continue
		var row := Ui.hbox(10)
		row.add_child(ItemIcons.tile(ItemIcons.for_template(str(tpl["id"])), "common", ROW_ICON))
		var label := Ui.text("%s (%s)" % [tpl["name"], GearRules.SLOT_NAMES.get(tpl["slot"], "")], 22)
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		label.custom_minimum_size = Vector2(220, 0)
		row.add_child(label)
		for rarity_id in EconomyRules.craft_rarities():
			var cost := EconomyRules.craft_cost(str(tpl["id"]), rarity_id)
			var button := Ui.button(str(GearRules.rarity(rarity_id).get("name", rarity_id)),
					ButtonSkin.Role.NEUTRAL, 20)
			button.tooltip_text = EconomyRules.describe(cost)
			button.custom_minimum_size = Vector2(160, Ui.TOUCH_MIN)
			button.disabled = not EconomyRules.can_afford(cost, Backend.gold, materials)
			var payload := {"template": str(tpl["id"]), "rarity": rarity_id}
			button.pressed.connect(func() -> void:
				_craft_modal.close()
				_run("craft_item", payload))
			row.add_child(button)
		_craft_list.add_child(row)
	var costs: Array[String] = []
	for rarity_id in EconomyRules.craft_rarities():
		costs.append("%s: %s" % [GearRules.rarity(rarity_id).get("name", ""),
			EconomyRules.describe(EconomyRules.craft_cost("kilic_diken", rarity_id)).replace("Diken Lifi", "şablon malzemesi")])
	var note := Ui.text("\n".join(costs), Ui.TEXT_MIN, Ui.MUTED)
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
