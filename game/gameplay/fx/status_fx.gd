class_name StatusFx
extends Node3D
## Düşmanın üstündeki görsel durum: ayağının altındaki halka, yanarken yükselen
## alevler, üşürken buz parıltısı ve modelin rengi (vurulunca beyaz parlama,
## üşürken buz mavisi, yanarken turuncu). Yalnızca görseldir; eşitlenen
## `status_flags` değerini okur. Ekransız süreçte kurulmaz.

const BURN: Color = Color(1.0, 0.5, 0.12)
const CHILL: Color = Color(0.6, 0.9, 1.0)
## Vurulunca modelin beyaz parlaması bu kadar sürer.
const FLASH_SECONDS: float = 0.12
const CHILL_TINT: Color = Color(0.55, 0.85, 1.0, 0.38)
const BURN_TINT: Color = Color(1.0, 0.45, 0.1, 0.22)

var enemy: Enemy

var _ring: MeshInstance3D
var _mat: StandardMaterial3D
var _flames: CPUParticles3D
var _frost: CPUParticles3D
## Modelin üstüne çizilen renk katmanı (material_overlay). Yalnızca renk
## gerektiğinde takılır; boşta ek çizim maliyeti yoktur.
var _overlay: StandardMaterial3D
var _meshes: Array[MeshInstance3D] = []
var _overlay_on: bool = false
var _flash_left: float = 0.0
var _flash_strength: float = 1.0
var _reduced: bool = false


func _ready() -> void:
	name = "StatusFx"
	var r := enemy.radius()
	_ring = GroundFx.node(GroundFx.ring(r + 0.05, r + 0.28, Color.WHITE, 0.0, 360.0, 3), 0.05)
	_mat = _ring.mesh.surface_get_material(0) as StandardMaterial3D
	_ring.visible = false
	add_child(_ring)

	_overlay = StandardMaterial3D.new()
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_overlay.albedo_color = Color.TRANSPARENT
	_build_particles()


## Vuruş anında model bir an beyaza parlar. `strength` 0..1.
func flash(strength: float = 1.0) -> void:
	_flash_left = FLASH_SECONDS
	_flash_strength = strength


func _build_particles() -> void:
	_reduced = LocalProfile.reduce_effects
	for p in [_flames, _frost]:
		if p != null:
			p.queue_free()
	var r := enemy.radius()
	# Alevler: gövdenin çevresinden yükselen turuncu dilcikler.
	_flames = FxKit.emitter(10, 0.6, [Color(1.0, 0.95, 0.55), Color(1.0, 0.55, 0.12), Color(0.85, 0.18, 0.05)], 0.32 + r * 0.2, true, false)
	_flames.direction = Vector3.UP
	_flames.spread = 12.0
	_flames.gravity = Vector3(0.0, 1.5, 0.0)
	_flames.initial_velocity_min = 0.6
	_flames.initial_velocity_max = 1.4
	_flames.scale_amount_min = 0.6
	_flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_flames.emission_ring_axis = Vector3.UP
	_flames.emission_ring_radius = r * 0.8
	_flames.emission_ring_inner_radius = r * 0.2
	_flames.emission_ring_height = r * 1.2
	_flames.position = Vector3(0.0, r * 0.8, 0.0)
	add_child(_flames)
	# Buz: gövdenin çevresinde yavaşça süzülen parıltılar.
	_frost = FxKit.emitter(7, 0.9, [Color(1, 1, 1), Color(0.7, 0.93, 1.0), Color(0.45, 0.78, 1.0)], 0.2 + r * 0.1, true, false)
	_frost.direction = Vector3.DOWN
	_frost.spread = 30.0
	_frost.gravity = Vector3(0.0, -0.6, 0.0)
	_frost.initial_velocity_min = 0.1
	_frost.initial_velocity_max = 0.4
	_frost.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_frost.emission_sphere_radius = r * 1.1
	_frost.position = Vector3(0.0, r * 1.3, 0.0)
	add_child(_frost)


func _process(delta: float) -> void:
	if _reduced != LocalProfile.reduce_effects:
		_build_particles()
	var flags := enemy.status_flags if enemy.is_targetable() else 0
	var burning := flags & Element.FLAG_BURNING != 0
	var chilled := flags & Element.FLAG_CHILLED != 0
	_flames.emitting = burning
	_frost.emitting = chilled
	_update_tint(delta, burning, chilled)

	_ring.visible = flags != 0
	if not _ring.visible:
		return
	var now := float(Time.get_ticks_msec()) * 0.001
	var color := BURN if burning else CHILL
	if burning and chilled:
		# İkisi birden: renkler sırayla yanıp söner.
		color = BURN if int(now * 3.0) % 2 == 0 else CHILL
	var flicker := 0.75 + 0.25 * sin(now * (18.0 if burning else 5.0))
	_mat.albedo_color = Color(color, 0.85 * flicker)


func _update_tint(delta: float, burning: bool, chilled: bool) -> void:
	var tint := Color.TRANSPARENT
	if chilled:
		tint = CHILL_TINT
	elif burning:
		var flicker := 0.7 + 0.3 * sin(float(Time.get_ticks_msec()) * 0.02)
		tint = Color(BURN_TINT, BURN_TINT.a * flicker)
	if _flash_left > 0.0:
		_flash_left -= delta
		var t := clampf(_flash_left / FLASH_SECONDS, 0.0, 1.0)
		var alpha := 0.75 * _flash_strength * t
		if LocalProfile.reduce_effects:
			alpha *= 0.5
		tint = tint.lerp(Color(1.0, 1.0, 1.0, maxf(alpha, tint.a)), t)
	if not enemy.is_targetable():
		tint = Color.TRANSPARENT
	_overlay.albedo_color = tint
	_set_overlay(tint.a > 0.01)


func _set_overlay(on: bool) -> void:
	if on == _overlay_on:
		return
	_overlay_on = on
	if on:
		_collect_meshes()
	for mesh in _meshes:
		if is_instance_valid(mesh):
			mesh.material_overlay = _overlay if on else null


## Düşman modelinin gölgeli ağları. Uyarı alanları, halkalar gibi ışıksız
## (unshaded) yardımcı ağlar renklenmez.
func _collect_meshes() -> void:
	_meshes.clear()
	var root := enemy.get_node_or_null(^"Visual")
	if root == null:
		root = enemy.get_node_or_null(^"Body")
	if root == null:
		return
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null or _is_helper(mesh):
			continue
		_meshes.append(mesh)


func _is_helper(mesh: MeshInstance3D) -> bool:
	var mat := mesh.get_active_material(0) as BaseMaterial3D
	return mat != null and mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
