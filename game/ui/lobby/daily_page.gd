class_name DailyPage
extends UiPage
## Günün Avı sayfası (tam sayfa; eski Günün Avı penceresinin yerine). Solda
## sayfanın yıldızı olan günün bossu (3B), altında adı ve günün kuralı. Sağda
## bugünkü en iyi puan, puan eşiklerindeki sandıklar (ChestTrack), herkese
## verilen lütuflar (dokununca etkisi yazar), kalan hak ve giriş düğmeleri. Başlığın yanında günün
## yenilenmesine kalan süre durur.
##
## Kayıt backend'dedir (bkz. DailyRules): hak girişte düşer, sandığı backend
## verir; bu sayfa yalnızca gösterir ve ister.

signal chest_opened(title: String, chest_id: String, cards: Array)
## Tek başına ya da oda kurarak gir (hak düşülmüştür).
signal solo_requested()
signal team_requested()

## Sayfanın rengi: [ışığın ortası, orta ton, kenar].
const COLORS: Array = [Color("ffb45e"), Color("d9432f"), Color("3d0c2a")]
const MODEL: String = "res://assets/characters/meshy/%s/%s.glb"
const BOSS_MIN: float = 360.0
## Bossun görüş alanının sahneden taşması (üst, alt).
const BOSS_BLEED: Vector2 = Vector2(24, 44)
const SIDE_MIN: float = 600.0
const GAP: int = 28
const BOON_CHIP: float = 52.0
const DOT: float = 22.0
const DOT_ON: Color = Color("ffe05a")
const DOT_OFF: Color = Color(0.1, 0.03, 0.15, 0.45)

var _state: Dictionary = {}
var _busy: bool = false
var _today: String = ""
var _boss_shown: String = ""
var _boon_shown: String = ""

var _stage: Control
var _boss_name: Label
var _rule: HBoxContainer
var _rule_tag: PanelContainer
var _rule_label: Label
var _rule_text: Label
var _score: Label
var _week: Label
var _track: ChestTrack
var _boons: HBoxContainer
var _line: Label
var _tries: HBoxContainer
var _status: Label
var _solo: Button
var _team: Button


func _init() -> void:
	super._init("Günün Avı", COLORS)
	name = "DailyPage"

	var row := Ui.hbox(GAP)
	row.name = "Row"
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.add_child(row)

	# Günün bossu: sayfanın yıldızı. Altında adı ve günün kuralı.
	var boss_column := Ui.vbox(4)
	boss_column.name = "Boss"
	boss_column.custom_minimum_size = Vector2(BOSS_MIN, 0)
	boss_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(boss_column)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.item_rect_changed.connect(_aim_light)
	boss_column.add_child(_stage)
	_boss_name = PageSkin.text("", 52)
	_boss_name.name = "BossName"
	boss_column.add_child(_boss_name)
	_rule = Ui.hbox(10)
	_rule.name = "RuleRow"
	boss_column.add_child(_rule)
	_rule_tag = Ui.panel(Ui.padded(Ui.box(Color.WHITE, Color.WHITE, 17.0, 0.0), 14, 2, 14, 2))
	_rule_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rule.add_child(_rule_tag)
	_rule_label = Ui.text("", 18, Color("c8362c"), true)
	_rule_label.name = "Rule"
	_rule_tag.add_child(_rule_label)
	_rule_text = PageSkin.text("", Ui.TEXT_MIN, PageSkin.TEXT, false)
	_rule_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rule_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rule_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rule.add_child(_rule_text)

	# Sağ: puan, sandık yolu, lütuflar, kalan hak ve giriş.
	var side := Ui.vbox(10)
	side.name = "Side"
	side.custom_minimum_size = Vector2(SIDE_MIN, 0)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_stretch_ratio = 1.15
	row.add_child(side)

	var head := Ui.hbox(12)
	side.add_child(head)
	var score_column := Ui.vbox(-14)
	score_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(score_column)
	score_column.add_child(PageSkin.text("BUGÜNKÜ PUANIN", Ui.TEXT_MIN, PageSkin.TEXT_SOFT))
	_score = PageSkin.text("", 76)
	_score.name = "Score"
	score_column.add_child(_score)
	var week_column := Ui.vbox(-4)
	week_column.alignment = BoxContainer.ALIGNMENT_END
	week_column.tooltip_text = "Her günün en iyi puanı eklenir, pazartesi sıfırlanır"
	head.add_child(week_column)
	var week_title := PageSkin.text("Bu hafta toplam", Ui.TEXT_MIN, PageSkin.TEXT_SOFT, false)
	week_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	week_column.add_child(week_title)
	_week = PageSkin.text("", 32)
	_week.name = "WeekTotal"
	_week.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	week_column.add_child(_week)
	var week_gap := Control.new()
	week_gap.custom_minimum_size = Vector2(0, 14)
	week_column.add_child(week_gap)

	_track = ChestTrack.new()
	_track.name = "DailyChests"
	_track.claim_pressed.connect(_claim)
	side.add_child(_track)

	var info := Ui.hbox(10)
	side.add_child(info)
	var same := PageSkin.text("Herkes aynı lütuflarla", Ui.TEXT_MIN, PageSkin.TEXT_SOFT, false)
	same.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_child(same)
	_boons = Ui.hbox(8)
	_boons.name = "DailyBoons"
	info.add_child(_boons)
	var info_gap := Control.new()
	info_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(info_gap)
	var tries_title := PageSkin.text("Kalan hak", Ui.TEXT_MIN, PageSkin.TEXT_SOFT, false)
	tries_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_child(tries_title)
	_tries = Ui.hbox(8)
	_tries.name = "Tries"
	_tries.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_child(_tries)
	# Tek satır: olağan halde avın kuralı, bir lütfa dokununca o lütfun etkisi.
	_line = PageSkin.text("", Ui.TEXT_MIN, PageSkin.TEXT_SOFT, false)
	_line.name = "Line"
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_line)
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
	buttons.alignment = BoxContainer.ALIGNMENT_END
	side.add_child(buttons)
	_team = Ui.button("Takımla gir", ButtonSkin.Role.LIGHT, 26)
	_team.name = "Team"
	_team.custom_minimum_size = Vector2(210, 84)
	_team.size_flags_vertical = Control.SIZE_SHRINK_END
	_team.pressed.connect(_enter.bind(true))
	buttons.add_child(_team)
	_solo = Ui.button("TEK BAŞINA GİR", ButtonSkin.Role.PRIMARY, 30)
	_solo.name = "Solo"
	_solo.custom_minimum_size = Vector2(300, 96)
	_solo.pressed.connect(_enter.bind(false))
	buttons.add_child(_solo)

	Backend.progress_changed.connect(func(progress: Dictionary) -> void:
		if is_open():
			show_progress(progress, _today))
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
	_today = today if today != "" else LootRules.today_utc()
	_state = DailyRules.state_of(progress, _today)
	_fill_wallet()
	_fill_boss()

	var best := int(_state["best"])
	_score.text = DailyRules.format_score(best)
	_week.text = DailyRules.format_score(int(_state["week_total"]))
	var claimed: Array = _state.get("claimed", [])
	var entries: Array = []
	for entry: Array in DailyRules.chests():
		var threshold := int(entry[0])
		entries.append({"id": threshold, "at": float(threshold), "label": DailyRules.format_score(threshold),
			"chest": str(entry[1]), "claimed": claimed.has(threshold), "name": "DailyChest_%d" % threshold})
	_track.show_track(entries, float(best))

	_fill_boons()
	var left := DailyRules.tries_left(_state)
	_clear(_tries)
	_tries.tooltip_text = "Kalan hak: %d / %d" % [left, DailyRules.tries()]
	for index in DailyRules.tries():
		var on := index < left
		var dot := Ui.panel(Ui.box(DOT_ON if on else DOT_OFF, DOT_ON if on else DOT_OFF, DOT * 0.5, 0.0))
		dot.name = "Try%d" % index
		dot.custom_minimum_size = Vector2(DOT, DOT)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_tries.add_child(dot)
	_solo.disabled = left <= 0
	_team.disabled = left <= 0
	Ui.set_button_role(_solo, ButtonSkin.Role.PRIMARY if left > 0 else ButtonSkin.Role.QUIET)
	Ui.set_button_role(_team, ButtonSkin.Role.LIGHT if left > 0 else ButtonSkin.Role.QUIET)
	_fill_line()
	_update_clock()


## Lütufların altındaki kısa satır: avın kuralı ya da hak bittiyse o.
static func hint_text(tries_left: int) -> String:
	if tries_left <= 0:
		return "Bugünkü hakların bitti"
	return "%d dakika · verdiğin hasar puanın olur" % roundi(DailyRules.seconds() / 60.0)


func _update_clock() -> void:
	set_note("clock", QuestRules.countdown(
			QuestRules.seconds_to_daily_reset(int(Time.get_unix_time_from_system()))), "Yeni ava kalan süre")


func _fill_wallet() -> void:
	var entries: Array = []
	if Backend.gold >= 0:
		entries.append({"icon": ItemIcons.named("coin"), "text": Ui.number(Backend.gold), "name": "Gold", "tip": "Altın"})
	set_wallet(entries)


## Zemindeki ışık bossun arkasından yayılır.
func _aim_light() -> void:
	if not is_inside_tree():
		return
	var rect := _stage.get_global_rect()
	set_light(rect.position + rect.size * Vector2(0.5, 0.56) - global_position)


func _fill_boss() -> void:
	var chapter := DailyRules.boss_chapter(_today)
	var kind := HuntChapters.boss_kind(chapter)
	if kind != _boss_shown:
		_boss_shown = kind
		_clear(_stage)
		var view := ModelView.new(MODEL % [kind, kind], Vector2(BOSS_MIN, 300), {
			"units": 100.0, "fill": 0.9, "pitch": 0.08, "yaw": 26.0, "rim": Color("ffd08a"), "ambient": 0.6})
		view.name = "BossView"
		view.set_anchors_preset(Control.PRESET_FULL_RECT)
		# Boss sütundan taşar: başı üst çubuğa, ayakları adının yanına iner.
		view.offset_top = -BOSS_BLEED.x
		view.offset_bottom = BOSS_BLEED.y
		_stage.add_child(view)
		if not view.has_model():
			# Ekransız süreçte (test) ya da model yoksa hazır portre.
			var portrait := PageSkin.picture(
					Ui.portrait(HuntChapters.text(chapter, "boss_portrait", "boss_bramble_king")), 220.0)
			portrait.name = "BossPortrait"
			portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
			_stage.add_child(portrait)
	_boss_name.text = DailyRules.boss_name(_today)
	var rule := TowerRules.rule(DailyRules.rule_id(_today))
	_rule.visible = not rule.is_empty()
	_rule_label.text = PageSkin.upper(str(rule.get("name", "")))
	_rule_text.text = str(rule.get("text", ""))


## Günün lütufları: yuvarlak çipte eşyanın resmi. Dokununca adı ve etkisi
## alttaki satırda görünür (telefonda ipucu balonu yoktur).
func _fill_boons() -> void:
	_clear(_boons)
	var levels := DailyRules.boons(_today)
	if not levels.has(_boon_shown):
		_boon_shown = ""
	for id: String in levels:
		var chip := Button.new()
		chip.name = "Boon_" + id
		chip.focus_mode = Control.FOCUS_NONE
		chip.custom_minimum_size = Vector2(BOON_CHIP, BOON_CHIP)
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var on := id == _boon_shown
		var fill := Color(1, 1, 1, 0.3) if on else PageSkin.CHIP
		var style := Ui.box(fill, fill, BOON_CHIP * 0.5, 0.0)
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			chip.add_theme_stylebox_override(state, style)
		var art := PageSkin.picture(ItemIcons.named(BoonRules.icon(id)), BOON_CHIP - 16.0)
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.offset_left = 8.0
		art.offset_top = 8.0
		art.offset_right = -8.0
		art.offset_bottom = -8.0
		chip.add_child(art)
		PressFeel.attach(chip, &"ui_toggle")
		chip.pressed.connect(_toggle_boon.bind(id))
		_boons.add_child(chip)


func _fill_line() -> void:
	if _boon_shown == "":
		_line.text = hint_text(DailyRules.tries_left(_state))
		_line.add_theme_color_override("font_color", PageSkin.TEXT_SOFT)
		return
	_line.text = "%s · %s" % [BoonRules.display_name(_boon_shown),
		BoonRules.describe(_boon_shown, int(DailyRules.boons(_today).get(_boon_shown, 1)))]
	_line.add_theme_color_override("font_color", PageSkin.TEXT)


func _toggle_boon(id: String) -> void:
	_boon_shown = "" if _boon_shown == id else id
	_fill_boons()
	_fill_line()


func _set_status(content: String) -> void:
	_status.text = content
	_status.visible = content != ""


func _enter(team: bool) -> void:
	if _busy:
		return
	if TestSave.enabled():
		_busy = true
		var result: Dictionary = await Backend.season("daily_start")
		_busy = false
		var error := str(result.get("error", ""))
		if error != "":
			_set_status(error)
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
		_set_status(error)
		return
	_set_status("")
	var chest := str(result.get("chest", ""))
	chest_opened.emit(PageSkin.upper(ChestRules.display_name(chest)), chest, result.get("cards", []))


static func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
