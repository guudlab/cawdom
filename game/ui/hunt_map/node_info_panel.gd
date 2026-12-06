class_name NodeInfoPanel
extends PanelContainer
## Av Yolu'nda seçilen noktanın kartı (sağdan kayarak açılır): adı, türü,
## düşmanları, zorluğu, ödülleri, katılma koşulu ve Başlat düğmesi. Boss
## noktasında koyu "tanıtım" kartı olur: büyük portre ve bossun sözü.
##
## Yalnızca gösterir ve istek yayar; avı başlatmak ve sandığı açmak harita
## ekranının (ve sunucunun) işidir.

signal start_requested(index: int)
signal team_requested(index: int)
signal claim_requested(index: int)
signal close_requested()

const WIDTH: float = 410.0
const BOSS_FILL: Color = Color("3a2152")
const BOSS_EDGE: Color = Color("e0567c")

var index: int = -1
## Kartın yeri harita ekranından gelir (`base_x`); açılırken sağdan `slide` kadar kayar.
var base_x: float = 0.0:
	set(value):
		base_x = value
		position.x = base_x + slide
var slide: float = 0.0:
	set(value):
		slide = value
		position.x = base_x + slide
var _box: VBoxContainer
var _slide: Tween


func _init() -> void:
	name = "NodeInfoPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(WIDTH, 0.0)
	visible = false
	_box = Ui.vbox(9)
	add_child(_box)


func is_open() -> bool:
	return visible and index >= 0


## Noktanın kartını doldurur ve (kapalıysa) kaydırarak açar.
func show_node(node_index: int, progress: Dictionary, busy: bool = false) -> void:
	var was_open := is_open()
	index = node_index
	_fill(progress, busy)
	if not was_open:
		visible = true
		_animate(true)


func close() -> void:
	if not visible:
		return
	index = -1
	if LocalProfile.reduce_effects:
		visible = false
		return
	_animate(false)


func _animate(opening: bool) -> void:
	if _slide != null:
		_slide.kill()
	if LocalProfile.reduce_effects:
		modulate.a = 1.0
		return
	_slide = create_tween().set_parallel()
	if opening:
		slide = 60.0
		modulate.a = 0.0
		_slide.tween_property(self, "slide", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_slide.tween_property(self, "modulate:a", 1.0, 0.14)
	else:
		_slide.tween_property(self, "modulate:a", 0.0, 0.12)
		_slide.chain().tween_callback(func() -> void:
			visible = false
			modulate.a = 1.0)


func _fill(progress: Dictionary, busy: bool) -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()
	var node := HuntPath.node(index)
	var kind := HuntPath.kind(index)
	var state := HuntPath.state(progress, index)
	var chapter := HuntPath.chapter_of(index)
	var boss := kind == HuntPath.Kind.BOSS
	var ink := Color.WHITE if boss else Ui.INK
	var soft := Color(1, 1, 1, 0.78) if boss else Color(Ui.INK, 0.72)

	var style: StyleBoxFlat
	if boss:
		style = Ui.box(BOSS_FILL, Ui.INK, 26.0, 5.0)
		style.border_color = Ui.INK
		style.shadow_color = Ui.INK
		style.shadow_size = 1
		style.shadow_offset = Vector2(0.0, 7.0)
	else:
		style = Ui.cream_card(26.0)
	add_theme_stylebox_override("panel", Ui.padded(style, 22, 16, 22, 18))

	# Üst satır: bölüm ve sıra, sağda kapat.
	var head := Ui.hbox(8)
	_box.add_child(head)
	var range_ := HuntPath.chapter_range(chapter)
	var spaced := FontVariation.new()
	spaced.base_font = Ui.FONT_BODY
	spaced.spacing_glyph = 2
	var where := Ui.text("BÖLÜM %d  ·  %s" % [chapter + 1, HuntChapters.display_name(chapter).to_upper()], 15,
			Color("ffb3c6") if boss else Color("1f6fd6"))
	where.add_theme_font_override("font", spaced)
	where.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	where.clip_text = true
	head.add_child(where)
	var close_button := Ui.icon_button("close", ButtonSkin.Role.QUIET, 46.0, 20.0)
	close_button.name = "InfoClose"
	close_button.pressed.connect(func() -> void: close_requested.emit())
	head.add_child(close_button)

	if boss:
		_boss_header(chapter, state)
	else:
		var title_row := Ui.hbox(12)
		_box.add_child(title_row)
		title_row.add_child(_kind_chip(kind, state))
		var title := Ui.text(HuntPath.title(index), 32, ink, true)
		title_row.add_child(title)
		var step := Ui.text("%d/%d" % [int(node.get("step", 1)), range_.y - range_.x], 18, soft, false, true)
		step.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		step.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		title_row.add_child(step)
		var blurb := Ui.text(str(node.get("blurb", "")), 18, soft, false, true)
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		blurb.custom_minimum_size.x = WIDTH - 44.0
		_box.add_child(blurb)

	if kind == HuntPath.Kind.CHEST:
		_chest_body(node, state, busy)
		return

	# Düşmanlar.
	_box.add_child(_section("Düşmanlar", ink))
	var enemies := HFlowContainer.new()
	enemies.add_theme_constant_override("h_separation", 8)
	enemies.add_theme_constant_override("v_separation", 8)
	enemies.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(enemies)
	for enemy: String in HuntPath.enemy_kinds(index):
		enemies.add_child(_chip(HuntPath.enemy_name(enemy), "skull_fill", Color("efe4cf") if not boss \
				else Color("57346f"), ink))
	if HuntPath.has_elite(index):
		enemies.add_child(_chip("Elit", "star_fill", Color("ffd66b"), Ui.INK))

	# Zorluk ve dalga sayısı.
	var facts := Ui.hbox(18)
	_box.add_child(facts)
	var pips := Ui.hbox(3)
	var level := HuntPath.difficulty_level(index)
	for i in 5:
		pips.add_child(Ui.icon_rect("skull_fill", 22.0, Color("e2456a") if i < level else Color(ink, 0.2)))
	var difficulty := Ui.vbox(2)
	difficulty.add_child(Ui.text("Zorluk", 15, soft, false, true))
	difficulty.add_child(pips)
	facts.add_child(difficulty)
	var waves := Ui.vbox(2)
	waves.add_child(Ui.text("Dalga", 15, soft, false, true))
	waves.add_child(Ui.text(str(HuntPath.wave_limit(index)), 22, ink, true))
	facts.add_child(waves)
	var team := Ui.vbox(2)
	team.add_child(Ui.text("Takım", 15, soft, false, true))
	team.add_child(Ui.text("1-%d oyuncu" % Session.MAX_PLAYERS, 20, ink, true))
	facts.add_child(team)

	# Ödüller.
	_box.add_child(_section("Ödüller", ink))
	var rewards := HFlowContainer.new()
	rewards.add_theme_constant_override("h_separation", 8)
	rewards.add_theme_constant_override("v_separation", 8)
	rewards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(rewards)
	var replay := HuntPath.is_replay(progress, index)
	rewards.add_child(_reward_chip(load("res://assets/ui/rewards/reward_level.png") as Texture2D,
			"+%d XP" % HuntPath.victory_xp(index), boss))
	rewards.add_child(_reward_chip(RewardArt.gold_texture(), "Altın", boss))
	if boss:
		rewards.add_child(_reward_chip(RewardArt.chest_texture("gold"), "Boss sandığı", boss))
	if replay:
		var note := Ui.text("Geçtiğin bir av: tekrar oynarsan ödül azalır.", 16, soft, false, true)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size.x = WIDTH - 44.0
		_box.add_child(note)

	_actions(state, progress, busy)


func _boss_header(chapter: int, state: int) -> void:
	var row := Ui.hbox(14)
	_box.add_child(row)
	var portrait := UiPortrait.new(96.0, BOSS_EDGE, 0.5, Color("251634"))
	portrait.set_texture(Ui.portrait(HuntChapters.text(chapter, "boss_portrait", "boss_bramble_king")))
	portrait.set_gray(state == HuntPath.State.LOCKED)
	row.add_child(portrait)
	var info := Ui.vbox(4)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	var ribbon := Ui.panel(Ui.padded(Ui.box(BOSS_EDGE, Ui.INK, 12.0, 3.0), 12, 1, 12, 2))
	ribbon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ribbon.add_child(Ui.text("BOSS", 17, Color.WHITE, true))
	info.add_child(ribbon)
	var title := Ui.text(HuntPath.title(index), 32, Color.WHITE, true)
	Ui.outline(title, 6)
	info.add_child(title)
	var quote := Ui.text("“%s”" % HuntChapters.text(chapter, "boss_intro"), 17, Color(1, 1, 1, 0.8), false, true)
	quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote.custom_minimum_size.x = WIDTH - 44.0 - 110.0
	info.add_child(quote)


func _chest_body(node: Dictionary, state: int, busy: bool) -> void:
	var chest := str(node.get("chest", "gold"))
	var row := Ui.hbox(16)
	_box.add_child(row)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(120, 120)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(holder)
	if state == HuntPath.State.REWARD:
		var rays := SunRays.new(Color(1.0, 0.9, 0.5, 0.35), 90.0)
		rays.size = holder.custom_minimum_size
		holder.add_child(rays)
	var picture := TextureRect.new()
	picture.texture = RewardArt.chest_texture(chest) if state != HuntPath.State.CLAIMED \
			else load("res://assets/ui/rewards/reward_chest_open.png") as Texture2D
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size = holder.custom_minimum_size
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if state == HuntPath.State.LOCKED:
		picture.modulate = Color(0.6, 0.58, 0.68)
	holder.add_child(picture)
	var info := Ui.vbox(4)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	info.add_child(Ui.text(ChestRules.display_name(chest), 24, Ui.INK, true))
	info.add_child(Ui.text("Altın, malzeme, eşya şansı", 17, Color(Ui.INK, 0.7), false, true))
	match state:
		HuntPath.State.REWARD:
			var open := ShinyButton.new("SANDIĞI AÇ", "Ödülün seni bekliyor", 34)
			open.name = "ClaimChest"
			open.custom_minimum_size = Vector2(WIDTH - 44.0, 92.0)
			open.disabled = busy
			open.pressed.connect(func() -> void: claim_requested.emit(index))
			_box.add_child(open)
		HuntPath.State.CLAIMED:
			_box.add_child(_state_line("check", "Açıldı. Ödüller çantanda.", Color("2e9e4f")))
		_:
			_box.add_child(_state_line("lock", HuntPath.lock_reason(Backend.progress, index), Color("8a5a2b")))


func _actions(state: int, progress: Dictionary, busy: bool) -> void:
	var boss := HuntPath.kind(index) == HuntPath.Kind.BOSS
	if state == HuntPath.State.LOCKED:
		_box.add_child(_state_line("lock", HuntPath.lock_reason(progress, index),
				Color("ffb3c6") if boss else Color("8a5a2b")))
		var locked := Ui.button("Kilitli", ButtonSkin.Role.QUIET, 26)
		locked.name = "StartLocked"
		locked.icon = Ui.icon("lock")
		locked.expand_icon = true
		locked.add_theme_constant_override("icon_max_width", 26)
		locked.disabled = true
		locked.custom_minimum_size = Vector2(WIDTH - 44.0, 70.0)
		_box.add_child(locked)
		return
	var start := ShinyButton.new("BAŞLAT" if state == HuntPath.State.CURRENT else "TEKRAR OYNA",
			"Co-op  ·  1-%d oyuncu" % Session.MAX_PLAYERS, 38)
	start.name = "StartNode"
	start.custom_minimum_size = Vector2(WIDTH - 44.0, 86.0)
	start.disabled = busy
	start.pressed.connect(func() -> void: start_requested.emit(index))
	_box.add_child(start)
	var team := Ui.button("Arkadaşlarla oyna", ButtonSkin.Role.NEUTRAL, 22)
	team.name = "StartTeam"
	team.icon = Ui.icon("party")
	team.expand_icon = true
	team.add_theme_constant_override("icon_max_width", 26)
	team.custom_minimum_size = Vector2(WIDTH - 44.0, 58.0)
	team.disabled = busy
	team.pressed.connect(func() -> void: team_requested.emit(index))
	_box.add_child(team)


func _kind_chip(kind: int, state: int) -> Control:
	var color := Ui.GOLD if state == HuntPath.State.CURRENT else Color("4cc46a")
	if state == HuntPath.State.LOCKED:
		color = Color("b8b1cb")
	var chip := Ui.panel(Ui.padded(Ui.box(color, Ui.INK, 22.0, 3.0), 8, 8, 8, 8))
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var icon_name := "sword"
	if kind == HuntPath.Kind.CHEST:
		icon_name = "star_fill"
	elif state == HuntPath.State.COMPLETED:
		icon_name = "check"
	elif state == HuntPath.State.LOCKED:
		icon_name = "lock"
	chip.add_child(Ui.icon_rect(icon_name, 24.0, Color.WHITE if state != HuntPath.State.LOCKED else Ui.INK))
	return chip


func _section(title: String, color: Color) -> Label:
	var label := Ui.text(title.to_upper(), 15, Color(color, 0.6))
	var spaced := FontVariation.new()
	spaced.base_font = Ui.FONT_BODY
	spaced.spacing_glyph = 2
	label.add_theme_font_override("font", spaced)
	return label


func _chip(text: String, icon_name: String, fill: Color, color: Color) -> PanelContainer:
	var chip := Ui.panel(Ui.padded(Ui.box(fill, Ui.INK, 16.0, 3.0), 10, 4, 12, 5))
	var row := Ui.hbox(6)
	chip.add_child(row)
	row.add_child(Ui.icon_rect(icon_name, 18.0, color))
	row.add_child(Ui.text(text, 18, color, false, true))
	return chip


func _reward_chip(texture: Texture2D, text: String, dark: bool) -> PanelContainer:
	var fill := Color("57346f") if dark else Color("fff1cf")
	var chip := Ui.panel(Ui.padded(Ui.box(fill, Ui.INK, 18.0, 3.0), 6, 4, 12, 4))
	var row := Ui.hbox(6)
	chip.add_child(row)
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(36, 36)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(picture)
	var label := Ui.text(text, 18, Color.WHITE if dark else Ui.INK, true)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return chip


func _state_line(icon_name: String, text: String, color: Color) -> HBoxContainer:
	var row := Ui.hbox(8)
	row.add_child(Ui.icon_rect(icon_name, 22.0, color))
	var label := Ui.text(text, 18, color, false, true)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = WIDTH - 80.0
	row.add_child(label)
	return row
