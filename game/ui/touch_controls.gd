class_name TouchControls
extends Control
## Dokunmatik kontroller: ekranın sol yarısında dokunulan yerde beliren
## joystick, sağ altta saldırı düğmesi. Çoklu dokunmayı destekler.
##
## Saldırının solunda kaçınma, üstünde yetenek düğmesi bulunur. Kaçınma ve
## yetenek bekleme süresindeyken düğmenin üstü kararır; yetenekte kalan saniye
## de yazılır.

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

## Basılan düğme bu kadar piksel aşağı çöker (altındaki gölgeye doğru).
const PRESS_SINK: float = 6.0
const BUTTON_DROP: float = 8.0

var _icon_attack: Texture2D = Ui.icon("sword")
var _icon_dodge: Texture2D = Ui.icon("dash")
var _icon_skill: Texture2D = Ui.icon("spin")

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

## Kaçınmanın bekleme oranı (0: hazır, 1: yeni kullanıldı).
var dodge_cooldown: float = 0.0:
	set(value):
		if not is_equal_approx(value, dodge_cooldown):
			dodge_cooldown = value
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


## Düğmeler ve joystick, çentik ya da yuvarlak köşe yüzünden güvenli alan
## daraldıysa o kadar içeri kayar (bkz. SafeArea).
func attack_center() -> Vector2:
	return size - ATTACK_MARGIN - Vector2(SafeArea.extra().y, _bottom_lift())


## Joystick'in dokunulmadığı zamanki yeri.
func stick_rest() -> Vector2:
	return Vector2(ATTACK_MARGIN.x + SafeArea.extra().x, size.y - ATTACK_MARGIN.y - _bottom_lift())


## Alt güvenli alan (ana ekran çizgisi) düğmelerin altındaki boşluktan büyükse
## aradaki fark kadar yukarı kaldırır.
func _bottom_lift() -> float:
	var clearance := ATTACK_MARGIN.y - ATTACK_RADIUS - BUTTON_DROP
	return maxf(0.0, SafeArea.bottom_margin(0.0) - clearance)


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
		_draw_stick(_stick_center, JoystickMath.knob_position(_stick_center, _stick_position, JOYSTICK_RADIUS))
	else:
		# Dinlenme konumu: oyuncuya joystick'in nerede olduğunu gösterir.
		var rest := stick_rest()
		_draw_stick(rest, rest)
	_draw_attack()
	_draw_small(dodge_center(), DODGE_RADIUS, _icon_dodge, Ui.CREAM, dodge_pressed, dodge_cooldown, 0)
	var seconds_left := ceili(skill_cooldown * float(Balance.SKILL_COOLDOWN_TICKS) / float(Balance.TICKRATE))
	_draw_small(skill_center(), SKILL_RADIUS, _icon_skill, Ui.GOLD, skill_pressed, skill_cooldown, seconds_left)


func _draw_stick(center: Vector2, knob: Vector2) -> void:
	draw_circle(center, JOYSTICK_RADIUS, Color(Ui.NIGHT, 0.3))
	draw_arc(center, JOYSTICK_RADIUS, 0.0, TAU, 64, Color(Ui.CREAM, 0.5), 3.5, true)
	draw_circle(knob + Vector2(0.0, 5.0), KNOB_RADIUS, Color(Ui.NIGHT, 0.45))
	draw_circle(knob, KNOB_RADIUS, Color(Ui.CREAM, 0.85))
	draw_arc(knob, KNOB_RADIUS, 0.0, TAU, 48, Ui.NIGHT, 3.5, true)


func _draw_attack() -> void:
	var sink := PRESS_SINK if attack_pressed else 0.0
	var center := attack_center() + Vector2(0.0, sink)
	draw_circle(attack_center() + Vector2(0.0, BUTTON_DROP), ATTACK_RADIUS, Ui.NIGHT)
	draw_circle(center, ATTACK_RADIUS, Ui.NIGHT)
	draw_circle(center, ATTACK_RADIUS - 5.0, Ui.GOLD_DARK)
	draw_circle(center - Vector2(0.0, 3.0), ATTACK_RADIUS - 8.0, Ui.GOLD)
	draw_circle(center - Vector2(0.0, 14.0), ATTACK_RADIUS - 26.0, Color(Ui.GOLD_LIGHT, 0.75))
	_draw_icon(_icon_attack, center, 78.0, Ui.NIGHT)


## Kaçınma ve yetenek düğmesi. `cooldown` 0 ise hazırdır ve çerçevesi parlar.
func _draw_small(
	at: Vector2,
	radius: float,
	icon: Texture2D,
	accent: Color,
	pressed: bool,
	cooldown: float,
	seconds_left: int
) -> void:
	var center := at + Vector2(0.0, PRESS_SINK if pressed else 0.0)
	var ready := cooldown <= 0.0
	draw_circle(at + Vector2(0.0, BUTTON_DROP), radius, Ui.NIGHT)
	if ready:
		draw_arc(center, radius + 5.0, 0.0, TAU, 48, Color(accent, 0.28), 8.0, true)
	draw_circle(center, radius, Color(Ui.NAVY, 0.95))
	if not ready:
		# Bekleme süresi: saat yönünde açılan koyu dilim (dolan kısım açık kalır).
		var points := PackedVector2Array([center])
		var steps := 32
		for i in steps + 1:
			var angle := -PI / 2.0 + TAU * cooldown * float(i) / float(steps)
			points.append(center + Vector2(cos(angle), sin(angle)) * radius)
		if points.size() >= 3:
			draw_colored_polygon(points, Color(Ui.NIGHT, 0.82))
	draw_arc(center, radius - 2.0, 0.0, TAU, 48, accent if ready else Color(Ui.CREAM, 0.4), 4.5, true)
	if not ready and seconds_left > 0:
		_draw_text(str(seconds_left), center, 42, Ui.CREAM)
	else:
		_draw_icon(icon, center, 52.0, Ui.CREAM if ready else Color(Ui.CREAM, 0.5))


func _draw_icon(icon: Texture2D, center: Vector2, icon_size: float, color: Color) -> void:
	if icon == null:
		return
	draw_texture_rect(icon, Rect2(center - Vector2.ONE * icon_size * 0.5, Vector2.ONE * icon_size), false, color)


func _draw_text(content: String, center: Vector2, font_size: int, color: Color) -> void:
	var font := Ui.FONT_DISPLAY
	var width := 200.0
	var baseline := center.y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	draw_string(font, Vector2(center.x - width * 0.5, baseline), content,
		HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)
