class_name LoginCalendarModal
extends UiModal
## Günlük giriş takvimi: yedi günün ödülü yan yana; alınanlar tikli, bugünkü
## parlak, 7. gün büyük sandık. Altta "Ödülü al" ya da yarına kalan süre.
## Kayıt TestSave'dedir (bkz. LoginCalendarRules).

signal chest_opened(title: String, chest_id: String, cards: Array)

const WIDTH: float = 1180.0
const CELL: Vector2 = Vector2(128, 178)
const BIG_CELL: Vector2 = Vector2(214, 178)

var _state: Dictionary = {}
var _today: String = ""
var _busy: bool = false
var _row: HBoxContainer
var _claim: Button
var _wait: Label
var _status: Label


func _init() -> void:
	super._init("Giriş Ödülü", WIDTH, "calendar")
	name = "LoginCalendarModal"
	var column := Ui.vbox(16)
	content.add_child(column)
	var intro := Ui.text("Her gün gir, sıradaki ödülü al. 7. gün Altın Sandık seni bekliyor!", 22, Color("4a3d6e"), true)
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(intro)
	_row = Ui.hbox(12)
	_row.name = "Days"
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(_row)
	var note := Ui.text("Bir gün kaçırırsan takvim sıfırlanmaz, kaldığın günden devam edersin.", 17, Color("7a6a9a"), true)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(note)
	_status = Ui.text("", 17, Color("b8413a"), true)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_status)
	var bottom := CenterContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(bottom)
	var stack := Ui.vbox(0)
	bottom.add_child(stack)
	_claim = Ui.button("Ödülü al", ButtonSkin.Role.PRIMARY, 32, &"ui_confirm")
	_claim.name = "Claim"
	_claim.custom_minimum_size = Vector2(360, 86)
	_claim.pressed.connect(_on_claim)
	stack.add_child(_claim)
	_wait = Ui.text("", 24, Color("6a5a8a"), true)
	_wait.name = "Wait"
	_wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wait.custom_minimum_size = Vector2(360, 86)
	_wait.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stack.add_child(_wait)
	Backend.progress_changed.connect(func(progress: Dictionary) -> void:
		if is_open():
			show_progress(progress, _today))


func open() -> void:
	_status.text = ""
	show_progress(Backend.progress)
	super.open()


func _process(delta: float) -> void:
	super._process(delta)
	if is_open() and Engine.get_process_frames() % 30 == 0:
		_update_wait()


## Kaydı gösterir. `today` testler için (boşsa bugün).
func show_progress(progress: Dictionary, today: String = "") -> void:
	_today = today if today != "" else LootRules.today_utc()
	_state = LoginCalendarRules.state_of(progress)
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	var claimed := LoginCalendarRules.shown_claimed(_state, _today)
	var ready := LoginCalendarRules.can_claim(_state, _today)
	var count := LoginCalendarRules.day_count()
	for index in count:
		var state := "future"
		if index < claimed:
			state = "done"
		elif index == claimed and ready:
			state = "today"
		_row.add_child(_cell(index, state, index == count - 1))
	_claim.visible = ready
	_wait.visible = not ready
	_update_wait()


func _update_wait() -> void:
	if _wait.visible:
		_wait.text = "Yeni ödül %s sonra" % QuestRules.countdown(
			QuestRules.seconds_to_daily_reset(TestSave.now_unix()))


func _cell(index: int, state: String, big: bool) -> Control:
	var reward := LoginCalendarRules.reward(index)
	var today := state == "today"
	var done := state == "done"
	var fill := Color("fff8e8")
	var edge := Color(Ui.INK, 0.35)
	if today:
		fill = Color("ffe9a8")
		edge = Ui.GOLD_DARK
	elif big:
		fill = Color("e9e2fb")
	var card := Ui.panel(Ui.padded(Ui.box(fill, edge, 20.0, 5.0 if today else 3.0), 8, 8, 8, 10))
	card.name = "Day%d" % (index + 1)
	card.custom_minimum_size = BIG_CELL if big else CELL
	var column := Ui.vbox(2)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(column)
	var head := Ui.text("GÜN %d" % (index + 1), 20, Ui.GOLD_DARK if today else Color("6a5a8a"), true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(head)
	var art := Control.new()
	art.custom_minimum_size = Vector2(0, 96)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(art)
	var picture := RewardArt.picture(reward, 120.0 if big else 84.0)
	picture.set_anchors_preset(Control.PRESET_CENTER)
	picture.grow_horizontal = Control.GROW_DIRECTION_BOTH
	picture.grow_vertical = Control.GROW_DIRECTION_BOTH
	art.add_child(picture)
	if done:
		picture.modulate = Color(1, 1, 1, 0.45)
		var tick := Ui.icon_rect("check", 64.0, Color("34b13c"))
		tick.set_anchors_preset(Control.PRESET_CENTER)
		tick.grow_horizontal = Control.GROW_DIRECTION_BOTH
		tick.grow_vertical = Control.GROW_DIRECTION_BOTH
		art.add_child(tick)
	var label := Ui.text(_label(reward), 20, Ui.INK, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	return card


static func _label(reward: Dictionary) -> String:
	match str(reward.get("type", "")):
		"currency":
			return "%s %s" % [RewardArt.short_label(reward), WalletRules.display_name(str(reward.get("id", "")))]
		"chest":
			return ChestRules.display_name(str(reward.get("chest", "")))
		"gold":
			return "%s Altın" % RewardArt.short_label(reward)
	return RewardArt.short_label(reward)


func _on_claim() -> void:
	if _busy:
		return
	_busy = true
	_status.text = ""
	var result: Dictionary = await Backend.season("claim_login", {"hero": HeroCatalog.id_of(LocalProfile.hero)})
	_busy = false
	var error := str(result.get("error", ""))
	if error != "":
		_status.text = error
		return
	var chest := str(result.get("chest", ""))
	var title := ChestRules.display_name(chest).to_upper() if chest != "" \
		else "GÜN %d ÖDÜLÜ" % int(result.get("day", 1))
	chest_opened.emit(title, chest, result.get("cards", []))
