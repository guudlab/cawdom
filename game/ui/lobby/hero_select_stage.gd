class_name HeroSelectStage
extends SubViewportContainer
## Kahraman seçme ekranının 3B sahnesi: kahramanın kendi modeli yuvarlak bir
## kaidenin üstünde, arkasından sınıf renginde kenar ışığı alır. Kahraman
## değişince eskisi çöker, yenisi yukarıdan iner; indiği yerde halka ve
## kıvılcım çıkar, sonra saldırı hareketini bir kez gösterir. Kilitli kahraman
## karanlıkta, yalnızca kenar ışığıyla (siluet) durur.
##
## Yalnızca görseldir. Ekransız süreçte hiçbir şey kurmaz. Ekran kapalıyken
## çizilmez.

const HERO_SIZE: float = 1.0
## Kahramanın boyu (ölçeklenmemiş model) ve ekranda kaplayacağı yükseklik oranı.
const HERO_HEIGHT: float = 1.6
const HERO_FILL: float = 0.6
const CAMERA_FOV: float = 28.0
const CAMERA_HEIGHT: float = 1.3
const LOOK_HEIGHT: float = 0.74
## Parmakla döndürme (lobideki ile aynı his).
const SPIN_PER_PIXEL: float = 0.011
const SPIN_MAX_SPEED: float = 14.0
const SPIN_FRICTION: float = 4.5
## İniş: kahraman bu yükseklikten, bu sürede düşer.
const DROP_HEIGHT: float = 1.1
const DROP_SECONDS: float = 0.24
const LEAVE_SECONDS: float = 0.1
## Işık güçleri: açık kahraman / kilitli kahraman (siluet).
const KEY_ENERGY: float = 1.0
const KEY_ENERGY_LOCKED: float = 0.05
const AMBIENT_ENERGY: float = 0.62
const AMBIENT_ENERGY_LOCKED: float = 0.1
const RIM_ENERGY: float = 1.5
const RIM_ENERGY_LOCKED: float = 1.8

var _viewport: SubViewport
var _camera: Camera3D
var _environment: Environment
var _key: DirectionalLight3D
var _rim: DirectionalLight3D
var _holders: Array[Node3D] = []
var _models: Array[Node3D] = []
var _players: Array[AnimationPlayer] = []
var _pedestal_top: StandardMaterial3D
var _pedestal_ring: StandardMaterial3D
var _shock: MeshInstance3D
var _shock_material: StandardMaterial3D
var _motes: CPUParticles3D
var _burst: CPUParticles3D
var _hero: int = -1
var _locked: bool = false
var _hero_x: float = 0.5
var _spin: float = 0.0
var _spin_speed: float = 0.0
var _spin_held: bool = false
var _turntable: float = 0.0
## Saldırı gösterisinin biteceği klip saniyesi (0: gösteri yok).
var _flourish_end: float = 0.0
var _swap: Tween
var _light_tween: Tween
var _built: bool = false


func _init() -> void:
	name = "HeroSelectStage"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if DisplayServer.get_name() == "headless":
		return
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)


## Sahneyi ilk açılışta kurar (beş model birden yüklenir; lobi açılışını
## yavaşlatmasın diye ekran açılana kadar beklenir).
func build() -> void:
	if _built or _viewport == null:
		return
	_built = true
	_environment = Environment.new()
	_environment.background_mode = Environment.BG_CLEAR_COLOR
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.ambient_light_color = Color("e6ecff")
	_environment.ambient_light_energy = AMBIENT_ENERGY
	var world := WorldEnvironment.new()
	world.environment = _environment
	_viewport.add_child(world)

	_key = DirectionalLight3D.new()
	_key.light_color = Color(1.0, 0.95, 0.86)
	_key.light_energy = KEY_ENERGY
	_key.shadow_enabled = true
	_key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_key.directional_shadow_max_distance = 12.0
	_viewport.add_child(_key)
	_key.look_at_from_position(Vector3(2.6, 5.0, 6.0), Vector3(0.0, 0.8, 0.0), Vector3.UP)
	# Arkadan gelen renkli ışık kahramanın kenarını çizer.
	_rim = DirectionalLight3D.new()
	_rim.light_energy = RIM_ENERGY
	_viewport.add_child(_rim)
	_rim.look_at_from_position(Vector3(-2.4, 2.6, -5.0), Vector3(0.0, 1.0, 0.0), Vector3.UP)

	_camera = Camera3D.new()
	_camera.fov = CAMERA_FOV
	_viewport.add_child(_camera)
	_build_pedestal()
	_build_particles()
	for hero in HeroCatalog.count():
		var holder := Node3D.new()
		holder.visible = false
		_viewport.add_child(holder)
		_holders.append(holder)
		_models.append(null)
		_players.append(null)
		var scene := load(HeroCatalog.model_path(hero)) as PackedScene
		if scene == null:
			continue
		var model := scene.instantiate() as Node3D
		model.scale = Vector3.ONE * HeroCatalog.MODEL_SCALE
		holder.add_child(model)
		_models[hero] = model
		var found := model.find_children("*", "AnimationPlayer", true, false)
		if not found.is_empty():
			var player := found[0] as AnimationPlayer
			_players[hero] = player
			if player.has_animation(&"idle"):
				player.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
				player.play(&"idle")
	resized.connect(_place_camera)
	_place_camera()


## Ekran açıldı ya da kapandı: kapalıyken sahne çizilmez, animasyon durur.
func set_running(running: bool) -> void:
	if _viewport == null:
		return
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if running else SubViewport.UPDATE_DISABLED
	process_mode = Node.PROCESS_MODE_INHERIT if running else Node.PROCESS_MODE_DISABLED


## Kahramanın ekranda duracağı yatay yer (0 sol kenar, 1 sağ kenar).
func set_hero_x(ratio: float) -> void:
	_hero_x = ratio
	_place_camera()


## Kahramanın göğüs hizasının ekrandaki yeri (efektler için).
func hero_center() -> Vector2:
	if _camera == null:
		return size * Vector2(_hero_x, 0.5)
	return _camera.unproject_position(Vector3(0.0, HERO_HEIGHT * 0.55, 0.0))


## Kahramanın ayak ucunun ve başının ekrandaki yeri.
func hero_feet() -> Vector2:
	if _camera == null:
		return size * Vector2(_hero_x, 0.85)
	return _camera.unproject_position(Vector3.ZERO)


func hero_head() -> Vector2:
	if _camera == null:
		return size * Vector2(_hero_x, 0.2)
	return _camera.unproject_position(Vector3(0.0, HERO_HEIGHT, 0.0))


## Kahramanı gösterir. `animate`: eskisi çöker, yenisi yukarıdan iner.
## `light`: sınıfın açık rengi (kenar ışığı, kaide halkası, toz zerreleri).
func show_hero(hero: int, light: Color, dark: Color, locked: bool, animate: bool) -> void:
	if not _built:
		return
	var previous := _hero
	_hero = hero
	_spin = 0.0
	_spin_speed = 0.0
	_turntable = 0.0
	_flourish_end = 0.0
	if _swap != null:
		_swap.kill()
	for i in _holders.size():
		if i != hero and i != previous:
			_holders[i].visible = false
	_tint(light, dark, animate)
	set_locked(locked, animate)
	var holder := _holders[hero]
	holder.rotation.y = 0.0
	if not animate or LocalProfile.reduce_effects:
		if previous >= 0 and previous != hero:
			_holders[previous].visible = false
		holder.visible = true
		holder.position = Vector3.ZERO
		holder.scale = Vector3.ONE * HERO_SIZE
		_play_idle(hero)
		return
	_swap = create_tween()
	if previous >= 0 and previous != hero:
		var old := _holders[previous]
		_swap.tween_property(old, "scale", Vector3(1.15, 0.05, 1.15) * HERO_SIZE, LEAVE_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_swap.tween_callback(func() -> void: old.visible = false)
	_swap.tween_callback(func() -> void:
		holder.visible = true
		holder.position = Vector3(0.0, DROP_HEIGHT, 0.0)
		holder.scale = Vector3(0.82, 1.2, 0.82) * HERO_SIZE
		_play_idle(hero))
	_swap.tween_property(holder, "position:y", 0.0, DROP_SECONDS) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_swap.tween_callback(func() -> void: _land(light))
	# İnişte basılır, sonra yaylanarak toparlanır.
	_swap.tween_property(holder, "scale", Vector3(1.2, 0.78, 1.2) * HERO_SIZE, 0.07)
	_swap.tween_property(holder, "scale", Vector3.ONE * HERO_SIZE, 0.36) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if not locked:
		_swap.tween_callback(func() -> void: _flourish(hero))


## Kilit durumu: kilitli kahraman karanlıkta kalır, açılınca ışık yanar.
func set_locked(locked: bool, animate: bool = true) -> void:
	_locked = locked
	if not _built:
		return
	var key := KEY_ENERGY_LOCKED if locked else KEY_ENERGY
	var ambient := AMBIENT_ENERGY_LOCKED if locked else AMBIENT_ENERGY
	var rim := RIM_ENERGY_LOCKED if locked else RIM_ENERGY
	if _light_tween != null:
		_light_tween.kill()
	if not locked and _turntable != 0.0:
		# Kilidi açılan kahraman kısa yoldan yüzünü öne döner.
		_turntable = wrapf(_turntable, -PI, PI)
		create_tween().tween_property(self, "_turntable", 0.0, 0.35 if animate else 0.0) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not animate or LocalProfile.reduce_effects:
		_key.light_energy = key
		_environment.ambient_light_energy = ambient
		_rim.light_energy = rim
		return
	_light_tween = create_tween().set_parallel(true)
	_light_tween.tween_property(_key, "light_energy", key, 0.3)
	_light_tween.tween_property(_environment, "ambient_light_energy", ambient, 0.3)
	_light_tween.tween_property(_rim, "light_energy", rim, 0.3)


## Seçildi ya da kilidi açıldı: kahraman zıplar, altın kıvılcım saçılır ve
## saldırı hareketini gösterir.
func celebrate() -> void:
	if not _built or _hero < 0:
		return
	_emit_burst(Color("ffd866"), 54)
	_ring(Color("ffd866"))
	if LocalProfile.reduce_effects:
		return
	var holder := _holders[_hero]
	if _swap != null:
		_swap.kill()
	holder.scale = Vector3.ONE * HERO_SIZE
	_swap = create_tween()
	_swap.tween_property(holder, "position:y", 0.42, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_swap.tween_property(holder, "position:y", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_swap.tween_property(holder, "scale", Vector3(1.16, 0.84, 1.16) * HERO_SIZE, 0.06)
	_swap.tween_property(holder, "scale", Vector3.ONE * HERO_SIZE, 0.3) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_flourish(_hero)


## Kahramanlara kayıttaki kostümlerini giydirir.
func set_costumes(progress: Dictionary) -> void:
	for hero in _models.size():
		if _models[hero] != null:
			CostumeLook.apply(_models[hero], CostumeRules.equipped_of(progress, HeroCatalog.id_of(hero)))


func spin_drag(pixels: float) -> void:
	_spin_held = true
	_spin_speed = 0.0
	_spin += pixels * SPIN_PER_PIXEL


func spin_release(pixels_per_second: float) -> void:
	_spin_held = false
	_spin_speed = clampf(pixels_per_second * SPIN_PER_PIXEL, -SPIN_MAX_SPEED, SPIN_MAX_SPEED)


func _process(delta: float) -> void:
	if not _built or _hero < 0:
		return
	if not _spin_held and absf(_spin_speed) > 0.3:
		_spin += _spin_speed * delta
		_spin_speed *= exp(-SPIN_FRICTION * delta)
	# Kilitli kahraman vitrindeki gibi kendi kendine yavaşça döner.
	if _locked and not _spin_held and not LocalProfile.reduce_effects:
		_turntable += delta * 0.5
	_holders[_hero].rotation.y = _spin + _turntable
	var player := _players[_hero]
	if _flourish_end > 0.0 and player != null and player.current_animation == &"attack" \
			and player.current_animation_position >= _flourish_end:
		_flourish_end = 0.0
		_play_idle(_hero, 0.2)


func _play_idle(hero: int, blend: float = 0.0) -> void:
	var player := _players[hero]
	if player != null and player.has_animation(&"idle"):
		player.speed_scale = 1.0
		player.play(&"idle", blend)


## Saldırı klibinin oyunda kullanılan bölümünü bir kez oynatır.
func _flourish(hero: int) -> void:
	var player := _players[hero]
	if player == null or not player.has_animation(&"attack") or LocalProfile.reduce_effects:
		return
	var section: Array = HeroAnimator.ATTACK_SECTIONS.get(HeroCatalog.id_of(hero), [0.0, 1.0, 1.0])
	var length := player.get_animation(&"attack").length
	player.speed_scale = float(section[2])
	player.play(&"attack", 0.12)
	player.seek(length * float(section[0]), true)
	_flourish_end = length * float(section[1]) - 0.03


func _land(light: Color) -> void:
	_emit_burst(light, 30)
	_ring(light)
	Sfx.play(&"chest_land")
	Haptics.thud()


func _ring(color: Color) -> void:
	if LocalProfile.reduce_effects:
		return
	_shock_material.albedo_color = Color(color, 0.9)
	_shock.scale = Vector3(0.5, 1.0, 0.5)
	_shock.visible = true
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_shock, "scale", Vector3(2.3, 1.0, 2.3), 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_shock_material, "albedo_color:a", 0.0, 0.42)
	tween.chain().tween_callback(func() -> void: _shock.visible = false)


func _emit_burst(color: Color, amount: int) -> void:
	if LocalProfile.reduce_effects:
		return
	_burst.amount = amount
	_burst.color = color
	_burst.restart()


func _tint(light: Color, dark: Color, animate: bool) -> void:
	_motes.color = Color(light, 0.9)
	var ring := light.lerp(Color.WHITE, 0.25)
	var top := dark.lerp(Color.BLACK, 0.35)
	if not animate or LocalProfile.reduce_effects:
		_rim.light_color = light
		_pedestal_ring.albedo_color = ring
		_pedestal_top.albedo_color = top
		return
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_rim, "light_color", light, 0.3)
	tween.tween_property(_pedestal_ring, "albedo_color", ring, 0.3)
	tween.tween_property(_pedestal_top, "albedo_color", top, 0.3)


func _place_camera() -> void:
	if _camera == null:
		return
	var box := size
	if box.x < 1.0 or box.y < 1.0:
		return
	# Kahraman ekran yüksekliğinin HERO_FILL kadarını kaplasın.
	var visible_height := HERO_HEIGHT * HERO_SIZE / HERO_FILL
	var distance := visible_height * 0.5 / tan(deg_to_rad(CAMERA_FOV * 0.5))
	var visible_width := visible_height * box.x / box.y
	var shift := (0.5 - _hero_x) * visible_width
	_camera.look_at_from_position(Vector3(shift, CAMERA_HEIGHT, distance),
		Vector3(shift, LOOK_HEIGHT, 0.0), Vector3.UP)


func _build_pedestal() -> void:
	_pedestal_top = StandardMaterial3D.new()
	_pedestal_top.roughness = 0.9
	var disc := CylinderMesh.new()
	disc.top_radius = 1.05
	disc.bottom_radius = 1.18
	disc.height = 0.16
	disc.radial_segments = 48
	disc.material = _pedestal_top
	var base := MeshInstance3D.new()
	base.mesh = disc
	base.position = Vector3(0.0, -0.08, 0.0)
	_viewport.add_child(base)
	_pedestal_ring = StandardMaterial3D.new()
	_pedestal_ring.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var torus := TorusMesh.new()
	torus.inner_radius = 0.98
	torus.outer_radius = 1.07
	torus.rings = 48
	torus.ring_segments = 8
	torus.material = _pedestal_ring
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.scale = Vector3(1.0, 0.25, 1.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_viewport.add_child(ring)

	# İniş halkası: yere yapışık, büyürken solar.
	_shock_material = StandardMaterial3D.new()
	_shock_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shock_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var wave := TorusMesh.new()
	wave.inner_radius = 0.5
	wave.outer_radius = 0.58
	wave.rings = 48
	wave.ring_segments = 6
	wave.material = _shock_material
	_shock = MeshInstance3D.new()
	_shock.mesh = wave
	_shock.position = Vector3(0.0, 0.03, 0.0)
	_shock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shock.visible = false
	_viewport.add_child(_shock)


func _build_particles() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1, 1, 1, 0))
	var dot := GradientTexture2D.new()
	dot.gradient = gradient
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.width = 32
	dot.height = 32
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = dot
	var quad := QuadMesh.new()
	quad.material = material
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.add_point(0.2, Color.WHITE)
	fade.set_color(2, Color(1, 1, 1, 0))

	# Kaidenin çevresinden yavaşça yükselen ışık zerreleri.
	_motes = CPUParticles3D.new()
	_motes.mesh = quad
	_motes.amount = 28
	_motes.lifetime = 3.2
	_motes.preprocess = 3.0
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_motes.emission_ring_axis = Vector3.UP
	_motes.emission_ring_radius = 1.25
	_motes.emission_ring_inner_radius = 0.7
	_motes.emission_ring_height = 0.1
	_motes.direction = Vector3.UP
	_motes.spread = 12.0
	_motes.gravity = Vector3.ZERO
	_motes.initial_velocity_min = 0.3
	_motes.initial_velocity_max = 0.7
	_motes.scale_amount_min = 0.05
	_motes.scale_amount_max = 0.13
	_motes.color_ramp = fade
	_motes.emitting = not LocalProfile.reduce_effects
	_viewport.add_child(_motes)

	# İnişte ve seçimde saçılan kıvılcımlar.
	_burst = CPUParticles3D.new()
	_burst.mesh = quad
	_burst.amount = 30
	_burst.lifetime = 0.7
	_burst.one_shot = true
	_burst.explosiveness = 1.0
	_burst.emitting = false
	_burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_burst.emission_sphere_radius = 0.35
	_burst.position = Vector3(0.0, 0.25, 0.0)
	_burst.direction = Vector3.UP
	_burst.spread = 75.0
	_burst.gravity = Vector3(0.0, -5.5, 0.0)
	_burst.initial_velocity_min = 2.0
	_burst.initial_velocity_max = 4.2
	_burst.scale_amount_min = 0.08
	_burst.scale_amount_max = 0.2
	_burst.color_ramp = fade
	_viewport.add_child(_burst)
