class_name UiBar
extends Control
## Köşeleri yuvarlak ilerleme çubuğu (can, deneyim, kaldırma ilerlemesi).

## Doluluk oranı (0-1).
var ratio: float = 1.0:
	set(value):
		value = clampf(value, 0.0, 1.0)
		if not is_equal_approx(value, ratio):
			ratio = value
			queue_redraw()

var fill_color: Color = Ui.GOLD:
	set(value):
		if value != fill_color:
			fill_color = value
			queue_redraw()

var back_color: Color = Color(Ui.CREAM, 0.2)
## Sahnenin üstünde duran çubuklar için koyu çerçeve (0: yok).
var frame: float = 0.0

var _back: StyleBoxFlat = StyleBoxFlat.new()
var _fill: StyleBoxFlat = StyleBoxFlat.new()


func _init(height: float = 14.0, color: Color = Ui.GOLD) -> void:
	custom_minimum_size = Vector2(0.0, height)
	fill_color = color
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.anti_aliasing = true
	_fill.anti_aliasing = true


func _draw() -> void:
	draw_bar(self, Rect2(Vector2.ZERO, size), ratio, fill_color, back_color, frame, _back, _fill)


## Aynı çubuğu başka bir tuvalin üstüne çizer (ör. dünya üstü can barları).
static func draw_bar(
	canvas: CanvasItem,
	rect: Rect2,
	value: float,
	color: Color,
	back: Color,
	frame_width: float,
	back_style: StyleBoxFlat,
	fill_style: StyleBoxFlat
) -> void:
	var radius := roundi(rect.size.y * 0.5)
	back_style.bg_color = back
	back_style.set_corner_radius_all(radius)
	canvas.draw_style_box(back_style, rect)
	var inner := rect.grow(-frame_width)
	var width := inner.size.x * clampf(value, 0.0, 1.0)
	if width < 1.0:
		return
	# Çok kısa dolguda yuvarlak uç bozulmasın diye en az yüksekliği kadar çizilir.
	width = maxf(width, minf(inner.size.y, inner.size.x))
	fill_style.bg_color = color
	fill_style.set_corner_radius_all(roundi(inner.size.y * 0.5))
	canvas.draw_style_box(fill_style, Rect2(inner.position, Vector2(width, inner.size.y)))
