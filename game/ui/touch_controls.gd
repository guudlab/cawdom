class_name TouchControls
extends Control
## Dokunmatik kontroller: ekranın sol yarısında dokunulan yerde beliren
## joystick, sağ altta saldırı düğmesi. Çoklu dokunmayı destekler.
##
## Saldırının solunda kaçınma, üstünde yetenek düğmesi bulunur.
##
## PLACEHOLDER: Görsel tasarım geçicidir (düz daireler, simge yok).

const JOYSTICK_RADIUS: float = 110.0
const KNOB_RADIUS: float = 46.0
const DEAD_ZONE: float = 0.12
const ATTACK_RADIUS: float = 84.0
const ATTACK_MARGIN: Vector2 = Vector2(170.0, 150.0)

const DODGE_RADIUS: float = 60.0
## Kaçınma düğmesinin saldırı düğmesine göre konumu.
const DODGE_OFFSET: Vector2 = Vector2(-170.0, -40.0)

const SKILL_RADIUS: float = 60.0
## Yetenek düğmesinin saldırı düğmesine göre konumu.
const SKILL_OFFSET: Vector2 = Vector2(-60.0, -170.0)

const COLOR_SKILL: Color = Color(0.8, 0.5, 0.95, 0.55)
const COLOR_SKILL_DOWN: Color = Color(0.8, 0.5, 0.95, 0.9)
const COLOR_COOLDOWN: Color = Color(0, 0, 0, 0.55)
const COLOR_DODGE: Color = Color(0.45, 0.75, 0.95, 0.5)
const COLOR_DODGE_DOWN: Color = Color(0.45, 0.75, 0.95, 0.9)
const COLOR_BASE: Color = Color(1, 1, 1, 0.14)
const COLOR_KNOB: Color = Color(1, 1, 1, 0.5)
const COLOR_ATTACK: Color = Color(0.95, 0.68, 0.2, 0.55)
const COLOR_ATTACK_DOWN: Color = Color(0.95, 0.68, 0.2, 0.9)

## Joystick vektörü (x: sağ, y: ekranın altı), uzunluk 0-1.
var movement: Vector2 = Vector2.ZERO
## Saldırı düğmesi basılı mı?
var attack_pressed: bool = false
## Kaçınma düğmesi basılı mı?
var dodge_pressed: bool = false
## Yetenek düğmesi basılı mı?
var skill_pressed: bool = false
## Yeteneğin bekleme oranı (0: hazır, 1: yeni kullanıldı). Arena her kare günceller.
var skill_cooldown: float = 0.0:
	set(value):
		if not is_equal_approx(value, skill_cooldown):
			skill_cooldown = value
			queue_redraw()

var _stick_touch: int = -1
var _stick_center: Vector2 = Vector2.ZERO
var _stick_position: Vector2 = Vector2.ZERO
var _attack_touch: int = -1
var _dodge_touch: int = -1
var _skill_touch: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func attack_center() -> Vector2:
	return size - ATTACK_MARGIN


func dodge_center() -> Vector2:
	return attack_center() + DODGE_OFFSET


func skill_center() -> Vector2:
	return attack_center() + SKILL_OFFSET


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		var point := _to_local(touch.position)
		if touch.pressed:
			_on_press(touch.index, point)
		else:
			_on_release(touch.index)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _stick_touch:
			_stick_position = _to_local(drag.position)
			_update_movement()


func _to_local(screen_position: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * screen_position


func _on_press(index: int, point: Vector2) -> void:
	if _attack_touch < 0 and point.distance_to(attack_center()) <= ATTACK_RADIUS * 1.25:
		_attack_touch = index
		attack_pressed = true
	elif _dodge_touch < 0 and point.distance_to(dodge_center()) <= DODGE_RADIUS * 1.25:
		_dodge_touch = index
		dodge_pressed = true
	elif _skill_touch < 0 and point.distance_to(skill_center()) <= SKILL_RADIUS * 1.25:
		_skill_touch = index
		skill_pressed = true
	elif _stick_touch < 0 and point.x < size.x * 0.5:
		_stick_touch = index
		_stick_center = point
		_stick_position = point
		_update_movement()
	queue_redraw()


func _on_release(index: int) -> void:
	if index == _attack_touch:
		_attack_touch = -1
		attack_pressed = false
	elif index == _dodge_touch:
		_dodge_touch = -1
		dodge_pressed = false
	elif index == _skill_touch:
		_skill_touch = -1
		skill_pressed = false
	elif index == _stick_touch:
		_stick_touch = -1
		movement = Vector2.ZERO
	queue_redraw()


func _update_movement() -> void:
	movement = JoystickMath.vector(_stick_center, _stick_position, JOYSTICK_RADIUS, DEAD_ZONE)
	queue_redraw()


## Uygulama arka plana geçerse veya kontroller gizlenirse takılı kalan girdiyi
## temizler.
func reset() -> void:
	_stick_touch = -1
	_attack_touch = -1
	_dodge_touch = -1
	_skill_touch = -1
	skill_pressed = false
	movement = Vector2.ZERO
	attack_pressed = false
	dodge_pressed = false
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_VISIBILITY_CHANGED:
		reset()


func _draw() -> void:
	if _stick_touch >= 0:
		draw_circle(_stick_center, JOYSTICK_RADIUS, COLOR_BASE)
		var knob := JoystickMath.knob_position(_stick_center, _stick_position, JOYSTICK_RADIUS)
		draw_circle(knob, KNOB_RADIUS, COLOR_KNOB)
	else:
		# Dinlenme konumu: oyuncuya joystick'in nerede olduğunu gösterir.
		var rest := Vector2(ATTACK_MARGIN.x, size.y - ATTACK_MARGIN.y)
		draw_circle(rest, JOYSTICK_RADIUS, COLOR_BASE)
		draw_circle(rest, KNOB_RADIUS, COLOR_BASE)
	draw_circle(attack_center(), ATTACK_RADIUS, COLOR_ATTACK_DOWN if attack_pressed else COLOR_ATTACK)
	draw_circle(dodge_center(), DODGE_RADIUS, COLOR_DODGE_DOWN if dodge_pressed else COLOR_DODGE)
	draw_circle(skill_center(), SKILL_RADIUS, COLOR_SKILL_DOWN if skill_pressed else COLOR_SKILL)
	if skill_cooldown > 0.0:
		# Bekleme süresi: düğmenin üstünde saat yönünde açılan koyu dilim.
		var points := PackedVector2Array([skill_center()])
		var steps := 24
		for i in steps + 1:
			var angle := -PI / 2.0 + TAU * skill_cooldown * float(i) / float(steps)
			points.append(skill_center() + Vector2(cos(angle), sin(angle)) * SKILL_RADIUS)
		if points.size() >= 3:
			draw_colored_polygon(points, COLOR_COOLDOWN)
