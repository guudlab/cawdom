class_name HeroSelectScreen
extends Control
## Kahraman seçme ekranı (tam sayfa). Lobide kahramana ya da "Kahramanlar"
## düğmesine dokununca açılır.
##
## Solda kahraman madalyonları (dokununca o kahramana geçilir), ortada büyük 3B
## kahraman (HeroSelectStage; parmakla döndürülür), arkasında sınıf renginde fon
## ve kahramanın dev harflerle adı, sağda kimliği (rol, can, hız, pasif, özel
## güç, geçmiş) ve altında "Seç" ile "Kostüm" düğmeleri. Kilitli kahraman
## karanlıkta durur; "Seç" yerine Mavi Tüy fiyatıyla "Aç" çıkar (HeroUnlockRules).
##
## Kural yoktur: seçim `hero_picked` ile lobiye bildirilir, kilit açma
## Backend.season("unlock_hero") ile sunucuya sorulur.

signal hero_picked(hero: int)
signal costume_requested(hero: int)
signal opened()
signal closed()

const PANEL_WIDTH: float = 440.0
const MEDAL: float = 86.0
const MEDAL_STEP: float = 100.0
const RAIL_TOP: float = 128.0
const ACTION_HEIGHT: float = 96.0
## Yeni rengin ekranı kaplama süresi.
const WIPE_SECONDS: float = 0.5
const OPEN_SECONDS: float = 0.14
const CLOSE_SECONDS: float = 0.16
## "Seç"ten sonra kutlama bu kadar izlenir, sonra lobiye dönülür.
const PICK_HOLD_SECONDS: float = 0.75
const BAR_HEALTH: Color = Color("ff5a6e")
const BAR_SPEED: Color = Color("4cc9f0")
## Dev ad yazısının en büyük boyu ve saydamlığı.
const NAME_SIZE_MAX: int = 300
const NAME_ALPHA: float = 0.26

var _stage: HeroSelectStage
var _backdrop: ColorRect
var _material: ShaderMaterial
var _big_name: Label
var _spin_area: Control
var _back: Button
var _title: Label
var _feather_pill: PanelContainer
var _feather_label: Label
var _medals: Array[Dictionary] = []
var _marker: Panel
var _panel: VBoxContainer
var _class_name: Label
var _sub: Label
var _level_chip: Label
var _element_chip: Label
var _difficulty_chip: Label
var _health_bar: UiBar
var _health_value: Label
var _speed_bar: UiBar
var _speed_value: Label
var _passive_name: Label
var _passive_text: Label
var _skill_name: Label
var _skill_text: Label
var _story: Label
var _actions: HBoxContainer
var _pick: Button
var _dress: Button
var _lock_plate: PanelContainer
var _flash: ColorRect

var _progress: Dictionary = {}
## Kullanılan (lobide duran) kahraman ve ekranda bakılan kahraman.
var _chosen: int = 0
var _view: int = 0
var _busy: bool = false
var _closing: bool = false
var _spin_velocity: float = 0.0
var _wipe: Tween
var _detail: Tween
var _fade: Tween


func _init() -> void:
	name = "HeroSelectScreen"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Lobi rozetlerinin (z 5) ve Sezon Yolu elinin (6) üstünde, pencerelerin (10) altında.
	z_index = 8

	_material = ShaderMaterial.new()
	_material.shader = preload("res://ui/lobby/hero_select_backdrop.gdshader")
	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.material = _material
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)

	_big_name = Ui.text("", NAME_SIZE_MAX, Color.WHITE, true)
	_big_name.name = "BigName"
	_big_name.rotation = deg_to_rad(-5.0)
	add_child(_big_name)

	_stage = HeroSelectStage.new()
	add_child(_stage)

	_spin_area = Control.new()
	_spin_area.name = "SpinArea"
	_spin_area.mouse_filter = Control.MOUSE_FILTER_STOP
	_spin_area.gui_input.connect(_on_spin_input)
	add_child(_spin_area)

	_lock_plate = Ui.panel(Ui.padded(Ui.dark_box(22.0, 0.92), 14, 6, 18, 6))
	_lock_plate.name = "LockPlate"
	var lock_row := Ui.hbox(8)
	_lock_plate.add_child(lock_row)
	lock_row.add_child(Ui.icon_rect("lock", 26.0, Ui.GOLD_LIGHT))
	lock_row.add_child(Ui.text("Kilitli", 24, Ui.GOLD_LIGHT, true))
	add_child(_lock_plate)

	_build_top()
	_build_rail()
	_build_panel()
	_build_actions()

	# Kilit açılınca ekranı bir an aydınlatan beyaz perde.
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	resized.connect(_layout)


# --- Dışarıdan ---

func is_open() -> bool:
	return visible and not _closing


## Ekranı açar. `origin`: dokunulan yer (renk oradan yayılır); verilmezse
## kahramanın durduğu yer.
func open(origin: Vector2 = Vector2.INF) -> void:
	if is_open():
		return
	_closing = false
	_busy = false
	_stage.build()
	_stage.set_running(true)
	_stage.set_costumes(_progress)
	visible = true
	_layout()
	_view = _chosen
	Sfx.play(&"ui_open")
	opened.emit()
	var look := _look(_view)
	# Açılış: lobinin koyu renginden sınıf rengine.
	_material.set_shader_parameter(&"light_a", Ui.NAVY)
	_material.set_shader_parameter(&"dark_a", Ui.NIGHT)
	_show_view(false)
	_stage.show_hero(_view, look[0], not _unlocked(_view), true)
	_start_wipe(origin if origin.is_finite() else _stage.hero_center(), look)
	if _fade != null:
		_fade.kill()
	if LocalProfile.reduce_effects:
		modulate.a = 1.0
		return
	modulate.a = 0.0
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", 1.0, OPEN_SECONDS)
	_enter()


## Kahraman sahnesini açılışta önceden kurar (bkz. BootWarmup).
func prewarm() -> void:
	_stage.prewarm()


func close() -> void:
	if not is_open():
		return
	_closing = true
	Sfx.play(&"ui_close")
	closed.emit()
	if _fade != null:
		_fade.kill()
	if LocalProfile.reduce_effects or not is_visible_in_tree():
		_finish_close()
		return
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", 0.0, CLOSE_SECONDS)
	_fade.tween_callback(_finish_close)


## Lobide kullanılan kahraman değişti.
func show_selected(hero: int) -> void:
	_chosen = hero
	if is_open():
		_refresh()


## Kayıt geldi: kilitler, seviyeler ve Mavi Tüy sayısı yenilenir.
func show_progress(progress: Dictionary) -> void:
	_progress = progress
	if is_open():
		_refresh()
		_stage.set_locked(not _unlocked(_view))


## Kahramanlara kayıttaki kostümlerini giydirir.
func show_costumes(progress: Dictionary) -> void:
	_progress = progress
	if is_open():
		_stage.set_costumes(progress)


func apply_safe_area() -> void:
	_layout()


# --- Kurulum ---

func _build_top() -> void:
	_back = Ui.icon_button("chevron_left", ButtonSkin.Role.NEUTRAL, Ui.TOUCH_MIN, 36.0)
	_back.name = "Back"
	_back.pressed.connect(close)
	add_child(_back)
	_title = Ui.text("Kahramanlar", 34, Color.WHITE, true)
	_title.name = "Title"
	Ui.drop_shadow(_title, 4)
	add_child(_title)

	_feather_pill = Ui.panel(Ui.padded(Ui.dark_box(24.0, 0.9), 10, 4, 18, 4))
	_feather_pill.name = "Feathers"
	var row := Ui.hbox(8)
	_feather_pill.add_child(row)
	var feather := TextureRect.new()
	feather.texture = load(WalletRules.texture_path("feathers"))
	feather.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	feather.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	feather.custom_minimum_size = Vector2(34, 34)
	feather.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(feather)
	_feather_label = Ui.text("0", 26, Color.WHITE, true)
	row.add_child(_feather_label)
	add_child(_feather_pill)


## Soldaki madalyonlar: her kahraman için yuvarlak portre. Bakılan kahramanın
## madalyonu büyür ve yanında işaret çıkar; kullanılan kahramanda onay rozeti,
## kilitlide kilit rozeti durur.
func _build_rail() -> void:
	_marker = Panel.new()
	_marker.name = "RailMarker"
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker.size = Vector2(10.0, 46.0)
	_marker.add_theme_stylebox_override("panel", Ui.box(Color.WHITE, Color.WHITE, 5.0, 0.0))
	add_child(_marker)
	for hero in HeroCatalog.count():
		var button := Button.new()
		button.name = "Medal%d" % hero
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.size = Vector2(MEDAL, MEDAL)
		button.pivot_offset = Vector2(MEDAL, MEDAL) * 0.5
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		PressFeel.attach(button, &"ui_toggle")
		button.pressed.connect(func() -> void: _go(hero))
		add_child(button)
		var portrait := UiPortrait.new(MEDAL, Ui.INK, 0.5, _look(hero)[1])
		portrait.set_texture(Ui.portrait(HeroCatalog.id_of(hero)))
		button.add_child(portrait)
		var badge := Panel.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.size = Vector2(34, 34)
		badge.position = Vector2(MEDAL - 30.0, MEDAL - 30.0)
		button.add_child(badge)
		var glyph := Ui.icon_rect("check", 20.0, Color.WHITE)
		glyph.position = Vector2(7, 7)
		glyph.size = Vector2(20, 20)
		badge.add_child(glyph)
		_medals.append({"button": button, "portrait": portrait, "badge": badge, "glyph": glyph})


func _build_panel() -> void:
	_panel = Ui.vbox(8)
	_panel.name = "Identity"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)

	_class_name = Ui.text("", 62, Color.WHITE, true)
	_class_name.name = "ClassName"
	Ui.drop_shadow(_class_name, 5)
	_class_name.add_theme_constant_override("line_spacing", -12)
	_panel.add_child(_class_name)
	_sub = Ui.text("", 23, Color.WHITE, true, true)
	_sub.name = "Role"
	_panel.add_child(_sub)

	var chips := Ui.hbox(8)
	_panel.add_child(chips)
	_level_chip = _chip(chips, Ui.GOLD, Ui.INK)
	_level_chip.name = "Level"
	_element_chip = _chip(chips, Color(Ui.NIGHT, 0.85), Color.WHITE)
	_difficulty_chip = _chip(chips, Color(Ui.NIGHT, 0.85), Color.WHITE)

	var stats := Ui.vbox(6)
	_panel.add_child(stats)
	var health := _stat(stats, "heart_fill", "Can", BAR_HEALTH)
	_health_bar = health[0]
	_health_value = health[1]
	var speed := _stat(stats, "dash", "Hız", BAR_SPEED)
	_speed_bar = speed[0]
	_speed_value = speed[1]

	var passive := _fact(_panel, "shield", "Pasif")
	_passive_name = passive[0]
	_passive_text = passive[1]
	var skill := _fact(_panel, "bolt", "Özel güç")
	_skill_name = skill[0]
	_skill_text = skill[1]

	_story = Ui.text("", 16, Ui.MUTED, false, true)
	_story.name = "Backstory"
	_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	_panel.add_child(_story)


func _chip(parent: Control, fill: Color, ink: Color) -> Label:
	var chip := Ui.panel(Ui.padded(Ui.box(fill, fill, 14.0, 0.0), 12, 1, 12, 2))
	var label := Ui.text("", 18, ink, true)
	chip.add_child(label)
	parent.add_child(chip)
	return label


## Simge + başlık + çubuk + sayı satırı. [çubuk, sayı etiketi] döner.
func _stat(parent: Control, icon_name: String, title: String, color: Color) -> Array:
	var row := Ui.hbox(10)
	parent.add_child(row)
	row.add_child(Ui.icon_rect(icon_name, 24.0, color))
	var label := Ui.text(title, 19, Color.WHITE, true, true)
	label.custom_minimum_size = Vector2(44, 0)
	row.add_child(label)
	var bar := UiBar.new(16.0, color)
	bar.back_color = Color(0, 0, 0, 0.35)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	var number := Ui.text("", 21, Color.WHITE, true)
	number.custom_minimum_size = Vector2(48, 0)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(number)
	return [bar, number]


## Simgeli bilgi satırı (pasif, özel güç). [ad etiketi, açıklama etiketi] döner.
func _fact(parent: Control, icon_name: String, kind: String) -> Array:
	var row := Ui.hbox(12)
	parent.add_child(row)
	var medal := Ui.panel(Ui.box(Color(1, 1, 1, 0.14), Color.TRANSPARENT, 14.0, 0.0))
	medal.custom_minimum_size = Vector2(48, 48)
	medal.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var glyph := Ui.icon_rect(icon_name, 28.0, Color.WHITE)
	glyph.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	medal.add_child(glyph)
	row.add_child(medal)
	var column := Ui.vbox(0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	var head := Ui.hbox(8)
	column.add_child(head)
	var tag := Ui.text(kind.to_upper(), 14, Color(1, 1, 1, 0.6), true)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(tag)
	var title := Ui.text("", 22, Color.WHITE, true)
	head.add_child(title)
	var text := Ui.text("", 17, Ui.CREAM, false, true)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(PANEL_WIDTH - 60.0, 0)
	text.add_theme_constant_override("line_spacing", -2)
	column.add_child(text)
	return [title, text]


func _build_actions() -> void:
	_actions = Ui.hbox(12)
	_actions.name = "Actions"
	add_child(_actions)
	_dress = Ui.icon_button("shirt", ButtonSkin.Role.NEUTRAL, ACTION_HEIGHT, 44.0)
	_dress.name = "Costume"
	_dress.pressed.connect(func() -> void: costume_requested.emit(_view))
	_actions.add_child(_dress)
	_pick = Ui.button("SEÇ", ButtonSkin.Role.PRIMARY, 40, &"ui_confirm")
	_pick.name = "Pick"
	_pick.custom_minimum_size = Vector2(0, ACTION_HEIGHT)
	_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pick.pressed.connect(_on_pick)
	_actions.add_child(_pick)


# --- Yerleşim ---

func _layout() -> void:
	if not visible:
		return
	var canvas := size
	var left := SafeArea.left
	var right := canvas.x - SafeArea.right
	_back.position = Vector2(left, SafeArea.top_margin(24.0))
	_title.position = Vector2(left + Ui.TOUCH_MIN + 16.0, SafeArea.top_margin(24.0) + 12.0)
	_feather_pill.reset_size()
	_feather_pill.position = Vector2(right - _feather_pill.size.x, SafeArea.top_margin(26.0))

	var panel_x := right - PANEL_WIDTH
	_panel.position = Vector2(panel_x, SafeArea.top_margin(20.0))
	_panel.size = Vector2(PANEL_WIDTH, 0)
	_actions.position = Vector2(panel_x, canvas.y - SafeArea.bottom_margin(22.0) - ACTION_HEIGHT)
	_actions.size = Vector2(PANEL_WIDTH, ACTION_HEIGHT)

	var rail_right := left + MEDAL + 30.0
	var edge := panel_x - 34.0
	# Kahraman, madalyonlarla koyu bölümün (orta yükseklikteki kenarı) ortasında.
	var hero_x := (rail_right + edge - canvas.y * 0.08) * 0.5
	_stage.set_hero_x(hero_x / canvas.x)
	_spin_area.position = Vector2(rail_right, 96.0)
	_spin_area.size = Vector2(edge - canvas.y * 0.16 - rail_right, canvas.y - 96.0)
	_material.set_shader_parameter(&"canvas", canvas)
	_material.set_shader_parameter(&"panel_edge", edge)
	_material.set_shader_parameter(&"hero", Vector2(hero_x, canvas.y * 0.5))
	_material.set_shader_parameter(&"motion", 0.0 if LocalProfile.reduce_effects else 1.0)
	for hero in _medals.size():
		(_medals[hero]["button"] as Control).position = _medal_spot(hero)
	_place_marker(false)
	_fit_big_name()
	_place_lock_plate()


func _medal_spot(hero: int) -> Vector2:
	return Vector2(SafeArea.left, RAIL_TOP + float(hero) * MEDAL_STEP)


func _place_marker(animate: bool) -> void:
	var spot := _medal_spot(_view) + Vector2(MEDAL + 12.0, (MEDAL - _marker.size.y) * 0.5)
	if animate and not LocalProfile.reduce_effects:
		create_tween().tween_property(_marker, "position", spot, 0.22) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_marker.position = spot


## Dev ad yazısı kahramanın arkasındaki boşluğa sığacak en büyük boyda durur.
func _fit_big_name() -> void:
	var from := SafeArea.left + MEDAL + 46.0
	var room := (size.x - SafeArea.right - PANEL_WIDTH - 60.0) - from
	var words := _big_name.text
	var font := Ui.font(true)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 100).x
	var points := clampi(int(100.0 * room / maxf(wide, 1.0)), 60, NAME_SIZE_MAX)
	_big_name.add_theme_font_size_override("font_size", points)
	_big_name.reset_size()
	_big_name.pivot_offset = _big_name.size * 0.5
	var head := _stage.hero_head()
	_big_name.position = Vector2(from + (room - _big_name.size.x) * 0.5,
		maxf(head.y + 70.0 - _big_name.size.y * 0.5, 40.0 - _big_name.size.y * 0.18))


func _place_lock_plate() -> void:
	_lock_plate.reset_size()
	var feet := _stage.hero_feet()
	_lock_plate.position = Vector2(feet.x - _lock_plate.size.x * 0.5, feet.y + 18.0)


# --- Gösterim ---

## Sınıf renkleri: [açık, koyu].
func _look(hero: int) -> Array:
	return HeroShowcase.LOOKS.get(HeroCatalog.id_of(hero), HeroShowcase.DEFAULT_LOOK)


func _unlocked(hero: int) -> bool:
	return HeroUnlockRules.is_unlocked(_progress, hero)


## Bakılan kahramana geçer: renk madalyondan yayılır, kahraman değişir.
func _go(hero: int) -> void:
	if hero == _view or _busy or not is_open():
		return
	_view = hero
	var look := _look(hero)
	var button := _medals[hero]["button"] as Control
	_start_wipe(button.position + button.size * 0.5, look)
	_stage.show_hero(hero, look[0], not _unlocked(hero), true)
	_show_view(true)
	Haptics.tap()


func _start_wipe(from: Vector2, look: Array) -> void:
	if _wipe != null:
		_wipe.kill()
		# Yarıda kalan geçiş: yeni renk eskinin yerine geçmiş sayılır.
		_material.set_shader_parameter(&"light_a", _material.get_shader_parameter(&"light_b"))
		_material.set_shader_parameter(&"dark_a", _material.get_shader_parameter(&"dark_b"))
	_material.set_shader_parameter(&"light_b", look[0])
	_material.set_shader_parameter(&"dark_b", look[1])
	_material.set_shader_parameter(&"wipe_center", from)
	var done := func() -> void:
		_material.set_shader_parameter(&"light_a", look[0])
		_material.set_shader_parameter(&"dark_a", look[1])
		_material.set_shader_parameter(&"wipe_radius", 0.0)
	if LocalProfile.reduce_effects:
		done.call()
		return
	var reach := maxf(from.length(), maxf((size - from).length(),
		maxf(Vector2(size.x - from.x, from.y).length(), Vector2(from.x, size.y - from.y).length()))) + 60.0
	_wipe = create_tween()
	_wipe.tween_method(func(radius: float) -> void:
		_material.set_shader_parameter(&"wipe_radius", radius), 1.0, reach, WIPE_SECONDS) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_wipe.tween_callback(done)


## Sağdaki kimliği, dev adı ve madalyonları bakılan kahramana göre doldurur.
func _show_view(animate: bool) -> void:
	var hero := _view
	var look := _look(hero)
	_big_name.text = HeroCatalog.given_name_of(hero).to_upper()
	_big_name.add_theme_color_override("font_color", Color((look[0] as Color).lerp(Color.WHITE, 0.4), NAME_ALPHA))
	_fit_big_name()
	_class_name.text = HeroCatalog.name_of(hero)
	_sub.text = "%s  ·  %s" % [HeroCatalog.given_name_of(hero), HeroCatalog.role_of(hero)]
	_sub.add_theme_color_override("font_color", (look[0] as Color).lerp(Color.WHITE, 0.35))
	_element_chip.text = HeroCatalog.text(hero, "element")
	_difficulty_chip.text = HeroCatalog.text(hero, "difficulty")
	_health_value.text = str(HeroCatalog.max_health(hero))
	_speed_value.text = ("%.1f" % HeroCatalog.speed(hero)).replace(".", ",")
	var passive := HeroCatalog.passive(hero)
	_passive_name.text = str(passive.get("name", ""))
	_passive_text.text = str(passive.get("text", ""))
	_skill_name.text = SkillStats.for_hero(hero).name
	_skill_text.text = HeroCatalog.text(hero, "playstyle")
	_story.text = HeroCatalog.text(hero, "backstory")
	var health := HeroCatalog.max_health(hero) / HeroIdentity.HEALTH_FULL
	var speed := HeroCatalog.speed(hero) / HeroIdentity.SPEED_FULL
	_refresh()
	_place_marker(animate)
	if _detail != null:
		_detail.kill()
	if not animate or LocalProfile.reduce_effects:
		_health_bar.ratio = health
		_speed_bar.ratio = speed
		_panel.modulate.a = 1.0
		_big_name.modulate.a = 1.0
		return
	# Yazılar sağdan kayarak gelir, çubuklar yeni değere dolar, dev ad soldan girer.
	var home := _panel.position
	var name_home := _big_name.position
	_panel.modulate.a = 0.0
	_panel.position = home + Vector2(36.0, 0.0)
	_big_name.modulate.a = 0.0
	_big_name.position = name_home - Vector2(120.0, 0.0)
	_detail = create_tween().set_parallel(true)
	_detail.tween_property(_panel, "modulate:a", 1.0, 0.2)
	_detail.tween_property(_panel, "position", home, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_detail.tween_property(_big_name, "modulate:a", 1.0, 0.25)
	_detail.tween_property(_big_name, "position", name_home, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_detail.tween_property(_health_bar, "ratio", health, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_detail.tween_property(_speed_bar, "ratio", speed, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Kilide, seçime ve Mavi Tüy sayısına bağlı her şeyi yeniler.
func _refresh() -> void:
	var feathers := WalletRules.amount(_progress, "feathers")
	_feather_label.text = Ui.number(feathers)
	var level := ProgressionRules.level_for_xp(LootRules.hero_xp(_progress, HeroCatalog.id_of(_view)))
	_level_chip.text = "Seviye %d" % level
	for hero in _medals.size():
		var open := _unlocked(hero)
		var medal := _medals[hero]
		var portrait := medal["portrait"] as UiPortrait
		portrait.set_gray(not open)
		portrait.set_ring(Color.WHITE if hero == _view else Ui.INK)
		var button := medal["button"] as Control
		button.scale = Vector2.ONE * (1.12 if hero == _view else 1.0)
		button.z_index = 1 if hero == _view else 0
		var badge := medal["badge"] as Panel
		badge.visible = not open or hero == _chosen
		var fill := Ui.NIGHT if not open else Color("3fbf6a")
		badge.add_theme_stylebox_override("panel", Ui.box(fill, Ui.INK, 17.0, 3.0))
		(medal["glyph"] as TextureRect).texture = Ui.icon("check" if open else "lock")
		(medal["glyph"] as TextureRect).modulate = Color.WHITE if open else Ui.GOLD_LIGHT
	var open_view := _unlocked(_view)
	_lock_plate.visible = not open_view
	_level_chip.get_parent().visible = open_view
	_dress.visible = open_view
	if open_view:
		var chosen := _view == _chosen
		_pick.text = "SEÇİLİ" if chosen else "SEÇ"
		_pick.disabled = chosen or _busy
	else:
		var price := HeroUnlockRules.price(_view)
		if feathers >= price:
			_pick.text = "AÇ  ·  %d Mavi Tüy" % price
		else:
			_pick.text = "Mavi Tüy  %d / %d" % [feathers, price]
		_pick.disabled = _busy or feathers < price
	_pick.add_theme_font_size_override("font_size", 40 if open_view else 28)


## Açılış: madalyonlar soldan sırayla, düğmeler alttan girer.
func _enter() -> void:
	for hero in _medals.size():
		var button := _medals[hero]["button"] as Control
		var spot := _medal_spot(hero)
		button.position = spot - Vector2(170.0, 0.0)
		var tween := create_tween()
		tween.tween_interval(0.05 + 0.045 * float(hero))
		tween.tween_property(button, "position", spot, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var home := _actions.position
	_actions.position = home + Vector2(0.0, 140.0)
	var rise := create_tween()
	rise.tween_interval(0.12)
	rise.tween_property(_actions, "position", home, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_show_view(true)


func _finish_close() -> void:
	visible = false
	_closing = false
	_stage.set_running(false)


func _on_spin_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if not button.pressed:
			_stage.spin_release(_spin_velocity)
		_spin_velocity = 0.0
		_spin_area.accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and (motion.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_stage.spin_drag(motion.relative.x)
		_spin_velocity = motion.velocity.x
		_spin_area.accept_event()


func _on_pick() -> void:
	if _busy:
		return
	var hero := _view
	if _unlocked(hero):
		_busy = true
		_chosen = hero
		_refresh()
		_stage.celebrate()
		Haptics.bump()
		hero_picked.emit(hero)
		# Kutlama kısa bir an izlenir, sonra lobiye dönülür.
		await get_tree().create_timer(PICK_HOLD_SECONDS).timeout
		_busy = false
		close()
		return
	_busy = true
	_refresh()
	var result: Dictionary = await Backend.season("unlock_hero", {"hero": hero})
	_busy = false
	var error := str(result.get("error", ""))
	if error != "":
		_refresh()
		_pick.text = error
		return
	_progress = Backend.progress
	_chosen = hero
	# Kilit açıldı: ışık yanar, ekran bir an parlar, kahraman kutlar.
	_stage.set_locked(false)
	_stage.celebrate()
	Sfx.play(&"reward_shine")
	Haptics.reward("rare")
	if not LocalProfile.reduce_effects:
		_flash.color.a = 0.55
		create_tween().tween_property(_flash, "color:a", 0.0, 0.4)
	hero_picked.emit(hero)
	_refresh()
