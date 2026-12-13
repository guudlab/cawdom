class_name TouchControls
extends Control
## Dokunmatik kontroller: ekranın sol yarısında dokunulan yerde beliren
## joystick, sağ altta saldırı düğmesi. Çoklu dokunmayı destekler.
##
## Düğmelerin gövdesi menü düğmeleriyle aynı malzemeden çizilir (bkz.
## ButtonSkin): saldırı altın, yetenek mavi, kaçınma yeşildir. Her düğmenin
## yanında ne yaptığını söyleyen kısa etiket durur (SALDIR, ATIL, gücün adı).
##
## Saldırı ve özel güç parmak bırakılınca bir kez atılır (basılı tutmak
## art arda vurmaz). Dokunup bırakmak otomatik hedeflemeyi kullanır. Düğme
## basılıyken kaydırılırsa elle nişan alınır: yerde vuruş alanı belirir
## (bkz. AimIndicator) ve parmak bırakılınca o yöne, büyüde o noktaya atılır.
## Kaydırıp düğmenin üstüne geri dönerek bırakmak atışı iptal eder.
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

## Nişan için parmağın düğme merkezinden en az bu kadar kayması gerekir (px).
const AIM_DEAD_DISTANCE: float = 34.0
## Parmak düğmeden bu kadar uzaklaşınca nişan menzilin sonuna ulaşır (px).
const AIM_MAX_DISTANCE: float = 170.0
## Bırakılan atış, kahraman hazır değilse bu kadar girdi toplaması boyunca
## bekler (yaklaşık 0,13 sn); erken basılan dokunuş kaybolmaz. En kısa saldırı
## bekleme süresinden kısa olmalıdır, yoksa bir dokunuş iki kez vurur.
const FIRE_BUFFER_GATHERS: int = 4

## Saldırı düğmesinde düz simge yerine 3B kılıç resmi durur.
var _icon_attack: Texture2D = ButtonSkin.art("attack")
var _icon_dodge: Texture2D = ButtonSkin.art("glyph_dash")
var _icon_skill: Texture2D = ButtonSkin.art("skill_spin")
## Kahramana göre özel gücün simgesi ve adı (düğmenin üstündeki etiket).
const SKILLS: Dictionary = {
	"hero_knight": ["spin", "DÖNEN DARBE"],
	"hero_archer": ["snowflake", "BUZ YELPAZESİ"],
	"hero_mage": ["meteor", "METEOR"],
	"hero_barbarian": ["leap", "ÖFKE SIÇRAYIŞI"],
	"hero_shadow": ["shadow", "GÖLGE ATILIŞI"],
}
## Etiket yazısının boyu.
const TAG_SIZE: int = 17

## Yerel oyuncunun kahramanı (arena her kare yazar); gücün simgesi ve adı bundan.
var hero: int = 0:
	set(value):
		if value != hero:
			hero = value
			var entry: Array = SKILLS.get(HeroCatalog.id_of(hero), ["spin", "GÜÇ"])
			_icon_skill = ButtonSkin.art("skill_" + str(entry[0])) if ButtonSkin.has_art("skill_" + str(entry[0])) \
				else Ui.icon(entry[0])
			_skill_tag = entry[1]
			if _top != null:
				_top.queue_redraw()
var _skill_tag: String = "DÖNEN DARBE"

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

## Düğme gövdeleri (bkz. ButtonSkin) ve üstlerine çizilen simge katmanı.
## Öğretici kilidi: "" hepsi açık; "stick", "attack", "dodge", "skill" ya da
## virgülle birkaçı ("stick,attack") yalnızca onlar çalışır, diğerleri kararır
## ve dokunuşu almaz. "none" hepsini kilitler.
var allowed: String = "":
	set(value):
		if allowed == value:
			return
		allowed = value
		if allowed != "":
			# Yürüme açık kalıyorsa çubuktaki parmak bırakılmaz (adım geçerken
			# oyuncu koşmayı sürdürsün).
			var touch := _stick_touch if can_use("stick") else -1
			var center := _stick_center
			var point := _stick_position
			var moving := movement
			reset()
			if touch >= 0:
				_stick_touch = touch
				_stick_center = center
				_stick_position = point
				movement = moving
		queue_redraw()
var _knob_face: ColorRect
var _attack_face: ColorRect
var _dodge_face: ColorRect
var _skill_face: ColorRect
var _top: Control

var _stick_touch: int = -1
var _stick_center: Vector2 = Vector2.ZERO
var _stick_position: Vector2 = Vector2.ZERO
var _attack_touch: int = -1
var _dodge_touch: int = -1
var _skill_touch: int = -1
## Basılı saldırı ve güç parmaklarının nişanı (ekranda; uzunluk 0-1, sıfır: otomatik).
var attack_aim: Vector2 = Vector2.ZERO
var skill_aim: Vector2 = Vector2.ZERO
## Parmak ölü bölgenin dışına kaydı mı (geri dönüp bırakmak iptal eder).
var _attack_dragged: bool = false
var _skill_dragged: bool = false
## Bırakılan atışlar: kalan girdi toplaması ve nişanı.
var _attack_fire_left: int = 0
var _attack_fire_aim: Vector2 = Vector2.ZERO
var _skill_fire_left: int = 0
var _skill_fire_aim: Vector2 = Vector2.ZERO
## Bu toplamada hangi atışın gönderildiği (nişan onunkidir).
var _attack_sent: bool = false
var _skill_sent: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	_knob_face = _make_face(ButtonSkin.Role.QUIET)
	_attack_face = _make_face(ButtonSkin.Role.PRIMARY)
	_dodge_face = _make_face(ButtonSkin.Role.POSITIVE)
	_skill_face = _make_face(ButtonSkin.Role.NEUTRAL)
	_top = Control.new()
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.set_anchors_preset(Control.PRESET_FULL_RECT)
	_top.draw.connect(_draw_top)
	add_child(_top)


func _make_face(role: ButtonSkin.Role) -> ColorRect:
	var face := ColorRect.new()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skin := ButtonSkin.material()
	ButtonSkin.paint(skin, role)
	face.material = skin
	add_child(face)
	return face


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
	var clearance := ATTACK_MARGIN.y - ATTACK_RADIUS - ButtonSkin.DROP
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
		elif drag.index == _attack_touch:
			attack_aim = _aim_from(attack_center(), _to_local(drag.position))
			_attack_dragged = _attack_dragged or attack_aim != Vector2.ZERO
			queue_redraw()
		elif drag.index == _skill_touch:
			skill_aim = _aim_from(skill_center(), _to_local(drag.position))
			_skill_dragged = _skill_dragged or skill_aim != Vector2.ZERO
			queue_redraw()


## Ekrandaki kaydırmayı dünyadaki nişana çevirir. Kamera kuzeye bakar: ekranın
## x'i dünyanın x'i, ekranın aşağısı dünyanın +z'sidir (joystick ile aynı eşleme).
func _aim_from(center: Vector2, point: Vector2) -> Vector2:
	return JoystickMath.aim(center, point, AIM_DEAD_DISTANCE, AIM_MAX_DISTANCE)


func _to_local(screen_position: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * screen_position


## Öğretici kilidine göre bu kontrol kullanılabilir mi?
func can_use(control: String) -> bool:
	return allowed == "" or allowed.split(",").has(control)


func _on_press(index: int, point: Vector2) -> void:
	if not can_use("attack") and point.distance_to(attack_center()) <= ATTACK_RADIUS * 1.25:
		return
	if not can_use("dodge") and point.distance_to(dodge_center()) <= DODGE_RADIUS * 1.25:
		return
	if not can_use("skill") and point.distance_to(skill_center()) <= SKILL_RADIUS * 1.25:
		return
	if _attack_touch < 0 and point.distance_to(attack_center()) <= ATTACK_RADIUS * 1.25:
		_attack_touch = index
		attack_pressed = true
	elif _dodge_touch < 0 and point.distance_to(dodge_center()) <= DODGE_RADIUS * 1.25:
		_dodge_touch = index
		dodge_pressed = true
	elif _skill_touch < 0 and point.distance_to(skill_center()) <= SKILL_RADIUS * 1.25:
		_skill_touch = index
		skill_pressed = true
	elif _stick_touch < 0 and point.x < size.x * 0.5 and can_use("stick"):
		_stick_touch = index
		_stick_center = point
		_stick_position = point
		_update_movement()
	queue_redraw()


func _on_release(index: int) -> void:
	if index == _attack_touch:
		_attack_touch = -1
		attack_pressed = false
		# Kaydırıp merkeze geri dönmek iptaldir; dokunmak ya da nişanla
		# bırakmak bir kez atar.
		if attack_aim != Vector2.ZERO or not _attack_dragged:
			_attack_fire_left = FIRE_BUFFER_GATHERS
			_attack_fire_aim = attack_aim
		attack_aim = Vector2.ZERO
		_attack_dragged = false
	elif index == _dodge_touch:
		_dodge_touch = -1
		dodge_pressed = false
	elif index == _skill_touch:
		_skill_touch = -1
		skill_pressed = false
		if skill_aim != Vector2.ZERO or not _skill_dragged:
			_skill_fire_left = FIRE_BUFFER_GATHERS
			_skill_fire_aim = skill_aim
		skill_aim = Vector2.ZERO
		_skill_dragged = false
	elif index == _stick_touch:
		_stick_touch = -1
		movement = Vector2.ZERO
	queue_redraw()


func _update_movement() -> void:
	movement = JoystickMath.vector(_stick_center, _stick_position, JOYSTICK_RADIUS, DEAD_ZONE)
	queue_redraw()


## Girdi toplaması: saldırı parmağı bırakıldıysa birkaç toplama boyunca true
## döner (sunucu, bekleme süresi dolduğu ilk tick'te bir kez vurur).
func take_attack() -> bool:
	_attack_sent = _attack_fire_left > 0
	_attack_fire_left = maxi(0, _attack_fire_left - 1)
	return _attack_sent


## Girdi toplaması: güç parmağı bırakıldıysa birkaç toplama boyunca true döner.
func take_skill() -> bool:
	_skill_sent = _skill_fire_left > 0
	_skill_fire_left = maxi(0, _skill_fire_left - 1)
	return _skill_sent


## Bu toplamanın nişanı (dünyada x, z; uzunluk 0-1). Güç atıldıysa onun,
## saldırı atıldıysa onun nişanı; ikisi de yoksa sıfır.
func current_aim() -> Vector2:
	if _skill_sent:
		return _skill_fire_aim
	if _attack_sent:
		return _attack_fire_aim
	return Vector2.ZERO


## Gösterge için basılı tutulan nişan: güç basılıysa güç, saldırı kaydırıldıysa
## saldırı (bkz. InputSource.preview_kind).
func preview_kind() -> int:
	if _skill_touch >= 0:
		return InputSource.Preview.SKILL
	if _attack_touch >= 0 and attack_aim != Vector2.ZERO:
		return InputSource.Preview.ATTACK
	return InputSource.Preview.NONE


func preview_aim() -> Vector2:
	if _skill_touch >= 0:
		return skill_aim
	return attack_aim if _attack_touch >= 0 else Vector2.ZERO


## Uygulama arka plana geçerse veya kontroller gizlenirse takılı kalan girdiyi
## temizler.
func reset() -> void:
	_stick_touch = -1
	_attack_touch = -1
	_dodge_touch = -1
	_skill_touch = -1
	skill_pressed = false
	_attack_fire_left = 0
	_skill_fire_left = 0
	_attack_dragged = false
	_skill_dragged = false
	attack_aim = Vector2.ZERO
	skill_aim = Vector2.ZERO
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
	# Hazır olan yeteneğin ve kaçınmanın çevresinde hafif bir hale durur.
	if dodge_cooldown <= 0.0:
		_draw_halo(dodge_center(), DODGE_RADIUS)
	if skill_cooldown <= 0.0:
		_draw_halo(skill_center(), SKILL_RADIUS)
	# Kaydırılan parmağın izi: düğmeden parmağa ince bir bağ (asıl gösterge
	# yerde çizilir).
	if attack_aim != Vector2.ZERO:
		_draw_tether(attack_center(), attack_aim, ATTACK_RADIUS, Ui.GOLD)
	if skill_aim != Vector2.ZERO:
		_draw_tether(skill_center(), skill_aim, SKILL_RADIUS, Color("7cc8ff"))
	_pose_face(_attack_face, attack_center(), ATTACK_RADIUS, attack_pressed)
	_pose_face(_dodge_face, dodge_center(), DODGE_RADIUS, dodge_pressed)
	_pose_face(_skill_face, skill_center(), SKILL_RADIUS, skill_pressed)
	_top.queue_redraw()


func _draw_stick(center: Vector2, knob: Vector2) -> void:
	draw_circle(center, JOYSTICK_RADIUS, Color(Ui.NIGHT, 0.3))
	# Altın halka: düğme çerçeveleriyle aynı metal (koyu dış çizgi, altın, üstte parlama).
	draw_arc(center, JOYSTICK_RADIUS, 0.0, TAU, 96, Color(ButtonSkin.EDGE, 0.9), 12.0, true)
	draw_arc(center, JOYSTICK_RADIUS, 0.0, TAU, 96, Color("f0a81e"), 7.0, true)
	draw_arc(center, JOYSTICK_RADIUS + 1.0, PI * 1.05, PI * 1.75, 48, Color("ffe27a"), 3.0, true)
	draw_arc(center, JOYSTICK_RADIUS - 1.0, PI * 0.1, PI * 0.8, 48, Color("b86a10"), 3.0, true)
	# Topuz, düğmelerle aynı malzemeden bir toptur.
	_pose_face(_knob_face, knob, KNOB_RADIUS, false)


## Düğmenin çevresinde, parmağın gittiği yöne bakan küçük bir topuz.
func _draw_tether(center: Vector2, aim: Vector2, radius: float, color: Color) -> void:
	var direction := aim.normalized()
	var knob := center + direction * (radius + 14.0 + 40.0 * aim.length())
	draw_arc(center, radius + 10.0, 0.0, TAU, 48, Color(color, 0.35), 4.0, true)
	draw_circle(knob, 16.0, Color(color, 0.9))
	draw_arc(knob, 16.0, 0.0, TAU, 24, Color(Ui.NIGHT, 0.6), 3.0, true)


func _draw_halo(center: Vector2, radius: float) -> void:
	draw_arc(center + Vector2(0.0, ButtonSkin.DROP * 0.5), radius + 7.0, 0.0, TAU, 48,
		Color(Ui.CREAM, 0.3), 7.0, true)


## Yuvarlak düğme gövdesini yerine koyar. `center`, gövdenin üst yüzünün
## ortasıdır; alt kenar onun altına sarkar.
func _pose_face(face: ColorRect, center: Vector2, radius: float, pressed: bool) -> void:
	var box := Vector2(radius * 2.0, radius * 2.0 + ButtonSkin.DROP)
	face.position = center - Vector2.ONE * (radius + ButtonSkin.PAD)
	face.size = box + Vector2.ONE * ButtonSkin.PAD * 2.0
	ButtonSkin.pose(face.material as ShaderMaterial, box, pressed, false, true)


## Simgeler ve bekleme süresi, gövdelerin üstündeki katmana çizilir.
func _draw_top() -> void:
	# Kılıç resmi düğmeden biraz taşar (renkli olduğu için boyanmaz).
	var attack_at := attack_center() + Vector2(0.0, ButtonSkin.SINK if attack_pressed else 0.0)
	_draw_icon(_icon_attack, attack_at - Vector2(0.0, 2.0), ATTACK_RADIUS * 2.1, Color.WHITE)
	_draw_content(dodge_center(), DODGE_RADIUS, _icon_dodge, 84.0, ButtonSkin.Role.POSITIVE,
		dodge_pressed, dodge_cooldown, 0)
	var seconds_left := ceili(skill_cooldown * float(Balance.SKILL_COOLDOWN_TICKS) / float(Balance.TICKRATE))
	_draw_content(skill_center(), SKILL_RADIUS, _icon_skill, 92.0, ButtonSkin.Role.NEUTRAL,
		skill_pressed, skill_cooldown, seconds_left)
	# Etiketler: saldırı ve kaçınmanın altında, gücün (saldırıya yakın durduğu
	# için) üstünde.
	var drop := ButtonSkin.DROP + 14.0
	_draw_tag("SALDIR", attack_center() + Vector2(0.0, ATTACK_RADIUS + drop))
	_draw_tag("ATIL", dodge_center() + Vector2(0.0, DODGE_RADIUS + drop))
	_draw_tag(_skill_tag, skill_center() - Vector2(0.0, SKILL_RADIUS + 12.0))
	# Öğretici kilidi: kullanılamayan kontrollerin üstüne koyu örtü.
	if allowed != "":
		var shade := Color(Ui.NIGHT, 0.62)
		if not can_use("stick"):
			_top.draw_circle(stick_rest(), JOYSTICK_RADIUS + 8.0, shade)
		if not can_use("attack"):
			_top.draw_circle(attack_center(), ATTACK_RADIUS + 10.0, shade)
		if not can_use("dodge"):
			_top.draw_circle(dodge_center(), DODGE_RADIUS + 10.0, shade)
		if not can_use("skill"):
			_top.draw_circle(skill_center(), SKILL_RADIUS + 10.0, shade)


## Düğmenin adı: küçük, aralıklı beyaz harfler, altında koyu gölge.
func _draw_tag(content: String, center: Vector2) -> void:
	var font := Ui.FONT_BODY
	var width := 220.0
	var origin := Vector2(center.x - width * 0.5, center.y + font.get_ascent(TAG_SIZE) * 0.5)
	_top.draw_string_outline(font, origin + Vector2(0.0, 2.0), content, HORIZONTAL_ALIGNMENT_CENTER,
		width, TAG_SIZE, 6, Color(ButtonSkin.EDGE, 0.55))
	_top.draw_string(font, origin + Vector2(0.0, 2.0), content, HORIZONTAL_ALIGNMENT_CENTER,
		width, TAG_SIZE, Color(ButtonSkin.EDGE, 0.8))
	_top.draw_string(font, origin, content, HORIZONTAL_ALIGNMENT_CENTER, width, TAG_SIZE, Color.WHITE)


func _draw_content(
	at: Vector2,
	radius: float,
	icon: Texture2D,
	icon_size: float,
	role: ButtonSkin.Role,
	pressed: bool,
	cooldown: float,
	seconds_left: int
) -> void:
	var center := at + Vector2(0.0, ButtonSkin.SINK if pressed else 0.0)
	var color := ButtonSkin.text_color(role)
	if cooldown > 0.0:
		# Bekleme süresi: saat yönünde açılan koyu dilim (dolan kısım açık kalır).
		var points := PackedVector2Array([center])
		var steps := 32
		var inner := ButtonSkin.inner_radius(radius)
		for i in steps + 1:
			var angle := -PI / 2.0 + TAU * cooldown * float(i) / float(steps)
			points.append(center + Vector2(cos(angle), sin(angle)) * inner)
		if points.size() >= 3:
			_top.draw_colored_polygon(points, Color(Ui.NIGHT, 0.66))
	if cooldown > 0.0 and seconds_left > 0:
		_draw_text(str(seconds_left), center, 42, Ui.CREAM)
	else:
		_draw_icon(icon, center, icon_size, color if cooldown <= 0.0 else Color(Ui.CREAM, 0.6))


func _draw_icon(icon: Texture2D, center: Vector2, icon_size: float, color: Color) -> void:
	if icon == null:
		return
	_top.draw_texture_rect(icon, Rect2(center - Vector2.ONE * icon_size * 0.5, Vector2.ONE * icon_size), false, color)


func _draw_text(content: String, center: Vector2, font_size: int, color: Color) -> void:
	var font := Ui.FONT_DISPLAY
	var width := 200.0
	var baseline := center.y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	_top.draw_string(font, Vector2(center.x - width * 0.5, baseline + 3.0), content,
		HORIZONTAL_ALIGNMENT_CENTER, width, font_size, Color(ButtonSkin.EDGE, 0.7))
	_top.draw_string(font, Vector2(center.x - width * 0.5, baseline), content,
		HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)
