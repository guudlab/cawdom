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
var _line := TextLine.new()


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
	if _button == null or _button.text.is_empty() or not _button.visible:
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
	var shown := _button.text
	_line.clear()
	_line.add_string(shown, font, font_size)
	var text_size := _line.get_size()
	# Soldaki simge yazıyı sağa iter.
	var icon_room := 0.0
	if _button.icon != null:
		icon_room = _button.icon.get_width() + _button.get_theme_constant(&"h_separation")
	var x := left + icon_room
	match _button.alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			x = left + (inner.x - text_size.x - icon_room) * 0.5 + icon_room
		HORIZONTAL_ALIGNMENT_RIGHT:
			x = left + inner.x - text_size.x
	var y := top + (inner.y - text_size.y) * 0.5
	var drop := offset_for(font_size)
	var at := Vector2(roundf(x), roundf(y) + drop)
	var tint := color
	if _button.disabled:
		tint.a *= 0.6
	_line.draw_outline(get_canvas_item(), at, drop, tint)
	_line.draw(get_canvas_item(), at, tint)
