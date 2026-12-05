class_name WaveTrail
extends Control
## Avın bossa kadar olan yolunu tek bir çubukta gösterir: her dalga bir dilim,
## biten dilimler altın, süren dilim düşmanlar öldükçe dolar, boss dilimi mor.
## Çubuğun ucundaki boss portresini WaveBanner koyar.
##
## Yalnızca çizer; değerleri GameHud verir.

const WIDTH: float = 200.0
const HEIGHT: float = 24.0
const EDGE: float = 3.0
const BACK: Color = Color("3a2f55")
const BOSS_TOP: Color = Color("d77fd0")
const BOSS_BOTTOM: Color = Color("8c336b")
const BOSS_BACK: Color = Color("5a2f5e")
## Dolgu bu hızla (oran/sn) yeni değere kayar.
const FILL_SPEED: float = 2.5

## Dalga sayısı, süren (ya da sıradaki) dalganın sırası ve boss dalgaları.
var count: int = 0
var current: int = 0
var boss_waves: Array[int] = []
## Süren dalganın ne kadarı bitti (0..1).
var fill: float = 0.0

var _shown_fill: float = 0.0
var _box: StyleBoxFlat = StyleBoxFlat.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	_box.anti_aliasing = true


func set_progress(wave_count: int, wave: int, bosses: Array[int], wave_fill: float = 0.0) -> void:
	if wave != current or wave_count != count:
		_shown_fill = 0.0
	count = wave_count
	current = wave
	boss_waves = bosses
	fill = clampf(wave_fill, 0.0, 1.0)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_equal_approx(_shown_fill, fill):
		_shown_fill = move_toward(_shown_fill, fill, FILL_SPEED * delta)
		queue_redraw()


## `index`. dalganın dilimi (çubuğun iç alanında, kenar çizgisi hariç).
func segment_rect(index: int) -> Rect2:
	var inner := Rect2(Vector2(EDGE, EDGE), custom_minimum_size - Vector2(EDGE, EDGE) * 2.0)
	if count <= 0:
		return Rect2(inner.position, Vector2.ZERO)
	var each := (inner.size.x - EDGE * (count - 1)) / count
	return Rect2(inner.position + Vector2(index * (each + EDGE), 0.0), Vector2(each, inner.size.y))


func _draw() -> void:
	var radius := custom_minimum_size.y * 0.5
	_paint(Rect2(Vector2.ZERO, custom_minimum_size), ButtonSkin.EDGE, radius, radius)
	if count <= 0:
		return
	var inner_radius := radius - EDGE
	for i in count:
		var rect := segment_rect(i)
		var left := inner_radius if i == 0 else 0.0
		var right := inner_radius if i == count - 1 else 0.0
		var is_boss := boss_waves.has(i)
		_paint(rect, BOSS_BACK if is_boss else BACK, left, right)
		var ratio := 1.0 if i < current else (_shown_fill if i == current else 0.0)
		if ratio <= 0.0:
			continue
		var top := BOSS_TOP if is_boss else ButtonSkin.color(ButtonSkin.Role.PRIMARY, "top")
		var bottom := BOSS_BOTTOM if is_boss else ButtonSkin.color(ButtonSkin.Role.PRIMARY, "bottom")
		var filled := Rect2(rect.position, Vector2(maxf(rect.size.x * ratio, left), rect.size.y))
		var full := ratio >= 1.0
		_paint(filled, bottom, left, right if full else 0.0)
		# Üst yarıda açık ton: şeker parlaklığı.
		var shine := Rect2(filled.position, Vector2(filled.size.x, filled.size.y * 0.5))
		_paint(shine, top, left, right if full else 0.0, true)


func _paint(rect: Rect2, color: Color, left: float, right: float, top_only: bool = false) -> void:
	_box.bg_color = color
	_box.corner_radius_top_left = roundi(left)
	_box.corner_radius_top_right = roundi(right)
	_box.corner_radius_bottom_left = 0 if top_only else roundi(left)
	_box.corner_radius_bottom_right = 0 if top_only else roundi(right)
	draw_style_box(_box, rect)
