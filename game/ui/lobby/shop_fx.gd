class_name ShopFx
extends RefCounted
## Dükkânın "Kuzgun Vitrini" görünüşünün parçaları (Kaan'ın seçimi 2026-12-13,
## /mnt/project-files/dukkan-lutuf/a-*): Günün Yıldızı'nın üstüne düşen spot
## ışığı, kaide, parlayan halka ve yükselen kıvılcımlar; karoların arkasındaki
## renkli parıltı; "ALINDI" damgası; cüzdandan uçan paralar.
##
## Efekt kademeleri (game-feel): satın alma orta kademe (para uçuşu, damga,
## cüzdan zıplaması), açılış küçük kademe (kartların sırayla gelmesi). Her
## hareket sonunda dinlenme değerine döner; "Efektleri azalt" açıksa hareket
## yoktur, yalnızca son hâl gösterilir.

const STAR: Texture2D = preload("res://assets/ui/icons/star_fill.svg")
## Damganın rengi (koyu zeminde okunan yeşil, PageSkin.BETTER).
const STAMP_INK: Color = Color("5de07a")
const STAMP_FILL: Color = Color(0.09, 0.23, 0.16, 0.85)

static var _tints: Dictionary = {}


## Spot ışığı: sahnenin üstünden kaideye doğru genişleyen yumuşak koni.
class Beam extends Control:
	var color: Color = Color(0.86, 0.8, 1.0, 0.3)
	## Koninin kaidedeki genişliğinin sahne genişliğine oranı.
	var spread: float = 0.62
	## Koninin dibinin sahne yüksekliğindeki yeri (0 üst, 1 alt).
	var floor_at: float = 0.86

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var bottom := size.y * floor_at
		var top_half := w * 0.05
		var bottom_half := w * spread * 0.5
		var mid := w * 0.5
		# Üç şerit: kenarlar yumuşak, orta parlak.
		for band in 6:
			var k := 1.0 - band * 0.14
			var points := PackedVector2Array([
				Vector2(mid - top_half * k, 0.0), Vector2(mid + top_half * k, 0.0),
				Vector2(mid + bottom_half * k, bottom), Vector2(mid - bottom_half * k, bottom)])
			var top_color := Color(color, color.a * 0.08)
			var bottom_color := Color(color, color.a * (0.18 + band * 0.08))
			draw_polygon(points, PackedColorArray([top_color, top_color, bottom_color, bottom_color]))
		# Kaidenin önünde ışık havuzu.
		draw_set_transform(Vector2(mid, bottom), 0.0, Vector2(1.0, 0.28))
		for ring in 6:
			var r := bottom_half * (1.15 - ring * 0.15)
			draw_circle(Vector2.ZERO, r, Color(color, color.a * 0.16))
		draw_set_transform(Vector2.ZERO)


## Kaidenin üstünde nadirlik renginde parlayan elips halka.
class Halo extends Control:
	var color: Color = Color("7fd0ff")

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		draw_set_transform(c, 0.0, Vector2(1.0, size.y / maxf(size.x, 1.0)))
		var r := size.x * 0.5
		for i in 5:
			draw_arc(Vector2.ZERO, r - 2.0, 0.0, TAU, 64, Color(color, 0.12), 6.0 + i * 5.0, true)
		draw_arc(Vector2.ZERO, r - 2.0, 0.0, TAU, 64, color.lightened(0.3), 4.0, true)
		draw_set_transform(Vector2.ZERO)


## Kaide: koyu mor taş silindir, üstü açık tonlu (sahne rengine uyar).
class Plinth extends Control:
	var top_color: Color = Color("8a72e0")
	var side_color: Color = Color("3a2690")

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var ry := w * 0.16
		var top_y := ry
		var bottom_y := size.y - ry
		var side := PackedVector2Array()
		var side_colors := PackedColorArray()
		for i in 25:
			var a := PI * float(i) / 24.0
			side.append(Vector2(w * 0.5 + cos(a) * w * 0.5, bottom_y + sin(a) * ry))
			side_colors.append(side_color.darkened(0.25 * (1.0 - absf(cos(a)))))
		side.append(Vector2(0.0, top_y))
		side_colors.append(side_color)
		side.append(Vector2(w, top_y))
		side_colors.append(side_color)
		# Yan yüz: soldan sağa, alttaki yarım elips ile.
		var body := PackedVector2Array([Vector2(0, top_y), Vector2(w, top_y), Vector2(w, bottom_y)])
		var body_colors := PackedColorArray([side_color, side_color.darkened(0.2), side_color.darkened(0.2)])
		for i in 25:
			var a := PI * float(i) / 24.0
			body.append(Vector2(w * 0.5 + cos(a) * w * 0.5, bottom_y + sin(a) * ry))
			body_colors.append(side_color.darkened(0.35 - 0.25 * absf(cos(a))))
		draw_polygon(body, body_colors)
		draw_set_transform(Vector2(w * 0.5, top_y), 0.0, Vector2(1.0, ry / (w * 0.5)))
		draw_circle(Vector2.ZERO, w * 0.5, top_color)
		draw_circle(Vector2.ZERO, w * 0.42, top_color.lightened(0.12))
		draw_set_transform(Vector2.ZERO)


## Günün Yıldızı'nın sahnesi: ışık konisi, kaide, halka ve kıvılcımlar
## `stage`in içine, verilen modelin (ModelView) arkasına kurulur.
static func dress_stage(stage: Control, rarity_color: Color, calm: bool) -> Dictionary:
	var beam := Beam.new()
	beam.name = "Beam"
	beam.set_anchors_preset(Control.PRESET_FULL_RECT)
	beam.offset_top = -150.0
	stage.add_child(beam)
	var pedestal := Plinth.new()
	pedestal.name = "Pedestal"
	pedestal.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	pedestal.offset_left = -100.0
	pedestal.offset_right = 100.0
	pedestal.offset_top = -100.0
	pedestal.offset_bottom = -4.0
	stage.add_child(pedestal)
	var halo := Halo.new()
	halo.name = "Halo"
	halo.color = rarity_color
	halo.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	halo.offset_left = -112.0
	halo.offset_right = 112.0
	halo.offset_top = -102.0
	halo.offset_bottom = -64.0
	stage.add_child(halo)
	if not calm:
		var pulse := halo.create_tween().set_loops()
		pulse.tween_property(halo, "modulate:a", 0.55, 0.9).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(halo, "modulate:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	return {"beam": beam, "pedestal": pedestal, "halo": halo}


## Modelin çevresinden yükselen küçük yıldız kıvılcımları.
static func sparkles(parent: Control, center: Vector2, extent: Vector2, color: Color) -> CPUParticles2D:
	var made := CPUParticles2D.new()
	made.name = "Sparkles"
	made.texture = STAR
	made.amount = 14
	made.lifetime = 2.2
	made.preprocess = 2.2
	made.position = center
	made.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	made.emission_rect_extents = extent
	made.direction = Vector2(0, -1)
	made.spread = 18.0
	made.gravity = Vector2.ZERO
	made.initial_velocity_min = 18.0
	made.initial_velocity_max = 42.0
	made.scale_amount_min = 0.12
	made.scale_amount_max = 0.24
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.0))
	curve.add_point(Vector2(0.2, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	made.scale_amount_curve = curve
	made.color = color
	made.angular_velocity_min = -60.0
	made.angular_velocity_max = 60.0
	parent.add_child(made)
	return made


## Karonun resminin arkasındaki yumuşak renkli parıltı.
static func glow(color: Color) -> TextureRect:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.7])
	gradient.colors = PackedColorArray([Color(color, 0.85), Color(color, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 128
	texture.height = 96
	var rect := TextureRect.new()
	rect.name = "Glow"
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## Resmin baskın rengi (saydam olmayan piksellerin doygun ortalaması). Karo
## parıltısı eşyanın kendi renginde olur; sonuç önbellekte tutulur.
static func tint_of(texture: Texture2D, fallback: Color = Color("c9bcff")) -> Color:
	if texture == null:
		return fallback
	var key := texture.resource_path if texture.resource_path != "" else str(texture.get_instance_id())
	if _tints.has(key):
		return _tints[key]
	var image := texture.get_image()
	if image == null or image.is_empty():
		return fallback
	if image.is_compressed():
		image.decompress()
	image = image.duplicate() as Image
	image.resize(16, 16, Image.INTERPOLATE_BILINEAR)
	var sum := Vector3.ZERO
	var weight := 0.0
	for y in 16:
		for x in 16:
			var pixel := image.get_pixel(x, y)
			var w := pixel.a * (0.3 + pixel.s)
			sum += Vector3(pixel.r, pixel.g, pixel.b) * w
			weight += w
	if weight <= 0.0:
		return fallback
	var mean := sum / weight
	var color := Color(mean.x, mean.y, mean.z)
	color = Color.from_hsv(color.h, clampf(color.s * 1.35, 0.0, 0.85), clampf(color.v * 1.25, 0.55, 1.0))
	_tints[key] = color
	return color


## "ALINDI" damgası. `slam` ise büyükten vurularak iner.
static func stamp(content: String, slam: bool) -> Control:
	var holder := Control.new()
	holder.name = "Stamp"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(0, 58)
	var box := StyleBoxFlat.new()
	box.bg_color = STAMP_FILL
	box.border_color = STAMP_INK
	box.set_border_width_all(4)
	box.set_corner_radius_all(14)
	box.content_margin_left = 18
	box.content_margin_right = 18
	box.content_margin_top = 2
	box.content_margin_bottom = 4
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", box)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	holder.add_child(panel)
	var row := Ui.hbox(6)
	panel.add_child(row)
	row.add_child(Ui.icon_rect("check", 24.0, STAMP_INK))
	row.add_child(Ui.text(PageSkin.upper(content), 26, STAMP_INK, true))
	panel.rotation_degrees = -12.0
	panel.resized.connect(func() -> void: panel.pivot_offset = panel.size * 0.5)
	if slam:
		panel.scale = Vector2.ONE * 2.6
		panel.modulate.a = 0.0
		var tween := panel.create_tween().set_parallel(true)
		tween.tween_property(panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(panel, "modulate:a", 1.0, 0.12)
	return holder


## Kartların sırayla, yaylanarak gelişi (sayfa açılışı, küçük kademe).
static func cascade(nodes: Array, start: float = 0.0, step: float = 0.06) -> void:
	for index in nodes.size():
		var node := nodes[index] as Control
		if node == null or not is_instance_valid(node):
			continue
		node.pivot_offset = node.size * 0.5
		node.scale = Vector2.ONE * 0.6
		node.modulate.a = 0.0
		var tween := node.create_tween()
		tween.tween_interval(start + step * index)
		tween.set_parallel(true)
		tween.tween_property(node, "modulate:a", 1.0, 0.16)
		tween.tween_property(node, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Bir resmi `from`dan `to`ya kavisle uçurur (`count` tane, arka arkaya).
## Bittiğinde `landed` çağrılır (bir kez). Düğümler `layer`ın çocuğudur.
static func fly(layer: Control, texture: Texture2D, from: Vector2, to: Vector2, count: int,
		landed: Callable = Callable(), side: float = 36.0) -> void:
	var origin := layer.get_global_rect().position
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for index in count:
		var coin := TextureRect.new()
		coin.texture = texture
		coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		coin.size = Vector2.ONE * side
		coin.pivot_offset = coin.size * 0.5
		coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		coin.position = from - origin - coin.size * 0.5
		coin.scale = Vector2.ONE * 0.5
		coin.modulate.a = 0.0
		layer.add_child(coin)
		var start := coin.position
		var end := to - origin - coin.size * 0.5
		var lift := Vector2(rng.randf_range(-70.0, 70.0), -rng.randf_range(80.0, 150.0))
		var control := (start + end) * 0.5 + lift
		var tween := coin.create_tween()
		tween.tween_interval(0.05 * index)
		tween.tween_property(coin, "modulate:a", 1.0, 0.06)
		tween.parallel().tween_property(coin, "scale", Vector2.ONE, 0.12)
		tween.tween_method(func(t: float) -> void:
			var a := start.lerp(control, t)
			var b := control.lerp(end, t)
			coin.position = a.lerp(b, t)
			coin.scale = Vector2.ONE * lerpf(1.15, 0.6, t), 0.0, 1.0, 0.5) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		if index == count - 1 and landed.is_valid():
			tween.tween_callback(landed)
		tween.tween_callback(coin.queue_free)


## Cüzdan hapı gibi bir düğümü bir kez zıplatır ve dinlenme boyuna döndürür.
static func bump(node: Control) -> void:
	if node == null or not is_instance_valid(node):
		return
	node.pivot_offset = node.size * 0.5
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector2.ONE * 1.2, 0.1).set_trans(Tween.TRANS_SINE)
	tween.tween_property(node, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Hediye sandığının ara ara sallanması (dikkat çeker, yerinde kalır).
static func wiggle(node: Control) -> void:
	var tween := node.create_tween().set_loops()
	tween.tween_interval(1.6)
	for angle: float in [-8.0, 7.0, -5.0, 3.0, 0.0]:
		tween.tween_property(node, "rotation_degrees", angle, 0.08)
