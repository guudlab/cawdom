class_name TowerModal
extends UiModal
## Karga Kulesi penceresi: solda kat sütunu (geçilenler yeşil, sıradaki turuncu,
## boss katları kırmızı), ortada haftanın iki kuralı ve sandık bilgisi, "Tırman"
## (tek başına) ve "Takımla" (oda kurar) düğmeleri, sağda rekorlar ve alınacak
## kat sandıkları. Kayıt TestSave'dedir (bkz. TowerRules).
##
## PLACEHOLDER: Arkadaş sıralaması sunucu (hosting) gelince açılır; şimdilik
## yalnızca bu cihazdaki rekor gösterilir.

signal chest_opened(title: String, chest_id: String, cards: Array)
## Tek başına koşu (Session.tower_start ayarlı).
signal climb_requested()
## Takımla koşu: kule odası kurulur.
signal team_requested()

const WIDTH: float = 1240.0
const FLOOR_SIZE: Vector2 = Vector2(290, 52)
## Sütunda gösterilen kat sayısı (sıradakinin 5 üstünden 2 altına).
const FLOORS_SHOWN: int = 8
const GREEN: Color = Color("5fcf6a")
const ORANGE: Color = Color("ffb629")
const RED: Color = Color("f2605a")
const LOCKED: Color = Color("a59fbe")

var _state: Dictionary = {}
var _busy: bool = false
var _floors: VBoxContainer
var _rules: VBoxContainer
var _records: VBoxContainer
var _chests: VBoxContainer
var _footer: Label
var _start_note: Label
var _status: Label
var _climb: Button


func _init() -> void:
	super._init("Karga Kulesi", WIDTH, "tower")
	name = "TowerModal"
	var row := Ui.hbox(22)
	content.add_child(row)

	var column_box := Ui.panel(Ui.padded(Ui.box(Color("f1e6cd"), Color("e0cfa6"), 22.0, 3.0), 12, 12, 12, 12))
	row.add_child(column_box)
	_floors = Ui.vbox(10)
	_floors.name = "Floors"
	column_box.add_child(_floors)

	var middle := Ui.vbox(12)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(middle)
	var heading := Ui.text("BU HAFTANIN KURALLARI", 20, Ui.GOLD, true)
	Ui.outline(heading, 5)
	middle.add_child(heading)
	_rules = Ui.vbox(10)
	_rules.name = "Rules"
	middle.add_child(_rules)
	var buttons := Ui.hbox(14)
	middle.add_child(buttons)
	_climb = Ui.button("Tırman", ButtonSkin.Role.PRIMARY, 34)
	_climb.name = "Climb"
	_climb.custom_minimum_size = Vector2(0, 84)
	_climb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_climb.pressed.connect(_on_climb)
	buttons.add_child(_climb)
	var team := Ui.button("Takımla", ButtonSkin.Role.NEUTRAL, 26)
	team.name = "Team"
	team.custom_minimum_size = Vector2(170, 84)
	team.pressed.connect(_on_team)
	buttons.add_child(team)
	_start_note = _note("")
	middle.add_child(_start_note)
	_footer = _note("")
	middle.add_child(_footer)

	var side := Ui.panel(Ui.padded(Ui.cream_card(22.0), 18, 14, 18, 14))
	side.custom_minimum_size = Vector2(320, 0)
	row.add_child(side)
	var side_column := Ui.vbox(10)
	side.add_child(side_column)
	side_column.add_child(Ui.text("Rekorların", 26, Ui.INK, true))
	_records = Ui.vbox(6)
	side_column.add_child(_records)
	side_column.add_child(Ui.text("Kat sandıkları", 22, Ui.INK, true))
	_chests = Ui.vbox(6)
	_chests.name = "TowerChests"
	side_column.add_child(_chests)
	_status = Ui.text("", 17, Color("b8413a"), true)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side_column.add_child(_status)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_column.add_child(spacer)
	var friends := Ui.text("Arkadaş sıralaması sunucu gelince açılır; şimdilik yalnızca kendi rekorun görünür.",
			16, Color("7a6a9a"), true)
	friends.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side_column.add_child(friends)

	Backend.progress_changed.connect(func(progress: Dictionary) -> void:
		if is_open():
			show_progress(progress))


func open() -> void:
	_status.text = ""
	show_progress(Backend.progress)
	super.open()


func _process(delta: float) -> void:
	super._process(delta)
	if is_open() and Engine.get_process_frames() % 30 == 0:
		_update_footer()


## Kaydı gösterir. `today` testler için (boşsa bugün).
func show_progress(progress: Dictionary, today: String = "") -> void:
	if today == "":
		today = LootRules.today_utc()
	_state = TowerRules.state_of(progress, today)
	var best := int(_state["best"])
	var start := TowerRules.start_floor(best)
	Session.tower_start = start
	_rebuild_floors(best)
	_rebuild_rules(QuestRules.week_of(today))
	_rebuild_records(best)
	_start_note.text = "Bu koşu %s başlar  ·  Lütuflar kule boyunca birikir" % TowerRules.from_floor(start)
	_update_footer()


func _update_footer() -> void:
	_footer.text = "Kule her pazartesi sıfırlanır  ·  Kalan: %s" % QuestRules.countdown(
			QuestRules.seconds_to_weekly_reset(int(Time.get_unix_time_from_system())))


func _rebuild_floors(best: int) -> void:
	for child in _floors.get_children():
		child.queue_free()
	var next := best + 1
	var top := maxi(next + FLOORS_SHOWN - 3, FLOORS_SHOWN)
	var claimable := TowerRules.claimable(_state)
	for floor_number in range(top, top - FLOORS_SHOWN, -1):
		_floors.add_child(_floor_row(floor_number, next, claimable.has(floor_number)))


func _floor_row(floor_number: int, next: int, has_chest: bool) -> Control:
	var boss := TowerRules.is_boss_floor(floor_number)
	var cleared := floor_number < next
	var fill := LOCKED
	var icon := "lock"
	var label := "Kat %d" % floor_number
	if cleared:
		fill = GREEN
		icon = "check"
	elif floor_number == next:
		fill = ORANGE
		icon = "arrow_up"
		label += "  ·  sıradaki"
	elif boss:
		fill = RED
		icon = "skull_fill"
	if boss and not cleared:
		label += "  ·  Boss"
	if has_chest:
		fill = Ui.GOLD
		label += "  ·  sandık!"
	var style := Ui.box(fill, Color.WHITE if floor_number == next else Ui.INK, 14.0, 4.0)
	style.shadow_color = Color(Ui.INK, 0.5)
	style.shadow_size = 1
	style.shadow_offset = Vector2(0, 4)
	var panel := Ui.panel(Ui.padded(style, 16, 4, 14, 4))
	panel.name = "Floor_%d" % floor_number
	panel.custom_minimum_size = FLOOR_SIZE
	var line := Ui.hbox(8)
	panel.add_child(line)
	var text := Ui.text(label, 22, Color.WHITE, true)
	Ui.outline(text, 5)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(text)
	var picture := Ui.icon_rect(icon, 26.0)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(picture)
	return panel


func _rebuild_rules(week: String) -> void:
	for child in _rules.get_children():
		child.queue_free()
	for id in TowerRules.weekly_rule_ids(week):
		var entry := TowerRules.rule(id)
		_rules.add_child(_info_card(str(entry.get("icon", "star")), Color(str(entry.get("color", "ffd76a"))),
				str(entry.get("name", id)), str(entry.get("text", ""))))
	var tiers: Array[String] = []
	for tier: Array in TowerRules.table().get("chests", []):
		if tier.size() >= 2:
			tiers.append("Kat %d: %s" % [int(tier[0]), ChestRules.display_name(str(tier[1]))])
	_rules.add_child(_info_card("chest", Color("7be08f"), "Her %d katta boss ve sandık" % TowerRules.boss_every(),
			"  ·  ".join(tiers.slice(0, 3)) + " ve üstü. Haftada bir kez alınır."))


func _info_card(icon: String, tint: Color, title: String, body: String) -> Control:
	var card := Ui.panel(Ui.padded(Ui.cream_card(20.0), 14, 10, 16, 12))
	card.name = "Rule_" + title.validate_node_name()
	var line := Ui.hbox(14)
	card.add_child(line)
	var tile := Ui.panel(Ui.padded(Ui.box(tint, Ui.INK, 14.0, 4.0), 6, 6, 6, 6))
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(tile)
	var texture := ItemIcons.named(icon)
	tile.add_child(ItemIcons.small(texture, 46.0) if texture != null else Ui.icon_rect(icon, 46.0))
	var words := Ui.vbox(2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	words.add_child(Ui.text(title, 24, Ui.INK, true))
	var text := Ui.text(body, 18, Color("4a3d6e"), true)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(text)
	return card


func _rebuild_records(best: int) -> void:
	for child in _records.get_children():
		child.queue_free()
	_records.add_child(_record_row("Bu hafta", best))
	_records.add_child(_record_row("Tüm zamanlar", int(_state["best_ever"])))
	for child in _chests.get_children():
		child.queue_free()
	var claimable := TowerRules.claimable(_state)
	if claimable.is_empty():
		var next_chest := (best / TowerRules.boss_every() + 1) * TowerRules.boss_every()
		var wait := Ui.text("Sıradaki sandık Kat %d'de: %s" % [next_chest,
				ChestRules.display_name(TowerRules.chest_for(next_chest))], 18, Color("4a3d6e"), true)
		wait.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_chests.add_child(wait)
	for floor_number in claimable:
		var take := Ui.button("Kat %d: %s aç" % [floor_number,
				ChestRules.display_name(TowerRules.chest_for(floor_number))], ButtonSkin.Role.PRIMARY, 20)
		take.name = "TowerChest_%d" % floor_number
		take.custom_minimum_size = Vector2(0, 52)
		take.pressed.connect(_claim.bind(floor_number))
		_chests.add_child(take)


func _record_row(title: String, value: int) -> Control:
	var style := Ui.box(Color("ffe7a8"), Ui.INK, 14.0, 3.0)
	var panel := Ui.panel(Ui.padded(style, 14, 6, 14, 6))
	var line := Ui.hbox(8)
	panel.add_child(line)
	var name_label := Ui.text(title, 20, Ui.INK, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name_label)
	line.add_child(Ui.text("Kat %d" % value if value > 0 else "—", 22, Ui.INK, true))
	return panel


func _note(text: String) -> Label:
	var label := Ui.text(text, 18, Color("7a6a9a"), true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _on_climb() -> void:
	close()
	climb_requested.emit()


func _on_team() -> void:
	close()
	team_requested.emit()


func _claim(floor_number: int) -> void:
	if _busy:
		return
	_busy = true
	var result: Dictionary = await Backend.season("claim_tower",
			{"floor": floor_number, "hero": HeroCatalog.id_of(LocalProfile.hero)})
	_busy = false
	var error := str(result.get("error", ""))
	if error != "":
		_status.text = error
		return
	var chest := str(result.get("chest", ""))
	chest_opened.emit(ChestRules.display_name(chest).to_upper(), chest, result.get("cards", []))
