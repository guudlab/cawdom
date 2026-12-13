class_name RuleProps
extends RefCounted
## Bölüm kuralı nesnelerinin (yuva, totem, fener) görsel yardımcıları: modeli
## istenen yüksekliğe ölçekleyip zemine oturtur, renk tonu verir; ışık ve
## parlayan küre ekler. Yalnızca görseldir.


## `path` modelini `height` metre yüksekliğinde, tabanı yerde ve `turn` derece
## dönük kurar. `tint` beyaz değilse modelin renkleri onunla çarpılır.
static func model(path: String, height: float, turn: float = 0.0, tint: Color = Color.WHITE) -> Node3D:
	var scene := load(path) as PackedScene
	if scene == null:
		return Node3D.new()
	var node := scene.instantiate() as Node3D
	var box := bounds(node, Transform3D.IDENTITY)
	var size := height / maxf(box.size.y, 0.01)
	node.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(turn)).scaled(Vector3.ONE * size),
		Vector3(0.0, -box.position.y * size, 0.0))
	if tint != Color.WHITE:
		tint_all(node, tint)
	return node


## Modelin bütün yüzeylerinin rengini `tint` ile çarpar (malzemeler kopyalanır).
static func tint_all(node: Node, tint: Color) -> void:
	for item in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := item as MeshInstance3D
		for surface in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(surface) as BaseMaterial3D
			if source == null:
				continue
			var mat := source.duplicate() as BaseMaterial3D
			mat.albedo_color = mat.albedo_color * tint
			mesh.set_surface_override_material(surface, mat)


## Düğümün (ve çocuklarının) yerel sınır kutusu.
static func bounds(node: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	if node is Node3D:
		xf = xf * (node as Node3D).transform
	if node is MeshInstance3D:
		out = xf * (node as MeshInstance3D).get_aabb()
		first = false
	for child in node.get_children():
		var sub := bounds(child, xf)
		if sub.size == Vector3.ZERO:
			continue
		out = sub if first else out.merge(sub)
		first = false
	return out


static func light(color: Color, reach: float, energy: float = 1.6) -> OmniLight3D:
	var glow := OmniLight3D.new()
	glow.light_color = color
	glow.light_energy = energy
	glow.omni_range = reach
	glow.shadow_enabled = false
	return glow


## Işıktan etkilenmeyen parlak küre (kıvılcım, spor, alev).
static func orb(radius: float, color: Color) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 12
	ball.rings = 6
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ball.material = mat
	var node := MeshInstance3D.new()
	node.mesh = ball
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
