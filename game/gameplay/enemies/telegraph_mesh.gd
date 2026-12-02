class_name TelegraphMesh
extends RefCounted
## Düşman saldırılarının yerdeki uyarı alanlarını (telegraph) arketipin
## sayılarından üretir. Böylece ekranda görünen kırmızı alan, sunucunun hasar
## verdiği alanla her zaman aynıdır.

const COLOR: Color = Color(1.0, 0.15, 0.1, 0.45)
const ARC_STEPS: int = 16


static func material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = COLOR
	return mat


## Arketipin vuruş alanına uyan görsel düğüm. Yay, düşmanın `Visual` düğümünün
## altına (ileri: -Z) eklenmelidir; daire `top_level` olur ve nişan noktasına konur.
static func build(stats: EnemyStats) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	if stats.shape == EnemyStats.Shape.CIRCLE:
		var disc := CylinderMesh.new()
		disc.top_radius = stats.strike_range
		disc.bottom_radius = stats.strike_range
		disc.height = 0.04
		disc.material = material()
		node.mesh = disc
		node.top_level = true
	else:
		node.mesh = sector(stats.strike_range, stats.strike_half_angle_deg)
		node.position = Vector3(0.0, 0.04, 0.0)
	return node


## Yerde duran daire dilimi; tepe noktası merkezde, -Z yönüne açılır.
static func sector(strike_range: float, half_angle_deg: float) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var half := deg_to_rad(half_angle_deg)
	for i in ARC_STEPS:
		var a := lerpf(-half, half, float(i) / float(ARC_STEPS))
		var b := lerpf(-half, half, float(i + 1) / float(ARC_STEPS))
		vertices.append(Vector3.ZERO)
		vertices.append(Vector3(sin(a) * strike_range, 0.0, -cos(a) * strike_range))
		vertices.append(Vector3(sin(b) * strike_range, 0.0, -cos(b) * strike_range))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material())
	return mesh
