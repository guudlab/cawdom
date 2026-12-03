class_name SettingSwitch
extends Control
## Ayar satırının sağındaki açma/kapama anahtarı: hap biçimli yuva ve içinde
## kayan düğme. Açıkken yuva yeşil, düğme sağda; kapalıyken gri, düğme solda.
## Yalnızca gösterir; dokunuşu satırın kendisi alır.

const TRACK: Vector2 = Vector2(86.0, 46.0)
const SLIDE_SECONDS: float = 0.12

var _on: bool = false
## 0: kapalı konum, 1: açık konum (kayarken arada).
var _t: float = 0.0
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = TRACK + Vector2(0.0, 6.0)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func set_on(on: bool, animate: bool = true) -> void:
	if on == _on and (is_equal_approx(_t, 1.0 if on else 0.0)):
		return
	_on = on
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if not animate or LocalProfile.reduce_effects or not is_visible_in_tree():
		_set_t(1.0 if on else 0.0)
		return
	_tween = create_tween()
	_tween.tween_method(_set_t, _t, 1.0 if on else 0.0, SLIDE_SECONDS) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _set_t(value: float) -> void:
	_t = value
	queue_redraw()


func _draw() -> void:
	var edge := WindowSkin.color("edge")
	var off := ButtonSkin.Role.QUIET
	var on := ButtonSkin.Role.POSITIVE
	var top := ButtonSkin.color(off, "bottom").lerp(ButtonSkin.color(on, "bottom"), _t)
	var lip := ButtonSkin.color(off, "lip").lerp(ButtonSkin.color(on, "lip"), _t)
	var origin := Vector2(0.0, (size.y - TRACK.y) * 0.5)
	var radius := TRACK.y * 0.5
	# Yuva: dış çizgi, içte gömülü koyu üst gölge.
	_pill(Rect2(origin, TRACK).grow(3.0), edge, radius + 3.0)
	_pill(Rect2(origin, TRACK), lip, radius)
	_pill(Rect2(origin + Vector2(0.0, 5.0), TRACK - Vector2(0.0, 5.0)), top, radius)
	# Düğme: yüzeyli (sekizgen) krem taş.
	var knob_r := radius - 5.0
	var cx := lerpf(origin.x + radius, origin.x + TRACK.x - radius, _t)
	var center := Vector2(cx, origin.y + radius - 1.0)
	draw_colored_polygon(_gon(center + Vector2(0, 4), knob_r + 2.5), edge)
	draw_colored_polygon(_gon(center, knob_r + 2.5), edge)
	draw_colored_polygon(_gon(center + Vector2(0, 3), knob_r), Color("d9c9a8"))
	draw_colored_polygon(_gon(center, knob_r), Color("fff8ea"))
	# Üst yüzey biraz açık: sekizgenin ortasında küçük bir yüz.
	draw_colored_polygon(_gon(center + Vector2(0, -1), knob_r * 0.55), Color("fffdf6"))


func _pill(rect: Rect2, color: Color, radius: float) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(roundi(radius))
	style.anti_aliasing = true
	draw_style_box(style, rect)


## Düzgün sekizgen (low poly düğme yüzü).
func _gon(center: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 8:
		var angle := TAU * (float(i) + 0.5) / 8.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points
