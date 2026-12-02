class_name MapScenery
extends Node3D
## Haritanın görseli. Engelleri ArenaMap'teki listeden kurar; böylece görünen
## kaya ile çarpılan kaya hep aynı yerdedir. Çit ve dış ağaçlar yalnızca süstür.
## Oyun kuralı içermez; ekransız (headless) sunucuda hiçbir şey kurmaz.
##
## PLACEHOLDER: Tek harita ve düz çim zemin. Zemin dokusu, ışık ve efekt cilası
## içerik fazında gelecek.

const MODELS: Dictionary = {
	ArenaMap.Kind.ROCK: preload("res://assets/environment/env_rock_mossy_a.glb"),
	ArenaMap.Kind.TREE: preload("res://assets/environment/env_tree_round_a.glb"),
	ArenaMap.Kind.HUT: preload("res://assets/environment/env_hut_crow_a.glb"),
	ArenaMap.Kind.CHEST: preload("res://assets/props/prop_chest_small.glb"),
}
const FENCE: PackedScene = preload("res://assets/environment/env_fence_wood_a.glb")

## Modeller yaklaşık 1 birim gelir. Kaya, kulübe ve sandık çarpışma yarıçapına
## göre; ağaç (yarıçap yalnızca gövdedir) sabit boyda ölçeklenir.
const SCALE_PER_RADIUS: Dictionary = {
	ArenaMap.Kind.ROCK: 2.2,
	ArenaMap.Kind.HUT: 1.9,
	ArenaMap.Kind.CHEST: 2.0,
}
const TREE_SCALE: float = 4.0
const FENCE_SCALE: float = 1.7
## Çit, karakterlerin yürüyebildiği sınırın bu kadar dışındadır (metre).
const FENCE_MARGIN: float = 0.7
const OUTER_TREE_COUNT: int = 26


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for obstacle in ArenaMap.OBSTACLES:
		var kind: int = obstacle["kind"]
		var size := TREE_SCALE
		if SCALE_PER_RADIUS.has(kind):
			size = (obstacle["radius"] as float) * (SCALE_PER_RADIUS[kind] as float)
		_place(MODELS[kind], Vector3(obstacle["x"], 0.0, obstacle["z"]), obstacle["turn"], size)
	_build_fence()
	_build_outer_trees()


func _place(model: PackedScene, at: Vector3, turn_deg: float, size: float) -> void:
	var node := model.instantiate() as Node3D
	node.transform = Transform3D(
		Basis(Vector3.UP, deg_to_rad(turn_deg)).scaled(Vector3.ONE * size), at)
	add_child(node)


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
	var transforms: Array[Transform3D] = []
	var edge := Balance.ARENA_HALF_EXTENT + 3.0
	for i in OUTER_TREE_COUNT:
		var t := float(i) / float(OUTER_TREE_COUNT)
		var angle := t * TAU
		# Kare çevre üzerinde, hafifçe içeri dışarı oynayan bir halka.
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var stretch := 1.0 / maxf(absf(direction.x), absf(direction.z))
		var wobble := 1.0 + 0.12 * sin(float(i) * 2.4)
		var at := direction * edge * stretch * wobble
		# Kameranın önünü (ekranın altı, +Z) kapatmasınlar.
		if at.z > Balance.ARENA_HALF_EXTENT:
			continue
		var size := TREE_SCALE * (1.0 + 0.25 * sin(float(i) * 1.7))
		transforms.append(Transform3D(
			Basis(Vector3.UP, float(i) * 1.3).scaled(Vector3.ONE * size), at))
	_add_multimesh(MODELS[ArenaMap.Kind.TREE], transforms)


func _add_multimesh(model: PackedScene, transforms: Array[Transform3D]) -> void:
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
