class_name MedalCard
extends Control
## Oyuncunun HUD kartı: büyük yuvarlak portre madalyonu, onun arkasından uzanan
## koyu mürekkep çipi (Oyuncak Kutusu stili), çipte ad ve can çubuğu. Madalyonun
## halkası oyuncunun rengini taşır; altında küçük kalp rozeti (can azken
## nabız atar).

const PORTRAIT: float = 80.0
const RING: float = 5.0
const PLATE_LEFT: float = 44.0
const PLATE_TOP: float = 10.0
const PLATE_HEIGHT: float = 78.0
const PLATE_WIDTH: float = 270.0
const OUTLINE: float = 4.0
const DROP: float = 6.0
const BAR_WIDTH: float = 196.0
const HEART: float = 30.0

var portrait: UiPortrait
var bar: HudBar
var heart: HudBadge

var ring_color: Color = Ui.GOLD:
	set(value):
		if value != ring_color:
			ring_color = value
			queue_redraw()

var _name: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(PLATE_LEFT + PLATE_WIDTH, PORTRAIT + RING * 2.0 + 10.0)

	_name = Ui.text("", 23, Color.WHITE, true)
	Ui.outline(_name, 7, ButtonSkin.EDGE)
	_name.position = Vector2(PLATE_LEFT + 54.0, PLATE_TOP + 4.0)
	_name.size = Vector2(PLATE_WIDTH - 70.0, 30.0)
	_name.clip_text = true
	add_child(_name)

	bar = HudBar.new(BAR_WIDTH, 28.0, 4, 19)
	bar.position = Vector2(PLATE_LEFT + 52.0, PLATE_TOP + 38.0)
	bar.size = bar.custom_minimum_size
	add_child(bar)

	portrait = UiPortrait.new(PORTRAIT, Color.TRANSPARENT)
	portrait.position = _center() - Vector2(PORTRAIT, PORTRAIT) * 0.5
	portrait.size = Vector2(PORTRAIT, PORTRAIT)
	add_child(portrait)

	heart = HudBadge.new("heart_fill", HEART, ButtonSkin.Role.DANGER)
	heart.size = Vector2(HEART, HEART)
	heart.position = _center() + Vector2(PORTRAIT * 0.5 - HEART * 0.75, PORTRAIT * 0.5 - HEART * 0.7)
	add_child(heart)


func set_player_name(value: String) -> void:
	_name.text = value


func _center() -> Vector2:
	return Vector2(RING + 3.0 + PORTRAIT * 0.5, RING + 3.0 + PORTRAIT * 0.5)


func _draw() -> void:
	var edge := ButtonSkin.EDGE
	# Plaka: kalın mürekkep çizgili koyu hap çip, altında sert gölge.
	var plate := Rect2(PLATE_LEFT, PLATE_TOP, PLATE_WIDTH, PLATE_HEIGHT)
	var round_r := PLATE_HEIGHT * 0.5
	_box(Rect2(plate.position + Vector2(0, 5), plate.size), Color(edge, 0.45), round_r)
	_box(plate, edge, round_r)
	_box(plate.grow(-OUTLINE), Color(Ui.NIGHT, 0.9), round_r - OUTLINE)
	_box(Rect2(plate.position + Vector2(60, OUTLINE + 3), Vector2(plate.size.x - 84, 8)), Color(1, 1, 1, 0.08), 4.0)

	# Madalyon: koyu dış çizgi, oyuncu renginde halka, halkada parlama.
	var center := _center()
	var radius := PORTRAIT * 0.5
	draw_circle(center + Vector2(0, 4), radius + RING + 3.0, Color(edge, 0.35), true, -1.0, true)
	draw_circle(center, radius + RING + 3.0, edge, true, -1.0, true)
	draw_circle(center, radius + RING, ring_color.darkened(0.25), true, -1.0, true)
	draw_circle(center - Vector2(0, 1.5), radius + RING - 1.5, ring_color, true, -1.0, true)
	draw_circle(center, radius + 1.0, edge, true, -1.0, true)
	draw_arc(center, radius + RING * 0.5, PI * 1.1, PI * 1.55, 16, Color(1, 1, 1, 0.55), 2.0, true)


func _box(rect: Rect2, color: Color, radius: float) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(roundi(radius))
	style.anti_aliasing = true
	draw_style_box(style, rect)
