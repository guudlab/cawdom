class_name RenderWarmup
extends Node3D
## Oyuna girerken ekranda henüz hiç çizilmemiş şeyleri birkaç kare boyunca
## zeminin altında, görünmeden çizer.
##
## Neden: gl_compatibility çizicisi bir malzemenin gölgelendiricisini (shader)
## ilk çizildiği anda derler. Düşmanlar havuzda gizli beklediği için bu derleme
## dalga başında, ilk elit ışığında ya da boss geldiğinde olur ve oyun bir an
## donar. Burada hepsi oyunun başında, ekran açılırken bir kerede derlenir.
##
## Yalnızca görseldir; sunucu durumuna dokunmaz. Kopyalar kamera merkezinin
## altına, opak zeminin arkasına konur: kamera onları çizer ama derinlik testi
## gizler. FRAMES kare sonra kendini siler.

const FRAMES: int = 4
## Kopyaların zeminin ne kadar altına konacağı (metre).
const DEPTH: float = 1.6

var _left: int = FRAMES


## Sahnedeki düşman görünümlerini, gizli efekt ağlarını ve patlama türlerini
## `camera`nın baktığı yerin altında bir kez çizdirir. Ekransız süreçte bir şey yapmaz.
static func run(world: Node, camera: Camera3D) -> RenderWarmup:
	if DisplayServer.get_name() == "headless" or world == null or camera == null:
		return null
	var warmup := RenderWarmup.new()
	warmup.name = "RenderWarmup"
	world.add_child(warmup)
	warmup.global_position = _focus(camera) + Vector3.DOWN * DEPTH
	warmup._fill(world)
	return warmup


func _process(_delta: float) -> void:
	_left -= 1
	if _left <= 0:
		queue_free()


func _fill(world: Node) -> void:
	var count := 0
	# 1) Her düşman türünün görünümü (iskeletli model + doku kaplaması).
	var seen_kinds: Dictionary[String, bool] = {}
	for enemy: Node in world.get_tree().get_nodes_in_group(&"enemies"):
		var visual := enemy.get_node_or_null(^"Visual") as Node3D
		var kind := (enemy.scene_file_path if enemy.scene_file_path != "" else str(enemy.get_script()))
		if visual == null or seen_kinds.has(kind):
			continue
		seen_kinds[kind] = true
		var copy := visual.duplicate(0) as Node3D
		_show_all(copy)
		copy.transform = Transform3D.IDENTITY
		add_child(copy)
		count += 1
	# 2) Gizli bekleyen düz ağlar (silah izleri, uyarı alanları, mermiler).
	var seen_looks: Dictionary[String, bool] = {}
	for node: Node in world.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null or mesh_node.is_visible_in_tree() or mesh_node.skin != null:
			continue
		var key := _look_key(mesh_node)
		if seen_looks.has(key):
			continue
		seen_looks[key] = true
		var copy := MeshInstance3D.new()
		copy.mesh = mesh_node.mesh
		copy.material_override = mesh_node.material_override
		for i in mesh_node.get_surface_override_material_count():
			copy.set_surface_override_material(i, mesh_node.get_surface_override_material(i))
		copy.cast_shadow = mesh_node.cast_shadow
		copy.transparency = mesh_node.transparency
		add_child(copy)
		count += 1
	# 3) Her patlama türünün bir kopyası (parçacık malzemeleri).
	if FxBursts.current != null:
		for p: Node in FxBursts.current.get_children():
			if p is CPUParticles3D and not seen_looks.has(_look_key(p as GeometryInstance3D)):
				seen_looks[_look_key(p as GeometryInstance3D)] = true
				var burst := p.duplicate(0) as CPUParticles3D
				burst.transform = Transform3D.IDENTITY
				add_child(burst)
				burst.restart()
				count += 1
	# 4) Nokta ışığı: elit parıltısı ve ateş topu ışıklarının çizim yolu.
	var light := OmniLight3D.new()
	light.omni_range = DEPTH + 1.0
	light.light_energy = 0.01
	add_child(light)
	print("[ısınma] %d görünüm önceden çizildi" % count)


static func _show_all(node: Node) -> void:
	if node is Node3D:
		(node as Node3D).visible = true
	for child: Node in node.get_children():
		_show_all(child)


static func _look_key(node: GeometryInstance3D) -> String:
	var parts: Array[String] = [node.get_class(), str(node.material_override)]
	var mesh: Mesh = null
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		mesh = mesh_node.mesh
		for i in mesh_node.get_surface_override_material_count():
			parts.append(str(mesh_node.get_surface_override_material(i)))
	elif node is CPUParticles3D:
		mesh = (node as CPUParticles3D).mesh
	# Derlenen şey malzeme + köşe biçimidir; aynı biçimli iki ayrı ağ tek sayılır.
	if mesh != null:
		for i in mesh.get_surface_count():
			parts.append(str(mesh.surface_get_material(i)))
			if mesh is ArrayMesh:
				parts.append(str((mesh as ArrayMesh).surface_get_format(i)))
			else:
				parts.append(mesh.get_class())
	return "|".join(parts)


## Kameranın ekran ortasından baktığı zemin noktası (y = 0 düzlemi).
static func _focus(camera: Camera3D) -> Vector3:
	var origin := camera.global_position
	var forward := -camera.global_basis.z
	if forward.y > -0.05:
		return Vector3(origin.x, 0.0, origin.z)
	var t := -origin.y / forward.y
	return origin + forward * t
