class_name WaveTrail
extends Control
## Dalga ilerlemesini bir macera haritasındaki yol gibi gösterir: her dalga bir
## durak, duraklar bir yolla bağlı. Biten duraklar altın ve onaylı, süren durak
## büyük ve nabız atıyor, boss durağı mor ve kafatası simgeli.
##
## Yalnızca çizer; değerleri GameHud verir.

const SPACING: float = 56.0
const RADIUS: float = 13.0
const CURRENT_RADIUS: float = 17.0
const BOSS_RADIUS: float = 18.0
const RING: float = 3.0
const HEIGHT: float = 46.0
const BOSS_TOP: Color = Color("d77fd0")
const BOSS_BOTTOM: Color = Color("8c336b")

## Dalga sayısı, süren (ya da sıradaki) dalganın sırası ve boss dalgaları.
var count: int = 0
var current: int = 0
var boss_waves: Array[int] = []

var _check: Texture2D = Ui.icon("check")
var _skull: Texture2D = Ui.icon("skull_fill")
var _sword: Texture2D = Ui.icon("sword")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func set_progress(wave_count: int, wave: int, bosses: Array[int]) -> void:
	if wave_count != count:
		count = wave_count
		custom_minimum_size = Vector2(width_for(count), HEIGHT)
	current = wave
	boss_waves = bosses
	queue_redraw()


static func width_for(wave_count: int) -> float:
	return maxf(wave_count - 1, 0) * SPACING + BOSS_RADIUS * 2.0 + RING * 2.0 + 8.0


func _center(index: int) -> Vector2:
	return Vector2(BOSS_RADIUS + RING + 4.0 + index * SPACING, HEIGHT * 0.5)


func _draw() -> void:
	if count <= 0:
		return
	# Yol: önce koyu kenar, sonra içi (geçilen kısım altın).
	for i in count - 1:
		var from := _center(i)
		var to := _center(i + 1)
		draw_line(from, to, ButtonSkin.EDGE, 11.0, true)
	for i in count - 1:
		var from := _center(i)
		var to := _center(i + 1)
		var walked := i + 1 <= current
		draw_line(from, to, ButtonSkin.color(ButtonSkin.Role.PRIMARY, "bottom") if walked else Color("3a4170"), 5.0, true)
		if not walked:
			# Yürünmemiş yol kesik çizgili.
			var steps := 4
			for s in steps:
				var a := from.lerp(to, (s + 0.35) / steps)
				var b := from.lerp(to, (s + 0.65) / steps)
				draw_line(a, b, Color(Ui.CREAM, 0.35), 3.0, true)

	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 1.1)
	for i in count:
		var center := _center(i)
		var is_boss := boss_waves.has(i)
		var done := i < current
		var now := i == current
		var radius := BOSS_RADIUS if is_boss else (CURRENT_RADIUS if now else RADIUS)
		if now:
			# Süren durağın çevresinde yayılan halka.
			var halo := radius + RING + 2.0 + 5.0 * beat
			draw_circle(center, halo, Color(BOSS_TOP if is_boss else Ui.GOLD_LIGHT, 0.35 * (1.0 - beat) + 0.1), true, -1.0, true)
		draw_circle(center, radius + RING, ButtonSkin.EDGE, true, -1.0, true)
		var top: Color
		var bottom: Color
		if is_boss:
			top = BOSS_TOP
			bottom = BOSS_BOTTOM
		elif done or now:
			top = ButtonSkin.color(ButtonSkin.Role.PRIMARY, "top")
			bottom = ButtonSkin.color(ButtonSkin.Role.PRIMARY, "bottom")
		else:
			top = Color("4a5288")
			bottom = Color("2c3260")
		draw_circle(center, radius, bottom, true, -1.0, true)
		var lift := radius * 0.16
		draw_circle(center - Vector2(0.0, lift), radius - lift, top, true, -1.0, true)
		draw_circle(center + Vector2(-radius * 0.34, -radius * 0.42), radius * 0.22, Color(1, 1, 1, 0.4), true, -1.0, true)
		if is_boss and not done:
			draw_arc(center, radius + RING * 0.5, 0.0, TAU, 40, Ui.LIME, 2.0, true)
		var icon: Texture2D = null
		if done:
			icon = _check
		elif is_boss:
			icon = _skull
		elif now:
			icon = _sword
		if icon != null:
			var side := radius * 1.3
			var rect := Rect2(center - Vector2(side, side) * 0.5, Vector2(side, side))
			draw_texture_rect(icon, Rect2(rect.position + Vector2(0.0, 1.5), rect.size), false, Color(ButtonSkin.EDGE, 0.5))
			draw_texture_rect(icon, rect, false, Color.WHITE)
