class_name QuestPanel
extends PanelContainer
## Sezon Yolu'nun Görevler sekmesi (Oyuncak Kutusu stili, krem pencere):
##   - Üstte Günlük / Haftalık / Başarımlar sekmeleri ve yenilenme sayacı.
##   - Her görev bir satır: renkli ikon, metin, ilerleme çubuğu, ödül ve
##     düğme ("Al" bitince, "Git" ilgili moda götürür, alınmışsa tik).
##   - Günlük sekmede altta günün sandığı (dört görev bitince açılır) ve seri.
##
## Kaydı Backend.season yazar (test modunda TestSave); panel yalnızca gösterir.

## Ödülü alındı: sandık açılışı gösterilsin (`chest_id` boşsa altın ya da YP).
signal claimed(title: String, chest_id: String, cards: Array)
## "Git": ilgili moda git ("hunt" ya da "duel").
signal go_requested(target: String)

const TABS: Array = [["daily", "Günlük"], ["weekly", "Haftalık"], ["achievements", "Başarımlar"]]
const ROW_HEIGHT: float = 78.0
const ICON_COLORS: Dictionary = {
	"mint": Color("5fcf7a"),
	"cyan": Color("4aa8f0"),
	"pink": Color("f2679b"),
	"gold": Color("f5a524"),
}
const DONE_FILL: Color = Color("e7f8e6")
const ROW_FILL: Color = Color("ffffff")
const CHEST_FILL: Color = Color("ffe9a8")

var _kind: String = "daily"
var _today: String = ""
var _state: Dictionary = {}
var _busy: bool = false
var _tab_buttons: Array[Button] = []
var _timer_label: Label
var _list: VBoxContainer
var _scroll: ScrollContainer
var _chest_row: PanelContainer
var _chest_bar: UiBar
var _chest_count: Label
var _chest_title: Label
var _chest_button: Button
var _streak_label: Label
var _status: Label
var _clock_left: float = 0.0


func _init() -> void:
	name = "Quests"
	add_theme_stylebox_override("panel", Ui.padded(Ui.cream_card(26.0), 24, 18, 24, 18))
	mouse_filter = Control.MOUSE_FILTER_STOP
	var column := Ui.vbox(12)
	add_child(column)

	var top := Ui.hbox(10)
	column.add_child(top)
	for entry: Array in TABS:
		var tab := Ui.button(entry[1], ButtonSkin.Role.QUIET, 22)
		tab.name = "Quest" + str(entry[0]).capitalize().replace(" ", "")
		tab.custom_minimum_size = Vector2(150, 52)
		var kind: String = entry[0]
		tab.pressed.connect(func() -> void: show_kind(kind))
		top.add_child(tab)
		_tab_buttons.append(tab)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)
	_status = Ui.text("", 19, Color("4a3a6b"), true, true)
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_status)
	var timer := Ui.panel(Ui.padded(Ui.box(Ui.NIGHT, Ui.NIGHT, 24.0, 0.0), 16, 6, 20, 6))
	timer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(timer)
	var timer_row := Ui.hbox(8)
	timer.add_child(timer_row)
	timer_row.add_child(Ui.icon_rect("clock", 26.0))
	_timer_label = Ui.text("", 19, Color.WHITE, true, true)
	timer_row.add_child(_timer_label)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_scroll)
	_list = Ui.vbox(10)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)

	_build_chest_row(column)


func _build_chest_row(column: VBoxContainer) -> void:
	var style := Ui.padded(Ui.box(CHEST_FILL, Ui.INK, 18.0, 4.0), 14, 8, 14, 8)
	_chest_row = Ui.panel(style)
	_chest_row.name = "DailyChest"
	column.add_child(_chest_row)
	var row := Ui.hbox(16)
	_chest_row.add_child(row)
	row.add_child(ItemIcons.small(load("res://assets/ui/rewards/reward_chest_gold.png"), 58.0))
	var info := Ui.vbox(4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	_chest_title = Ui.text("", 21, Ui.INK, true, true)
	info.add_child(_chest_title)
	var bar_row := Ui.hbox(12)
	info.add_child(bar_row)
	_chest_bar = UiBar.new(18.0, Color("5fcf7a"))
	_chest_bar.back_color = Color("e6dcc5")
	_chest_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chest_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar_row.add_child(_chest_bar)
	_chest_count = Ui.text("", 19, Ui.INK, true, true)
	_chest_count.custom_minimum_size = Vector2(44, 0)
	bar_row.add_child(_chest_count)
	_chest_button = Ui.button("Aç", ButtonSkin.Role.POSITIVE, 24)
	_chest_button.name = "OpenDailyChest"
	_chest_button.custom_minimum_size = Vector2(110, 58)
	_chest_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_chest_button.pressed.connect(_open_chest)
	row.add_child(_chest_button)
	var streak := Ui.panel(Ui.padded(Ui.box(Ui.NIGHT, Ui.NIGHT, 22.0, 0.0), 12, 6, 16, 6))
	streak.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(streak)
	var streak_row := Ui.hbox(6)
	streak.add_child(streak_row)
	streak_row.add_child(Ui.icon_rect("star", 22.0, Ui.GOLD))
	_streak_label = Ui.text("", 19, Color.WHITE, true, true)
	streak_row.add_child(_streak_label)


## Kaydı gösterir. `today` testler için ("" bugün, UTC).
func show_progress(progress: Dictionary, today: String = "") -> void:
	_today = today if today != "" else LootRules.today_utc()
	_state = QuestRules.state_of(progress, _today)
	_rebuild()


func show_kind(kind: String) -> void:
	_kind = kind
	_status.text = ""
	_rebuild()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock_left -= delta
	if _clock_left <= 0.0:
		_clock_left = 20.0
		_update_timer()


func _update_timer() -> void:
	var now := int(Time.get_unix_time_from_system())
	match _kind:
		"daily":
			_timer_label.text = "Yenilenmeye " + QuestRules.countdown(QuestRules.seconds_to_daily_reset(now))
		"weekly":
			_timer_label.text = "Yenilenmeye " + QuestRules.countdown(QuestRules.seconds_to_weekly_reset(now))
		_:
			var done := 0
			var quests := QuestRules.quests("achievements", _today)
			for quest in quests:
				if QuestRules.is_claimed(_state, "achievements", str(quest["id"])):
					done += 1
			_timer_label.text = "Tamamlanan %d / %d" % [done, quests.size()]


func _rebuild() -> void:
	for i in TABS.size():
		Ui.set_button_role(_tab_buttons[i], ButtonSkin.Role.PRIMARY if TABS[i][0] == _kind else ButtonSkin.Role.QUIET)
	_update_timer()
	for child in _list.get_children():
		child.queue_free()
	var quests := QuestRules.quests(_kind, _today)
	# Alınabilenler üstte, alınmışlar en altta.
	var order: Array[Dictionary] = []
	for group in 3:
		for quest in quests:
			var id := str(quest["id"])
			var claimed := QuestRules.is_claimed(_state, _kind, id)
			var ready := QuestRules.can_claim(_state, _kind, id, _today)
			var rank := 0 if ready else (2 if claimed else 1)
			if rank == group and _kind != "daily":
				order.append(quest)
			elif group == 0 and _kind == "daily":
				order.append(quest)
	for quest in order:
		_list.add_child(_row(quest))
	_chest_row.visible = _kind == "daily"
	if _kind == "daily":
		var done := QuestRules.daily_done_count(_state, _today)
		var total := QuestRules.daily_count()
		var opened: bool = _state.get("chest_day", "") == _today
		_chest_title.text = "Günün sandığı: açıldı, yarın yenisi" if opened \
				else "Günün sandığı: %d görevin hepsini bitir" % total
		_chest_bar.ratio = float(done) / float(maxi(total, 1))
		_chest_count.text = "%d/%d" % [done, total]
		var can_open := QuestRules.can_claim_chest(_state, _today)
		_chest_button.visible = can_open
		_streak_label.text = "Seri: %d gün" % QuestRules.streak_of(_state, _today)


func _row(quest: Dictionary) -> Control:
	var id := str(quest["id"])
	var claimed := QuestRules.is_claimed(_state, _kind, id)
	var done := QuestRules.is_done(_state, _kind, quest)
	var style := Ui.padded(Ui.box(DONE_FILL if done and not claimed else ROW_FILL, Ui.INK, 18.0, 4.0), 12, 8, 12, 8)
	style.shadow_color = Color(Ui.INK, 0.9)
	style.shadow_size = 1
	style.shadow_offset = Vector2(0, 4)
	var panel := Ui.panel(style)
	panel.name = "Quest_" + id
	panel.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	if claimed:
		panel.modulate = Color(1, 1, 1, 0.62)
	var row := Ui.hbox(16)
	panel.add_child(row)

	var tile := Ui.panel(Ui.padded(Ui.box(ICON_COLORS.get(str(quest.get("color", "")), Ui.GOLD), Ui.INK, 14.0, 4.0), 8, 8, 8, 8))
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tile)
	tile.add_child(Ui.icon_rect(str(quest.get("icon", "star")), 36.0))

	var info := Ui.vbox(4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	info.add_child(Ui.text(QuestRules.describe(quest), 21, Ui.INK, true, true))
	var bar_row := Ui.hbox(12)
	info.add_child(bar_row)
	var bar := UiBar.new(16.0, Color("5fcf7a"))
	bar.back_color = Color("e6dcc5")
	var goal := int(quest.get("goal", 1))
	var value := QuestRules.progress_of(_state, _kind, quest)
	bar.ratio = float(value) / float(maxi(goal, 1))
	bar.custom_minimum_size = Vector2(380, 16)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar_row.add_child(bar)
	bar_row.add_child(Ui.text("%s/%s" % [Ui.number(value), Ui.number(goal)], 18, Ui.INK, true, true))

	row.add_child(_reward_view(quest.get("reward", {})))

	var button: Button
	if claimed:
		button = Ui.button("Alındı", ButtonSkin.Role.QUIET, 22)
		button.disabled = true
	elif done:
		button = Ui.button("Al", ButtonSkin.Role.POSITIVE, 24)
		button.pressed.connect(_claim.bind(id))
	else:
		var target := str(quest.get("go", ""))
		button = Ui.button("Git", ButtonSkin.Role.NEUTRAL, 24)
		button.disabled = target == ""
		button.pressed.connect(func() -> void: go_requested.emit(target))
	button.name = "Action_" + id
	button.custom_minimum_size = Vector2(124, 58)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(button)
	return panel


## Ödülün küçük gösterimi: YP yıldızı, altın ya da sandık.
func _reward_view(reward: Dictionary) -> Control:
	var box := Ui.hbox(8)
	box.custom_minimum_size = Vector2(130, 0)
	box.alignment = BoxContainer.ALIGNMENT_END
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var picture: Texture2D
	var label := ""
	if int(reward.get("pass_points", 0)) > 0:
		picture = load("res://assets/ui/rewards/star_gold.png")
		label = "+%d YP" % int(reward["pass_points"])
	elif int(reward.get("gold", 0)) > 0:
		picture = load("res://assets/ui/rewards/reward_gold.png")
		label = Ui.number(int(reward["gold"]))
	elif str(reward.get("chest", "")) != "":
		var chest := str(reward["chest"])
		var path := "res://assets/ui/rewards/reward_chest_%s.png" % chest
		picture = load(path) if ResourceLoader.exists(path) else ItemIcons.named("chest")
		label = "Sandık"
	box.add_child(ItemIcons.small(picture, 40.0))
	box.add_child(Ui.text(label, 21, Ui.INK, true, true))
	return box


func _claim(id: String) -> void:
	if _busy:
		return
	_busy = true
	var kind := _kind
	var result: Dictionary = await Backend.season("claim_quest",
		{"kind": kind, "id": id, "hero": HeroCatalog.id_of(LocalProfile.hero)})
	_busy = false
	_after_claim(result, "GÖREV ÖDÜLÜ")


func _open_chest() -> void:
	if _busy:
		return
	_busy = true
	var result: Dictionary = await Backend.season("claim_daily_chest",
		{"hero": HeroCatalog.id_of(LocalProfile.hero)})
	_busy = false
	_after_claim(result, "GÜNÜN SANDIĞI")


func _after_claim(result: Dictionary, title: String) -> void:
	var error := str(result.get("error", ""))
	if error != "":
		_status.text = error
		return
	var reward: Dictionary = result.get("reward", {})
	if int(reward.get("pass_points", 0)) > 0:
		_status.text = "+%d YP Sezon Yolu'na eklendi" % int(reward["pass_points"])
	var cards: Array = result.get("cards", [])
	var chest := str(result.get("chest", ""))
	if not cards.is_empty():
		claimed.emit(ChestRules.display_name(chest).to_upper() if chest != "" else title, chest, cards)
