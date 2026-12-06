class_name EmoteWheel
extends Control
## İfade tekerleği: aksiyon düğmelerinin üstündeki konuşma balonu düğmesi.
## Basılı tut, bir yöne kaydır, bırak: o ifade gider (yukarı Saldır, sağ
## Yardım, aşağı İyi iş, sol Toplan). Kısa dokununca tekerlek açık kalır,
## seçeneğe dokunmak gönderir. Masaüstünde 1-4 tuşları. Sıklık sınırını
## sunucu uygular (EmoteServer).

## Düğmenin saldırı düğmesine göre yeri ve boyları.
## Oyuncunun ifade (hızlı mesaj) göndermesi açık mı? Kaan 2026-12-06'da
## kapattı; düğme ve çark HUD'a eklenmez. Sunucu tarafı (EmoteServer) ve yapay
## zekâ arkadaşın "Yardım edin!" balonu çalışmaya devam eder. Geri açmak için
## true yapmak yeter.
const ENABLED: bool = false
const BUTTON_OFFSET: Vector2 = Vector2(-20.0, -318.0)
const BUTTON_RADIUS: float = 36.0
const RING_RADIUS: float = 104.0
const OPTION_RADIUS: float = 44.0
const PICK_DISTANCE: float = 40.0
const WHEEL_SHIFT: Vector2 = Vector2(-170.0, 30.0)
## Seçenek yönleri (ekranda): Saldır yukarı, Yardım sağ, İyi iş aşağı, Toplan sol.
const DIRECTIONS: Array[Vector2] = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]

var touch_controls: TouchControls
var roster: PlayerRoster

var _face: ColorRect
var _option_faces: Array[ColorRect] = []
var _dim: Control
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
		# 3B simge: önce ifadeye özel resim, sonra ortak düğme resmi, yoksa düz simge.
		if ButtonSkin.has_art("emote_" + icon_name):
			_icons.append(ButtonSkin.art("emote_" + icon_name))
		elif ButtonSkin.has_art(icon_name):
			_icons.append(ButtonSkin.art(icon_name))
		else:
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
		_pose_dim()
		for i in DIRECTIONS.size():
			var at := option_center(i)
			var color: Color = EmoteServer.COLORS[i]
			var radius := OPTION_RADIUS * (1.12 if i == _hover else 1.0)
			_pose_option(i, at, radius + 4.0, color.lightened(0.15) if i == _hover else color)
			var icon := _icons[i]
			if icon != null:
				draw_texture_rect(icon, Rect2(at - Vector2(25, 36), Vector2(50, 50)), false)
			var label: String = EmoteServer.LABELS[i]
			var width := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, 17).x
			var base := at + Vector2(-width * 0.5, 26)
			draw_string_outline(_font, base, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Ui.INK)
			draw_string(_font, base, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
	if _dim != null:
		_dim.visible = _open
	for face in _option_faces:
		face.visible = _open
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


## Çarkın arkasındaki koyu daire. Seçenek gövdeleri bu düğümün arkasında
## çizildiği için daire de arkada, onlardan önce durmalıdır.
func _pose_dim() -> void:
	if _dim == null:
		_dim = Control.new()
		_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dim.show_behind_parent = true
		_dim.draw.connect(func() -> void:
			_dim.draw_circle(Vector2.ZERO, RING_RADIUS + OPTION_RADIUS + 6.0, Color(Ui.NIGHT, 0.55)))
		add_child(_dim)
		move_child(_dim, 0)
	_dim.position = wheel_center()


## Çark seçeneğinin gövdesi: aynı altın çerçeve, ifadenin kendi renginde mine.
func _pose_option(index: int, at: Vector2, radius: float, color: Color) -> void:
	while _option_faces.size() <= index:
		var made := ColorRect.new()
		made.mouse_filter = Control.MOUSE_FILTER_IGNORE
		made.show_behind_parent = true
		var skin := ButtonSkin.material()
		ButtonSkin.paint(skin, ButtonSkin.Role.NEUTRAL)
		made.material = skin
		add_child(made)
		_option_faces.append(made)
	var face := _option_faces[index]
	var skin := face.material as ShaderMaterial
	skin.set_shader_parameter(&"face_top", color.lightened(0.3))
	skin.set_shader_parameter(&"face_bottom", color)
	skin.set_shader_parameter(&"face_deep", color.darkened(0.3))
	var box := Vector2(radius * 2.0, radius * 2.0 + ButtonSkin.DROP)
	face.position = at - Vector2.ONE * (radius + ButtonSkin.PAD)
	face.size = box + Vector2.ONE * ButtonSkin.PAD * 2.0
	ButtonSkin.pose(skin, box, false, false, true)


func _draw_bubble_icon(c: Vector2) -> void:
	var down := Vector2(0.0, ButtonSkin.SINK if _holding else 0.0)
	var at := c + down
	draw_texture_rect(ButtonSkin.glyph("chat"), Rect2(at - Vector2(27, 27), Vector2(54, 54)), false)
	# Balonun içindeki üç nokta.
	for i in 3:
		draw_circle(at + Vector2(-9 + i * 9, -5), 2.8, Color("2c6fe6"))


## Tekerleği açık bırakır (ekran görüntüsü aracı ve testler için).
func open_wheel() -> void:
	_open = true
