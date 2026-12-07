class_name DailyModal
extends UiModal
## Günün Avı penceresi: solda günün bossu (portre, ad, kural ve herkese
## verilen lütuflar), sağda bugünkü en iyi puan, puan eşiklerindeki sandıklar,
## haftalık toplam ve "Takımla gir" / "Tek başına gir" düğmeleri. Üstte günün
## yenilenmesine kalan süre ve kalan hak. Kayıt TestSave'dedir (bkz. DailyRules).
##
## PLACEHOLDER: arkadaş sıralaması sunucu (hosting) gelince açılır; şimdilik
## yalnızca bu cihazdaki puan gösterilir. Hak, girişte bu cihazın test
## kaydından düşer.

signal chest_opened(title: String, chest_id: String, cards: Array)
## Tek başına ya da oda kurarak gir (hak düşülmüştür).
signal solo_requested()
signal team_requested()

const WIDTH: float = 1240.0
const PORTRAIT: float = 180.0
const TRACK_HEIGHT: float = 128.0

var _state: Dictionary = {}
var _busy: bool = false
var _today: String = ""
var _portrait: UiPortrait
var _boss_name: Label
var _rule: PanelContainer
var _rule_label: Label
var _rule_text: Label
var _boons: HBoxContainer
var _clock: Label
var _tries: Label
var _score: Label
var _track: DailyTrack
var _best: Label
var _week: Label
var _chests: VBoxContainer
var _status: Label
var _solo: Button
var _team: Button


func _init() -> void:
	super._init("Günün Avı", WIDTH, "sword")
	name = "DailyModal"
	var column := Ui.vbox(12)
	content.add_child(column)

	# Üst satır: yenilenme sayacı ve kalan hak.
	var top := Ui.hbox(12)
	column.add_child(top)
	_clock = Ui.text("", 20, Color("7a6a9a"), true)
	_clock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_clock)
	var tries_plate := Ui.panel(Ui.padded(Ui.box(Color("ff8a5c"), Ui.INK, 16.0, 3.0), 16, 2, 16, 4))
	top.add_child(tries_plate)
	_tries = Ui.text("", 20, Color.WHITE, true)
	_tries.name = "Tries"
	tries_plate.add_child(_tries)

	var row := Ui.hbox(22)
	column.add_child(row)

	# Sol: günün bossu.
	var left := Ui.panel(Ui.padded(Ui.box(Color("e9e2fb"), Ui.INK, 24.0, 4.0), 18, 16, 18, 16))
	left.custom_minimum_size = Vector2(360, 0)
	row.add_child(left)
	var boss_column := Ui.vbox(8)
	boss_column.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(boss_column)
	_portrait = UiPortrait.new(PORTRAIT, Color("4a2f7a"), 0.12, Color("3b2a66"))
	_portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	boss_column.add_child(_portrait)
	_boss_name = Ui.text("", 32, Ui.INK, true)
	_boss_name.name = "BossName"
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_column.add_child(_boss_name)
	var about := Ui.text("%d dakikada verebildiğin kadar hasar ver. Boss ölmez, puan birikir." % roundi(DailyRules.seconds() / 60.0),
			18, Color("4a3d6e"), true)
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size = Vector2(320, 0)
	boss_column.add_child(about)
	_rule = Ui.panel(Ui.padded(Ui.box(Color("4c9be8"), Ui.INK, 16.0, 3.0), 14, 2, 14, 4))
	_rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	boss_column.add_child(_rule)
	_rule_label = Ui.text("", 18, Color.WHITE, true)
	_rule_label.name = "Rule"
	_rule.add_child(_rule_label)
	_rule_text = Ui.text("", 16, Color("4a3d6e"), true)
	_rule_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rule_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rule_text.custom_minimum_size = Vector2(320, 0)
	boss_column.add_child(_rule_text)
	var same := Ui.panel(Ui.padded(Ui.box(Color("7a4fd6"), Ui.INK, 16.0, 3.0), 14, 2, 14, 4))
	same.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	boss_column.add_child(same)
	same.add_child(Ui.text("Herkes aynı lütuflarla", 18, Color.WHITE, true))
	_boons = Ui.hbox(8)
	_boons.name = "DailyBoons"
	_boons.alignment = BoxContainer.ALIGNMENT_CENTER
	boss_column.add_child(_boons)

	# Sağ: puan, sandıklar, rekor, düğmeler.
	var right := Ui.vbox(10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	var head := Ui.hbox(8)
	right.add_child(head)
	var head_title := Ui.text("Bugünkü puanın", 28, Ui.INK, true)
	head_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_title)
	_score = Ui.text("", 30, Ui.INK, true)
	_score.name = "Score"
	head.add_child(_score)
	_track = DailyTrack.new()
	_track.custom_minimum_size = Vector2(0, TRACK_HEIGHT)
	right.add_child(_track)

	var record := Ui.panel(Ui.padded(Ui.cream_card(20.0), 16, 10, 18, 10))
	right.add_child(record)
	var record_row := Ui.hbox(12)
	record.add_child(record_row)
	record_row.add_child(UiArt.sprite("medal_gold", Vector2(46, 46)))
	var record_words := Ui.vbox(0)
	record_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	record_row.add_child(record_words)
	record_words.add_child(Ui.text("Bu hafta toplam", 22, Ui.INK, true))
	_week = Ui.text("", 17, Color("6a5a8a"), true)
	record_words.add_child(_week)
	_best = Ui.text("", 26, Ui.INK, true)
	_best.name = "WeekTotal"
	_best.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	record_row.add_child(_best)

	_chests = Ui.vbox(6)
	_chests.name = "DailyChests"
	right.add_child(_chests)
	_status = Ui.text("", 17, Color("b8413a"), true)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_status)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(spacer)
	var buttons := Ui.hbox(16)
	right.add_child(buttons)
	_team = Ui.button("Takımla gir", ButtonSkin.Role.NEUTRAL, 28)
	_team.name = "Team"
	_team.custom_minimum_size = Vector2(0, 84)
	_team.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_team.pressed.connect(_enter.bind(true))
	buttons.add_child(_team)
	_solo = Ui.button("Tek başına gir", ButtonSkin.Role.PRIMARY, 30)
	_solo.name = "Solo"
	_solo.custom_minimum_size = Vector2(0, 84)
	_solo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_solo.pressed.connect(_enter.bind(false))
	buttons.add_child(_solo)
	var friends := Ui.text("Arkadaş sıralaması sunucu gelince açılır; şimdilik yalnızca kendi puanın görünür.",
			15, Color("7a6a9a"), true)
	friends.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	friends.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(friends)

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
		_update_clock()


## Kaydı gösterir. `today` testler için (boşsa bugün).
func show_progress(progress: Dictionary, today: String = "") -> void:
	_today = today if today != "" else LootRules.today_utc()
	_state = DailyRules.state_of(progress, _today)
	var chapter := DailyRules.boss_chapter(_today)
	_portrait.set_texture(Ui.portrait(HuntChapters.text(chapter, "boss_portrait", "boss_bramble_king")))
	_boss_name.text = DailyRules.boss_name(_today)
	var rule := TowerRules.rule(DailyRules.rule_id(_today))
	_rule.visible = not rule.is_empty()
	_rule_label.text = "Kural: %s" % str(rule.get("name", ""))
	_rule_text.text = str(rule.get("text", ""))
	_rule_text.visible = not rule.is_empty()
	(_rule.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color(str(rule.get("color", "4c9be8"))).darkened(0.25)
	for child in _boons.get_children():
		child.queue_free()
	var levels := DailyRules.boons(_today)
	for id: String in levels:
		_boons.add_child(_boon_chip(id, int(levels[id])))
	var best := int(_state["best"])
	_score.text = DailyRules.format_score(best)
	_track.show_track(best, _state.get("claimed", []))
	_best.text = DailyRules.format_score(int(_state["week_total"]))
	_week.text = "Her günün en iyi puanı eklenir  ·  pazartesi sıfırlanır"
	var left := DailyRules.tries_left(_state)
	_tries.text = "Kalan hak: %d / %d" % [left, DailyRules.tries()]
	_solo.disabled = left <= 0
	_team.disabled = left <= 0
	Ui.set_button_role(_solo, ButtonSkin.Role.PRIMARY if left > 0 else ButtonSkin.Role.QUIET)
	Ui.set_button_role(_team, ButtonSkin.Role.NEUTRAL if left > 0 else ButtonSkin.Role.QUIET)
	_rebuild_chests()
	_update_clock()


func _update_clock() -> void:
	_clock.text = "Yenilenmesine %s" % QuestRules.countdown(
			QuestRules.seconds_to_daily_reset(int(Time.get_unix_time_from_system())))


func _rebuild_chests() -> void:
	for child in _chests.get_children():
		child.queue_free()
	for threshold in DailyRules.claimable(_state):
		var line := Ui.hbox(6)
		_chests.add_child(line)
		var chest := DailyRules.chest_for(threshold)
		line.add_child(UiArt.picture(RewardArt.chest_texture(chest), Vector2(56, 56)))
		var take := Ui.button("%s puan sandığını aç" % DailyRules.format_score(threshold), ButtonSkin.Role.PRIMARY, 20)
		take.name = "DailyChest_%d" % threshold
		take.custom_minimum_size = Vector2(0, 54)
		take.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		take.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		take.pressed.connect(_claim.bind(threshold))
		line.add_child(take)


## Günün lütfu: krem daire içinde eşyanın resmi, köşesinde seviye.
func _boon_chip(id: String, level: int) -> Control:
	var holder := PanelContainer.new()
	holder.tooltip_text = "%s  ·  %s" % [BoonRules.display_name(id), BoonRules.describe(id, level)]
	holder.add_theme_stylebox_override("panel", Ui.padded(
			Ui.box(Color("fff8ea"), BoonPicker.RARITY_TOP.get(BoonRules.rarity(id), Ui.GOLD), 26.0, 3.0), 5, 5, 5, 5))
	var picture := TextureRect.new()
	picture.texture = ItemIcons.named(BoonRules.icon(id))
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(40, 40)
	holder.add_child(picture)
	return holder


func _enter(team: bool) -> void:
	if _busy:
		return
	if TestSave.enabled():
		_busy = true
		var result: Dictionary = await Backend.season("daily_start")
		_busy = false
		var error := str(result.get("error", ""))
		if error != "":
			_status.text = error
			return
	close()
	if team:
		team_requested.emit()
	else:
		solo_requested.emit()


func _claim(threshold: int) -> void:
	if _busy:
		return
	_busy = true
	var result: Dictionary = await Backend.season("claim_daily_hunt",
			{"threshold": threshold, "hero": HeroCatalog.id_of(LocalProfile.hero)})
	_busy = false
	var error := str(result.get("error", ""))
	if error != "":
		_status.text = error
		return
	var chest := str(result.get("chest", ""))
	chest_opened.emit(ChestRules.display_name(chest).to_upper(), chest, result.get("cards", []))


## Puan çubuğu: dolu kısım günün en iyi puanı; eşiklerde sandıklar (açılan
## sandığın altında ✓).
class DailyTrack:
	extends Control

	const BAR_HEIGHT: float = 26.0
	const CHEST: float = 70.0

	var _ratio: float = 0.0
	var _marks: Array[Dictionary] = []

	func show_track(best: int, claimed: Array) -> void:
		for child in get_children():
			child.queue_free()
		_marks.clear()
		var list := DailyRules.chests()
		var top := int(list[list.size() - 1][0]) if not list.is_empty() else 1
		_ratio = clampf(float(best) / float(maxi(top, 1)), 0.0, 1.0)
		for entry: Array in list:
			var threshold := int(entry[0])
			var picture := UiArt.picture(RewardArt.chest_texture(str(entry[1])), Vector2(CHEST, CHEST))
			picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if best < threshold:
				picture.modulate = Color(1, 1, 1, 0.8)
			add_child(picture)
			var label := Ui.text(DailyRules.format_score(threshold) + (" ✓" if claimed.has(threshold) else ""),
					17, Ui.INK, true)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			add_child(label)
			_marks.append({"t": float(threshold) / float(maxi(top, 1)), "picture": picture, "label": label})
		_place()
		queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			_place()
			queue_redraw()

	func _bar_rect() -> Rect2:
		return Rect2(CHEST * 0.5, CHEST * 0.62, size.x - CHEST, BAR_HEIGHT)

	func _place() -> void:
		var bar := _bar_rect()
		for mark in _marks:
			var x := bar.position.x + bar.size.x * float(mark["t"])
			var picture := mark["picture"] as Control
			picture.size = Vector2(CHEST, CHEST)
			picture.position = Vector2(x - CHEST * 0.5, bar.get_center().y - CHEST * 0.62)
			var label := mark["label"] as Label
			label.size = Vector2(120, 24)
			label.position = Vector2(x - 60.0, bar.end.y + 14.0)

	func _draw() -> void:
		var bar := _bar_rect()
		draw_style_box(Ui.box(Color("e6dcc4"), Ui.INK, BAR_HEIGHT * 0.5, 3.0), bar)
		if _ratio > 0.0:
			var fill := Rect2(bar.position, Vector2(maxf(bar.size.x * _ratio, BAR_HEIGHT), bar.size.y))
			draw_style_box(Ui.box(Color("ffc93c"), Ui.INK, BAR_HEIGHT * 0.5, 3.0), fill)
