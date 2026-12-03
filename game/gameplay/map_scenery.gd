class_name MapScenery
extends Node3D
## Haritanın görseli. Engelleri ArenaMap'teki listeden kurar; böylece görünen
## kaya ile çarpılan kaya hep aynı yerdedir. Çit ve dış ağaçlar yalnızca süstür.
## Oyun kuralı içermez; ekransız (headless) sunucuda hiçbir şey kurmaz.
##
## PLACEHOLDER: Tek harita. Zemin dokuları tools/gen_ground.py ile üretilen
## geçici görsellerdir; son haritalarla birlikte değişecek.

const MODELS: Dictionary = {
	ArenaMap.Kind.ROCK: preload("res://assets/environment/env_rock_big_a.glb"),
	ArenaMap.Kind.TREE: preload("res://assets/environment/env_tree_oak_a.glb"),
	ArenaMap.Kind.HUT: preload("res://assets/environment/env_hut_crow_a.glb"),
	ArenaMap.Kind.CHEST: preload("res://assets/props/prop_chest_small.glb"),
	ArenaMap.Kind.PINE: preload("res://assets/environment/env_tree_pine_a.glb"),
	ArenaMap.Kind.THORN_TREE: preload("res://assets/environment/env_tree_thorn_a.glb"),
	ArenaMap.Kind.STUMP: preload("res://assets/environment/env_stump_a.glb"),
	ArenaMap.Kind.LOG: preload("res://assets/environment/env_log_fallen_a.glb"),
	# Ücretsiz (CC0) paketlerden; kaynaklar game/assets/LICENSES-CC0.md'de.
	ArenaMap.Kind.TENT: preload("res://assets/environment/env_tent_a.glb"),
	ArenaMap.Kind.PILLAR: preload("res://assets/environment/env_ruin_pillar_a.glb"),
	ArenaMap.Kind.PILLAR_BROKEN: preload("res://assets/environment/env_ruin_pillar_b.glb"),
	ArenaMap.Kind.BARREL: preload("res://assets/props/prop_barrel.glb"),
	ArenaMap.Kind.CRATE: preload("res://assets/props/prop_crate_a.glb"),
}
const FENCE: PackedScene = preload("res://assets/environment/env_fence_wood_a.glb")
const FENCE_BROKEN: PackedScene = preload("res://assets/environment/env_fence_broken_a.glb")
const BUSH: PackedScene = preload("res://assets/environment/env_bush_round_a.glb")
const ROCK_SMALL: PackedScene = preload("res://assets/environment/env_rock_small_a.glb")
const GRASS: PackedScene = preload("res://assets/environment/env_grass_tuft_a.glb")
const FLOWERS: PackedScene = preload("res://assets/environment/env_flowers_a.glb")
const MUSHROOMS: PackedScene = preload("res://assets/environment/env_mushroom_a.glb")

## Modeller yaklaşık 1 birim gelir (orman parçaları tam 1 birim boyunda, pivot
## tabanda). Kaya, kulübe ve sandık çarpışma yarıçapına göre; diğerleri
## sabit boyda (metre) ölçeklenir.
const SCALE_PER_RADIUS: Dictionary = {
	ArenaMap.Kind.ROCK: 1.5,
	ArenaMap.Kind.HUT: 1.9,
	ArenaMap.Kind.CHEST: 2.0,
}
const HEIGHT: Dictionary = {
	ArenaMap.Kind.TREE: 3.6,
	ArenaMap.Kind.PINE: 4.5,
	ArenaMap.Kind.THORN_TREE: 3.5,
	ArenaMap.Kind.STUMP: 0.75,
	ArenaMap.Kind.LOG: 1.0,
	ArenaMap.Kind.TENT: 1.8,
	ArenaMap.Kind.PILLAR: 2.6,
	ArenaMap.Kind.PILLAR_BROKEN: 2.0,
	ArenaMap.Kind.BARREL: 0.9,
	ArenaMap.Kind.CRATE: 0.8,
}
## Yürünebilir süsler: model, adet, boy aralığı (metre). Konumlar sabit bir
## formülden gelir; engellerin üstüne düşenler atlanır.
const DECOR: Array[Dictionary] = [
	{"model": GRASS, "count": 22, "min": 0.35, "max": 0.5},
	{"model": FLOWERS, "count": 10, "min": 0.3, "max": 0.4},
	{"model": MUSHROOMS, "count": 6, "min": 0.4, "max": 0.6},
	{"model": ROCK_SMALL, "count": 8, "min": 0.3, "max": 0.45},
	{"model": BUSH, "count": 8, "min": 0.8, "max": 1.1, "tint": Color(0.82, 0.86, 0.78)},
]
## Kulübenin önündeki kırık çit parçaları: x, z, dönüş (derece).
const BROKEN_FENCE: Array[Vector3] = [
	Vector3(-12.2, -6.8, 10.0), Vector3(-6.4, -12.6, 95.0), Vector3(-8.8, -7.6, 50.0),
]
const BROKEN_FENCE_HEIGHT: float = 1.0
## Kampın yürünebilir parçaları (CC0): model, x, z, dönüş (derece), boy (metre).
const CAMP_PROPS: Array[Dictionary] = [
	{"model": preload("res://assets/props/prop_campfire_stones.glb"), "x": -9.2, "z": 9.4, "turn": 0.0, "size": 0.16},
	{"model": preload("res://assets/props/prop_campfire_logs.glb"), "x": -9.2, "z": 9.4, "turn": 25.0, "size": 0.18},
	{"model": preload("res://assets/environment/env_log_stack_a.glb"), "x": -12.8, "z": 7.6, "turn": 80.0, "size": 0.7},
	{"model": preload("res://assets/props/prop_signpost_a.glb"), "x": -5.2, "z": 5.0, "turn": 35.0, "size": 1.4},
]
## Meşe yaprağı ve kaya yosunu gün ışığında fazla parlıyor; zeminle uyumlu
## olsun diye kısılır.
const TINT: Dictionary = {
	ArenaMap.Kind.TREE: Color(0.78, 0.82, 0.72),
	ArenaMap.Kind.PINE: Color(0.84, 0.88, 0.8),
	ArenaMap.Kind.ROCK: Color(0.78, 0.8, 0.74),
}
const FENCE_SCALE: float = 1.7
## Çit, karakterlerin yürüyebildiği sınırın bu kadar dışındadır (metre).
const FENCE_MARGIN: float = 0.7
const OUTER_TREE_COUNT: int = 24
## Ağaç tacının yatay yarıçapı, boyun oranı olarak (model ölçümünden).
const CANOPY_RADIUS: Dictionary = {
	ArenaMap.Kind.TREE: 0.55,
	ArenaMap.Kind.PINE: 0.45,
	ArenaMap.Kind.THORN_TREE: 0.5,
}
## Taç ile çit arasında bırakılan boşluk (metre).
const OUTER_TREE_GAP: float = 0.3
## Dış halkadaki ağaçlar bu sırayla döner (meşe ağırlıklı, arada çam ve diken).
const OUTER_TREE_KINDS: Array[int] = [
	ArenaMap.Kind.TREE, ArenaMap.Kind.PINE, ArenaMap.Kind.TREE, ArenaMap.Kind.PINE, ArenaMap.Kind.THORN_TREE,
]
const GROUND_SHADER: Shader = preload("res://assets/environment/ground/ground.gdshader")
const GROUND_GRASS: Texture2D = preload("res://assets/environment/ground/ground_grass.png")
const GROUND_PATH: Texture2D = preload("res://assets/environment/ground/ground_path.png")
const GROUND_MASK: Texture2D = preload("res://assets/environment/ground/ground_mask.png")
## Zemin karesinin kenarı (metre); kameranın görebildiği her yeri kaplar.
const GROUND_SIZE: float = 96.0


var _obstacles: Node3D
var _obstacles_revision: int = -1

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_build_ground()
	_build_obstacles()
	_build_fence()
	_build_decor()
	_build_outer_trees()


## Geçerli yerleşimin engelleri (av ya da düello). Yerleşim değişince eski
## engeller kaldırılıp yenileri kurulur.
func _build_obstacles() -> void:
	if _obstacles != null:
		_obstacles.queue_free()
	_obstacles = Node3D.new()
	_obstacles.name = "Obstacles"
	add_child(_obstacles)
	_obstacles_revision = ArenaMap.revision
	for obstacle in ArenaMap.current:
		var kind: int = obstacle["kind"]
		var size: float = HEIGHT.get(kind, 1.0)
		if SCALE_PER_RADIUS.has(kind):
			size = (obstacle["radius"] as float) * (SCALE_PER_RADIUS[kind] as float)
		_place(MODELS[kind], Vector3(obstacle["x"], 0.0, obstacle["z"]), obstacle["turn"], size,
			TINT.get(kind, Color.WHITE), _obstacles)


func _process(_delta: float) -> void:
	if _obstacles != null and _obstacles_revision != ArenaMap.revision:
		_build_obstacles()


## Çim, yol ve arena dışı gölgeyi tek bir düzlemde çizer (bkz. ground.gdshader).
func _build_ground() -> void:
	var material := ShaderMaterial.new()
	material.shader = GROUND_SHADER
	material.set_shader_parameter(&"grass_tex", GROUND_GRASS)
	material.set_shader_parameter(&"path_tex", GROUND_PATH)
	material.set_shader_parameter(&"mask_tex", GROUND_MASK)
	var plane := PlaneMesh.new()
	plane.size = Vector2(GROUND_SIZE, GROUND_SIZE)
	plane.material = material
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = plane
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)


func _place(model: PackedScene, at: Vector3, turn_deg: float, size: float, tint: Color = Color.WHITE,
		parent: Node = null) -> void:
	var node := model.instantiate() as Node3D
	node.transform = Transform3D(
		Basis(Vector3.UP, deg_to_rad(turn_deg)).scaled(Vector3.ONE * size), at)
	if tint != Color.WHITE:
		_tint_meshes(node, tint)
	(parent if parent != null else self).add_child(node)


## Modelin dokusunu koruyarak rengini `tint` ile çarpar.
func _tint_meshes(node: Node, tint: Color) -> void:
	for child in node.get_children():
		_tint_meshes(child, tint)
	var instance := node as MeshInstance3D
	if instance == null or instance.mesh == null:
		return
	for surface in instance.mesh.get_surface_count():
		instance.set_surface_override_material(surface, _tinted(instance.get_active_material(surface), tint))


func _tinted(material: Material, tint: Color) -> Material:
	var base := material as BaseMaterial3D
	if base == null:
		return material
	var copy := base.duplicate() as BaseMaterial3D
	copy.albedo_color = base.albedo_color * tint
	return copy


## Arenanın çevresini çitle çevirir. Tek model çok kez çizildiği için MultiMesh
## kullanılır (telefonda tek çizim çağrısı).
func _build_fence() -> void:
	var edge := Balance.ARENA_HALF_EXTENT + FENCE_MARGIN
	var per_side := ceili(edge * 2.0 / FENCE_SCALE)
	var step := edge * 2.0 / float(per_side)
	var transforms: Array[Transform3D] = []
	for i in per_side:
		var offset := -edge + step * (float(i) + 0.5)
		var along_x := Basis.IDENTITY.scaled(Vector3(step, FENCE_SCALE, FENCE_SCALE))
		var along_z := Basis(Vector3.UP, PI * 0.5) * along_x
		transforms.append(Transform3D(along_x, Vector3(offset, 0.0, -edge)))
		transforms.append(Transform3D(along_x, Vector3(offset, 0.0, edge)))
		transforms.append(Transform3D(along_z, Vector3(-edge, 0.0, offset)))
		transforms.append(Transform3D(along_z, Vector3(edge, 0.0, offset)))
	_add_multimesh(FENCE, transforms)


## Çitin dışına orman hissi veren ağaçlar. Konumlar sabit bir formülden gelir
## (rastgele değil); her cihazda aynı görünür.
func _build_outer_trees() -> void:
	var by_kind: Dictionary = {}
	for kind: int in OUTER_TREE_KINDS:
		by_kind[kind] = []
	var fence := Balance.ARENA_HALF_EXTENT + FENCE_MARGIN
	for i in OUTER_TREE_COUNT:
		var t := float(i) / float(OUTER_TREE_COUNT)
		var angle := t * TAU
		var kind: int = OUTER_TREE_KINDS[i % OUTER_TREE_KINDS.size()]
		var size: float = (HEIGHT[kind] as float) * (1.0 + 0.2 * sin(float(i) * 1.7))
		# Kare çevre üzerinde bir halka. Ağacın tacı çite değmesin diye gövde,
		# çitten en az taç yarıçapı + pay kadar dışarıda durur; sonra biraz
		# daha dışarı oynar (hep dışarı, asla içeri).
		var clearance: float = (CANOPY_RADIUS[kind] as float) * size + OUTER_TREE_GAP
		var push := clearance + 1.2 * (0.5 + 0.5 * sin(float(i) * 2.4))
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var stretch := 1.0 / maxf(absf(direction.x), absf(direction.z))
		var at := direction * stretch * (fence + push)
		# Kameranın önünü (ekranın altı, +Z) kapatmasınlar.
		if at.z > Balance.ARENA_HALF_EXTENT:
			continue
		(by_kind[kind] as Array).append(Transform3D(
			Basis(Vector3.UP, float(i) * 1.3).scaled(Vector3.ONE * size), at))
	for kind: int in by_kind:
		var transforms: Array[Transform3D] = []
		transforms.assign(by_kind[kind])
		if not transforms.is_empty():
			_add_multimesh(MODELS[kind], transforms, TINT.get(kind, Color.WHITE))


## Çim, çiçek, mantar, küçük taş ve çalılar. Her tür tek MultiMesh ile çizilir.
## Konumlar sabit bir formülden gelir (her cihazda aynı); engelin üstüne düşen
## ya da oyuncuların doğduğu ortaya çok yakın olan atlanır.
func _build_decor() -> void:
	var limit := Balance.ARENA_HALF_EXTENT - 0.6
	var seed := 0
	for entry in DECOR:
		var transforms: Array[Transform3D] = []
		var tries := 0
		while transforms.size() < (entry["count"] as int) and tries < 200:
			tries += 1
			seed += 1
			var at := Vector3(_hash(seed * 3 + 1) * 2.0 - 1.0, 0.0, _hash(seed * 3 + 2) * 2.0 - 1.0) * limit
			if at.length() < 3.5 or ArenaMap.is_blocked(at, 0.6):
				continue
			var t := _hash(seed * 3 + 3)
			var size: float = lerpf(entry["min"], entry["max"], t)
			transforms.append(Transform3D(Basis(Vector3.UP, t * TAU).scaled(Vector3.ONE * size), at))
		_add_multimesh(entry["model"], transforms, entry.get("tint", Color.WHITE))
	for piece in BROKEN_FENCE:
		_place(FENCE_BROKEN, Vector3(piece.x, 0.0, piece.y), piece.z, BROKEN_FENCE_HEIGHT)
	for prop in CAMP_PROPS:
		_place(prop["model"], Vector3(prop["x"], 0.0, prop["z"]), prop["turn"], prop["size"])


## 0 ile 1 arasında, girdiye göre hep aynı çıkan sayı.
static func _hash(n: int) -> float:
	var x := sin(float(n) * 12.9898) * 43758.5453
	return x - floorf(x)


func _add_multimesh(model: PackedScene, transforms: Array[Transform3D], tint: Color = Color.WHITE) -> void:
	var source := model.instantiate()
	var mesh_node := _find_mesh(source)
	if mesh_node == null:
		source.free()
		return
	# Modelin kendi içindeki dönüşümü koru.
	var local := Transform3D.IDENTITY
	var walker: Node = mesh_node
	while walker != source and walker is Node3D:
		local = (walker as Node3D).transform * local
		walker = walker.get_parent()
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh_node.mesh
	multimesh.instance_count = transforms.size()
	for i in transforms.size():
		multimesh.set_instance_transform(i, transforms[i] * local)
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	if tint != Color.WHITE and mesh_node.mesh.get_surface_count() == 1:
		instance.material_override = _tinted(mesh_node.get_active_material(0), tint)
	add_child(instance)
	source.free()


func _find_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for child in node.get_children():
		var found := _find_mesh(child)
		if found != null:
			return found
	return null
