class_name UiPage
extends Control
## Tam sayfa ekranların ortak iskeleti ("Sahne" görünüşü; docs/sayfa-sistemi.md).
## Lobiyi tümüyle örter. Her sayfada aynı yerde aynı şeyler durur:
##   - sol üstte geri düğmesi ve başlık,
##   - başlığın yanında (varsa) hap biçimli sekmeler ya da kısa bir not
##     (`set_note`: yenilenmeye kalan süre gibi),
##   - sağ üstte yalnızca o sayfayla ilgili para birimleri (`set_wallet`),
##   - arkada sayfanın renginde, bir noktadan yayılan ışık ve hüzmeler.
## Sayfanın içeriği `body` içine kurulur; `body` güvenli alanın içinde kalır.

signal opened()
signal closed()
signal tab_changed(index: int)

## Lobi rozetlerinin (5) ve Sezon Yolu elinin (6) üstünde, pencerelerin (10) altında.
const Z_INDEX: int = 8
const BAR_TOP: float = 14.0
const BAR_HEIGHT: float = Ui.TOUCH_MIN
const BODY_GAP: float = 12.0
const TITLE_SIZE: int = 40
const OPEN_SECONDS: float = 0.14
const CLOSE_SECONDS: float = 0.14

var body: Control
## Seçili sekme.
var tab: int = 0

var _backdrop: TextureRect
var _glow: GradientTexture2D
var _rays: SunRays
var _bar: HBoxContainer
var _title: Label
var _tab_holder: PanelContainer
var _tab_row: HBoxContainer
var _tab_buttons: Array[Button] = []
var _note: PanelContainer
var _wallet: HBoxContainer
var _light: Vector2 = Vector2(0.5, 0.5)
var _closing: bool = false
var _fade: Tween


## `colors`: zeminin [ışığın ortası, orta ton, kenar] renkleri.
func _init(title: String, colors: Array) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = Z_INDEX

	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([colors[0], colors[1], colors[2]])
	_glow = GradientTexture2D.new()
	_glow.gradient = gradient
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.width = 256
	_glow.height = 128
	_backdrop = TextureRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.texture = _glow
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)
	_rays = SunRays.new(Color(1, 1, 1, 0.07), 620.0)
	_rays.name = "Rays"
	_rays.count = 18
	_rays.glow = 0.0
	_rays.spin = 0.05
	add_child(_rays)

	body = Control.new()
	body.name = "Body"
	body.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)

	_bar = Ui.hbox(14)
	_bar.name = "Bar"
	_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	add_child(_bar)
	var back := Ui.icon_button("chevron_left", ButtonSkin.Role.NEUTRAL, BAR_HEIGHT, 36.0)
	back.name = "Back"
	back.pressed.connect(close)
	_bar.add_child(back)
	_title = PageSkin.text(title, TITLE_SIZE)
	_title.name = "Title"
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.add_child(_title)
	_tab_holder = Ui.panel(Ui.padded(Ui.box(PageSkin.CHIP, PageSkin.CHIP, 32.0, 0.0), 6, 6, 6, 6))
	_tab_holder.name = "Tabs"
	_tab_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tab_holder.visible = false
	_bar.add_child(_tab_holder)
	_tab_row = Ui.hbox(4)
	_tab_holder.add_child(_tab_row)
	_note = PageSkin.pill(null, "", 20, 42.0)
	_note.name = "Note"
	_note.visible = false
	_bar.add_child(_note)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_child(gap)
	_wallet = Ui.hbox(8)
	_wallet.name = "Wallet"
	_wallet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.add_child(_wallet)
	resized.connect(_place_light)
	apply_safe_area()


func is_open() -> bool:
	return visible and not _closing


func open() -> void:
	if is_open():
		return
	if _fade != null:
		_fade.kill()
	_closing = false
	apply_safe_area()
	visible = true
	Sfx.play(&"ui_open")
	opened.emit()
	if LocalProfile.reduce_effects or not is_inside_tree():
		modulate.a = 1.0
		return
	modulate.a = 0.0
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", 1.0, OPEN_SECONDS)


func close() -> void:
	if not is_open():
		return
	if _fade != null:
		_fade.kill()
	_closing = true
	Sfx.play(&"ui_close")
	closed.emit()
	if LocalProfile.reduce_effects or not is_visible_in_tree():
		_finish_close()
		return
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", 0.0, CLOSE_SECONDS)
	_fade.tween_callback(_finish_close)


func _finish_close() -> void:
	visible = false
	_closing = false
	modulate.a = 1.0


## Üst çubuğu ve içeriği cihazın güvenli alanına göre yerleştirir (bkz. SafeArea).
func apply_safe_area() -> void:
	var top := SafeArea.top_margin(BAR_TOP)
	_bar.offset_left = SafeArea.left
	_bar.offset_right = -SafeArea.right
	_bar.offset_top = top
	_bar.offset_bottom = top + BAR_HEIGHT
	body.offset_left = SafeArea.left
	body.offset_right = -SafeArea.right
	body.offset_top = top + BAR_HEIGHT + BODY_GAP
	body.offset_bottom = -SafeArea.bottom_margin(16.0)


## Sekmeleri kurar (boş liste: sekme yok). Seçim `tab_changed` ile bildirilir.
func set_tabs(names: Array) -> void:
	for button in _tab_buttons:
		_tab_row.remove_child(button)
		button.queue_free()
	_tab_buttons.clear()
	_tab_holder.visible = not names.is_empty()
	for index in names.size():
		var button := Button.new()
		button.name = "Tab%d" % index
		button.text = str(names[index])
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(0, BAR_HEIGHT - 20.0)
		button.add_theme_font_override("font", Ui.font(true, true))
		button.add_theme_font_size_override("font_size", 23)
		PressFeel.attach(button, &"ui_toggle")
		button.pressed.connect(select_tab.bind(index))
		_tab_row.add_child(button)
		_tab_buttons.append(button)
	tab = clampi(tab, 0, maxi(0, names.size() - 1))
	_paint_tabs()


## Sekmeyi değiştirir. `announce` false ise `tab_changed` yayılmaz.
func select_tab(index: int, announce: bool = true) -> void:
	if index < 0 or index >= _tab_buttons.size():
		return
	var changed := index != tab
	tab = index
	_paint_tabs()
	if changed and announce:
		tab_changed.emit(index)


## Sekmenin köşesine kırmızı sayı rozeti koyar (0: rozet yok).
func set_tab_badge(index: int, count: int) -> void:
	if index < 0 or index >= _tab_buttons.size():
		return
	var button := _tab_buttons[index]
	var old := button.get_node_or_null(^"Badge")
	if old != null:
		button.remove_child(old)
		old.queue_free()
	if count <= 0:
		return
	var badge := PageSkin.badge(count)
	badge.name = "Badge"
	badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	badge.offset_top = -8.0
	badge.offset_right = 6.0
	button.add_child(badge)


func _paint_tabs() -> void:
	for index in _tab_buttons.size():
		var on := index == tab
		var button := _tab_buttons[index]
		var fill := Color.WHITE if on else Color(0, 0, 0, 0)
		var style := Ui.padded(Ui.box(fill, fill, (BAR_HEIGHT - 20.0) * 0.5, 0.0), 20, 0, 20, 2)
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			button.add_theme_stylebox_override(state, style)
		var ink := PageSkin.INK if on else PageSkin.TEXT_SOFT
		for state: String in ["font_color", "font_hover_color", "font_pressed_color",
				"font_hover_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(state, ink)


## Başlığın yanındaki kısa not: simge + yazı ("clock", "17 sa 34 dk"). Boş
## yazı notu gizler. Aynı simgeyle yeniden çağrılınca yalnızca yazı değişir.
func set_note(icon_name: String, content: String, tip: String = "") -> void:
	_note.visible = content != ""
	_note.tooltip_text = tip
	if str(_note.get_meta(&"icon", "")) != icon_name:
		_note.set_meta(&"icon", icon_name)
		var row := _note.get_child(0) as HBoxContainer
		var old := row.get_node_or_null(^"Icon")
		if old != null:
			row.remove_child(old)
			old.queue_free()
		if icon_name != "":
			var picture := Ui.icon_rect(icon_name, 24.0)
			picture.name = "Icon"
			picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(picture)
			row.move_child(picture, 0)
	(_note.find_child("Value", true, false) as Label).text = content


## Sağ üstteki para birimleri: her biri {"icon": Texture2D, "text": String,
## "name": String (isteğe bağlı düğüm adı), "tip": String (isteğe bağlı)}.
func set_wallet(entries: Array) -> void:
	for child in _wallet.get_children():
		_wallet.remove_child(child)
		child.queue_free()
	for entry: Dictionary in entries:
		var pill := PageSkin.pill(entry.get("icon"), str(entry.get("text", "")))
		if entry.has("name"):
			pill.name = str(entry["name"])
		pill.tooltip_text = str(entry.get("tip", ""))
		_wallet.add_child(pill)


## Zemindeki ışığın ve hüzmelerin merkezi (sayfanın kendi koordinatında).
## Sayfanın "yıldızı" (kahraman, canavar) buraya konur.
func set_light(point: Vector2) -> void:
	_light = point
	_place_light()


func _place_light() -> void:
	var box := size
	if box.x <= 0.0 or box.y <= 0.0:
		return
	var at := Vector2(_light.x / box.x, _light.y / box.y)
	_glow.fill_from = at
	_glow.fill_to = at + Vector2(0.62, 0.62)
	_rays.position = _light
