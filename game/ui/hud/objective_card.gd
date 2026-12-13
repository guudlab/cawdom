class_name ObjectiveCard
extends Control
## Bölüm kuralının hedef kartı (bkz. ChapterRuleDirector.objective): ekranın
## sol ortasında koyu yuvarlak kart. Solda renkli rozette sayı (1/3, totem
## canı), yanında başlık ve kısa alt yazı, altta ilerleme çubuğu.
## Yalnızca gösterir; değerler sunucudan eşitlenir.

const CARD_SIZE: Vector2 = Vector2(320.0, 104.0)
## İlerleme çubuğu bu hızla yeni değere kayar (oran/sn).
const FILL_SPEED: float = 1.6

var _data: Dictionary = {}
var _shown_ratio: float = -1.0
## Değer değişince rozet kısa bir an büyür.
var _pop: float = 0.0
var _last_number: String = ""


func _init() -> void:
	name = "ObjectiveCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = CARD_SIZE
	size = CARD_SIZE
	visible = false


## `data` boşsa kart gizlenir (bkz. ChapterRuleDirector.objective).
func show_objective(data: Dictionary) -> void:
	visible = not data.is_empty()
	if not visible:
		_shown_ratio = -1.0
		_last_number = ""
		return
	var number := str(data.get("number", ""))
	if _last_number != "" and number != _last_number:
		_pop = 1.0
	_last_number = number
	_data = data
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	var target := clampf(float(_data.get("ratio", 0.0)), 0.0, 1.0)
	if _shown_ratio < 0.0:
		_shown_ratio = target
	_shown_ratio = move_toward(_shown_ratio, target, FILL_SPEED * delta)
	_pop = maxf(_pop - delta * 3.0, 0.0)
	queue_redraw()


func _draw() -> void:
	if _data.is_empty():
		return
	var rect := Rect2(Vector2.ZERO, CARD_SIZE)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(Ui.NIGHT, 0.94)
	box.set_corner_radius_all(20)
	draw_style_box(box, rect)
	var accent: Color = _data.get("color", Ui.GOLD)
	var badge := Vector2(40.0, 40.0)
	draw_circle(badge, 24.0 + 4.0 * _pop, accent, true, -1.0, true)
	var number := str(_data.get("number", ""))
	var number_size := 20 if number.length() <= 3 else 17
	var nw := Ui.FONT_DISPLAY.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, number_size).x
	draw_string(Ui.FONT_DISPLAY, badge + Vector2(-nw * 0.5, 7.0), number, HORIZONTAL_ALIGNMENT_LEFT, -1,
		number_size, Ui.NIGHT)
	draw_string(Ui.FONT_DISPLAY, Vector2(76.0, 36.0), str(_data.get("title", "")),
		HORIZONTAL_ALIGNMENT_LEFT, CARD_SIZE.x - 86.0, 24, accent)
	# Alt yazı sığmazsa küçülür (en az 12 px).
	var sub := str(_data.get("sub", ""))
	var room := CARD_SIZE.x - 86.0
	var sub_size := 15
	while sub_size > 12 and Ui.FONT_BODY.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size).x > room:
		sub_size -= 1
	draw_string(Ui.FONT_BODY, Vector2(76.0, 60.0), sub, HORIZONTAL_ALIGNMENT_LEFT, room, sub_size, Color("d8d2ee"))
	var track := Rect2(Vector2(18.0, 78.0), Vector2(CARD_SIZE.x - 36.0, 12.0))
	var back := StyleBoxFlat.new()
	back.bg_color = Color(1, 1, 1, 0.14)
	back.set_corner_radius_all(6)
	draw_style_box(back, track)
	var ratio := clampf(_shown_ratio, 0.0, 1.0)
	if ratio > 0.0:
		var fill := StyleBoxFlat.new()
		fill.bg_color = accent
		fill.set_corner_radius_all(6)
		draw_style_box(fill, Rect2(track.position, Vector2(maxf(track.size.x * ratio, 12.0), track.size.y)))
