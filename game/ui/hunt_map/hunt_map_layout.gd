class_name HuntMapLayout
extends RefCounted
## Av Yolu haritasının yerleşimi: noktaların ekrandaki yeri, bölüm bantları ve
## yolun eğrisi. Yalnızca hesap yapar (çizmez); harita genişliği değişince
## yeniden kurulur. Bölüm 1 en üstte, yol aşağı doğru sağa sola kıvrılarak iner.

## Haritanın üst boşluğu (üst çubuğun altı) ve alt boşluğu.
const TOP: float = 150.0
const BOTTOM: float = 260.0
## Bölüm başlığının (tabela) yüksekliği ve ondan sonraki ilk noktaya kadar boşluk.
const HEADER: float = 205.0
## Ardışık iki nokta arası (dikey).
const PITCH: float = 150.0
## Boss noktasının önündeki ve arkasındaki ek boşluk.
const BOSS_GAP: float = 40.0
## Yolun sağa sola salınımı (yarı genişlik) ve yolun ekrandaki ekseni (oran).
const SWING: float = 150.0
const AXIS: float = 0.42

## Noktanın çapı (türüne ve durumuna göre).
const SIZE_HUNT: float = 96.0
const SIZE_CURRENT: float = 108.0
const SIZE_CHEST: float = 100.0
const SIZE_BOSS: float = 134.0

var width: float = 1280.0
var height: float = 0.0
var axis_x: float = 0.0
## Nokta sırası -> merkez.
var centers: PackedVector2Array = PackedVector2Array()
## Bölüm -> {top, bottom, header (başlığın merkezi)}.
var bands: Array[Dictionary] = []
## Yolun eğrisi ve üzerinden alınmış sık noktalar (her birinin baştan uzaklığıyla).
var curve: Curve2D = Curve2D.new()
var road: PackedVector2Array = PackedVector2Array()
var road_distance: PackedFloat32Array = PackedFloat32Array()
## Nokta sırası -> yol üzerindeki uzaklığı.
var node_distance: PackedFloat32Array = PackedFloat32Array()


func _init(map_width: float = 1280.0) -> void:
	build(map_width)


func build(map_width: float) -> void:
	width = maxf(map_width, 640.0)
	axis_x = roundf(width * AXIS)
	centers.resize(HuntPath.count())
	bands.clear()
	var y := TOP
	for chapter in HuntChapters.count():
		var band := {"top": y - 40.0 if chapter > 0 else 0.0}
		band["header"] = Vector2(axis_x, y + 72.0)
		y += HEADER
		var range_ := HuntPath.chapter_range(chapter)
		for i in range(range_.x, range_.y):
			var step := i - range_.x
			var boss := HuntPath.kind(i) == HuntPath.Kind.BOSS
			if boss:
				y += BOSS_GAP
			centers[i] = Vector2(axis_x + (0.0 if boss else swing(chapter, step) * SWING), y)
			y += PITCH + (BOSS_GAP if boss else 0.0)
		band["bottom"] = y
		bands.append(band)
	height = y + BOTTOM
	if not bands.is_empty():
		bands[bands.size() - 1]["bottom"] = height
	_build_road()


## Noktanın eksenden sapması (-1..1): ilk nokta ortada başlar, bölüm başına yön değişir.
static func swing(chapter: int, step: int) -> float:
	var side := 1.0 if chapter % 2 == 0 else -1.0
	var pattern: Array[float] = [0.0, 0.85, 0.55, -0.35, -0.9, -0.5, 0.3]
	return side * pattern[step % pattern.size()]


static func node_size(kind: int, current: bool) -> float:
	match kind:
		HuntPath.Kind.BOSS:
			return SIZE_BOSS
		HuntPath.Kind.CHEST:
			return SIZE_CHEST
	return SIZE_CURRENT if current else SIZE_HUNT


## Bölümün bandı (yoksa boş).
func band(chapter: int) -> Dictionary:
	return bands[chapter] if chapter >= 0 and chapter < bands.size() else {}


## Noktayı ekranın ortasına getiren kaydırma değeri.
func scroll_for(index: int, view_height: float) -> float:
	if index < 0 or index >= centers.size():
		return 0.0
	return clampf(centers[index].y - view_height * 0.52, 0.0, maxf(height - view_height, 0.0))


## Yol üzerinde `distance` uzaklığındaki nokta (dolum animasyonu için).
func point_at(distance: float) -> Vector2:
	if road.is_empty():
		return Vector2.ZERO
	return curve.sample_baked(clampf(distance, 0.0, curve.get_baked_length()))


func _build_road() -> void:
	curve = Curve2D.new()
	curve.bake_interval = 8.0
	for i in centers.size():
		var p := centers[i]
		var previous := centers[i - 1] if i > 0 else p - Vector2(0, PITCH)
		var next := centers[i + 1] if i + 1 < centers.size() else p + Vector2(0, PITCH)
		# Teğetler dikey: yol noktalardan aşağı akar, aralarda yumuşakça kıvrılır.
		var handle_in := Vector2(0.0, -(p.y - previous.y) * 0.5)
		var handle_out := Vector2(0.0, (next.y - p.y) * 0.5)
		curve.add_point(p, handle_in, handle_out)
	road = curve.get_baked_points()
	road_distance = PackedFloat32Array()
	road_distance.resize(road.size())
	var total := 0.0
	for i in road.size():
		if i > 0:
			total += road[i].distance_to(road[i - 1])
		road_distance[i] = total
	node_distance = PackedFloat32Array()
	node_distance.resize(centers.size())
	for i in centers.size():
		node_distance[i] = curve.get_closest_offset(centers[i])


## Yolun `from`-`to` aralığındaki sık noktalarının sıraları (bölüm bandı çizimi için).
func road_span(top: float, bottom: float) -> Vector2i:
	var first := -1
	var last := -1
	for i in road.size():
		if road[i].y >= top and road[i].y <= bottom:
			if first < 0:
				first = i
			last = i
	if first < 0:
		return Vector2i(0, -1)
	return Vector2i(maxi(first - 1, 0), mini(last + 1, road.size() - 1))
