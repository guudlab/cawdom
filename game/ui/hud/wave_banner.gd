class_name WaveBanner
extends VBoxContainer
## Dalga göstergesi ("Madalyon" stili): üstte kırmızı kurdele üstünde
## "DALGA 2 / 4", altında koyu plakada dalga yolu (WaveTrail) ve kalan düşman.

const RIBBON_WIDTH: float = 250.0
const RIBBON_HEIGHT: float = 44.0
const RIBBON: Color = Color("f0544a")
const RIBBON_DARK: Color = Color("a82b32")
const RIBBON_TEXT_OUTLINE: Color = Color("5a1418")

var title: Label
var trail: WaveTrail
var skull: HudBadge
var left_label: Label

var _ribbon: Control


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", -4)
	alignment = BoxContainer.ALIGNMENT_CENTER

	_ribbon = Control.new()
	_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ribbon.custom_minimum_size = Vector2(RIBBON_WIDTH, RIBBON_HEIGHT + 6.0)
	_ribbon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ribbon.draw.connect(_draw_ribbon)
	add_child(_ribbon)
	title = Ui.text("", 28, Color("fff4d6"), true)
	Ui.outline(title, 7, RIBBON_TEXT_OUTLINE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.offset_bottom = -10.0
	_ribbon.add_child(title)

	var style := Ui.padded(Ui.box(Color(Ui.NIGHT, 0.84), Color(Ui.GOLD, 0.9), 26.0, 3.0), 16, 2, 22, 2)
	style.shadow_color = Color(ButtonSkin.EDGE, 0.5)
	style.shadow_size = 1
	style.shadow_offset = Vector2(0.0, 4.0)
	var plate := Ui.panel(style)
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(plate)
	var row := Ui.hbox(10)
	plate.add_child(row)
	trail = WaveTrail.new()
	row.add_child(trail)
	skull = HudBadge.new("skull_fill", 28.0, ButtonSkin.Role.QUIET)
	row.add_child(skull)
	left_label = Ui.text("", Ui.TEXT_MIN, Ui.CREAM, true)
	left_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Ui.outline(left_label, 5, ButtonSkin.EDGE)
	row.add_child(left_label)
	# Kurdele plakanın üst kenarına biner; plakanın önünde çizilsin.
	_ribbon.z_index = 1


func _draw_ribbon() -> void:
	var edge := ButtonSkin.EDGE
	var size_now := _ribbon.size
	var center := Vector2(size_now.x * 0.5, RIBBON_HEIGHT * 0.5 + 2.0)
	var half := RIBBON_WIDTH * 0.5
	var tail := RIBBON_HEIGHT * 0.9
	# Arkadaki çatallı kuyruklar.
	for side: float in [-1.0, 1.0]:
		var x0 := center.x + side * (half - 6.0)
		var x1 := center.x + side * (half + tail)
		var y := center.y + 8.0
		var poly := PackedVector2Array([
			Vector2(x0, y - RIBBON_HEIGHT * 0.5), Vector2(x1, y - RIBBON_HEIGHT * 0.5),
			Vector2(x1 - side * tail * 0.45, y), Vector2(x1, y + RIBBON_HEIGHT * 0.5),
			Vector2(x0, y + RIBBON_HEIGHT * 0.5)])
		_ribbon.draw_colored_polygon(poly, RIBBON_DARK)
		var outline := poly.duplicate()
		outline.append(poly[0])
		_ribbon.draw_polyline(outline, edge, 3.0, true)
	var body := Rect2(center - Vector2(half, RIBBON_HEIGHT * 0.5), Vector2(RIBBON_WIDTH, RIBBON_HEIGHT))
	_box(body.grow(3.0), edge, 9.0)
	_box(body, RIBBON_DARK, 6.0)
	_box(Rect2(body.position, body.size - Vector2(0, 5)), RIBBON, 6.0)
	_box(Rect2(body.position + Vector2(8, 3), Vector2(body.size.x - 16, body.size.y * 0.32)), Color(1, 1, 1, 0.22), 4.0)


func _box(rect: Rect2, color: Color, radius: float) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(roundi(radius))
	style.anti_aliasing = true
	_ribbon.draw_style_box(style, rect)
