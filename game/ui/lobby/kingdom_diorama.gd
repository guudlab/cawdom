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
## Paketteki çimen fazla sarı-yeşil; oyunun paletine çekmek için çarpan.
const GRASS_TINT: Color = Color(0.62, 0.95, 0.6)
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
## Seviyeye göre model: [en düşük seviye, model]. Kale büyüdükçe kuleden
## kaleye döner; diğerleri seviyeyle biraz büyür (bkz. _scale_for).
const MODELS: Dictionary = {
	"kale": [[1, "building_tower_A_blue"], [3, "building_castle_blue"]],
	"altin_madeni": [[1, "building_mine_yellow"]],
	"demirci": [[1, "building_blacksmith_blue"]],
	"avci_kampi": [[1, "building_archeryrange_green"]],
	"kutuphane": [[1, "building_church_red"]],
	"karga_yuvasi": [[1, "building_tower_B_blue"]],
}
## Süs karoları: köyün geri kalanı (dokunulmaz).
const DECO: Dictionary = {
	Vector2i(-1, -2): "mountain_A_grass_trees", Vector2i(0, -3): "mountain_B_grass",
	Vector2i(1, -3): "trees_A_large", Vector2i(3, -3): "hills_A_trees", Vector2i(-3, 1): "trees_B_medium",
	Vector2i(3, -1): "trees_A_medium", Vector2i(-3, 3): "hills_B_trees", Vector2i(1, 2): "trees_B_small",
	Vector2i(-1, 3): "building_windmill_yellow", Vector2i(2, -3): "building_home_A_blue",
	Vector2i(-3, 0): "trees_A_small", Vector2i(3, 0): "building_well_blue",
	Vector2i(-2, -1): "building_home_B_red", Vector2i(-2, 0): "building_tavern_green",
}

var _viewport: SubViewport
var _world: Node3D
var _camera: Camera3D
var _built: bool = false
var _plots: Dictionary = {}
var _ring: MeshInstance3D
var _ring_time: float = 0.0
var _clouds: Array[Node3D] = []
var _target: Rect2 = Rect2()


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

	var tinted := {}
	for q in range(-RADIUS, RADIUS + 1):
		for r in range(-RADIUS, RADIUS + 1):
			if absi(q + r) > RADIUS:
				continue
			var key := Vector2i(q, r)
			var grass := _piece("hex_grass", hex(q, r))
			_tint(grass, GRASS_TINT, tinted)
			if DECO.has(key):
				_piece(DECO[key], hex(q, r), float((q * 37 + r * 91) % 6) * 60.0)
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

	_camera = Camera3D.new()
	_camera.fov = 30.0
	_camera.current = true
	_world.add_child(_camera)
	_aim(22.0, 0.0, 0.0)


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
			_piece("building_scaffolding" if upgrading else "building_stage_A", Vector3.ZERO, 0.0, holder)
		plot["top"] = 1.2 if upgrading else 0.6
		return
	var model := _piece(model_for(id, level), Vector3.ZERO, 0.0, holder)
	var size := _scale_for(level)
	model.scale = Vector3.ONE * size
	plot["top"] = _height(model) * size
	if upgrading:
		var scaffold := _piece("building_scaffolding", Vector3(0.15, 0, 0.2), 0.0, holder)
		scaffold.scale = Vector3.ONE * 0.8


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


func _aim(distance: float, h: float, v: float) -> void:
	var focus := Vector3(0, 0.3, 0.3)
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
		var edge := Vector3(cos(angle), 0, sin(angle)) * (2.0 * RADIUS + 0.9)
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
	var scene: PackedScene = load(DIR + model + ".gltf")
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


static func _height(node: Node) -> float:
	var top := 0.6
	for mesh_node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := mesh_node as MeshInstance3D
		if mesh_instance.mesh != null:
			top = maxf(top, mesh_instance.mesh.get_aabb().end.y)
	return top
