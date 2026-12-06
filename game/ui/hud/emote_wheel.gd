class_name EmoteWheel
extends Control
## İfade tekerleği: aksiyon düğmelerinin üstündeki konuşma balonu düğmesi.
## Basılı tut, bir yöne kaydır, bırak: o ifade gider (yukarı Saldır, sağ
## Yardım, aşağı İyi iş, sol Toplan). Kısa dokununca tekerlek açık kalır,
## seçeneğe dokunmak gönderir. Masaüstünde 1-4 tuşları. Sıklık sınırını
## sunucu uygular (EmoteServer).

## Düğmenin saldırı düğmesine göre yeri ve boyları.
const BUTTON_OFFSET: Vector2 = Vector2(-20.0, -318.0)
const BUTTON_RADIUS: float = 36.0
const RING_RADIUS: float = 104.0
const OPTION_RADIUS: float = 44.0
const PICK_DISTANCE: float = 40.0
const WHEEL_SHIFT: Vector2 = Vector2(-170.0, 30.0)
## Seçenek yönleri (ekranda): Saldır yukarı, Yardım sağ, İyi iş aşağı, Toplan sol.
const DIRECTIONS: Array[Vector2] = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]
const CENTER_FILL: Color = Color("2c6fe6")

var touch_controls: TouchControls
var roster: PlayerRoster

var _face: ColorRect
var _open: bool = false
var _holding: bool = false
var _hover: int = -1
var _press_point: Vector2 = Vector2.ZERO
var _icons: Array[Texture2D] = []
var _font: Font = Ui.font(true, true)


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for icon_name in EmoteServer.ICONS:
		_icons.append(Ui.icon(icon_name))


func center() -> Vector2:
	if touch_controls == null:
		return size - Vector2(190, 470)
	return touch_controls.attack_center() + BUTTON_OFFSET


## Açık tekerleğin ortası: düğmenin sol altında (seçenekler aksiyon
## düğmelerinin üstüne binmesin diye).
func wheel_center() -> Vector2:
	return center() + WHEEL_SHIFT


func option_center(index: int) -> Vector2:
	return wheel_center() + DIRECTIONS[index] * RING_RADIUS


func _usable() -> bool:
	if not Session.is_active() or roster == null or roster.local_avatar() == null or EmoteServer.current == null:
		return false
	# Sonuç ekranında ve lütuf seçerken gizli.
	var hunt := HuntDirector.current
	if hunt != null and not DuelDirector.is_on() and (hunt.phase == HuntRules.Phase.VICTORY
			or hunt.phase == HuntRules.Phase.DEFEAT):
		return false
	if DuelDirector.current != null and DuelDirector.is_on() and DuelDirector.current.phase == DuelRules.Phase.FINISHED:
		return false
	return BoonServer.current == null or not BoonServer.current.local_choosing()


func _process(_delta: float) -> void:
	var usable := _usable()
	if visible != usable:
		visible = usable
		_open = false
		_holding = false
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var point := Vector2.ZERO
	var pressed := false
	var released := false
	var moved := false
	if event is InputEventScreenTouch:
		point = _local(event.position)
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventScreenDrag:
		point = _local(event.position)
		moved = true
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT \
			and not DisplayServer.is_touchscreen_available():
		point = _local(event.position)
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventMouseMotion and _holding and not DisplayServer.is_touchscreen_available():
		point = _local(event.position)
		moved = true
	else:
		return
	if pressed:
		if point.distance_to(center()) <= BUTTON_RADIUS * 1.3:
			_holding = true
			_open = true
			_press_point = point
			_hover = -1
			get_viewport().set_input_as_handled()
		elif _open:
			var picked := _option_at(point)
			if picked >= 0:
				_send(picked)
			_open = false
			get_viewport().set_input_as_handled()
	elif moved and _holding:
		_hover = _direction_pick(point)
	elif released and _holding:
		_holding = false
		var picked := _direction_pick(point)
		if picked >= 0:
			_send(picked)
			_open = false
		# Kısa dokunuş: tekerlek açık kalır, seçeneğe dokunulmasını bekler.
		_hover = -1


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo():
		return
	var key := (event as InputEventKey).keycode
	if key >= KEY_1 and key <= KEY_4:
		_send(key - KEY_1)


func _local(screen_position: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * screen_position


## Basılı tutup kaydırınca: merkezden yeterince uzaklaşıldıysa en yakın yön.
func _direction_pick(point: Vector2) -> int:
	var offset := point - center()
	if offset.length() < PICK_DISTANCE:
		return -1
	var best := 0
	for i in DIRECTIONS.size():
		if offset.normalized().dot(DIRECTIONS[i]) > offset.normalized().dot(DIRECTIONS[best]):
			best = i
	return best


func _option_at(point: Vector2) -> int:
	for i in DIRECTIONS.size():
		if point.distance_to(option_center(i)) <= OPTION_RADIUS * 1.2:
			return i
	return -1


func _send(index: int) -> void:
	if EmoteServer.current != null:
		EmoteServer.current.request(index)
		Sfx.play(&"ui_tap")
		Haptics.tap()


func _draw() -> void:
	var c := center()
	if _open:
		draw_circle(wheel_center(), RING_RADIUS + OPTION_RADIUS + 6.0, Color(Ui.NIGHT, 0.55))
		for i in DIRECTIONS.size():
			var at := option_center(i)
			var color: Color = EmoteServer.COLORS[i]
			var radius := OPTION_RADIUS * (1.12 if i == _hover else 1.0)
			draw_circle(at + Vector2(0, 5), radius + 4.0, Ui.INK)
			draw_circle(at, radius + 4.0, Ui.INK)
			draw_circle(at, radius, color.lightened(0.15) if i == _hover else color)
			var icon := _icons[i]
			if icon != null:
				draw_texture_rect(icon, Rect2(at - Vector2(17, 26), Vector2(34, 34)), false)
			var label: String = EmoteServer.LABELS[i]
			var width := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, 17).x
			var base := at + Vector2(-width * 0.5, 26)
			draw_string_outline(_font, base, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Ui.INK)
			draw_string(_font, base, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
	# Merkez düğme: diğer düğmelerle aynı gövde (bkz. ButtonSkin), üstünde konuşma balonu.
	_pose_face(c)
	_draw_bubble_icon(c)


## Merkez düğmenin gövdesini (altın çerçeveli mavi mine) yerine koyar; gövde
## bu düğümün arkasında çizilir, simge üstünde kalır.
func _pose_face(c: Vector2) -> void:
	if _face == null:
		_face = ColorRect.new()
		_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_face.show_behind_parent = true
		var skin := ButtonSkin.material()
		ButtonSkin.paint(skin, ButtonSkin.Role.NEUTRAL)
		_face.material = skin
		add_child(_face)
	var radius := BUTTON_RADIUS + 4.0
	var box := Vector2(radius * 2.0, radius * 2.0 + ButtonSkin.DROP)
	_face.position = c - Vector2.ONE * (radius + ButtonSkin.PAD)
	_face.size = box + Vector2.ONE * ButtonSkin.PAD * 2.0
	ButtonSkin.pose(_face.material as ShaderMaterial, box, _holding, false, true)


func _draw_bubble_icon(c: Vector2) -> void:
	var rect := Rect2(c - Vector2(17, 14), Vector2(34, 24))
	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE
	style.set_corner_radius_all(12)
	style.anti_aliasing = true
	draw_style_box(style, rect)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 8), c + Vector2(-2, 8), c + Vector2(-12, 17)]), Color.WHITE)
	for i in 3:
		draw_circle(c + Vector2(-8 + i * 8, -2), 2.6, CENTER_FILL)


## Tekerleği açık bırakır (ekran görüntüsü aracı ve testler için).
func open_wheel() -> void:
	_open = true
