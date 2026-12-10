class_name TowerPage
extends UiPage
## Karga Kulesi sayfası (tam sayfa; eski Karga Kulesi penceresinin yerine).
## Solda sayfanın yıldızı olan kule (TowerView: geçilen katlar yeşil, sıradaki
## sarı, boss katları kırmızı sancaklı). Sağda bu haftanın rekoru, boss
## katlarındaki sandıklar (ChestTrack), haftanın iki kuralı ve "Takımla" /
## "Tırman" düğmeleri. Başlığın yanında kulenin sıfırlanmasına kalan süre durur.
##
## Kayıt backend'dedir (bkz. TowerRules); bu sayfa yalnızca gösterir ve ister.

signal chest_opened(title: String, chest_id: String, cards: Array)
## Tek başına koşu (Session.tower_start ayarlı).
signal climb_requested()
## Takımla koşu: kule odası kurulur.
signal team_requested()

## Sayfanın rengi: [ışığın ortası, orta ton, kenar].
const COLORS: Array = [Color("a98bff"), Color("5a31c4"), Color("170a40")]
const SIDE_MIN: float = 600.0
const GAP: int = 28
## Sandık yolunda görünen boss katı sayısı.
const TRACK_SLOTS: int = 4
const RULE_ICON: float = 40.0

var _state: Dictionary = {}
var _busy: bool = false
var _holder: CenterContainer
var _tower: TowerView
var _best: Label
var _best_ever: Label
var _track: ChestTrack
var _rules: HBoxContainer
var _status: Label
var _start: PanelContainer
var _climb: Button


func _init() -> void:
	super._init("Karga Kulesi", COLORS)
	name = "TowerPage"

	var row := Ui.hbox(GAP)
	row.name = "Row"
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.add_child(row)

	# Kule: sayfanın yıldızı.
	_holder = CenterContainer.new()
	_holder.name = "Tower"
	_holder.custom_minimum_size = Vector2(TowerView.SIZE.x, 0)
	_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_holder)
	_tower = TowerView.new()
	_tower.item_rect_changed.connect(_aim_light)
	_holder.add_child(_tower)

	# Sağ: rekor, sandık yolu, haftanın kuralları ve giriş.
	var side := Ui.vbox(8)
	side.name = "Side"
	side.custom_minimum_size = Vector2(SIDE_MIN, 0)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_stretch_ratio = 2.2
	row.add_child(side)

	var head := Ui.hbox(12)
	side.add_child(head)
	var best_column := Ui.vbox(-14)
	best_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(best_column)
	best_column.add_child(PageSkin.text("BU HAFTAKİ REKORUN", Ui.TEXT_MIN, PageSkin.TEXT_SOFT))
	_best = PageSkin.text("", 66)
	_best.name = "Best"
	best_column.add_child(_best)
	var ever_column := Ui.vbox(-4)
	ever_column.alignment = BoxContainer.ALIGNMENT_END
	head.add_child(ever_column)
	var ever_title := PageSkin.text("Tüm zamanlar", Ui.TEXT_MIN, PageSkin.TEXT_SOFT, false)
	ever_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ever_column.add_child(ever_title)
	_best_ever = PageSkin.text("", 32)
	_best_ever.name = "BestEver"
	_best_ever.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ever_column.add_child(_best_ever)
	var ever_gap := Control.new()
	ever_gap.custom_minimum_size = Vector2(0, 14)
	ever_column.add_child(ever_gap)

	_track = ChestTrack.new(true)
	_track.name = "TowerChests"
	_track.claim_pressed.connect(_claim)
	side.add_child(_track)

	side.add_child(PageSkin.text("BU HAFTANIN KURALLARI", Ui.TEXT_MIN, PageSkin.TEXT_SOFT))
	_rules = Ui.hbox(12)
	_rules.name = "Rules"
	side.add_child(_rules)
	_status = PageSkin.text("", Ui.TEXT_MIN, Color("ffd9a0"), false)
	_status.name = "Status"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.visible = false
	side.add_child(_status)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(spacer)

	var buttons := Ui.hbox(16)
	buttons.name = "Buttons"
	side.add_child(buttons)
	_start = PageSkin.pill(Ui.icon("arrow_up"), "", Ui.TEXT_MIN, 44.0)
	_start.name = "Start"
	_start.tooltip_text = "Bu koşunun başladığı kat. Lütuflar koşu boyunca birikir."
	_start.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_BEGIN
	buttons.add_child(_start)
	var team := Ui.button("Takımla", ButtonSkin.Role.LIGHT, 26)
	team.name = "Team"
	team.custom_minimum_size = Vector2(170, 84)
	team.size_flags_vertical = Control.SIZE_SHRINK_END
	team.pressed.connect(_on_team)
	buttons.add_child(team)
	_climb = Ui.button("TIRMAN", ButtonSkin.Role.PRIMARY, 32)
	_climb.name = "Climb"
	_climb.custom_minimum_size = Vector2(280, 96)
	_climb.pressed.connect(_on_climb)
	buttons.add_child(_climb)

	Backend.progress_changed.connect(func(progress: Dictionary) -> void:
		if is_open():
			show_progress(progress))
	Backend.gold_changed.connect(func(_gold: int) -> void:
		if is_open():
			_fill_wallet())


func open() -> void:
	_set_status("")
	show_progress(Backend.progress)
	super.open()
	_aim_light.call_deferred()


func _process(_delta: float) -> void:
	if is_open() and Engine.get_process_frames() % 30 == 0:
		_update_clock()


## Kaydı gösterir. `today` testler için (boşsa bugün).
func show_progress(progress: Dictionary, today: String = "") -> void:
	if today == "":
		today = LootRules.today_utc()
	_state = TowerRules.state_of(progress, today)
	var best := int(_state["best"])
	var start := TowerRules.start_floor(best)
	Session.tower_start = start
	_fill_wallet()
	_tower.show_floors(best, TowerRules.claimable(_state))
	_best.text = "Kat %d" % best
	var ever := int(_state["best_ever"])
	_best_ever.text = "Kat %d" % ever if ever > 0 else "—"
	var entries := track_entries(_state)
	var base := float(int(entries[0]["id"]) - TowerRules.boss_every()) if not entries.is_empty() else 0.0
	_track.show_track(entries, float(best), base)
	_rebuild_rules(QuestRules.week_of(today))
	(_start.find_child("Value", true, false) as Label).text = "%s başlar" % TowerRules.from_floor(start)
	_update_clock()


## Sandık yolundaki boss katları: önce sandığı alınmayı bekleyenler, sonra
## sıradakiler; en çok TRACK_SLOTS tane (bkz. ChestTrack.show_track).
static func track_entries(state: Dictionary) -> Array:
	var floors: Array[int] = []
	for floor_number in TowerRules.claimable(state):
		if floors.size() < TRACK_SLOTS:
			floors.append(floor_number)
	var every := TowerRules.boss_every()
	var next := (int(state.get("best", 0)) / every + 1) * every
	while floors.size() < TRACK_SLOTS:
		floors.append(next)
		next += every
	var entries: Array = []
	for floor_number in floors:
		entries.append({"id": floor_number, "at": float(floor_number), "label": "Kat %d" % floor_number,
			"chest": TowerRules.chest_for(floor_number), "claimed": false, "name": "TowerChest_%d" % floor_number})
	return entries


func _update_clock() -> void:
	set_note("clock", QuestRules.countdown(
			QuestRules.seconds_to_weekly_reset(int(Time.get_unix_time_from_system()))),
			"Kule her pazartesi sıfırlanır")


func _fill_wallet() -> void:
	var entries: Array = []
	if Backend.gold >= 0:
		entries.append({"icon": ItemIcons.named("coin"), "text": Ui.number(Backend.gold), "name": "Gold", "tip": "Altın"})
	set_wallet(entries)


## Zemindeki ışık kulenin arkasından yayılır.
func _aim_light() -> void:
	if not is_inside_tree():
		return
	var rect := _tower.get_global_rect()
	set_light(rect.position + Vector2(TowerView.TOWER_X, rect.size.y * 0.5) - global_position)


func _rebuild_rules(week: String) -> void:
	for child in _rules.get_children():
		_rules.remove_child(child)
		child.queue_free()
	for id in TowerRules.weekly_rule_ids(week):
		var entry := TowerRules.rule(id)
		_rules.add_child(_rule_plate(str(entry.get("icon", "star")), Color(str(entry.get("color", "ffd76a"))),
				str(entry.get("name", id)), str(entry.get("text", ""))))


## Haftanın kuralı: resmi, kendi renginde adı ve tek satırlık etkisi.
func _rule_plate(icon: String, tint: Color, title: String, text: String) -> Control:
	var plate := PageSkin.plate(PageSkin.ROW, 20.0, 5.0, 0.0).set_padding(12, 8, 12, 8)
	plate.name = "Rule_" + title.validate_node_name()
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line := Ui.hbox(10)
	plate.add_child(line)
	var texture := ItemIcons.named(icon)
	var picture: Control = PageSkin.picture(texture, RULE_ICON) if texture != null else Ui.icon_rect(icon, RULE_ICON, tint)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(picture)
	var words := Ui.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(words)
	words.add_child(PageSkin.text(title, 24, tint.lightened(0.25)))
	var body_text := PageSkin.text(text, Ui.TEXT_MIN, PageSkin.TEXT, false)
	body_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(body_text)
	return plate


func _set_status(content: String) -> void:
	_status.text = content
	_status.visible = content != ""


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
		_set_status(error)
		return
	_set_status("")
	var chest := str(result.get("chest", ""))
	chest_opened.emit(PageSkin.upper(ChestRules.display_name(chest)), chest, result.get("cards", []))
