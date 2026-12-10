class_name CostumeLook
extends RefCounted
## Kostümün görünüşü. PLACEHOLDER: kostüm şimdilik kahraman modelinin ve
## portresinin renk değişimidir (ton döndürme, doygunluk, parlaklık; bkz.
## data/costumes.json "look"). Gerçek kostüm parçaları (şapka, pelerin) CC0
## modellerle sonra gelecek.

const _HSV_FN := """
vec3 costume_shift(vec3 c, float h_deg, float s_mul, float v_mul) {
	float a = radians(h_deg);
	float co = cos(a);
	float si = sin(a);
	mat3 m = mat3(
		vec3(0.213 + co * 0.787 - si * 0.213, 0.213 - co * 0.213 + si * 0.143, 0.213 - co * 0.213 - si * 0.787),
		vec3(0.715 - co * 0.715 - si * 0.715, 0.715 + co * 0.285 + si * 0.140, 0.715 - co * 0.715 + si * 0.715),
		vec3(0.072 - co * 0.072 + si * 0.928, 0.072 - co * 0.072 - si * 0.283, 0.072 + co * 0.928 + si * 0.072));
	c = clamp(m * c, 0.0, 1.0);
	float l = dot(c, vec3(0.213, 0.715, 0.072));
	c = mix(vec3(l), c, s_mul);
	return clamp(c * v_mul, 0.0, 1.0);
}
"""

const _CANVAS_CODE := "shader_type canvas_item;\nuniform float hue = 0.0;\nuniform float sat = 1.0;\nuniform float val = 1.0;\n" \
	+ _HSV_FN + "void fragment() {\n\tvec4 t = texture(TEXTURE, UV) * COLOR;\n\tCOLOR = vec4(costume_shift(t.rgb, hue, sat, val), t.a);\n}\n"

const _SPATIAL_CODE := "shader_type spatial;\nuniform sampler2D albedo_tex : source_color, filter_linear_mipmap;\nuniform vec4 albedo_color : source_color = vec4(1.0);\nuniform float hue = 0.0;\nuniform float sat = 1.0;\nuniform float val = 1.0;\nuniform float rough = 0.9;\n" \
	+ _HSV_FN + "void fragment() {\n\tvec4 t = texture(albedo_tex, UV) * albedo_color;\n\tALBEDO = costume_shift(t.rgb, hue, sat, val);\n\tROUGHNESS = rough;\n}\n"

static var _canvas_shader: Shader
static var _spatial_shader: Shader


## Portre gölgelendiricisi (açılışta önceden derlensin diye, bkz. BootWarmup).
static func canvas_shader() -> Shader:
	return ShaderBank.of(_CANVAS_CODE)


## Kostüm 3B gölgelendiricisi (bkz. BootWarmup).
static func spatial_shader() -> Shader:
	return ShaderBank.of(_SPATIAL_CODE)


## Portre (TextureRect) için malzeme; klasik görünüşte null.
static func portrait_material(costume_id: String) -> ShaderMaterial:
	if costume_id == "":
		return null
	if _canvas_shader == null:
		_canvas_shader = ShaderBank.of(_CANVAS_CODE)
	var material := ShaderMaterial.new()
	material.shader = _canvas_shader
	_set_look(material, CostumeRules.look(costume_id))
	return material


## 3B kahraman modeline kostümü uygular ("" klasik görünüşe döner).
static func apply(model: Node, costume_id: String) -> void:
	var look := CostumeRules.look(costume_id)
	for mesh in _meshes(model):
		for surface in mesh.get_surface_override_material_count():
			if costume_id == "":
				mesh.set_surface_override_material(surface, null)
				continue
			var base := mesh.mesh.surface_get_material(surface) as BaseMaterial3D
			if base == null:
				continue
			if _spatial_shader == null:
				_spatial_shader = ShaderBank.of(_SPATIAL_CODE)
			var material := ShaderMaterial.new()
			material.shader = _spatial_shader
			material.set_shader_parameter("albedo_tex", base.albedo_texture)
			material.set_shader_parameter("albedo_color", base.albedo_color)
			material.set_shader_parameter("rough", base.roughness)
			_set_look(material, look)
			mesh.set_surface_override_material(surface, material)


static func _set_look(material: ShaderMaterial, look: Dictionary) -> void:
	material.set_shader_parameter("hue", float(look["hue"]))
	material.set_shader_parameter("sat", float(look["saturation"]))
	material.set_shader_parameter("val", float(look["value"]))


static func _meshes(node: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		result.append(node)
	for child in node.get_children():
		result.append_array(_meshes(child))
	return result
