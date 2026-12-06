class_name HuntMapRegion
extends Control
## Av Yolu haritasında bir bölümün bandı: bölüme özgü zemin, süsler ve bu
## banttan geçen yol parçası. Yalnızca değişince çizilir (her karede değil);
## her bant ayrı çizildiği için ekran dışındakiler çizilmez.
##
## Görünüm "Oyuncak Kutusu" diliyle: kalın mürekkep çizgisi, altında koyu
## kalınlık, düz ve canlı renkler. Süsler doku kullanmaz.

## Harita adı -> zemin renkleri ve süs türleri (bkz. chapters.json "map").
const THEMES: Dictionary = {
	"forest": {"ground": "8fd16a", "shade": "77bd55", "deco": ["tree", "bush", "tree", "flower", "rock"]},
	"marsh": {"ground": "86b48e", "shade": "6f9f7b", "deco": ["reed", "pool", "stump", "bush", "reed"]},
	"frost": {"ground": "d3e8f6", "shade": "b7d4ec", "deco": ["pine", "crystal", "snow_rock", "pine"]},
	"canyon": {"ground": "e49a62", "shade": "c97e4a", "deco": ["lava", "rock", "spire", "rock"]},
	"desert": {"ground": "f2d690", "shade": "e2be70", "deco": ["cactus", "rock", "dune", "cactus"]},
	"grove": {"ground": "a092cf", "shade": "8778b9", "deco": ["mushroom", "stump", "mushroom", "bush"]},
	"crater": {"ground": "7a72ae", "shade": "625b94", "deco": ["crater", "crystal", "star", "rock"]},
	"glacier": {"ground": "e8f3fc", "shade": "cfe2f2", "deco": ["peak", "crystal", "pine", "snow_rock"]},
	"farm": {"ground": "cdb878", "shade": "b59f60", "deco": ["hay", "pumpkin", "fence", "hay"]},
	"throne": {"ground": "ecca70", "shade": "d4ad4c", "deco": ["pillar", "gem", "pillar", "rock"]},
}

## Yol renkleri: geçilmiş kısım sıcak kum, önü soluk taş.
const ROAD_DONE: Color = Color("ffe08a")
const ROAD_DONE_STONE: Color = Color("fff1c2")
const ROAD_AHEAD: Color = Color("c8c1d8")
const ROAD_AHEAD_STONE: Color = Color("ddd8e8")
const ROAD_WIDTH: float = 34.0

var chapter: int = 0
var layout: HuntMapLayout
## Yolun geçilmiş kısmının uzunluğu (yol başından, piksel). Harita ekranı verir.
var fill: float = 0.0:
	set(value):
		if not is_equal_approx(fill, value):
			fill = value
			queue_redraw()
## Bölüm kilitliyse zemin solgun çizilir.
var locked: bool = false:
	set(value):
		locked = value
		queue_redraw()

var _decos: Array[Dictionary] = []
var _theme: Dictionary = {}


func _init(chapter_index: int = 0) -> void:
	chapter = chapter_index
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_theme = THEMES.get(HuntChapters.map_name(chapter), THEMES["forest"])


## Yerleşim değişince (genişlik) süsleri yeniden dağıtır.
func setup(map_layout: HuntMapLayout) -> void:
	layout = map_layout
	var band := layout.band(chapter)
	position = Vector2(0.0, band["top"])
	size = Vector2(layout.width, float(band["bottom"]) - float(band["top"]) + 40.0)
	_scatter()
	queue_redraw()


func _ground() -> Color:
	return Color(str(_theme["ground"]))


func _shade() -> Color:
	return Color(str(_theme["shade"]))


func _draw() -> void:
	if layout == null:
		return
	var ground := _ground()
	var shade := _shade()
	if locked:
		ground = ground.lerp(Color("8f8aa3"), 0.45)
		shade = shade.lerp(Color("7d7893"), 0.45)
	_draw_ground(ground, shade)
	for deco in _decos:
		_draw_deco(deco)
	_draw_road()


## Zemin: üst kenarı dalgalı bant (bir önceki bölümün üstüne biner) ve iki yanda
## hafif koyu kenar.
func _draw_ground(ground: Color, shade: Color) -> void:
	var points := PackedVector2Array()
	var wave := 18.0 if chapter > 0 else 0.0
	var steps := 24
	for i in steps + 1:
		var x := size.x * float(i) / float(steps)
		points.append(Vector2(x, wave + sin(float(i) * 1.3 + float(chapter)) * wave * 0.6))
	points.append(Vector2(size.x, size.y))
	points.append(Vector2(0.0, size.y))
	draw_colored_polygon(points, ground)
	if chapter > 0:
		var edge := PackedVector2Array()
		for i in steps + 1:
			edge.append(points[i])
		draw_polyline(edge, shade.darkened(0.12), 10.0, true)
		draw_polyline(edge, Color(Ui.INK, 0.35), 3.0, true)
	# Zeminde yumuşak lekeler: düz rengi kırar, derinlik verir.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (chapter + 1)
	for i in 14:
		var at := Vector2(rng.randf_range(0.0, size.x), rng.randf_range(60.0, size.y - 40.0))
		var radii := Vector2(rng.randf_range(60.0, 150.0), rng.randf_range(22.0, 46.0))
		_ellipse(at, radii, Color(shade, 0.45))


func _draw_road() -> void:
	var span := layout.road_span(position.y - 20.0, position.y + size.y + 20.0)
	if span.y < span.x:
		return
	var offset := Vector2(0.0, -position.y)
	var all := PackedVector2Array()
	var done := PackedVector2Array()
	var ahead := PackedVector2Array()
	for i in range(span.x, span.y + 1):
		var p := layout.road[i] + offset
		all.append(p)
		if layout.road_distance[i] <= fill:
			done.append(p)
		else:
			if ahead.is_empty() and not done.is_empty():
				ahead.append(done[done.size() - 1])
			ahead.append(p)
	if ahead.is_empty() and not done.is_empty() and fill < layout.road_distance[span.y]:
		ahead.append(done[done.size() - 1])
	# Dolum noktası iki sık nokta arasında: tam yerine kadar uzat.
	if not done.is_empty() and not ahead.is_empty():
		var tip := layout.point_at(fill) + offset
		done.append(tip)
		ahead[0] = tip
	# Kalınlık ve çizgi (bütün yol), sonra iki renk.
	draw_polyline(_shifted(all, Vector2(0.0, 7.0)), Color(Ui.INK, 0.35), ROAD_WIDTH + 10.0, true)
	draw_polyline(all, Ui.INK, ROAD_WIDTH + 10.0, true)
	if ahead.size() >= 2:
		draw_polyline(ahead, ROAD_AHEAD, ROAD_WIDTH, true)
		_stones(ahead, ROAD_AHEAD_STONE)
	if done.size() >= 2:
		draw_polyline(done, ROAD_DONE, ROAD_WIDTH, true)
		_stones(done, ROAD_DONE_STONE)


## Yol boyunca basamak taşları.
func _stones(points: PackedVector2Array, color: Color) -> void:
	var walked := 0.0
	var next := 18.0
	for i in range(1, points.size()):
		var a := points[i - 1]
		var b := points[i]
		var length := a.distance_to(b)
		while walked + length >= next:
			var at := a.lerp(b, (next - walked) / maxf(length, 0.001))
			_ellipse(at, Vector2(8.0, 5.0), color)
			next += 30.0
		walked += length


func _shifted(points: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p in points:
		result.append(p + by)
	return result


# --- Süsler ---

## Süsleri yolun iki yanına, yola ve başlığa değmeden dağıtır (her açılışta aynı).
func _scatter() -> void:
	_decos.clear()
	var kinds: Array = _theme["deco"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 104729 * (chapter + 3)
	var lane := HuntMapLayout.SWING + 120.0
	var header_y := float(layout.band(chapter)["header"].y) - position.y
	var tries := 0
	while _decos.size() < 26 and tries < 400:
		tries += 1
		var left := rng.randf() < 0.5
		var x := rng.randf_range(30.0, layout.axis_x - lane) if left \
				else rng.randf_range(layout.axis_x + lane, size.x - 30.0)
		var y := rng.randf_range(70.0, size.y - 50.0)
		if absf(y - header_y) < 80.0 and absf(x - layout.axis_x) < 330.0:
			continue
		var at := Vector2(x, y)
		var free := true
		for other in _decos:
			if (other["at"] as Vector2).distance_to(at) < 86.0:
				free = false
				break
		if not free:
			continue
		_decos.append({"at": at, "kind": kinds[rng.randi() % kinds.size()],
			"scale": rng.randf_range(0.8, 1.25), "flip": rng.randf() < 0.5})
	# Önde (aşağıda) olanlar sonra çizilsin.
	_decos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["at"].y < b["at"].y)


func _draw_deco(deco: Dictionary) -> void:
	var at: Vector2 = deco["at"]
	var s: float = deco["scale"]
	# Gölge.
	_ellipse(at + Vector2(0, 6) * s, Vector2(34, 11) * s, Color(Ui.INK, 0.18))
	match str(deco["kind"]):
		"tree":
			_trunk(at, s, Color("8a5a3b"))
			_blob(at + Vector2(0, -46) * s, 34.0 * s, Color("4fae4f"), Color("6fcf62"))
			_blob(at + Vector2(-18, -30) * s, 22.0 * s, Color("4fae4f"), Color("6fcf62"))
		"pine":
			_trunk(at, s * 0.8, Color("7b5236"))
			_tri(at + Vector2(0, -78) * s, 30.0 * s, 52.0 * s, Color("3f8f6a"), Color("f4fbff"))
			_tri(at + Vector2(0, -50) * s, 38.0 * s, 50.0 * s, Color("3f8f6a"), Color("f4fbff"))
		"bush":
			_blob(at + Vector2(-14, -12) * s, 20.0 * s, Color("5aa84d"), Color("79c76a"))
			_blob(at + Vector2(12, -14) * s, 22.0 * s, Color("5aa84d"), Color("79c76a"))
		"flower":
			for i in 3:
				var p := at + Vector2(-16 + i * 16, -6 - (i % 2) * 8) * s
				draw_line(p, p + Vector2(0, 10) * s, Color("3d7a35"), 3.0)
				_dot(p, 7.0 * s, [Color("ff7aa8"), Color("ffd447"), Color("ffffff")][i])
		"rock", "snow_rock":
			var top := Color("f7fbff") if deco["kind"] == "snow_rock" else Color("b7b0c9")
			_rock(at, s, Color("8e88a3"), top)
		"reed":
			for i in 4:
				var base := at + Vector2(-12 + i * 8, 0) * s
				var tip := base + Vector2(4 - i * 2, -44 - (i % 2) * 10) * s
				draw_line(base, tip, Ui.INK, 6.0, true)
				draw_line(base, tip, Color("6f9e4a"), 3.0, true)
				_dot(tip + Vector2(0, 8) * s, 5.0 * s, Color("8a5a3b"))
		"pool":
			_ellipse(at + Vector2(0, -6) * s, Vector2(40, 16) * s, Ui.INK)
			_ellipse(at + Vector2(0, -6) * s, Vector2(36, 13) * s, Color("5fb0c8"))
			_ellipse(at + Vector2(-10, -9) * s, Vector2(10, 4) * s, Color("c9f1ff"))
		"lava":
			_ellipse(at + Vector2(0, -6) * s, Vector2(42, 17) * s, Ui.INK)
			_ellipse(at + Vector2(0, -6) * s, Vector2(38, 14) * s, Color("ff6b2c"))
			_ellipse(at + Vector2(-8, -9) * s, Vector2(16, 6) * s, Color("ffd04a"))
		"stump":
			_ellipse(at + Vector2(0, -8) * s, Vector2(22, 12) * s, Ui.INK)
			draw_rect(Rect2(at + Vector2(-19, -30) * s, Vector2(38, 22) * s), Color("8a5a3b"))
			_ellipse(at + Vector2(0, -30) * s, Vector2(21, 9) * s, Color("d9a86c"))
			_ring(at + Vector2(0, -30) * s, Vector2(21, 9) * s)
		"crystal":
			_crystal(at, s, Color("8fd8ff") if chapter != 6 else Color("e39bff"))
		"spire":
			_tri(at + Vector2(0, -60) * s, 22.0 * s, 64.0 * s, Color("a35a3a"), Color("ffb36b"))
		"cactus":
			_capsule(at + Vector2(0, -30) * s, Vector2(16, 60) * s, Color("5fae5a"))
			_capsule(at + Vector2(-16, -36) * s, Vector2(12, 26) * s, Color("5fae5a"))
			_capsule(at + Vector2(16, -44) * s, Vector2(12, 22) * s, Color("5fae5a"))
		"dune":
			_ellipse(at + Vector2(0, -8) * s, Vector2(54, 18) * s, Color("d9b05f"))
			_ellipse(at + Vector2(10, -12) * s, Vector2(34, 10) * s, Color("f7e2a7"))
		"mushroom":
			draw_rect(Rect2(at + Vector2(-7, -26) * s, Vector2(14, 26) * s), Color("f3e6d0"))
			_cap(at + Vector2(0, -26) * s, 28.0 * s, Color("d2456b"))
		"crater":
			_ellipse(at + Vector2(0, -6) * s, Vector2(42, 16) * s, Color(Ui.INK, 0.55))
			_ellipse(at + Vector2(0, -4) * s, Vector2(34, 11) * s, Color("4b4578"))
		"star":
			_star(at + Vector2(0, -20) * s, 14.0 * s, Color("ffe17a"))
		"peak":
			_tri(at + Vector2(0, -70) * s, 44.0 * s, 72.0 * s, Color("9fb7cf"), Color("ffffff"))
		"hay":
			_ellipse(at + Vector2(0, -16) * s, Vector2(26, 18) * s, Ui.INK)
			_ellipse(at + Vector2(0, -16) * s, Vector2(23, 15) * s, Color("f0c84f"))
			draw_line(at + Vector2(-20, -16) * s, at + Vector2(20, -16) * s, Color("c99a2e"), 3.0)
		"pumpkin":
			_blob(at + Vector2(0, -14) * s, 17.0 * s, Color("e8812e"), Color("ffa552"))
			draw_rect(Rect2(at + Vector2(-2, -36) * s, Vector2(5, 8) * s), Color("4f8a3c"))
		"fence":
			for i in 3:
				draw_rect(Rect2(at + Vector2(-30 + i * 24, -34) * s, Vector2(8, 34) * s), Color("9b6b45"))
			draw_rect(Rect2(at + Vector2(-34, -26) * s, Vector2(64, 6) * s), Color("b07d52"))
		"pillar":
			draw_rect(Rect2(at + Vector2(-16, -70) * s, Vector2(32, 70) * s), Ui.INK)
			draw_rect(Rect2(at + Vector2(-12, -66) * s, Vector2(24, 62) * s), Color("fff1c8"))
			draw_rect(Rect2(at + Vector2(-20, -76) * s, Vector2(40, 10) * s), Color("e0b44a"))
		"gem":
			_crystal(at, s * 0.8, Color("ff6b8f"))


func _trunk(at: Vector2, s: float, color: Color) -> void:
	draw_rect(Rect2(at + Vector2(-8, -30) * s, Vector2(16, 30) * s), Ui.INK)
	draw_rect(Rect2(at + Vector2(-5, -28) * s, Vector2(10, 28) * s), color)


func _blob(at: Vector2, radius: float, color: Color, light: Color) -> void:
	draw_circle(at + Vector2(0, 4), radius + 3.0, Color(Ui.INK, 0.9))
	draw_circle(at, radius + 3.0, Ui.INK)
	draw_circle(at, radius, color)
	draw_circle(at + Vector2(-radius * 0.25, -radius * 0.3), radius * 0.55, light)


func _rock(at: Vector2, s: float, color: Color, top: Color) -> void:
	var points := PackedVector2Array([at + Vector2(-30, 0) * s, at + Vector2(-22, -26) * s,
		at + Vector2(2, -36) * s, at + Vector2(26, -22) * s, at + Vector2(32, 0) * s])
	draw_colored_polygon(points, color)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-22, -26) * s, at + Vector2(2, -36) * s,
		at + Vector2(26, -22) * s, at + Vector2(4, -18) * s]), top)
	points.append(points[0])
	draw_polyline(points, Ui.INK, 3.0, true)


func _tri(top: Vector2, half: float, height: float, color: Color, cap: Color) -> void:
	var points := PackedVector2Array([top, top + Vector2(half, height), top + Vector2(-half, height)])
	draw_colored_polygon(points, color)
	draw_colored_polygon(PackedVector2Array([top, top + Vector2(half * 0.4, height * 0.4),
		top + Vector2(-half * 0.4, height * 0.4)]), cap)
	points.append(top)
	draw_polyline(points, Ui.INK, 3.0, true)


func _crystal(at: Vector2, s: float, color: Color) -> void:
	for spec: Array in [[Vector2(-14, 0), 30.0], [Vector2(10, 0), 42.0], [Vector2(0, 2), 54.0]]:
		var base: Vector2 = at + (spec[0] as Vector2) * s
		var h: float = spec[1] * s
		var points := PackedVector2Array([base + Vector2(0, -h), base + Vector2(9 * s, -h * 0.75),
			base + Vector2(9 * s, 0), base + Vector2(-9 * s, 0), base + Vector2(-9 * s, -h * 0.75)])
		draw_colored_polygon(points, color)
		draw_colored_polygon(PackedVector2Array([base + Vector2(0, -h), base + Vector2(-9 * s, -h * 0.75),
			base + Vector2(-9 * s, 0), base]), color.lightened(0.35))
		points.append(points[0])
		draw_polyline(points, Ui.INK, 3.0, true)


func _capsule(center: Vector2, box: Vector2, color: Color) -> void:
	var rect := Rect2(center - box * 0.5, box)
	draw_rect(rect.grow(3.0), Ui.INK)
	draw_circle(center - Vector2(0, box.y * 0.5), box.x * 0.5 + 3.0, Ui.INK)
	draw_rect(rect, color)
	draw_circle(center - Vector2(0, box.y * 0.5), box.x * 0.5, color)
	draw_line(center - Vector2(0, box.y * 0.45), center + Vector2(0, box.y * 0.4), color.lightened(0.3), 3.0)


func _cap(at: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 17:
		var angle := PI + PI * float(i) / 16.0
		points.append(at + Vector2(cos(angle) * radius, sin(angle) * radius * 0.8))
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, Ui.INK, 3.0, true)
	_dot(at + Vector2(-radius * 0.4, -radius * 0.4), radius * 0.16, Color("fff3f3"))
	_dot(at + Vector2(radius * 0.3, -radius * 0.55), radius * 0.12, Color("fff3f3"))


func _star(at: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var r := radius if i % 2 == 0 else radius * 0.45
		var angle := -PI * 0.5 + TAU * float(i) / 10.0
		points.append(at + Vector2(cos(angle), sin(angle)) * r)
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, Ui.INK, 3.0, true)


func _dot(at: Vector2, radius: float, color: Color) -> void:
	draw_circle(at, radius + 2.5, Ui.INK)
	draw_circle(at, radius, color)


func _ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 28:
		var angle := TAU * float(i) / 28.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)


func _ring(center: Vector2, radii: Vector2) -> void:
	var points := PackedVector2Array()
	for i in 29:
		var angle := TAU * float(i) / 28.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_polyline(points, Ui.INK, 3.0, true)
