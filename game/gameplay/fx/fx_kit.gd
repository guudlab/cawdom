class_name FxKit
extends RefCounted
## Parçacık efektlerinin ortak parçaları: yumuşak nokta dokusu, parçacık
## malzemesi ve "Efektleri azalt" ayarına göre parçacık çarpanı.
##
## Telefonda 30 FPS hedefi için efektler CPUParticles3D ile, az sayıda ve
## kısa ömürlü parçacıkla kurulur; her biri tek çizim çağrısıdır.

## "Efektleri azalt" açıkken parçacık sayısı bu oranla çarpılır.
const REDUCED_RATIO: float = 0.4

static var _dot: Texture2D
static var _materials: Dictionary[int, StandardMaterial3D] = {}


## Ortası dolu, kenarı saydam yuvarlak doku (parçacıkların şekli).
static func dot() -> Texture2D:
	if _dot == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		gradient.add_point(0.45, Color(1.0, 1.0, 1.0, 0.85))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		texture.width = 64
		texture.height = 64
		_dot = texture
	return _dot


## Kameraya dönük, ışıktan etkilenmeyen parçacık malzemesi. `additive` parlayan
## (kıvılcım, ateş), değilse örten (duman, toz) görünüm verir. Malzemeler
## paylaşılır; renk parçacığın köşe renginden gelir.
static func particle_material(additive: bool) -> StandardMaterial3D:
	var key := 1 if additive else 0
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = dot()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 8
	_materials[key] = mat
	return mat


## Ayara göre gerçek parçacık sayısı (en az 1).
static func amount(full: int) -> int:
	if LocalProfile.reduce_effects:
		return maxi(1, roundi(float(full) * REDUCED_RATIO))
	return full


## Baştan sona doğru küçülen boy eğrisi (önce hafifçe büyür).
static func pop_curve() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.6))
	curve.add_point(Vector2(0.2, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	return curve


## Renkler sırayla geçen, sonunda saydamlaşan renk geçişi.
static func ramp(colors: Array[Color]) -> Gradient:
	var gradient := Gradient.new()
	var last := colors.size() - 1
	gradient.set_color(0, colors[0])
	gradient.set_color(1, Color(colors[last], 0.0))
	gradient.set_offset(1, 1.0)
	for i in range(1, last + 1):
		gradient.add_point(float(i) / float(last + 1), colors[i])
	return gradient


## Tek seferlik ya da sürekli bir parçacık yayıcısı. Dünya koordinatında
## yayar: yayıcı hareket etse de çıkan parçacıklar yerinde kalır.
static func emitter(
	count: int,
	lifetime: float,
	colors: Array[Color],
	size: float,
	additive: bool,
	one_shot: bool = true
) -> CPUParticles3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = particle_material(additive)
	var p := CPUParticles3D.new()
	p.mesh = quad
	p.amount = amount(count)
	p.lifetime = lifetime
	p.one_shot = one_shot
	p.explosiveness = 1.0 if one_shot else 0.0
	p.emitting = false
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.scale_amount_curve = pop_curve()
	p.color_ramp = ramp(colors)
	return p
