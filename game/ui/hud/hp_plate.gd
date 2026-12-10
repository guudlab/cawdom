class_name HpPlate
extends RefCounted
## Kuzgun Kapışı'nın baş üstü can göstergeleri: sandık ve oyuncu için aynı
## dil. Kalın can sayısı, altında koyu kenarlı yuvarlak çubuk, yeni yenen
## hasarın açık renkli izi, üst parlama ve bölme çizgileri.
##
## Renk tek işaret değildir (bkz. game-ui-ux, renk körlüğü): senin çubuğun
## yeşil ve altın çerçeveli, adın yeşil; rakipler kırmızı, adları pembe;
## sandık tarafsız sarı-turuncu ve adsız. Çizim yalnızca görseldir.

const CRATE_WIDTH: float = 140.0
const CRATE_HEIGHT: float = 64.0
const PLAYER_WIDTH: float = 156.0
const PLAYER_HEIGHT: float = 84.0
const BAR_H: float = 20.0
const FEATHER_ICON: Texture2D = preload("res://assets/ui/rewards/reward_feather.png")

const MINE_FILL: Color = Color("7ee04a")
const RIVAL_FILL: Color = Color("ff5a4e")
const CRATE_FILL: Color = Color("ffc23a")
const CRATE_LOW: Color = Color("ff9a3d")
const TRACK: Color = Color("3a2f55")
const TRAIL: Color = Color("fff1c9")
const MINE_NAME: Color = Color("b8ff8a")
const RIVAL_NAME: Color = Color("ffb0a3")

static var _box := StyleBoxFlat.new()


## Sandık: `anchor` sandığın tepesinin ekrandaki yeri (göstergenin alt ortası).
static func draw_crate(canvas: CanvasItem, anchor: Vector2, hp: int, max_hp: int, trail: int) -> void:
	var origin := anchor - Vector2(CRATE_WIDTH * 0.5, CRATE_HEIGHT)
	var number := str(hp)
	var font := Ui.FONT_DISPLAY
	var width := font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	_outlined(canvas, font, origin + Vector2((CRATE_WIDTH - width) * 0.5, CRATE_HEIGHT - BAR_H - 8.0),
		number, 30, Color.WHITE, 7)
	var ratio := _ratio(hp, max_hp)
	var fill := CRATE_FILL if ratio > 0.3 else CRATE_LOW
	_bar(canvas, Rect2(origin + Vector2(0, CRATE_HEIGHT - BAR_H), Vector2(CRATE_WIDTH, BAR_H)),
		ratio, _ratio(trail, max_hp), fill, Color(Ui.NIGHT, 0.95), 4)


## Oyuncu: `anchor` başının üstü. Ad ve seviye küçük, can sayısı büyük; soldaki
## rozet taşıdığı Güç Tüyü sayısı.
static func draw_player(canvas: CanvasItem, anchor: Vector2, who: String, hp: int, max_hp: int,
		trail: int, mine: bool, feathers: int) -> void:
	var origin := anchor - Vector2(PLAYER_WIDTH * 0.5, PLAYER_HEIGHT)
	var body := Ui.FONT_BODY
	var display := Ui.FONT_DISPLAY
	var name_w := body.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	_outlined(canvas, body, origin + Vector2((PLAYER_WIDTH - name_w) * 0.5, 18.0), who, 19,
		MINE_NAME if mine else RIVAL_NAME, 6)
	var number := str(hp)
	var number_w := display.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	_outlined(canvas, display, origin + Vector2((PLAYER_WIDTH - number_w) * 0.5, PLAYER_HEIGHT - BAR_H - 8.0),
		number, 30, Color.WHITE, 7)
	var rect := Rect2(origin + Vector2(0, PLAYER_HEIGHT - BAR_H), Vector2(PLAYER_WIDTH, BAR_H))
	if mine:
		_round(canvas, rect.grow(2.0), Ui.GOLD_LIGHT)
	# Her 25 can bir bölme: çok canlı oyuncunun çubuğu daha sık bölünür.
	var ticks := maxi(int(ceil(float(max_hp) / 25.0)), 1)
	_bar(canvas, rect, _ratio(hp, max_hp), _ratio(trail, max_hp), MINE_FILL if mine else RIVAL_FILL,
		Color(Ui.NIGHT, 0.95), mini(ticks, 12))
	if feathers > 0:
		var badge := origin + Vector2(-26.0, PLAYER_HEIGHT - BAR_H * 0.5 - 4.0)
		canvas.draw_circle(badge, 21.0, Color(Ui.NIGHT, 0.95), true, -1.0, true)
		canvas.draw_circle(badge, 18.0, Color("2c4f86"), true, -1.0, true)
		canvas.draw_texture_rect(FEATHER_ICON, Rect2(badge - Vector2(17, 19), Vector2(30, 30)), false)
		_outlined(canvas, display, badge + Vector2(4.0, 22.0), str(feathers), 22, Color("bfe4ff"), 6)


static func _ratio(value: int, max_value: int) -> float:
	return clampf(float(value) / float(maxi(max_value, 1)), 0.0, 1.0)


## Çubuk: dış kenar, iç zemin, iz, dolgu (alt koyu, üst açık), parlama, bölmeler.
static func _bar(canvas: CanvasItem, outer: Rect2, ratio: float, trail: float, fill: Color, edge: Color,
		parts: int) -> void:
	_round(canvas, outer.grow(2.0) if edge.a > 0.0 else outer, edge)
	var inner := outer.grow(-2.0)
	_round(canvas, inner, TRACK)
	if trail > ratio:
		_round(canvas, Rect2(inner.position, Vector2(inner.size.x * trail, inner.size.y)), TRAIL)
	var fill_w := inner.size.x * ratio
	if fill_w > 1.0:
		_round(canvas, Rect2(inner.position, Vector2(fill_w, inner.size.y)), fill.darkened(0.2))
		_round(canvas, Rect2(inner.position, Vector2(fill_w, inner.size.y * 0.62)), fill)
		_round(canvas, Rect2(inner.position + Vector2(3, 2), Vector2(maxf(fill_w - 6.0, 0.0), 3.0)),
			Color(1, 1, 1, 0.45))
	for i in range(1, parts):
		var x := inner.position.x + inner.size.x * float(i) / float(parts)
		canvas.draw_line(Vector2(x, inner.position.y + 2), Vector2(x, inner.end.y - 2), Color(Ui.NIGHT, 0.55), 2.0)


static func _outlined(canvas: CanvasItem, font: Font, at: Vector2, text: String, px: int, color: Color,
		outline: int) -> void:
	canvas.draw_string_outline(font, at + Vector2(0, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline + 1, Ui.NIGHT)
	canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, Ui.NIGHT)
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


static func _round(canvas: CanvasItem, rect: Rect2, color: Color) -> void:
	_box.bg_color = color
	_box.set_corner_radius_all(int(minf(rect.size.y * 0.5, 10.0)))
	_box.anti_aliasing = true
	canvas.draw_style_box(_box, rect)
