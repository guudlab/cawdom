class_name GroundFx
extends RefCounted
## Yere yatık, ışıktan etkilenmeyen yarı saydam şekiller (halka, daire, dilim).
## Oyuncu halkaları, saldırı uyarı alanları ve yetenek efektleri bunlardan kurulur.
## Yalnızca görseldir.

const STEPS: int = 48


static func material(color: Color, priority: int = 0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	mat.render_priority = priority
	return mat


static func node(mesh: Mesh, height: float = 0.04) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.position = Vector3(0.0, height, 0.0)
	return instance


## İç ve dış yarıçap arasında halka. `from_deg`/`to_deg` verilirse yay olur
## (0 derece -Z yönü, saat yönünde artar).
static func ring(
	inner: float,
	outer: float,
	color: Color,
	from_deg: float = 0.0,
	to_deg: float = 360.0,
	priority: int = 0
) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var span := to_deg - from_deg
	var steps := maxi(4, ceili(float(STEPS) * absf(span) / 360.0))
	for i in steps:
		var a := deg_to_rad(from_deg + span * float(i) / float(steps))
		var b := deg_to_rad(from_deg + span * float(i + 1) / float(steps))
		var a_dir := Vector3(sin(a), 0.0, -cos(a))
		var b_dir := Vector3(sin(b), 0.0, -cos(b))
		vertices.append(a_dir * inner)
		vertices.append(a_dir * outer)
		vertices.append(b_dir * outer)
		vertices.append(a_dir * inner)
		vertices.append(b_dir * outer)
		vertices.append(b_dir * inner)
	return _mesh(vertices, color, priority)


static func disc(radius: float, color: Color, priority: int = 0) -> ArrayMesh:
	return sector(radius, 180.0, color, priority)


## Tepe noktası merkezde, -Z yönüne açılan daire dilimi.
static func sector(radius: float, half_angle_deg: float, color: Color, priority: int = 0) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var steps := maxi(6, ceili(float(STEPS) * half_angle_deg / 180.0))
	for i in steps:
		var a := deg_to_rad(lerpf(-half_angle_deg, half_angle_deg, float(i) / float(steps)))
		var b := deg_to_rad(lerpf(-half_angle_deg, half_angle_deg, float(i + 1) / float(steps)))
		vertices.append(Vector3.ZERO)
		vertices.append(Vector3(sin(a), 0.0, -cos(a)) * radius)
		vertices.append(Vector3(sin(b), 0.0, -cos(b)) * radius)
	return _mesh(vertices, color, priority)


## Dilimin çevre çizgisi: dış yay ve (tam daire değilse) iki kenar.
static func sector_outline(
	radius: float,
	half_angle_deg: float,
	width: float,
	color: Color,
	priority: int = 0
) -> ArrayMesh:
	var mesh := ring(radius - width, radius, color, -half_angle_deg, half_angle_deg, priority)
	if half_angle_deg >= 179.9:
		return mesh
	var vertices := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		var angle := deg_to_rad(half_angle_deg * side)
		var along := Vector3(sin(angle), 0.0, -cos(angle))
		var across := Vector3(-along.z, 0.0, along.x) * (-side * width)
		vertices.append(Vector3.ZERO)
		vertices.append(along * radius)
		vertices.append(along * radius + across)
		vertices.append(Vector3.ZERO)
		vertices.append(along * radius + across)
		vertices.append(across)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(1, mesh.surface_get_material(0))
	return mesh


## Kahramandan -Z yönüne uzanan dikdörtgen şerit (okun yolu).
static func strip(length: float, half_width: float, color: Color, priority: int = 0) -> ArrayMesh:
	var vertices := PackedVector3Array([
		Vector3(-half_width, 0.0, 0.0), Vector3(half_width, 0.0, 0.0), Vector3(half_width, 0.0, -length),
		Vector3(-half_width, 0.0, 0.0), Vector3(half_width, 0.0, -length), Vector3(-half_width, 0.0, -length),
	])
	return _mesh(vertices, color, priority)


## Şeridin çevre çizgisi: iki uzun kenar ve uç.
static func strip_outline(length: float, half_width: float, width: float, color: Color, priority: int = 0) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var quads: Array[Rect2] = [
		Rect2(-half_width, -length, width, length),
		Rect2(half_width - width, -length, width, length),
		Rect2(-half_width, -length, half_width * 2.0, width),
	]
	for quad in quads:
		var a := Vector3(quad.position.x, 0.0, quad.position.y)
		var b := Vector3(quad.end.x, 0.0, quad.position.y)
		var c := Vector3(quad.end.x, 0.0, quad.end.y)
		var d := Vector3(quad.position.x, 0.0, quad.end.y)
		vertices.append_array(PackedVector3Array([a, b, c, a, c, d]))
	return _mesh(vertices, color, priority)


static func _mesh(vertices: PackedVector3Array, color: Color, priority: int) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material(color, priority))
	return mesh
