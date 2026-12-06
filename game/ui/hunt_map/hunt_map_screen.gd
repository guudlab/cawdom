class_name HuntMapScreen
extends Control
## Av Yolu (tam ekran harita): bölümler yukarıdan aşağı dizilir, yol sağa sola
## kıvrılarak noktalardan geçer. Geçilen noktalar yeşil ve onaylı, sıradaki av
## büyük ve nabız atan altın, kilitliler soluk, sandıklar parlayan altın, bosslar
## taç çerçeveli portredir. Noktaya dokununca sağdan bilgi kartı açılır.
##
## Ekran yalnızca gösterir ve istekte bulunur: avı lobi başlatır, sandığı
## Backend açar; ilerlemeyi yalnızca sunucu yazar (bkz. HuntPath). Avdan sonra
## açılınca ilerleme animasyonla oynar: nokta onaylanır, yol dolar, yeni nokta açılır.
##
## Her karede çalışan iş yoktur: çizimler durum değişince yenilenir; nabız,
## sallanma ve dolum tween'dir ve ekran kapanınca durur.

signal start_requested(index: int)
signal team_requested(index: int)
signal chest_opened(title: String, chest_id: String, cards: Array)
signal closed()

const TOP_BAR: float = 96.0
const BACKDROP: Color = Color("5c9a47")

## Son gösterilen ilerleme (uygulama açıkken). Avdan dönünce fark animasyonla oynar.
static var seen_cleared: int = -1

var layout: HuntMapLayout
var _scroll: ScrollContainer
var _content: Control
var _regions: Array[HuntMapRegion] = []
var _headers: Array[Dictionary] = []
var _nodes: Array[PathNodeButton] = []
var _hero: UiPortrait
var _bubble: PanelContainer
var _bubble_label: Label
var _bubble_tween: Tween
var _effects: Control
var _panel: NodeInfoPanel
var _top: HBoxContainer
var _progress_bar: UiBar
var _progress_label: Label
var _chest_pill: PanelContainer
var _chest_label: Label
var _focus_button: Button
var _toast: PanelContainer
var _toast_label: Label
var _toast_tween: Tween
var _scroll_tween: Tween
var _fill_tween: Tween
var _progress: Dictionary = {}
var _selected: int = -1
var _busy: bool = false
var _animating: bool = false
var _press_scroll: float = 0.0
var _built_width: float = -1.0


func _init() -> void:
	name = "HuntMapScreen"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP

	_scroll = ScrollContainer.new()
	_scroll.name = "MapScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.scroll_deadzone = 14
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_scroll)
	_content = Control.new()
	_content.name = "MapContent"
	_content.mouse_filter = Control.MOUSE_FILTER_PASS
	_content.gui_input.connect(_on_map_input)
	_scroll.add_child(_content)
	_scroll.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _update_focus_button())

	layout = HuntMapLayout.new()
	for chapter in HuntChapters.count():
		var region := HuntMapRegion.new(chapter)
		_regions.append(region)
		_content.add_child(region)
	for chapter in HuntChapters.count():
		_headers.append(_make_header(chapter))
	for i in HuntPath.count():
		var node := PathNodeButton.new(i)
		node.mouse_filter = Control.MOUSE_FILTER_PASS
		node.button_down.connect(func() -> void: _press_scroll = _scroll.scroll_vertical)
		node.chosen.connect(_on_node_chosen)
		_nodes.append(node)
		_content.add_child(node)
	_build_hero_marker()
	_effects = Control.new()
	_effects.name = "Effects"
	_effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_effects)

	_build_shade()
	_build_top()
	_build_focus_button()
	_build_toast()
	_panel = NodeInfoPanel.new()
	_panel.start_requested.connect(func(index: int) -> void: start_requested.emit(index))
	_panel.team_requested.connect(func(index: int) -> void: team_requested.emit(index))
	_panel.claim_requested.connect(_claim)
	_panel.close_requested.connect(_deselect)
	_panel.resized.connect(func() -> void: _layout_panel.call_deferred())
	add_child(_panel)

	Backend.progress_changed.connect(func(progress: Dictionary) -> void:
		if is_open() and not _animating:
			_apply(progress))
	resized.connect(_layout)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKDROP)


# --- Açma, kapama ---

## Haritayı açar. Son görülenden beri ilerleme olduysa animasyonla gösterir.
func open() -> void:
	visible = true
	_layout()
	_progress = Backend.progress
	var cleared := HuntPath.cleared_of(_progress)
	_panel.close()
	_selected = -1
	Sfx.play(&"ui_open")
	if seen_cleared >= 0 and cleared > seen_cleared and not LocalProfile.reduce_effects:
		_play_progress(seen_cleared, cleared)
	else:
		_apply(_progress)
		_jump_to(_focus_index())
	seen_cleared = cleared
	if not LocalProfile.reduce_effects:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.16)


func close() -> void:
	if not visible:
		return
	visible = false
	_animating = false
	for tween in [_scroll_tween, _fill_tween, _bubble_tween, _toast_tween]:
		if tween != null:
			(tween as Tween).kill()
	_panel.close()
	Sfx.play(&"ui_close")
	closed.emit()


func is_open() -> bool:
	return visible


## İlerleme kaydı ilk kez geldiğinde (uygulama açılışı) animasyonsuz kabul edilir.
static func note_seen(progress: Dictionary) -> void:
	if seen_cleared < 0:
		seen_cleared = HuntPath.cleared_of(progress)


## Son açılıştan beri yeni ilerleme var mı (lobi haritayı kendiliğinden açar).
static func has_news(progress: Dictionary) -> bool:
	return seen_cleared >= 0 and HuntPath.cleared_of(progress) > seen_cleared


## Noktayı seçer ve kartını açar (testler ve ekran görüntüsü aracı için de).
func select(index: int) -> void:
	if index < 0 or index >= _nodes.size():
		return
	_selected = index
	_panel.show_node(index, _progress, _busy)
	_layout_panel()
	_scroll_to(index, 0.3)


# --- Kurulum ---

func _make_header(chapter: int) -> Dictionary:
	var style := Ui.cream_card(24.0)
	var plaque := Ui.panel(Ui.padded(style, 12, 8, 20, 10))
	plaque.name = "ChapterHeader%d" % (chapter + 1)
	_content.add_child(plaque)
	var row := Ui.hbox(14)
	plaque.add_child(row)
	var portrait := UiPortrait.new(64.0, Ui.INK, 0.5, Color("3b2350"))
	portrait.set_texture(Ui.portrait(HuntChapters.text(chapter, "boss_portrait", "boss_bramble_king")))
	row.add_child(portrait)
	var info := Ui.vbox(0)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(info)
	var spaced := FontVariation.new()
	spaced.base_font = Ui.FONT_BODY
	spaced.spacing_glyph = 2
	var label := Ui.text("BÖLÜM %d" % (chapter + 1), 15, Color("1f6fd6"))
	label.add_theme_font_override("font", spaced)
	info.add_child(label)
	var title := Ui.text(HuntChapters.display_name(chapter), 28, Ui.INK, true)
	info.add_child(title)
	var chip := Ui.panel(Ui.padded(Ui.box(Color("4cc46a"), Ui.INK, 18.0, 3.0), 10, 4, 12, 4))
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chip)
	var chip_row := Ui.hbox(6)
	chip.add_child(chip_row)
	var chip_icon := Ui.icon_rect("check", 20.0, Color.WHITE)
	chip_row.add_child(chip_icon)
	var chip_label := Ui.text("", 19, Color.WHITE, true)
	chip_row.add_child(chip_label)
	plaque.resized.connect(func() -> void: _place_header(chapter))
	return {"plaque": plaque, "portrait": portrait, "title": title, "chip": chip, "chip_icon": chip_icon,
		"chip_label": chip_label, "label": label}


func _build_hero_marker() -> void:
	_hero = UiPortrait.new(66.0, Ui.GOLD, 0.5, Ui.NAVY)
	_hero.name = "HeroMarker"
	_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_hero)
	var style := Ui.box(Ui.INK, Ui.INK, 18.0, 3.0)
	style.shadow_color = Color(Ui.INK, 0.4)
	style.shadow_size = 1
	style.shadow_offset = Vector2(0, 4)
	_bubble = Ui.panel(Ui.padded(style, 16, 4, 16, 6))
	_bubble.name = "NextBubble"
	_content.add_child(_bubble)
	_bubble_label = Ui.text("BAŞLA", 22, Ui.GOLD_LIGHT, true)
	_bubble.add_child(_bubble_label)
	var tail := Control.new()
	tail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tail.show_behind_parent = true
	_bubble.add_child(tail)
	_bubble.resized.connect(func() -> void:
		tail.position = Vector2(_bubble.size.x * 0.5, _bubble.size.y - 2.0)
		tail.queue_redraw())
	tail.draw.connect(func() -> void:
		tail.draw_colored_polygon(PackedVector2Array([Vector2(-12, 0), Vector2(12, 0), Vector2(0, 14)]), Ui.INK))


## Üstte koyu geçiş: üst çubuk haritanın üstünde okunur kalsın.
func _build_shade() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(Ui.NIGHT, 0.55))
	gradient.set_color(1, Color(Ui.NIGHT, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	texture.width = 4
	texture.height = 64
	var shade := TextureRect.new()
	shade.name = "TopShade"
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_TOP_WIDE)
	shade.custom_minimum_size.y = 130.0
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)


func _build_top() -> void:
	_top = Ui.hbox(16)
	_top.name = "Top"
	add_child(_top)
	var back := Ui.button("‹", ButtonSkin.Role.NEUTRAL, 44)
	back.name = "HuntMapBack"
	back.custom_minimum_size = Vector2(68, 62)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(close)
	_top.add_child(back)
	var title := Ui.text("Av Yolu", 40, Color.WHITE, true)
	Ui.outline(title, 8)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(title)
	var pill := Ui.panel(Ui.padded(Ui.dark_box(26.0), 14, 8, 18, 8))
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(pill)
	var row := Ui.hbox(10)
	pill.add_child(row)
	row.add_child(Ui.icon_rect("sword", 26.0, Ui.GOLD_LIGHT))
	_progress_bar = UiBar.new(14.0, Color("4cc46a"))
	_progress_bar.custom_minimum_size.x = 160.0
	_progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_progress_bar.back_color = Color(0, 0, 0, 0.35)
	_progress_bar.frame = 2.0
	row.add_child(_progress_bar)
	_progress_label = Ui.text("", 20, Color.WHITE, true)
	row.add_child(_progress_label)
	_chest_pill = Ui.panel(Ui.padded(Ui.box(Ui.GOLD, Ui.INK, 22.0, 4.0), 10, 4, 14, 4))
	_chest_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top.add_child(_chest_pill)
	var chest_row := Ui.hbox(6)
	_chest_pill.add_child(chest_row)
	var chest := TextureRect.new()
	chest.texture = RewardArt.chest_texture("gold")
	chest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chest.custom_minimum_size = Vector2(38, 38)
	chest_row.add_child(chest)
	_chest_label = Ui.text("", 20, Ui.INK, true)
	chest_row.add_child(_chest_label)


func _build_focus_button() -> void:
	_focus_button = Ui.icon_button("arrow_up", ButtonSkin.Role.PRIMARY, 76.0, 34.0)
	_focus_button.name = "FocusCurrent"
	_focus_button.visible = false
	_focus_button.pressed.connect(func() -> void: _scroll_to(_focus_index(), 0.45))
	add_child(_focus_button)


func _build_toast() -> void:
	_toast = Ui.panel(Ui.padded(Ui.dark_box(26.0, 0.92), 22, 10, 22, 12))
	_toast.name = "Toast"
	_toast.visible = false
	add_child(_toast)
	var row := Ui.hbox(10)
	_toast.add_child(row)
	row.add_child(Ui.icon_rect("star_fill", 28.0, Ui.GOLD_LIGHT))
	_toast_label = Ui.text("", 24, Color.WHITE, true)
	row.add_child(_toast_label)


# --- Yerleşim ---

func _layout() -> void:
	if size.x <= 0.0:
		return
	var width := size.x
	if not is_equal_approx(width, _built_width):
		_built_width = width
		layout.build(width - NodeInfoPanel.WIDTH * 0.35)
		layout.width = width
		_content.custom_minimum_size = Vector2(width, layout.height)
		_content.size = _content.custom_minimum_size
		for region in _regions:
			region.setup(layout)
		for chapter in _headers.size():
			_place_header(chapter)
		for node in _nodes:
			node.place(layout.centers[node.index])
		_place_marker()
	_top.position = Vector2(SafeArea.left + 4.0, SafeArea.top_margin(14.0))
	_layout_panel()
	var bottom := SafeArea.bottom_margin(22.0)
	_focus_button.position = Vector2(size.x - SafeArea.right - _focus_button.size.x - NodeInfoPanel.WIDTH - 40.0,
			size.y - bottom - _focus_button.size.y)
	if not _panel.is_open():
		_focus_button.position.x = size.x - SafeArea.right - _focus_button.size.x
	_place_toast()
	_update_focus_button()


func _layout_panel() -> void:
	var top := SafeArea.top_margin(TOP_BAR)
	var bottom := SafeArea.bottom_margin(16.0)
	_panel.base_x = size.x - SafeArea.right - NodeInfoPanel.WIDTH + 30.0
	_panel.position.y = top
	# Uzun kart ekrana sığmazsa küçülür (alçak ekranlar), sığarsa ortalanır.
	var room := size.y - top - bottom
	var fit := minf(1.0, room / maxf(_panel.size.y, 1.0))
	_panel.pivot_offset = Vector2(_panel.size.x, 0.0)
	_panel.scale = Vector2.ONE * fit
	if fit >= 1.0:
		_panel.position.y = top + (room - _panel.size.y) * 0.5
	if _focus_button != null:
		var right := NodeInfoPanel.WIDTH + 40.0 if _panel.is_open() else 0.0
		_focus_button.position.x = size.x - SafeArea.right - _focus_button.size.x - right


func _place_header(chapter: int) -> void:
	var header: Dictionary = _headers[chapter]
	var plaque: PanelContainer = header["plaque"]
	var at: Vector2 = layout.band(chapter).get("header", Vector2.ZERO)
	plaque.position = at - plaque.size * 0.5


func _place_toast() -> void:
	_toast.reset_size()
	# Altta ortada: haritanın üstündeki başlıkları ve noktaları örtmesin.
	_toast.position = Vector2((size.x - _toast.size.x) * 0.5, size.y - SafeArea.bottom_margin(26.0) - _toast.size.y)


## Kahraman portresi sıradaki noktanın yanında, "BAŞLA" balonu üstünde durur.
func _place_marker() -> void:
	var index := HuntPath.current(_progress)
	var has := index >= 0 and index < _nodes.size()
	_hero.visible = has
	_bubble.visible = has
	if not has:
		return
	_hero.set_texture(Ui.portrait(HeroCatalog.id_of(LocalProfile.hero)))
	var node := _nodes[index]
	var c := layout.centers[index]
	var outward := -1.0 if c.x >= layout.axis_x else 1.0
	_hero.position = c + Vector2(outward * (node.diameter * 0.5 + 58.0), -6.0) - _hero.size * 0.5
	_bubble_label.text = "BOSS" if HuntPath.kind(index) == HuntPath.Kind.BOSS else "BAŞLA"
	_bubble.reset_size()
	# Balon noktanın üst kenarına oturur (boss'ta taç dişlerinin üstüne).
	var lift := node.diameter * 0.5 + (14.0 if HuntPath.kind(index) == HuntPath.Kind.BOSS else -8.0)
	_bubble.position = c - Vector2(_bubble.size.x * 0.5, lift + _bubble.size.y)
	_bob_bubble()


func _bob_bubble() -> void:
	if _bubble_tween != null:
		_bubble_tween.kill()
	if LocalProfile.reduce_effects or not is_visible_in_tree():
		return
	var rest := _bubble.position.y
	_bubble_tween = create_tween().set_loops()
	_bubble_tween.tween_property(_bubble, "position:y", rest - 7.0, 0.6).set_trans(Tween.TRANS_SINE)
	_bubble_tween.tween_property(_bubble, "position:y", rest, 0.6).set_trans(Tween.TRANS_SINE)


# --- Durum ---

## İlerleme kaydını haritaya uygular (animasyonsuz).
func _apply(progress: Dictionary) -> void:
	_progress = progress
	for node in _nodes:
		node.set_state(HuntPath.state(progress, node.index))
		node.place(layout.centers[node.index])
	var current := HuntPath.current(progress)
	_set_fill(_fill_for(current))
	_apply_chapters(current)
	_place_marker()
	_update_top()
	if _selected >= 0:
		_panel.show_node(_selected, progress, _busy)
		_layout_panel()


func _apply_chapters(current: int) -> void:
	var open_until := HuntPath.chapter_of(current) if current >= 0 else HuntChapters.count() - 1
	for chapter in _regions.size():
		_regions[chapter].locked = chapter > open_until
		var header: Dictionary = _headers[chapter]
		var range_ := HuntPath.chapter_range(chapter)
		var done := 0
		var total := 0
		for i in range(range_.x, range_.y):
			if HuntPath.is_playable(i):
				total += 1
				if HuntPath.state(_progress, i) == HuntPath.State.COMPLETED:
					done += 1
		var locked := chapter > open_until
		var chip: PanelContainer = header["chip"]
		var color := Color("4cc46a") if done == total else (Color("b8b1cb") if locked else Ui.GOLD)
		chip.add_theme_stylebox_override("panel", Ui.padded(Ui.box(color, Ui.INK, 18.0, 3.0), 10, 4, 12, 4))
		(header["chip_icon"] as TextureRect).texture = Ui.icon("lock" if locked else ("check" if done == total else "sword"))
		(header["chip_label"] as Label).text = "Kilitli" if locked else "%d/%d" % [done, total]
		(header["portrait"] as UiPortrait).set_gray(locked)
		(header["plaque"] as Control).modulate = Color(0.86, 0.84, 0.92) if locked else Color.WHITE


func _update_top() -> void:
	var total := 0
	var done := 0
	for i in HuntPath.count():
		if HuntPath.is_playable(i):
			total += 1
			if HuntPath.state(_progress, i) == HuntPath.State.COMPLETED:
				done += 1
	_progress_bar.ratio = float(done) / float(maxi(total, 1))
	_progress_label.text = "%d/%d" % [done, total]
	var chests := HuntPath.claimable_count(_progress)
	_chest_pill.visible = chests > 0
	_chest_label.text = "x%d" % chests


func _fill_for(current: int) -> float:
	if current < 0:
		return layout.road_distance[layout.road_distance.size() - 1] if not layout.road_distance.is_empty() else 0.0
	return layout.node_distance[current]


func _set_fill(value: float) -> void:
	for region in _regions:
		region.fill = value


func _get_fill() -> float:
	return _regions[0].fill if not _regions.is_empty() else 0.0


## Lobi ve sıradaki av: sıradaki nokta; yol bittiyse son boss.
func _focus_index() -> int:
	return HuntPath.focus(_progress)


# --- Kaydırma ---

func _jump_to(index: int) -> void:
	_scroll.scroll_vertical = int(layout.scroll_for(index, size.y))
	_update_focus_button()


func _scroll_to(index: int, seconds: float) -> void:
	var target := int(layout.scroll_for(index, size.y))
	if _scroll_tween != null:
		_scroll_tween.kill()
	if LocalProfile.reduce_effects or seconds <= 0.0:
		_scroll.scroll_vertical = target
		return
	_scroll_tween = create_tween()
	_scroll_tween.tween_property(_scroll, "scroll_vertical", target, seconds) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


## "Sıradakine git" düğmesi: sıradaki nokta ekranda görünmüyorsa çıkar; ok o yöne bakar.
func _update_focus_button() -> void:
	if _focus_button == null or layout == null:
		return
	var index := _focus_index()
	if index < 0 or index >= layout.centers.size():
		_focus_button.visible = false
		return
	var y := layout.centers[index].y - float(_scroll.scroll_vertical)
	var hidden := y < SafeArea.top_margin(TOP_BAR) or y > size.y - 40.0
	_focus_button.visible = hidden and not _animating
	_focus_button.icon = Ui.icon("arrow_up")
	_focus_button.pivot_offset = _focus_button.size * 0.5
	_focus_button.rotation = 0.0 if y < 0.0 else PI


# --- Etkileşim ---

func _on_node_chosen(index: int) -> void:
	if _animating:
		return
	# Sürükleyip bırakmak (haritayı kaydırmak) seçim sayılmaz.
	if absf(float(_scroll.scroll_vertical) - _press_scroll) > 12.0:
		return
	select(index)


func _on_map_input(event: InputEvent) -> void:
	# Boş zemine dokununca kart kapanır (sürükleme ya da bir noktaya dokunuş değilse;
	# noktalar dokunuşu haritaya da iletir ki haritayı onlardan tutup kaydırmak olsun).
	var mouse := event as InputEventMouseButton
	if mouse == null or mouse.button_index != MOUSE_BUTTON_LEFT:
		return
	if mouse.pressed:
		_press_scroll = _scroll.scroll_vertical
		return
	if not _panel.is_open() or absf(float(_scroll.scroll_vertical) - _press_scroll) > 12.0:
		return
	for node in _nodes:
		if node.get_rect().has_point(mouse.position) and node._has_point(mouse.position - node.position):
			return
	_deselect()


func _deselect() -> void:
	_selected = -1
	_panel.close()
	_layout_panel()


func _claim(index: int) -> void:
	if _busy:
		return
	_busy = true
	_panel.show_node(index, _progress, true)
	var result: Dictionary = await Backend.season("claim_path_chest",
			{"node": str(HuntPath.node(index).get("id", "")), "hero": HeroCatalog.id_of(LocalProfile.hero)})
	_busy = false
	var error := str(result.get("error", ""))
	if error != "":
		_show_toast(error)
		_panel.show_node(index, _progress, false)
		return
	_progress = Backend.progress
	_apply(_progress)
	var node := _nodes[index]
	node.pop(1.2)
	MapBurst.spawn(_effects, node.center(), Ui.GOLD_LIGHT, 1.4)
	var chest := str(result.get("chest", ""))
	chest_opened.emit(ChestRules.display_name(chest).to_upper(), chest, result.get("cards", []))


func _show_toast(text: String) -> void:
	_toast_label.text = text
	_toast.visible = true
	_place_toast()
	if _toast_tween != null:
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast.scale = Vector2.ONE
	_toast.pivot_offset = _toast.size * 0.5
	_toast_tween = create_tween()
	if not LocalProfile.reduce_effects:
		_toast.scale = Vector2.ONE * 0.7
		_toast_tween.tween_property(_toast, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK) \
				.set_ease(Tween.EASE_OUT)
	_toast_tween.tween_interval(2.2)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.3)
	_toast_tween.tween_callback(func() -> void: _toast.visible = false)


# --- İlerleme animasyonu ---

## Avdan dönüş: eski durum gösterilir, geçilen noktalar onaylanır, yol yeni
## noktaya kadar dolar, yeni nokta kilidini kırar ve hazır sandıklar parlar.
func _play_progress(old_cleared: int, new_cleared: int) -> void:
	_animating = true
	var new_progress := _progress
	var old_progress := _progress.duplicate()
	old_progress["path_cleared"] = old_cleared
	old_progress["chapters_cleared"] = 0
	old_progress["path_chests"] = HuntPath.claimed_chests(_progress)
	var old_current := HuntPath.current_from(old_cleared)
	var new_current := HuntPath.current_from(new_cleared)
	_apply(old_progress)
	_hero.visible = false
	_bubble.visible = false
	_jump_to(old_current if old_current >= 0 else _focus_index())

	var tween := create_tween()
	tween.tween_interval(0.35)
	# 1) Geçilen noktalar onaylanır.
	var finished_boss := false
	for i in range(maxi(old_current, 0), mini(new_cleared, HuntPath.count())):
		if not HuntPath.is_playable(i):
			continue
		var node := _nodes[i]
		var boss := HuntPath.kind(i) == HuntPath.Kind.BOSS
		finished_boss = finished_boss or boss
		tween.tween_callback(func() -> void:
			node.set_state(HuntPath.State.COMPLETED)
			node.place(layout.centers[node.index])
			node.pop(1.22)
			MapBurst.spawn(_effects, node.center(), Color("8ff0a6") if not boss else Ui.GOLD_LIGHT,
					2.0 if boss else 1.0)
			Sfx.play(&"coin"))
		tween.tween_interval(0.3)
	# 2) Yol yeni noktaya kadar dolar, harita onu izler.
	var target_fill := _fill_for(new_current)
	tween.tween_method(_set_fill, _get_fill(), target_fill, 0.9).set_trans(Tween.TRANS_SINE) \
			.set_ease(Tween.EASE_IN_OUT)
	if new_current >= 0:
		tween.parallel().tween_property(_scroll, "scroll_vertical", int(layout.scroll_for(new_current, size.y)), 0.9) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	# 3) Yeni nokta açılır; sandıklar parlar; bölüm açıldıysa bant aydınlanır.
	tween.tween_callback(func() -> void:
		_apply(new_progress)
		if new_current >= 0:
			var node := _nodes[new_current]
			node.scale = Vector2.ONE * 0.55
			var grow := create_tween()
			grow.tween_property(node, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			MapBurst.spawn(_effects, node.center(), Ui.GOLD_LIGHT, 1.2)
			Sfx.play(&"ui_open")
		for i in range(old_cleared, new_cleared):
			if HuntPath.kind(i) == HuntPath.Kind.CHEST and HuntPath.state(_progress, i) == HuntPath.State.REWARD:
				_nodes[i].pop(1.25)
		var message := ""
		if new_current >= 0 and HuntPath.chapter_of(new_current) != HuntPath.chapter_of(maxi(old_current, 0)):
			message = "Yeni bölüm açıldı: %s" % HuntChapters.display_name(HuntPath.chapter_of(new_current))
		elif new_current >= 0 and HuntPath.kind(new_current) == HuntPath.Kind.BOSS:
			message = "Boss seni bekliyor: %s" % HuntPath.title(new_current)
		elif new_current >= 0:
			message = "Yeni av açıldı: %s" % HuntPath.title(new_current)
		elif finished_boss:
			message = "Av Yolu'nun sonuna ulaştın!"
		if message != "":
			_show_toast(message)
		_animating = false
		_update_focus_button())
