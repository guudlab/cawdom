class_name KingdomDiorama
extends SubViewportContainer
## Krallık ekranının 3B adası: altıgen çimen karolar üzerinde binalar, ağaçlar,
## dağlar ve bulutlar (KayKit Medieval Hexagon Pack, CC0; bkz.
## assets/LICENSES-CC0.md). Yalnızca görünümdür: hangi binanın hangi seviyede,
## kilitli ya da yükseliyor olduğunu KingdomScreen söyler (set_building).
##
## Ekranın tamamını kaplar; kamera adayı `fit()` ile verilen dikdörtgene
## (paneller arasında kalan alana) sığdırır. Binaların ekrandaki yeri
## `anchor()` ile alınır; ad, seviye, balon ve dokunma alanı 2B katmanda kalır.

const DIR: String = "res://assets/kingdom/"
const SEA: Color = Color("46b4ee")
const RADIUS: int = 3
## Bina arsaları (altıgen koordinatı q, r) ve kameraya göre dönüşü.
const PLOTS: Dictionary = {
	"kale": [Vector2i(0, 0), 0.0],
	"altin_madeni": [Vector2i(-1, -1), 30.0],
	"demirci": [Vector2i(2, -1), -20.0],
	"avci_kampi": [Vector2i(-2, 2), 20.0],
	"kutuphane": [Vector2i(0, 2), 0.0],
	"karga_yuvasi": [Vector2i(2, 1), -30.0],
}
## Seviyeye göre model: [en düşük seviye, model]. Binalar Meshy ile yapılan
## boyalı modellerdir (assets/kingdom/meshy_*.glb, tabanı altıgenin üstünde);
## seviyeyle biraz büyürler (bkz. _scale_for).
const MODELS: Dictionary = {
	"kale": [[1, "meshy_kale"]],
	"altin_madeni": [[1, "meshy_altin_madeni"]],
	"demirci": [[1, "meshy_demirci"]],
	"avci_kampi": [[1, "meshy_avci_kampi"]],
	"kutuphane": [[1, "meshy_kutuphane"]],
	"karga_yuvasi": [[1, "meshy_karga_yuvasi"]],
}
## Yükselen binanın yanındaki ve kurulmakta olan arsadaki iskele.
const SCAFFOLD: String = "meshy_iskele"
## Meshy binalarının ek boyu (altıgen karoya göre biraz taşarlar, ada daha dolu görünür).
const BUILDING_SCALE: float = 1.3
## Süs karoları: köyün geri kalanı (dokunulmaz).
const DECO: Dictionary = {
	Vector2i(-1, -2): "rocks3", Vector2i(0, -3): "rocks2",
	Vector2i(1, -3): "grove5", Vector2i(3, -3): "grove4", Vector2i(-3, 1): "grove4",
	Vector2i(3, -1): "grove3", Vector2i(-3, 3): "grove4", Vector2i(1, 2): "grove2",
	Vector2i(-1, 3): "building_windmill_yellow", Vector2i(2, -3): "building_home_A_blue",
	Vector2i(-3, 0): "grove3", Vector2i(3, 0): "building_well_blue",
	Vector2i(-2, -1): "building_home_B_red", Vector2i(-2, 0): "building_tavern_green",
}

## Boş karolara serpilen küçük süsler (model, boy). Hep aynı yere düşer.
const ENV: String = "res://assets/environment/"
const SCATTER: Array[Array] = [
	[ENV + "env_tree_oak_a.glb", 1.5], [ENV + "env_tree_pine_a.glb", 1.6], [ENV + "env_rock_mossy_a.glb", 0.45],
	[ENV + "env_bush_round_a.glb", 0.45], [ENV + "env_rock_small_a.glb", 0.3], [ENV + "env_mushroom_a.glb", 0.4],
]
## Koru karolarındaki ağaçlar (model, boy); sırayla dönülür.
const GROVE: Array[Array] = [
	[ENV + "env_tree_pine_a.glb", 1.9], [ENV + "env_tree_oak_a.glb", 1.7], [ENV + "env_tree_pine_a.glb", 1.5],
	[ENV + "env_tree_oak_a.glb", 1.4], [ENV + "env_bush_round_a.glb", 0.5],
]
## Çimen öbekleri ve çiçekler (oyunun doğa paketinden, KayKit karolarının üstünde).
const TUFTS: Array[String] = ["res://assets/environment/env_grass_tuft_a.glb",
	"res://assets/environment/env_flowers_a.glb"]
## Kıyı karosunda suyun baktığı yön için dönüş düzeltmesi (derece).
const COAST_TURN: float = 0.0
const CLOUD_ALPHA: float = 0.55

const GROUND_SHADER: Shader = preload("res://assets/kingdom/ground/hex_ground.gdshader")
const GROUND_GRASS: Texture2D = preload("res://assets/environment/ground/ground_grass.png")
const GROUND_DIRT: Texture2D = preload("res://assets/environment/ground/ground_path.png")

var _ground_mats: Dictionary = {}
var _viewport: SubViewport
var _world: Node3D
var _camera: Camera3D
var _built: bool = false
var _plots: Dictionary = {}
var _ring: MeshInstance3D
var _ring_time: float = 0.0
var _clouds: Array[Node3D] = []
var _target: Rect2 = Rect2()
## Kameranın adaya sığdığı uzaklık ve kayma (fit); yakınlaştırma ve kaydırma
## bunun üstüne uygulanır.
var _fit_distance: float = 22.0
var _fit_shift: Vector2 = Vector2.ZERO
## 1: adanın tamamı görünür; küçüldükçe yakınlaşır (en çok MIN_ZOOM).
var _zoom: float = 1.0
## Oyuncunun kaydırdığı yer (dünya, XZ düzleminde).
var _pan: Vector3 = Vector3.ZERO

const MIN_ZOOM: float = 0.38
const FOCUS: Vector3 = Vector3(0, 0.3, 0.3)


func _init() -> void:
	name = "KingdomDiorama"
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport = SubViewport.new()
	_viewport.name = "View"
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_viewport)


## Sahneyi kurar ve sayfa kapalıyken bir kez ekran dışında çizer: ilk açılışta
## kurulum ve gölgelendirici derleme donması olmasın (bkz. BootWarmup).
func prewarm() -> void:
	ensure_built()
	await BootWarmup.render_once(_viewport, _world)


## Sahneyi ilk açılışta kurar (lobi açılışını yavaşlatmasın diye).
func ensure_built() -> void:
	if _built:
		return
	_built = true
	_world = Node3D.new()
	_world.name = "Island"
	_viewport.add_child(_world)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = SEA
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cfe4ff")
	env.ambient_light_energy = 0.3
	# Doğrusal ton eşleme: başka ayarda çimen sararıyor.
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_world.add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_energy = 0.62
	sun.light_color = Color("fff1d6")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	_world.add_child(sun)

	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120, 120)
	sea.mesh = plane
	var water := StandardMaterial3D.new()
	water.albedo_color = SEA
	water.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sea.material_override = water
	sea.position.y = -0.15
	_world.add_child(sea)

	# Çimen karoları üç tonda: düz yeşil yerine hafif alacalı bir zemin.
	var plot_keys := {}
	for id: String in PLOTS:
		plot_keys[PLOTS[id][0]] = true
	for q in range(-RADIUS, RADIUS + 1):
		for r in range(-RADIUS, RADIUS + 1):
			if absi(q + r) > RADIUS:
				continue
			var key := Vector2i(q, r)
			var tone := posmod(q * 7 + r * 13, 3)
			var grass := _piece("hex_grass", hex(q, r))
			_ground(grass, [1.0, 0.9, 1.08][tone])
			if DECO.has(key) and str(DECO[key]).begins_with("grove"):
				_grove(key, int(str(DECO[key]).substr(5)))
			elif DECO.has(key) and str(DECO[key]).begins_with("rocks"):
				_rocks(key, int(str(DECO[key]).substr(5)))
			elif DECO.has(key):
				_piece(DECO[key], hex(q, r), float((q * 37 + r * 91) % 6) * 60.0)
			_scatter(key, DECO.has(key) or plot_keys.has(key))
	_build_coast()
	_piece("flag_blue", hex(0, 0) + Vector3(0.85, 0, 0.55))

	for id: String in PLOTS:
		var holder := Node3D.new()
		holder.name = "Plot_" + id
		holder.position = hex(PLOTS[id][0].x, PLOTS[id][0].y)
		holder.rotation_degrees.y = PLOTS[id][1]
		_world.add_child(holder)
		_plots[id] = {"holder": holder, "key": "", "top": 1.6}

	_ring = MeshInstance3D.new()
	_ring.name = "SelectRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.04
	torus.rings = 6
	torus.ring_segments = 4
	_ring.mesh = torus
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Ui.GOLD_LIGHT
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring.material_override = gold
	_ring.scale = Vector3(1, 0.4, 1)
	_ring.rotation_degrees.y = 30.0
	_ring.visible = false
	_world.add_child(_ring)

	_clouds.append(_piece("cloud_big", Vector3(-7, 4.2, -4), 20.0))
	_clouds.append(_piece("cloud_small", Vector3(7, 3.8, 1.5)))
	# Bulutlar yarı saydam: arkalarındaki binalar seçilsin.
	var cloud_cache := {}
	for cloud in _clouds:
		_fade(cloud, CLOUD_ALPHA, cloud_cache)

	_camera = Camera3D.new()
	_camera.fov = 30.0
	_camera.current = true
	_world.add_child(_camera)
	_aim(22.0, 0.0, 0.0)


## Adanın çevresine kumlu kıyı halkası: her kıyı karosunun suyu dışa bakar.
func _build_coast() -> void:
	var ring := RADIUS + 1
	for q in range(-ring, ring + 1):
		for r in range(-ring, ring + 1):
			if absi(q + r) > ring or maxi(absi(q), maxi(absi(r), absi(q + r))) != ring:
				continue
			var at := hex(q, r)
			var outward := rad_to_deg(atan2(at.x, at.z))
			_ground(_piece("hex_coast_A", at, outward + COAST_TURN), 1.0)
			var seed := posmod(q * 31 + r * 17, 7)
			if seed == 0:
				_piece("waterlily_A", at + Vector3(at.normalized().x, 0, at.normalized().z) * 0.6, float(seed) * 40.0)
			elif seed == 3:
				_piece("waterplant_A", at + Vector3(at.normalized().x, 0, at.normalized().z) * 0.5)


## Koru karosu: birkaç boyalı ağaç ve çalı (konumlar karodan çıkar).
func _grove(key: Vector2i, count: int) -> void:
	var center := hex(key.x, key.y)
	var seed := posmod(key.x * 7919 + key.y * 104729, 997)
	for i in count:
		var pick: Array = GROVE[(seed + i) % GROVE.size()]
		var angle := float(seed) * 0.37 + TAU * float(i) / float(count)
		var reach := 0.0 if count == 1 else 0.55
		var prop := _piece(str(pick[0]), center + Vector3(cos(angle), 0, sin(angle)) * reach, float((seed * (i + 3)) % 360))
		prop.scale = Vector3.ONE * float(pick[1]) * (0.85 + 0.1 * float((seed + i) % 3))


## Kayalık karo: büyük ve yosunlu kayalar, arkada bir çam (eski dağların yerine).
func _rocks(key: Vector2i, count: int) -> void:
	var center := hex(key.x, key.y)
	var seed := posmod(key.x * 4111 + key.y * 7013, 991)
	var models: Array[Array] = [[ENV + "env_rock_big_a.glb", 1.3], [ENV + "env_rock_mossy_a.glb", 0.9],
		[ENV + "env_rock_big_a.glb", 0.9]]
	for i in count:
		var pick: Array = models[i % models.size()]
		var angle := float(seed) * 0.21 + TAU * float(i) / float(count)
		var prop := _piece(str(pick[0]), center + Vector3(cos(angle), 0, sin(angle)) * 0.45, float((seed * (i + 2)) % 360))
		prop.scale = Vector3.ONE * float(pick[1])
	var pine := _piece(ENV + "env_tree_pine_a.glb", center + Vector3(0.2, 0, -0.6), 0.0)
	pine.scale = Vector3.ONE * 1.6


## Altıgen karoya boyalı zemin malzemesini giydirir (üst: çimen, yan: toprak).
## Aynı tondaki karolar tek malzemeyi paylaşır.
func _ground(tile: Node3D, tone: float) -> void:
	if not _ground_mats.has(tone):
		var atlas: Texture2D = null
		for mesh_node in tile.find_children("*", "MeshInstance3D", true, false):
			var source := (mesh_node as MeshInstance3D).mesh.surface_get_material(0) as BaseMaterial3D
			if source != null and source.albedo_texture != null:
				atlas = source.albedo_texture
		var mat := ShaderMaterial.new()
		mat.set_shader_parameter("atlas_tex", atlas)
		mat.shader = GROUND_SHADER
		mat.set_shader_parameter("grass_tex", GROUND_GRASS)
		mat.set_shader_parameter("dirt_tex", GROUND_DIRT)
		mat.set_shader_parameter("tint", Color(tone, tone, tone))
		_ground_mats[tone] = mat
	for mesh_node in tile.find_children("*", "MeshInstance3D", true, false):
		(mesh_node as MeshInstance3D).material_override = _ground_mats[tone]


## Karoya küçük süsler serper: boş karoda ağaç ya da kaya, her karoda çimen
## öbekleri. Konumlar karonun koordinatından çıkar (her açılışta aynı).
func _scatter(key: Vector2i, busy: bool) -> void:
	var center := hex(key.x, key.y)
	var seed := posmod(key.x * 92821 + key.y * 68917, 9973)
	if not busy and seed % 3 != 0:
		var pick: Array = SCATTER[seed % SCATTER.size()]
		var offset := Vector3(float(seed % 7 - 3) * 0.12, 0, float(seed % 5 - 2) * 0.15)
		var prop := _piece(str(pick[0]), center + offset, float(seed % 360))
		prop.scale = Vector3.ONE * float(pick[1])
	var tufts := 3 if busy else 6
	for i in tufts:
		var angle := float(seed + i * 97) * 0.7
		var reach := 0.55 + 0.25 * float((seed + i * 13) % 3) if busy else 0.2 + 0.13 * float(i)
		var at := center + Vector3(cos(angle), 0.18, sin(angle)) * reach
		at.y = 0.2
		# Çiçek seyrek, çimen öbeği sık.
		var flower := (seed + i * 5) % 4 == 0
		var scene: PackedScene = load(TUFTS[1] if flower else TUFTS[0])
		if scene == null:
			continue
		var tuft: Node3D = scene.instantiate()
		tuft.position = at
		tuft.rotation_degrees.y = float((seed * (i + 1)) % 360)
		tuft.scale = Vector3.ONE * (0.16 if flower else 0.3 + 0.08 * float(i % 2))
		_world.add_child(tuft)
		# Küçük süsler gölge düşürmez (telefonda ucuz kalsın).
		for mesh_node in tuft.find_children("*", "MeshInstance3D", true, false):
			(mesh_node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Altıgen koordinatını dünya konumuna çevirir (karo genişliği 2 m, sivri üst).
static func hex(q: int, r: int) -> Vector3:
	return Vector3(2.0 * (q + r * 0.5), 0.0, 1.732 * r)


static func model_for(id: String, level: int) -> String:
	var choice := ""
	for step: Array in MODELS.get(id, []):
		if level >= int(step[0]) or choice == "":
			choice = str(step[1])
	return choice


## Bina seviyeyle biraz büyür (Sv 1: %88, Sv 5: %104).
static func _scale_for(level: int) -> float:
	return 0.84 + 0.04 * clampi(level, 1, 5)


## Binanın görünümünü günceller. Kilitli: boş toprak. Kurulmamış: toprakta
## inşaat malzemesi. Yükseliyor: binanın yanında iskele.
func set_building(id: String, level: int, locked: bool, upgrading: bool) -> void:
	if not _plots.has(id):
		return
	var plot: Dictionary = _plots[id]
	var key := "%d|%s|%s" % [level, locked, upgrading]
	if plot["key"] == key:
		return
	plot["key"] = key
	var holder: Node3D = plot["holder"]
	for child in holder.get_children():
		child.queue_free()
	if locked or level <= 0:
		_piece("building_dirt", Vector3.ZERO, 0.0, holder)
		if not locked:
			_piece(SCAFFOLD if upgrading else "building_stage_A", Vector3.ZERO, 0.0, holder)
		plot["top"] = 1.2 if upgrading else 0.6
		return
	var model := _piece(model_for(id, level), Vector3.ZERO, 0.0, holder)
	var size := _scale_for(level) * BUILDING_SCALE
	model.scale = Vector3.ONE * size
	plot["top"] = _height(model) * size
	if upgrading:
		var scaffold := _piece(SCAFFOLD, Vector3(0.45, 0, 0.45), 0.0, holder)
		scaffold.scale = Vector3.ONE * 0.55


func select(id: String) -> void:
	if not _plots.has(id) or _ring == null:
		return
	_ring.visible = true
	_ring.position = hex(PLOTS[id][0].x, PLOTS[id][0].y) + Vector3(0, 0.22, 0)
	_ring_time = 0.0


## Seçilen binayı kısa bir sıçramayla canlandırır.
func bounce(id: String) -> void:
	if not _plots.has(id) or LocalProfile.reduce_effects:
		return
	var holder: Node3D = _plots[id]["holder"]
	var tween := holder.create_tween()
	tween.tween_property(holder, "scale", Vector3(1.08, 0.92, 1.08), 0.07)
	tween.tween_property(holder, "scale", Vector3(0.96, 1.08, 0.96), 0.09)
	tween.tween_property(holder, "scale", Vector3.ONE, 0.12)


## Binanın ekrandaki yeri (bu kontrolün koordinatında): taban ve tepe.
func anchor(id: String) -> Dictionary:
	if _camera == null or not _plots.has(id):
		return {"base": Vector2.ZERO, "top": Vector2.ZERO}
	var at := hex(PLOTS[id][0].x, PLOTS[id][0].y)
	var top := float(_plots[id]["top"])
	return {"base": _to_control(at + Vector3(0, 0.15, 0.55)), "top": _to_control(at + Vector3(0, top, 0))}


## Kamerayı adanın `target` dikdörtgenine (bu kontrolün koordinatında)
## sığacağı uzaklığa ve kaymaya getirir.
func fit(target: Rect2) -> void:
	_target = target
	if _camera == null or target.size.x < 10.0 or target.size.y < 10.0 or size.y < 10.0:
		return
	# Gizliyken alt görünüm boyutu kapsayıcıya henüz uymamış olabilir.
	_viewport.size = Vector2i(size)
	var distance := 22.0
	var shift := Vector2.ZERO
	for _pass in 6:
		_aim(distance, shift.x, shift.y)
		var box := _island_box()
		var ratio := maxf(box.size.x / target.size.x, box.size.y / target.size.y)
		distance = clampf(distance * ratio, 8.0, 80.0)
		_aim(distance, shift.x, shift.y)
		box = _island_box()
		var per_pixel := 2.0 * distance * tan(deg_to_rad(_camera.fov) * 0.5) / size.y
		var delta := target.get_center() - box.get_center()
		shift += Vector2(-delta.x, delta.y) * per_pixel
	_fit_distance = distance
	_fit_shift = shift
	_apply_view()


## Yakınlaştırma ve kaydırmayı kameraya uygular.
func _apply_view() -> void:
	if _camera == null:
		return
	var reach := float(RADIUS) * 2.0 * (1.0 - _zoom) + 1.0
	_pan.x = clampf(_pan.x, -reach, reach)
	_pan.z = clampf(_pan.z, -reach, reach)
	_pan.y = 0.0
	# Kayma uzaklıkla orantılı: ada ekranda aynı yerde kalır.
	_aim(_fit_distance * _zoom, _fit_shift.x * _zoom, _fit_shift.y * _zoom, FOCUS + _pan)


## Parmakların altındaki noktayı koruyarak yakınlaştırır (factor > 1: yaklaş).
func zoom_by(factor: float, around: Vector2) -> void:
	if _camera == null or factor <= 0.0:
		return
	var before := ground_point(around)
	_zoom = clampf(_zoom / factor, MIN_ZOOM, 1.0)
	_apply_view()
	var after := ground_point(around)
	_pan += before - after
	_apply_view()


## Parmağın kaydığı kadar adayı kaydırır (ekran pikseli).
func pan_by(from: Vector2, to: Vector2) -> void:
	if _camera == null:
		return
	_pan += ground_point(from) - ground_point(to)
	_apply_view()


## Görünümü başa döndürür (ekran açılınca).
func reset_view() -> void:
	_zoom = 1.0
	_pan = Vector3.ZERO
	_apply_view()


func zoom_level() -> float:
	return _zoom


## Ekrandaki noktanın altındaki zemin noktası (y = 0 düzlemi).
func ground_point(point: Vector2) -> Vector3:
	var view := Vector2(_viewport.size)
	var pixel := point * view / size if size.x > 0.0 and size.y > 0.0 else point
	var origin := _camera.project_ray_origin(pixel)
	var direction := _camera.project_ray_normal(pixel)
	if absf(direction.y) < 0.0001:
		return origin
	return origin + direction * (-origin.y / direction.y)


func _aim(distance: float, h: float, v: float, focus: Vector3 = FOCUS) -> void:
	var direction := Vector3(0, 13.8, 14.2).normalized()
	_camera.h_offset = h
	_camera.v_offset = v
	_camera.look_at_from_position(focus + direction * distance, focus)


## Adanın uç noktalarının ekrandaki kutusu (kenar karoların köşeleri ve
## en yüksek binalar için biraz yükseklik).
func _island_box() -> Rect2:
	var box := Rect2()
	var first := true
	for i in 6:
		# Ada da sivri köşeli bir altıgen: köşeler eksenlerde (q = 3 → x = 6).
		var angle := deg_to_rad(60.0 * i)
		var edge := Vector3(cos(angle), 0, sin(angle)) * (2.0 * (RADIUS + 1) + 0.6)
		for lift in [0.0, 1.0]:
			var point := _to_control(edge + Vector3(0, lift, 0))
			if first:
				box = Rect2(point, Vector2.ZERO)
				first = false
			else:
				box = box.expand(point)
	return box


func _to_control(world: Vector3) -> Vector2:
	var pixel := _camera.unproject_position(world)
	var view := Vector2(_viewport.size)
	if view.x <= 0.0 or view.y <= 0.0:
		return pixel
	return pixel * size / view


func _process(delta: float) -> void:
	if not _built or not is_visible_in_tree():
		return
	_ring_time += delta
	if _ring != null and _ring.visible:
		var pulse := 1.0 + 0.04 * sin(_ring_time * 4.0)
		_ring.scale = Vector3(pulse, 0.4, pulse)
	if not LocalProfile.reduce_effects:
		for i in _clouds.size():
			var cloud := _clouds[i]
			cloud.position.x += delta * (0.25 if i == 0 else -0.18)
			if cloud.position.x > 11.0:
				cloud.position.x = -11.0
			elif cloud.position.x < -11.0:
				cloud.position.x = 11.0


func _piece(model: String, at: Vector3, turn: float = 0.0, parent: Node3D = null) -> Node3D:
	var path := model if model.begins_with("res://") else DIR + model + (".glb" if model.begins_with("meshy_") else ".gltf")
	var scene: PackedScene = load(path)
	var node: Node3D = scene.instantiate() if scene != null else Node3D.new()
	node.position = at
	node.rotation_degrees.y = turn
	(parent if parent != null else _world).add_child(node)
	return node


## Malzemeyi boyar; aynı kaynak malzeme için tek kopya kullanılır (`cache`).
static func _tint(node: Node, tint: Color, cache: Dictionary) -> void:
	for mesh_node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := mesh_node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for i in mesh_instance.mesh.get_surface_count():
			var source := mesh_instance.mesh.surface_get_material(i) as BaseMaterial3D
			if source == null:
				continue
			if not cache.has(source):
				var material := source.duplicate() as BaseMaterial3D
				material.albedo_color = tint
				cache[source] = material
			mesh_instance.set_surface_override_material(i, cache[source])


## Modeli yarı saydam yapar (malzeme kopyası önbellekte paylaşılır).
static func _fade(node: Node, alpha: float, cache: Dictionary) -> void:
	for mesh_node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := mesh_node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for i in mesh_instance.mesh.get_surface_count():
			var source := mesh_instance.mesh.surface_get_material(i) as BaseMaterial3D
			if source == null:
				continue
			if not cache.has(source):
				var material := source.duplicate() as BaseMaterial3D
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				material.albedo_color.a = alpha
				cache[source] = material
			mesh_instance.set_surface_override_material(i, cache[source])
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _height(node: Node) -> float:
	var top := 0.6
	for mesh_node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := mesh_node as MeshInstance3D
		if mesh_instance.mesh != null:
			top = maxf(top, mesh_instance.mesh.get_aabb().end.y)
	return top
