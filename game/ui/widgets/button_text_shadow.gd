class_name ButtonTextShadow
extends Control
## Düğme yazısının altındaki düz gölge (Kaan, 2026-12-07: "Ava çık" yazısındaki
## gibi). Godot'nun Button düğümü yazı gölgesi çizmez; bu katman düğmenin
## gövdesinin (ButtonFace) üstünde ama yazısının altında durur ve yazının aynısını
## rolün koyu tonunda, biraz aşağı kaymış ve kalınlaşmış olarak çizer.
##
## Yazının yeri, Button'ın kendi yerleşimiyle aynı hesaplanır: duruma göre stil
## kutusunun iç boşlukları, hizalama, varsa soldaki simge. Ui._style_button ekler.

var color: Color = Color(0, 0, 0, 0.6)
var _button: Button
## Paragraf, Button'ın kendi yazısı gibi satır sonlarını ("Nadir\n150 altın")
## ayrı satırlara böler; tek satırlık TextLine iki satırı üst üste bindiriyordu.
var _text := TextParagraph.new()


static func attach(button: Button, shadow_color: Color) -> ButtonTextShadow:
	var made := button.get_node_or_null(^"TextShadow") as ButtonTextShadow
	if made == null:
		made = ButtonTextShadow.new()
		made.name = "TextShadow"
		button.add_child(made)
		var face := button.get_node_or_null(^"Face")
		button.move_child(made, face.get_index() + 1 if face != null else 0)
	made.color = shadow_color
	made.queue_redraw()
	return made


## Gölgenin aşağı kayması ve kalınlığı yazı boyuyla büyür ("Ava çık"ta 4).
static func offset_for(font_size: int) -> int:
	return clampi(roundi(font_size / 7.0), 2, 4)


func _init() -> void:
	show_behind_parent = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _enter_tree() -> void:
	_button = get_parent() as Button
	if _button != null and not _button.draw.is_connected(queue_redraw):
		_button.draw.connect(queue_redraw)


func _draw() -> void:
	if _button == null or _button.text.is_empty() or not _button.visible or color.a <= 0.0:
		return
	var font := _button.get_theme_font(&"font")
	var font_size := _button.get_theme_font_size(&"font_size")
	var mode := _button.get_draw_mode()
	var state := &"normal"
	if _button.disabled:
		state = &"disabled"
	elif mode == BaseButton.DRAW_PRESSED or mode == BaseButton.DRAW_HOVER_PRESSED:
		state = &"pressed"
	var style := _button.get_theme_stylebox(state)
	var left := style.get_margin(SIDE_LEFT)
	var top := style.get_margin(SIDE_TOP)
	var inner := _button.size - Vector2(left + style.get_margin(SIDE_RIGHT), top + style.get_margin(SIDE_BOTTOM))
	_text.clear()
	_text.break_flags = TextServer.BREAK_MANDATORY
	_text.line_spacing = float(_button.get_theme_constant(&"line_spacing"))
	_text.width = -1.0
	_text.add_string(_button.text, font, font_size)
	var text_size := _text.get_size()
	# Soldaki simge yazıyı sağa iter.
	var icon_room := icon_room_of(_button, inner, text_size.x)
	var room := maxf(inner.x - icon_room, text_size.x)
	_text.alignment = _button.alignment
	_text.width = room
	# Yazı kutudan genişse Button gibi ortadan taşar.
	# Simge sağdaysa yazı soldan başlar, yalnızca alanı daralır.
	var lead := 0.0 if _button.icon_alignment == HORIZONTAL_ALIGNMENT_RIGHT else icon_room
	var x := left + lead - (room - (inner.x - icon_room)) * 0.5
	var y := top + (inner.y - text_size.y) * 0.5
	var drop := offset_for(font_size)
	var at := Vector2(roundf(x), roundf(y) + drop)
	var tint := color
	if _button.disabled:
		tint.a *= 0.6
	_text.draw_outline(get_canvas_item(), at, drop, tint)
	_text.draw(get_canvas_item(), at, tint)


## Düğmenin solundaki simgenin yazıdan aldığı yer (simge + boşluk). Button'ın
## kendi hesabıyla aynıdır: `expand_icon` simgeyi kalan yüksekliğe sığdırır,
## `icon_max_width` genişliği sınırlar. Simge ortadaysa ya da yoksa 0.
static func icon_room_of(button: Button, inner: Vector2, text_width: float) -> float:
	var texture := button.icon
	if texture == null or button.icon_alignment == HORIZONTAL_ALIGNMENT_CENTER \
			or button.vertical_icon_alignment != VERTICAL_ALIGNMENT_CENTER:
		return 0.0
	var gap := float(button.get_theme_constant(&"h_separation"))
	var icon_size := Vector2(texture.get_size())
	if button.expand_icon and icon_size.y > 0.0:
		var free := Vector2(maxf(inner.x - text_width - gap, 0.0), inner.y)
		icon_size = Vector2(icon_size.x * free.y / icon_size.y, free.y)
		if icon_size.x > free.x and icon_size.x > 0.0:
			icon_size = Vector2(free.x, icon_size.y * free.x / icon_size.x)
	var limit := float(button.get_theme_constant(&"icon_max_width"))
	if limit > 0.0 and icon_size.x > limit:
		icon_size.x = limit
	return icon_size.x + gap
