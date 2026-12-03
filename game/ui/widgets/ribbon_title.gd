class_name RibbonTitle
extends Control
## Pencere başlığı: çerçevenin üst kenarına binen, "low poly" kurdele. Ortada
## düz bant, iki yanda katlanıp arkaya dönen uçlar (koyu üçgenler) ve çatallı
## kuyruklar. Genişliği yazıya göre ayarlanır. Renkler WindowSkin'den gelir.

const SIDE_PAD: float = 46.0
const TAIL: float = 40.0
const FOLD: float = 14.0
const MIN_WIDTH: float = 220.0

var label: Label


func _init(title: String = "") -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	label = Ui.text(title, 32, Color("fff6df"), true)
	Ui.outline(label, 8, WindowSkin.color("ribbon_dark").darkened(0.45))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.offset_bottom = -6.0
	if WindowSkin.is_toy():
		# Kurdele yok: yazı, gövdenin (UiModal.TOP_GAP aşağıda başlar) mavi
		# başlık bandının ortasında durur.
		label.add_theme_font_size_override(&"font_size", 38)
		Ui.outline(label, 10, WindowSkin.color("edge"))
		Ui.drop_shadow(label, 4, WindowSkin.color("edge"))
		label.offset_top = UiModal.TOP_GAP - 2.0
		label.offset_bottom = UiModal.TOP_GAP + WindowSkin.TOY_HEADER - WindowSkin.RIBBON_HEIGHT - 16.0
	add_child(label)
	_fit()


func set_text(title: String) -> void:
	label.text = title
	_fit()


func band_width() -> float:
	var font := label.get_theme_font(&"font")
	var text_width := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			label.get_theme_font_size(&"font_size")).x
	return maxf(MIN_WIDTH, text_width + 2.0 * SIDE_PAD)


func _fit() -> void:
	custom_minimum_size = Vector2(band_width() + 2.0 * (TAIL + FOLD), WindowSkin.RIBBON_HEIGHT + 8.0)
	queue_redraw()


func _draw() -> void:
	if WindowSkin.is_toy():
		return
	var edge := WindowSkin.color("edge")
	var ribbon := WindowSkin.color("ribbon")
	var dark := WindowSkin.color("ribbon_dark")
	var h := WindowSkin.RIBBON_HEIGHT
	var half := band_width() * 0.5
	var cx := size.x * 0.5
	var top := 2.0

	# Kuyruklar: bandın arkasında, biraz aşağıda, çatallı.
	for side: float in [-1.0, 1.0]:
		var x0 := cx + side * (half - 4.0)
		var x1 := cx + side * (half + FOLD + TAIL)
		var y0 := top + FOLD
		var y1 := y0 + h
		var tail := PackedVector2Array([
			Vector2(x0, y0), Vector2(x1, y0), Vector2(x1 - side * TAIL * 0.45, (y0 + y1) * 0.5),
			Vector2(x1, y1), Vector2(x0, y1)])
		_outlined(tail, dark, edge)
		# Katlanma üçgeni: bandın altından kuyruğa geçen gölgeli yüz.
		var fold := PackedVector2Array([
			Vector2(cx + side * half, top + h), Vector2(cx + side * (half + FOLD), y1),
			Vector2(cx + side * half, y1)])
		_outlined(fold, dark.darkened(0.35), edge)

	# Ana bant: üst yarısı açık, alt yarısı biraz koyu iki yüz.
	var band := PackedVector2Array([
		Vector2(cx - half, top), Vector2(cx + half, top),
		Vector2(cx + half, top + h), Vector2(cx - half, top + h)])
	_outlined(band, ribbon, edge)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - half + 2.0, top + h * 0.55), Vector2(cx + half - 2.0, top + h * 0.45),
		Vector2(cx + half - 2.0, top + h - 2.0), Vector2(cx - half + 2.0, top + h - 2.0)]),
		ribbon.darkened(0.12))
	draw_line(Vector2(cx - half + 8.0, top + 7.0), Vector2(cx + half - 8.0, top + 7.0),
			Color(1, 1, 1, 0.28), 3.0, true)


func _outlined(points: PackedVector2Array, fill: Color, edge: Color) -> void:
	draw_colored_polygon(points, fill)
	var line := points.duplicate()
	line.append(points[0])
	draw_polyline(line, edge, 3.5, true)
