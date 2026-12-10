class_name CampStage
extends SubViewportContainer
## İlk açılış (giriş) ekranının arkasındaki 3B sahne: gece karga kampı
## (Kaan'ın seçimi, 2026-12-10: "B · Kamp Ateşi"). Karanlıkta ateş tutuşur ve
## başındaki üç kahramanı aydınlatır; kargalar tüner, biri kampın üstünde
## döner, ateş böcekleri uçuşur, kamera yavaşça yaklaşır.
##
## Oyunun kendi modellerinden kurulur (kahramanlar, kulübe, çadır, ağaçlar,
## kamp ateşi). Yalnızca görseldir. Ekransız süreçte hiçbir şey kurmaz.

const ENV: String = "res://assets/environment/"
const PROPS: String = "res://assets/props/"
## Kamera: uzaktan ve yukarıdan başlar, kampın önüne iner.
const CAMERA_FOV: float = 34.0
const CAMERA_START: Vector3 = Vector3(0.0, 4.6, 13.5)
const CAMERA_HOME: Vector3 = Vector3(0.1, 2.0, 6.7)
const CAMERA_TARGET: Vector3 = Vector3(0.0, 1.2, -0.6)
const CAMERA_SECONDS: float = 4.2
## Ateş: tutuşma anı (sahne başladıktan sonra, sn) ve ışığın gücü.
const IGNITE_AT: float = 0.9
const FIRE_ENERGY: float = 4.6
const FIRE_COLOR: Color = Color("ff9a3d")
## Kahramanlar (HeroCatalog sırası), yerleri, dönüşleri (derece) ve boyları.
const HEROES: Array = [
	[0, Vector3(-2.25, 0.0, 0.0), 42.0, 1.2],
	[2, Vector3(-0.95, 0.0, -1.75), 16.0, 1.15],
	[1, Vector3(1.95, 0.0, -0.7), -40.0, 1.15],
]
## Çevre: [model, yer, dönüş, yükseklik].
const SCENERY: Array = [
	[PROPS + "prop_campfire_stones.glb", Vector3(0.0, 0.0, 0.0), 0.0, 0.3],
	[PROPS + "prop_campfire_logs.glb", Vector3(0.0, 0.02, 0.0), 25.0, 0.42],
	[ENV + "env_hut_crow_a.glb", Vector3(-6.2, 0.0, -6.4), 28.0, 6.0],
	[ENV + "env_tent_a.glb", Vector3(5.6, 0.0, -4.6), -32.0, 2.9],
	[ENV + "env_log_fallen_a.glb", Vector3(1.2, 0.0, 1.75), 100.0, 0.55],
	[ENV + "env_log_stack_a.glb", Vector3(3.9, 0.0, 0.6), -24.0, 1.0],
	[PROPS + "prop_chest_small.glb", Vector3(3.0, 0.0, -2.7), -150.0, 0.8],
	[PROPS + "prop_signpost_a.glb", Vector3(-4.6, 0.0, -1.9), 205.0, 1.9],
	[PROPS + "prop_barrel.glb", Vector3(4.9, 0.0, -2.2), 10.0, 1.0],
]
const TREES: Array = [
	["env_tree_round_a", Vector3(-2.3, 0.0, -9.5), 6.8], ["env_tree_oak_a", Vector3(2.6, 0.0, -10.5), 7.6],
	["env_tree_pine_a", Vector3(8.6, 0.0, -8.6), 8.4], ["env_tree_pine_a", Vector3(-10.6, 0.0, -8.2), 8.0],
	["env_tree_round_a", Vector3(11.5, 0.0, -3.5), 6.4], ["env_tree_oak_a", Vector3(-11.8, 0.0, -2.4), 7.0],
	["env_tree_pine_a", Vector3(0.4, 0.0, -14.5), 9.0], ["env_tree_round_a", Vector3(-6.5, 0.0, -13.5), 7.4],
	["env_tree_round_a", Vector3(6.4, 0.0, -14.0), 7.6],
]
## Uzak ağaçlar gece mavisine çekilir: derinlik sisi yerine (sis, toplamalı
## parçacıkları kare gösteriyor).
const TREE_TINT: Color = Color(0.62, 0.68, 0.95)
const SMALL: Array[String] = ["env_grass_tuft_a", "env_grass_tuft_a", "env_bush_round_a", "env_flowers_a",
	"env_mushroom_a", "env_flowers_a"]
const SMALL_HEIGHT: Dictionary = {"env_bush_round_a": 0.95, "env_mushroom_a": 0.5}
## Yumuşak, kameraya dönük ışık zerresi. Renk alfayla önceden çarpılır:
## toplamalı karışımda zerrenin köşeleri görünmez.
const SPARK_SHADER: String = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0);
void vertex() {
	float wide = length(MODEL_MATRIX[0].xyz);
	float tall = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * wide, INV_VIEW_MATRIX[1] * tall,
		INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float soft = clamp(1.0 - length(UV - vec2(0.5)) * 2.0, 0.0, 1.0);
	vec4 lit = COLOR * tint;
	ALBEDO = lit.rgb * lit.a * soft * soft;
}
"""

var _viewport: SubViewport
var _camera: Camera3D
var _fire: OmniLight3D
var _core: MeshInstance3D
var _emitters: Array[CPUParticles3D] = []
var _crows: Array[Dictionary] = []
var _spark: QuadMesh
var _time: float = 0.0
var _started: bool = false
## 0: sönük, 1: yanıyor (tutuşurken kısa bir an 1'i aşar).
var _fire_level: float = 0.0
## 0: kamera uzakta, 1: yerinde.
var _approach: float = 0.0


func _init() -> void:
	name = "CampStage"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if DisplayServer.get_name() == "headless":
		return
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	add_child(_viewport)
	_build()
	_place_camera()


## Sahneyi başlatır: ateş tutuşur, kamera yaklaşır. `lit`: giriş animasyonu
## olmadan, ateş yanar ve kamera yerinde başlar.
func start(lit: bool = false) -> void:
	if _viewport == null or _started:
		return
	_started = true
	if lit or LocalProfile.reduce_effects:
		_fire_level = 1.0
		_approach = 1.0
		_set_burning(true)
		return
	var ignite := create_tween()
	ignite.tween_interval(IGNITE_AT)
	ignite.tween_callback(func() -> void:
		_set_burning(true)
		Sfx.play(&"burn_tick"))
	ignite.tween_property(self, "_fire_level", 1.5, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ignite.tween_property(self, "_fire_level", 1.0, 0.5)
	create_tween().tween_property(self, "_approach", 1.0, CAMERA_SECONDS) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if _viewport == null:
		return
	_time += delta
	var calm := LocalProfile.reduce_effects
	# Alev titremesi: birbirine uymayan sinüslerin toplamı (rastgele titreme göz yorar).
	var flicker := 1.0 if calm else 1.0 + 0.12 * sin(_time * 11.0) + 0.08 * sin(_time * 17.3 + 1.0) \
		+ 0.05 * sin(_time * 29.0)
	_fire.light_energy = FIRE_ENERGY * _fire_level * flicker
	_core.visible = _fire_level > 0.01
	_core.scale = Vector3(1.1, 1.3, 1.0) * minf(_fire_level, 1.2) * (0.92 + 0.08 * flicker)
	_place_camera()
	for crow in _crows:
		var node := crow["node"] as CrowPet
		var phase: float = crow["phase"]
		if crow["circling"]:
			var angle := _time * 0.7
			node.position = Vector3(cos(angle) * 4.6, 3.3 + 0.3 * sin(_time * 1.3), -1.5 + sin(angle) * 2.6)
			node.rotation.y = -angle + PI
			node.set_flap(sin(_time * 18.0) * 0.6)
		else:
			# Tünemiş karga: arada bir kanat silkeler, hafifçe sallanır.
			var shake := maxf(0.0, sin(_time * 0.9 + phase) - 0.86) * 7.0
			node.set_flap(sin(_time * 26.0 + phase) * 0.5 * shake)
			node.rotation.z = 0.05 * sin(_time * 1.6 + phase)


func _place_camera() -> void:
	var from := CAMERA_START.lerp(CAMERA_HOME, _approach)
	if not LocalProfile.reduce_effects:
		from += Vector3(0.35 * sin(_time * 0.32), 0.08 * sin(_time * 0.5), 0.0)
	_camera.look_at_from_position(from, CAMERA_TARGET, Vector3.UP)


func _set_burning(burning: bool) -> void:
	for emitter in _emitters:
		emitter.emitting = burning


func _build() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("15102e")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("5a63c8")
	environment.ambient_light_energy = 0.5
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = environment
	_viewport.add_child(world)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("8fa2ff")
	moon.light_energy = 0.5
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 30.0
	_viewport.add_child(moon)
	moon.look_at_from_position(Vector3(-6.0, 9.0, -5.0), Vector3.ZERO, Vector3.UP)
	_camera = Camera3D.new()
	_camera.fov = CAMERA_FOV
	_viewport.add_child(_camera)

	_flat(PlaneMesh.new(), Vector3(160.0, 1.0, 160.0), Vector3.ZERO, Color("27402f"))
	# Ateşin çevresindeki açıklık: toprak rengi daire.
	var disc := CylinderMesh.new()
	disc.top_radius = 3.4
	disc.bottom_radius = 3.6
	disc.height = 0.04
	_flat(disc, Vector3.ONE, Vector3(0.0, 0.02, -0.2), Color("5a4a36"))

	for item: Array in SCENERY:
		_prop(item[0], item[1], item[2], item[3])
	for index in TREES.size():
		_prop(ENV + str(TREES[index][0]) + ".glb", TREES[index][1], index * 67.0, TREES[index][2], TREE_TINT)
	# Ot, çiçek, mantar, taş: hep aynı tohumla serpilir (her açılışta aynı kamp).
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for index in 46:
		var spot := Vector3(dice.randf_range(-12.0, 12.0), 0.0, dice.randf_range(-11.0, 3.4))
		var turn := dice.randf() * 360.0
		var size := dice.randf_range(0.8, 1.25)
		if Vector2(spot.x, spot.z + 0.2).length() < 3.9:
			continue
		var kind := SMALL[index % SMALL.size()]
		_prop(ENV + kind + ".glb", spot, turn, float(SMALL_HEIGHT.get(kind, 0.4)) * size)

	for item: Array in HEROES:
		_hero(item[0], item[1], item[2], item[3])
	_crow(Vector3(3.9, 1.12, 0.6), 150.0, 0.0, false)
	_crow(Vector3(-4.6, 2.0, -1.9), 215.0, 1.7, false)
	_crow(Vector3.ZERO, 0.0, 0.0, true)
	_build_fire()


func _flat(mesh: PrimitiveMesh, size: Vector3, at: Vector3, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.scale = size
	node.position = at
	_viewport.add_child(node)


func _bounds(node: Node, xform: Transform3D, state: Dictionary) -> void:
	if node is Node3D:
		xform = xform * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var box := xform * (node as MeshInstance3D).mesh.get_aabb()
		state["box"] = box if not state.has("box") else (state["box"] as AABB).merge(box)
	for child in node.get_children():
		_bounds(child, xform, state)


## Modeli istenen yüksekliğe ölçekler ve tabanını zemine oturtur (model
## dosyalarının kendi ölçekleri birbirini tutmuyor).
func _prop(path: String, at: Vector3, turn: float, height: float, tint: Color = Color.WHITE) -> void:
	var scene := load(path) as PackedScene
	if scene == null:
		return
	var model := scene.instantiate() as Node3D
	var state := {}
	_bounds(model, Transform3D.IDENTITY, state)
	var box: AABB = state.get("box", AABB(Vector3.ZERO, Vector3.ONE))
	var factor := height / maxf(box.size.y, 0.0001)
	model.scale *= factor
	model.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z) * factor
	if tint != Color.WHITE:
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for surface in mesh.mesh.get_surface_count():
				var source := mesh.get_active_material(surface) as BaseMaterial3D
				if source != null:
					var copy := source.duplicate() as BaseMaterial3D
					copy.albedo_color = copy.albedo_color * tint
					mesh.set_surface_override_material(surface, copy)
	var holder := Node3D.new()
	holder.add_child(model)
	holder.position = at
	holder.rotation_degrees.y = turn
	_viewport.add_child(holder)


func _hero(hero: int, at: Vector3, turn: float, size: float) -> void:
	var scene := load(HeroCatalog.model_path(hero)) as PackedScene
	if scene == null:
		return
	var model := scene.instantiate() as Node3D
	model.scale = Vector3.ONE * HeroCatalog.MODEL_SCALE
	var holder := Node3D.new()
	holder.position = at
	holder.rotation_degrees.y = turn
	holder.scale = Vector3.ONE * size
	holder.add_child(model)
	_viewport.add_child(holder)
	var found := model.find_children("*", "AnimationPlayer", true, false)
	if found.is_empty():
		return
	var player := found[0] as AnimationPlayer
	if player.has_animation(&"idle"):
		player.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
		player.play(&"idle")
		# Üçü aynı anda nefes almasın.
		player.seek(0.37 * hero, true)


func _crow(at: Vector3, turn: float, phase: float, circling: bool) -> void:
	var crow := CrowPet.new()
	crow.set_skin(PetRules.default_id())
	crow.set_process(false)
	crow.position = at
	crow.rotation_degrees.y = turn
	if not circling:
		crow.scale = Vector3.ONE * 0.8
	_viewport.add_child(crow)
	_crows.append({"node": crow, "phase": phase, "circling": circling})


func _build_fire() -> void:
	_fire = OmniLight3D.new()
	_fire.light_color = FIRE_COLOR
	_fire.omni_range = 13.0
	_fire.omni_attenuation = 0.9
	_fire.shadow_enabled = true
	_fire.position = Vector3(0.0, 0.9, 0.15)
	_fire.light_energy = 0.0
	_viewport.add_child(_fire)

	var shader := Shader.new()
	shader.code = SPARK_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	_spark = QuadMesh.new()
	_spark.material = material
	# Alevin hiç sönmeyen çekirdeği: parçacıklar seyrekleşse de ateş dolu görünür.
	var core_material := material.duplicate() as ShaderMaterial
	core_material.set_shader_parameter(&"tint", Color(1.0, 0.55, 0.14, 0.6))
	var core_mesh := QuadMesh.new()
	core_mesh.material = core_material
	_core = MeshInstance3D.new()
	_core.mesh = core_mesh
	_core.position = Vector3(0.0, 0.62, 0.0)
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_core.visible = false
	_viewport.add_child(_core)

	# Alev: dışta kızıl, ortada turuncu, dipte sarı; üçü de yukarı incelir.
	_emitters.append(_emitter(26, 0.9, Vector3(0.0, 0.3, 0.0), 0.17, Color(1.0, 0.3, 0.08, 0.6), [1.0, 1.6], [1.1, 1.5], 0.1, 1.4))
	_emitters.append(_emitter(24, 0.62, Vector3(0.0, 0.32, 0.0), 0.12, Color(1.0, 0.62, 0.16, 0.7), [0.9, 1.5], [0.75, 1.0], 0.1, 1.0))
	_emitters.append(_emitter(14, 0.42, Vector3(0.0, 0.34, 0.0), 0.07, Color(1.0, 0.92, 0.55, 0.75), [0.7, 1.2], [0.45, 0.6], 0.2, 0.0))
	# Kıvılcımlar.
	var sparks := _emitter(22, 2.4, Vector3(0.0, 0.6, 0.0), 0.2, Color(1.0, 0.75, 0.4, 0.95), [0.8, 1.8], [0.08, 0.14], 0.6, 0.4)
	sparks.spread = 26.0
	sparks.gravity = Vector3(0.25, 0.4, 0.0)
	_emitters.append(sparks)
	_set_burning(false)
	# Ateş böcekleri (ateşten bağımsız, hep uçuşur).
	var flies := _emitter(44, 6.0, Vector3(0.0, 1.5, -3.0), 0.0, Color(0.82, 1.0, 0.45, 0.95), [0.1, 0.35], [0.14, 0.22], 1.0, 0.0)
	flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flies.emission_box_extents = Vector3(10.0, 1.3, 6.0)
	flies.direction = Vector3(1.0, 0.3, 0.0)
	flies.spread = 180.0
	flies.preprocess = 6.0


## Yumuşak zerre saçan kaynak. `speed` ve `size` [en az, en çok]; `shrink`
## ömrün sonundaki boy oranı; `lift` yukarı ivme.
func _emitter(amount: int, life: float, at: Vector3, radius: float, color: Color, speed: Array, size: Array,
		shrink: float, lift: float) -> CPUParticles3D:
	var emitter := CPUParticles3D.new()
	emitter.mesh = _spark
	emitter.amount = amount
	emitter.lifetime = life
	emitter.position = at
	emitter.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	emitter.emission_sphere_radius = maxf(radius, 0.01)
	emitter.direction = Vector3.UP
	emitter.spread = 8.0
	emitter.gravity = Vector3(0.0, lift, 0.0)
	emitter.initial_velocity_min = speed[0]
	emitter.initial_velocity_max = speed[1]
	emitter.scale_amount_min = size[0]
	emitter.scale_amount_max = size[1]
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.5))
	curve.add_point(Vector2(0.25, 1.0))
	curve.add_point(Vector2(1.0, shrink))
	emitter.scale_amount_curve = curve
	emitter.color = color
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.add_point(0.18, Color.WHITE)
	fade.add_point(0.55, Color.WHITE)
	fade.set_color(3, Color(1, 1, 1, 0))
	emitter.color_ramp = fade
	_viewport.add_child(emitter)
	return emitter
