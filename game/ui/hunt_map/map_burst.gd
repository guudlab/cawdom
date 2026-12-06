class_name MapBurst
extends Control
## Kısa ödül patlaması: ortadan dışa saçılan yıldızlar ve genişleyip sönen
## halka (av geçildi, kilit açıldı, boss yenildi). Kendi kendini siler.
## Tek bir tween sürer; her karede çalışan betik yoktur.

var color: Color = Ui.GOLD_LIGHT
var count: int = 10
var reach: float = 90.0
var _t: float = 0.0:
	set(value):
		_t = value
		queue_redraw()
var _angles: PackedFloat32Array = PackedFloat32Array()


## `at` merkezine `strength` (1: av, 2: boss) büyüklüğünde patlama ekler.
static func spawn(parent: Control, at: Vector2, burst_color: Color, strength: float = 1.0) -> void:
	if LocalProfile.reduce_effects:
		return
	var burst := MapBurst.new()
	burst.color = burst_color
	burst.count = roundi(9.0 * strength)
	burst.reach = 80.0 * strength
	burst.position = at
	parent.add_child(burst)
	burst._play(0.55 + 0.2 * strength)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _play(seconds: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in count:
		_angles.append(TAU * float(i) / float(count) + rng.randf_range(-0.2, 0.2))
	var tween := create_tween()
	tween.tween_property(self, "_t", 1.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(queue_free)


func _draw() -> void:
	var fade := 1.0 - _t
	draw_arc(Vector2.ZERO, reach * 0.35 + reach * 0.75 * _t, 0.0, TAU, 40, Color(Color.WHITE, 0.7 * fade), 6.0 * fade + 1.0, true)
	for i in _angles.size():
		var dir := Vector2(cos(_angles[i]), sin(_angles[i]))
		var at := dir * reach * (0.3 + _t * (0.8 + 0.25 * float(i % 3)))
		var r := (9.0 + 3.0 * float(i % 2)) * (1.0 - _t * 0.6)
		_star(at, r, Color(color, fade))


func _star(at: Vector2, radius: float, fill: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var r := radius if i % 2 == 0 else radius * 0.45
		var angle := -PI * 0.5 + TAU * float(i) / 10.0 + _t * 2.0
		points.append(at + Vector2(cos(angle), sin(angle)) * r)
	draw_colored_polygon(points, fill)
