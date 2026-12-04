class_name SunRays
extends Control
## Ortadan dışa doğru solan ışık hüzmeleri ve yumuşak hale (ödül anları için:
## sonuç ekranındaki kahramanların ve düşen eşyanın arkası). Yavaşça döner;
## "Efektleri azalt" açıksa durur. Doku kullanmaz, `_draw` ile çizilir.
## Boyutu yalnızca merkezi belirler; hüzmeler `radius` kadar uzanır ve
## kutunun dışına taşabilir.

var color: Color = Color(1.0, 0.93, 0.7, 0.16):
	set(value):
		color = value
		queue_redraw()
## Hüzme sayısı.
var count: int = 12
## Hüzmelerin uzunluğu (piksel).
var radius: float = 200.0:
	set(value):
		radius = value
		queue_redraw()
## Dönüş hızı (radyan/saniye).
var spin: float = 0.12
## Ortadaki hale (0: yok).
var glow: float = 0.55

var _angle: float = 0.0


func _init(ray_color: Color = Color(1.0, 0.93, 0.7, 0.16), ray_radius: float = 200.0) -> void:
	color = ray_color
	radius = ray_radius
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if spin == 0.0 or not is_visible_in_tree() or LocalProfile.reduce_effects:
		return
	_angle = fmod(_angle + spin * delta, TAU)
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var clear := Color(color, 0.0)
	var half := PI / float(count) * 0.5
	for i in count:
		var a := _angle + TAU * float(i) / float(count)
		var points := PackedVector2Array([center,
			center + Vector2.from_angle(a - half) * radius,
			center + Vector2.from_angle(a + half) * radius])
		draw_polygon(points, PackedColorArray([color, clear, clear]))
	if glow > 0.0:
		# Üst üste binen saydam daireler: ortası parlak, kenara doğru solan hale.
		for step in 6:
			var t := float(step + 1) / 6.0
			draw_circle(center, radius * glow * (1.0 - t * 0.8), Color(color, color.a * 0.35))
