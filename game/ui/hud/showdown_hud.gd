class_name ShowdownHud
extends Control
## Kuzgun Kapışı'nın ekran arayüzü (GameHud'un içinde, yalnızca bu modda):
##
##  - Üst orta: KALAN oyuncu kartı (zehrin süresi yazmaz; Kaan'ın isteği).
##  - Sağ üst: kim kimi düşürdü akışı.
##  - Sol alt, çubuğun üstü: toplanan Güç Tüyü ve verdiği güç.
##  - Başlangıçta "Hayatta kalan tek kişi ol!" ve oyunun 3-2-1 sayacı.
##  - Bitince sıra, kupa ve iki düğme (Tekrar oyna, Lobiye dön).
##
## Hiçbir yerde "bot" yazmaz: rakipler oyuncu adlarıyla görünür.
## Yalnızca görseldir; değerler DuelDirector ve ShowdownDirector'dan eşitlenir.

signal again_pressed()
signal leave_pressed()

const FEATHER: Texture2D = preload("res://assets/ui/rewards/reward_feather.png")
const FEED_TOP: float = 104.0
const POWER_BOTTOM: float = 330.0

var roster: PlayerRoster

var _top: PanelContainer
var _count_label: Label
var _feed: VBoxContainer
var _feed_key: String = ""
var _power: PanelContainer
var _power_title: Label
var _power_sub: Label
var _ribbon: PanelContainer
var _countdown: StartCountdown
var _result: PanelContainer
var _rank_label: Label
var _result_title: Label
var _result_sub: Label
var _result_reward: Label
var _again: Button
var _shown_phase: int = -1


func _init() -> void:
	name = "ShowdownHud"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_top()
	_build_feed()
	_build_power()
	_build_ribbon()
	_countdown = StartCountdown.new()
	add_child(_countdown)
	_build_result()
	apply_safe_area()


func _build_top() -> void:
	_top = Ui.panel(Ui.padded(Ui.cream_card(26.0), 18, 8, 26, 8))
	_top.name = "AliveCard"
	_top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_top.custom_minimum_size = Vector2(240, 84)
	add_child(_top)
	var row := Ui.hbox(16)
	_top.add_child(row)
	row.add_child(Ui.icon_rect("heroes", 46.0, Ui.INK))
	var column := Ui.vbox(0)
	row.add_child(column)
	column.add_child(Ui.text("KALAN", 16, Color("6e6590"), true))
	_count_label = Ui.text("10 / 10", 34, Ui.INK, true)
	column.add_child(_count_label)


func _build_feed() -> void:
	_feed = Ui.vbox(6)
	_feed.name = "KillFeed"
	_feed.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_feed.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_feed.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(_feed)


func _build_power() -> void:
	_power = Ui.panel(Ui.padded(Ui.dark_box(22.0, 0.8), 12, 6, 16, 6))
	_power.name = "PowerCard"
	_power.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_power.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_power)
	var row := Ui.hbox(10)
	_power.add_child(row)
	var feather := TextureRect.new()
	feather.texture = FEATHER
	feather.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	feather.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	feather.custom_minimum_size = Vector2(46, 46)
	row.add_child(feather)
	var column := Ui.vbox(0)
	row.add_child(column)
	_power_title = Ui.text("Güç Tüyü  0", 24, Color("7cc8ff"), true)
	column.add_child(_power_title)
	_power_sub = Ui.text("", 17, Ui.MUTED, false, true)
	column.add_child(_power_sub)


func _build_ribbon() -> void:
	_ribbon = Ui.panel(Ui.padded(Ui.dark_box(34.0, 0.78), 46, 10, 46, 14))
	_ribbon.name = "GoalRibbon"
	var style := _ribbon.get_theme_stylebox("panel") as StyleBoxFlat
	style.border_color = Ui.GOLD_LIGHT
	style.set_border_width_all(4)
	_ribbon.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_ribbon.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(_ribbon)
	var column := Ui.vbox(0)
	_ribbon.add_child(column)
	var small := Ui.text("KUZGUN KAPIŞI", 22, Ui.MUTED, true)
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(small)
	var title := Ui.text("Hayatta kalan tek kişi ol!", 54, Ui.GOLD_LIGHT, true)
	Ui.drop_shadow(title, 5)
	column.add_child(title)
	_ribbon.visible = false


func _build_result() -> void:
	_result = Ui.panel(Ui.padded(Ui.dark_box(34.0, 0.88), 48, 18, 48, 22))
	_result.name = "ShowdownResult"
	var style := _result.get_theme_stylebox("panel") as StyleBoxFlat
	style.border_color = Ui.GOLD_LIGHT
	style.set_border_width_all(4)
	_result.set_anchors_preset(Control.PRESET_CENTER)
	_result.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_result.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_result)
	var column := Ui.vbox(6)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	_result.add_child(column)
	_rank_label = Ui.text("1.", 96, Ui.GOLD_LIGHT, true)
	_rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.drop_shadow(_rank_label, 6)
	column.add_child(_rank_label)
	_result_title = Ui.text("", 40, Color.WHITE, true)
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_result_title)
	_result_sub = Ui.text("", 22, Ui.MUTED, false, true)
	_result_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_result_sub)
	_result_reward = Ui.text("", 26, Ui.GOLD, true)
	_result_reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_result_reward)
	var buttons := Ui.hbox(18)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(buttons)
	_again = Ui.button("Tekrar oyna", ButtonSkin.Role.PRIMARY, 26)
	_again.name = "ShowdownAgainButton"
	_again.custom_minimum_size = Vector2(250, Ui.TOUCH_MIN)
	_again.pressed.connect(func() -> void: again_pressed.emit())
	buttons.add_child(_again)
	var leave := Ui.button("Lobiye dön", ButtonSkin.Role.NEUTRAL, 26)
	leave.name = "ShowdownLeaveButton"
	leave.custom_minimum_size = Vector2(230, Ui.TOUCH_MIN)
	leave.pressed.connect(func() -> void: leave_pressed.emit())
	buttons.add_child(leave)
	_result.visible = false


## Kenardakiler cihazın güvenli alanına göre (bkz. SafeArea).
func apply_safe_area() -> void:
	var top := SafeArea.top_margin(22.0)
	_top.offset_top = top
	_top.offset_left = -120.0
	_top.offset_right = 120.0
	_feed.offset_top = SafeArea.top_margin(FEED_TOP)
	_feed.offset_right = -SafeArea.right - 24.0
	_feed.offset_left = _feed.offset_right - 440.0
	_power.offset_left = SafeArea.left + 60.0
	_power.offset_bottom = -POWER_BOTTOM
	# Hedef yazısı ekranın ortasındaki sayacın altında durur.
	_ribbon.offset_top = get_viewport_rect().size.y * StartCountdown.CENTER_Y + 118.0 \
			if is_inside_tree() else 360.0
	_ribbon.offset_left = -480.0
	_ribbon.offset_right = 480.0


func _ready() -> void:
	apply_safe_area()
	get_viewport().size_changed.connect(apply_safe_area)


## "Tekrar oyna" düğmesinin durumu (bastıysa bekler).
func set_ready(sent: bool) -> void:
	_again.text = "Hazırlanıyor..." if sent else "Tekrar oyna"
	_again.disabled = sent


func _process(_delta: float) -> void:
	var on := ShowdownDirector.is_on() and roster != null
	visible = on
	if not on:
		_shown_phase = -1
		_countdown.hide_now()
		return
	var duel := DuelDirector.current
	var show := ShowdownDirector.current
	var local := roster.local_avatar()
	var phase := duel.phase
	var players := 0
	for avatar in roster.slots:
		if avatar.peer_id != 0:
			players += 1
	var standing := show.alive if phase == DuelRules.Phase.FIGHT or phase == DuelRules.Phase.FINISHED else players
	_count_label.text = "%d / %d" % [standing, maxi(players, 1)]

	var counting := phase == DuelRules.Phase.COUNTDOWN
	_ribbon.visible = counting
	if counting:
		_countdown.show_number(maxi(duel.countdown_left, 1))
	elif _countdown.shown > 0:
		if phase == DuelRules.Phase.FIGHT:
			_countdown.show_go()
		else:
			_countdown.hide_now()
	if phase != _shown_phase:
		_shown_phase = phase
		if phase == DuelRules.Phase.COUNTDOWN:
			set_ready(false)

	_feed.visible = not counting
	_update_feed(show)
	_update_power(local)
	var finished := phase == DuelRules.Phase.FINISHED and local != null
	_result.visible = finished
	_top.visible = not finished
	if finished:
		_update_result(show, local)


func _update_feed(show: ShowdownDirector) -> void:
	var key := ",".join(show.feed)
	if key == _feed_key:
		return
	_feed_key = key
	for child in _feed.get_children():
		child.queue_free()
	var rows := show.feed_rows()
	rows.reverse()
	for row in rows:
		if row.size() < 2:
			continue
		_feed.add_child(_feed_row(row[0], row[1]))


func _feed_row(killer: String, victim: String) -> Control:
	var panel := Ui.panel(Ui.padded(Ui.dark_box(16.0, 0.72), 14, 4, 14, 4))
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	var row := Ui.hbox(10)
	panel.add_child(row)
	var poison := killer == ShowdownDirector.ZONE_NAME
	row.add_child(Ui.text(killer, 20, Color("b6ff8a") if poison else Color("ff9b8a"), true))
	row.add_child(Ui.icon_rect("skull_fill", 22.0, Ui.CREAM))
	row.add_child(Ui.text(victim, 20, Ui.CREAM, true))
	return panel


func _update_power(local: Player) -> void:
	var count := local.power_feathers if local != null else 0
	_power.visible = local != null and not local.is_downed() \
			and DuelDirector.current.phase == DuelRules.Phase.FIGHT
	_power_title.text = "Güç Tüyü  %d" % count
	var percent := roundi((ShowdownRules.feather_damage_scale(count) - 1.0) * 100.0)
	_power_sub.text = "+%d%% hasar ve can" % percent if count > 0 else "Sandık kır, tüy topla"


func _update_result(show: ShowdownDirector, local: Player) -> void:
	var rank := show.rank_of(local.slot)
	if rank <= 0:
		rank = show.local_rank if show.local_rank > 0 else 1
	_rank_label.text = "%d." % rank
	_rank_label.add_theme_color_override("font_color", Ui.GOLD_LIGHT if rank <= 3 else Ui.CREAM)
	if rank == 1:
		_result_title.text = "Kazandın! Son kalan sensin"
		_result_sub.text = "Kuzgun Kapışı'nın tek galibi"
	else:
		_result_title.text = "%d. oldun" % rank
		var by := _killer_of(show, local)
		_result_sub.text = ("Seni %s düşürdü" % by) if by != "" else "Bir dahakine!"
	if show.local_reward_shown:
		# PLACEHOLDER (TEST MODU): kupa ve YP cihazdaki test kaydına yazıldı.
		_result_reward.text = "Kupa %+d  ·  +%d YP" % [show.local_trophy_delta, show.local_pass_points]
	else:
		_result_reward.text = ""


func _killer_of(show: ShowdownDirector, local: Player) -> String:
	var mine := local.shown_name()
	var rows := show.feed_rows()
	for i in range(rows.size() - 1, -1, -1):
		if rows[i].size() >= 2 and rows[i][1] == mine:
			return rows[i][0]
	return ""
