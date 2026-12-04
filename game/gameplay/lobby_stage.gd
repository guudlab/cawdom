class_name LobbyStage
extends Node3D
## Lobi ekranının arkasındaki 3B sahne: alacakaranlıkta karga köyü ve ortada
## seçilebilir kahramanlar. Arenadan uzakta durur ve kendi kamerası vardır;
## oyun başlayınca tümüyle gizlenir (çizilmez, ışıkları kapanır).
##
## Yalnızca görseldir. Ekransız süreçte hiçbir şey kurmaz.
##
## PLACEHOLDER: Sahne, eldeki arena modellerinden (kulübe, ağaç, sandık, çit)
## kurulmuş geçici bir düzenlemedir; gerçek krallık görünümü sonraki fazda gelecek.

## Sahne arenanın görüş alanına girmesin diye uzağa kurulur.
const STAGE_ORIGIN: Vector3 = Vector3(0.0, 0.0, 300.0)
const HERO_SCALE: float = 1.634
## Ortadaki (seçili) kahraman öne çıkar ve biraz büyür. Yandakilerin x'i ekran
## oranına göre ölçeklenir (bkz. `_spot`).
const SPOTS: Array[Vector3] = [Vector3(0.0, 0.0, 1.5), Vector3(-1.0, 0.0, 0.9), Vector3(1.0, 0.0, 0.9)]
const SPOT_SCALES: Array[float] = [1.3, 1.1, 1.1]
## Yandaki kahramanların merkeze uzaklığı: dar (16:9) ve geniş (19.5:9) ekranda.
const SPREAD_NARROW: float = 1.15
const SPREAD_WIDE: float = 1.8
## Sahnenin ortası, soldaki menü ile sağdaki av sütunu arasındaki boşluğa kayar
## (av sütunu menüden geniş). Dar ekranda boşluk daha dar olduğundan daha çok.
const SHIFT_NARROW: float = -0.3
const SHIFT_WIDE: float = -0.1
## Kamera yakın durur: lobide kahramanlar ön planda ve büyük görünür.
const CAMERA_POSITION: Vector3 = Vector3(0.0, 2.3, 9.4)
const CAMERA_TARGET: Vector3 = Vector3(0.0, 1.3, 0.0)
const MOVE_SECONDS: float = 0.3
## Bekleme animasyonu yüzünü kapatan kahramanlar (asayı yüzünün önünde tutuyor)
## lobide duruş pozunda kalır ve hafifçe salınır.
const REST_POSE_HEROES: Array[String] = ["hero_mage"]

const TREE: PackedScene = preload("res://assets/environment/env_tree_round_a.glb")
const HUT: PackedScene = preload("res://assets/environment/env_hut_crow_a.glb")
const FENCE: PackedScene = preload("res://assets/environment/env_fence_wood_a.glb")
const CHEST: PackedScene = preload("res://assets/props/prop_chest_small.glb")

var camera: Camera3D

var _heroes: Array[Node3D] = []
## Kahraman modelleri (kostüm boyası için; model yoksa null).
var _models: Array[Node3D] = []
## Kahramanların giydiği kostümler (HeroCatalog sırasıyla).
var _costumes: Array[String] = []
var _rings: Array[MeshInstance3D] = []
var _lights: Array[Light3D] = []
var _selected: int = 0
var _built: bool = false
var _swaying: Array[Node3D] = []
var _time: float = 0.0


func _ready() -> void:
	position = STAGE_ORIGIN
	visible = false
	if DisplayServer.get_name() == "headless":
		return
	_build()


func _process(delta: float) -> void:
	_time += delta
	for model in _swaying:
		model.scale = Vector3(1.0, 1.0 + 0.012 * sin(_time * 2.2), 1.0) * HERO_SCALE
		model.rotation.y = 0.06 * sin(_time * 1.1)


## Sahneyi açar ya da kapatır. Açıkken kamera lobi kamerasıdır.
func set_active(active: bool) -> void:
	if not _built:
		return
	visible = active
	# Gizliyken kahraman animasyonları da durur; av sırasında boşa işlem yapmaz.
	process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	for light in _lights:
		light.visible = active
	if active:
		camera.make_current()
	elif camera.current:
		camera.clear_current()


## Kahramanlara kayıttaki kostümlerini giydirir (bkz. CostumeRules).
func set_costumes(progress: Dictionary) -> void:
	_costumes.clear()
	for hero in HeroCatalog.count():
		_costumes.append(CostumeRules.equipped_of(progress, HeroCatalog.id_of(hero)))
	_apply_costumes()


func _apply_costumes() -> void:
	for hero in mini(_models.size(), _costumes.size()):
		if _models[hero] != null:
			CostumeLook.apply(_models[hero], _costumes[hero])


## Seçili kahramanı ortaya alır; diğerleri iki yanına dizilir.
func set_selected(hero: int, animate: bool = true) -> void:
	_selected = hero
	if not _built:
		return
	var side := 1
	for i in _heroes.size():
		var spot := 0
		if i != hero:
			spot = side
			side += 1
		var node := _heroes[i]
		var size := Vector3.ONE * SPOT_SCALES[spot]
		var at := _spot(spot)
		if animate and visible:
			var tween := create_tween().set_parallel(true)
			tween.tween_property(node, "position", at, MOVE_SECONDS) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tween.tween_property(node, "scale", size, MOVE_SECONDS) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			node.position = at
			node.scale = size
		var color := Ui.GOLD if i == hero else Ui.player_color(spot)
		(_rings[i].mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(color, 0.95)


## Yuvanın sahnedeki yeri. Yandaki kahramanlar geniş ekranda birbirinden uzak,
## dar ekranda yakın durur ki menünün ve av kartının arkasında kalmasınlar.
func _spot(spot: int) -> Vector3:
	var screen := get_viewport().get_visible_rect().size
	# Güvenli alan menüyü ve av kartını içeri iter; aradaki boşluk o kadar daralır.
	var inner := screen.x - SafeArea.extra().x - SafeArea.extra().y
	var aspect := inner / maxf(screen.y, 1.0)
	var wide := clampf(inverse_lerp(16.0 / 9.0, 19.5 / 9.0, aspect), 0.0, 1.0)
	var spread := lerpf(SPREAD_NARROW, SPREAD_WIDE, wide)
	return SPOTS[spot] * Vector3(spread, 1.0, 1.0) + Vector3(lerpf(SHIFT_NARROW, SHIFT_WIDE, wide), 0.0, 0.0)


## Kahramanın ayak ucunun ekrandaki yeri (ad etiketini altına koymak için).
func hero_anchor(hero: int) -> Vector2:
	if not _built or hero < 0 or hero >= _heroes.size():
		return Vector2.ZERO
	return camera.unproject_position(_heroes[hero].global_position)


func _build() -> void:
	_built = true
	_build_backdrop()
	_build_set()
	_build_heroes()
	_apply_costumes()
	_build_lights()

	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("8fd3ff")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.86, 0.92, 1.0)
	environment.ambient_light_energy = 0.6
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 1.18
	camera = Camera3D.new()
	camera.fov = 30.0
	# Uzaktaki arena bu kameraya girmesin.
	camera.far = 260.0
	camera.environment = environment
	add_child(camera)
	camera.look_at_from_position(
		to_global(CAMERA_POSITION), to_global(CAMERA_TARGET), Vector3.UP)
	set_selected(_selected, false)
	set_active(false)


## Gökyüzü: uzakta duran, yukarıdan aşağı renk geçişli büyük bir perde.
## "Oyuncak Kutusu" görünümü: öğle vakti, parlak mavi gökyüzü.
func _build_backdrop() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color("2f8fe8"))
	gradient.set_color(1, Color("c8ecff"))
	gradient.add_point(0.55, Color("6cbcff"))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	texture.width = 8
	texture.height = 256
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = texture
	var quad := QuadMesh.new()
	quad.size = Vector2(560.0, 150.0)
	quad.material = material
	var sky := MeshInstance3D.new()
	sky.mesh = quad
	sky.position = Vector3(0.0, 60.0, -150.0)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)

	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.3, 0.6, 0.24)
	grass.roughness = 1.0
	var plane := PlaneMesh.new()
	plane.size = Vector2(560.0, 200.0)
	plane.material = grass
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	ground.position = Vector3(0.0, 0.0, -60.0)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)

	# Kahramanların durduğu aydınlık zemin.
	var stage := GroundFx.node(GroundFx.disc(1.0, Color(0.96, 0.9, 0.72, 0.5)), 0.02)
	stage.scale = Vector3(4.3, 1.0, 2.3)
	stage.position = Vector3(0.0, 0.02, 0.8)
	add_child(stage)


func _build_set() -> void:
	# Kulübe modelinin kapısı +Z'ye bakar; ikisi de ortaya doğru çevrilir.
	_place(HUT, Vector3(-7.9, 0.0, -5.6), 32.0, 7.0)
	_place(HUT, Vector3(7.6, 0.0, -5.6), -34.0, 7.5)
	_place(TREE, Vector3(-2.5, 0.0, -12.0), 20.0, 6.0)
	_place(TREE, Vector3(4.1, 0.0, -12.5), 130.0, 6.4)
	_place(TREE, Vector3(-15.5, 0.0, -17.0), 80.0, 7.5)
	_place(TREE, Vector3(16.5, 0.0, -18.0), 240.0, 8.0)
	_place(CHEST, Vector3(-4.9, 0.0, -1.6), 150.0, 1.4)
	for i in 3:
		_place(FENCE, Vector3(-12.6 + i * 1.7, 0.0, -0.4 + i * 0.25), 8.0, 1.7)
		_place(FENCE, Vector3(9.4 + i * 1.7, 0.0, 0.2 - i * 0.25), -8.0, 1.7)


func _build_heroes() -> void:
	for hero in HeroCatalog.count():
		var holder := Node3D.new()
		add_child(holder)
		var scene := load(HeroCatalog.model_path(hero)) as PackedScene
		_models.append(null)
		if scene != null:
			var model := scene.instantiate() as Node3D
			_models[hero] = model
			# Modeller +Z'ye (kameraya) bakar.
			model.scale = Vector3.ONE * HERO_SCALE
			holder.add_child(model)
			var player := _find_animation_player(model)
			if HeroCatalog.id_of(hero) in REST_POSE_HEROES:
				_swaying.append(model)
			elif player != null and player.has_animation(&"idle"):
				player.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
				player.play(&"idle")
				# Hepsi aynı anda nefes almasın.
				player.seek(float(hero) * 0.7, true)
		var ring := GroundFx.node(GroundFx.ring(0.52, 0.64, Color.WHITE), 0.04)
		holder.add_child(ring)
		_heroes.append(holder)
		_rings.append(ring)


func _build_lights() -> void:
	# Güneş: öğle ışığı, gölge düşürür.
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(1.0, 0.97, 0.9)
	moon.light_energy = 0.75
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 40.0
	add_child(moon)
	moon.look_at_from_position(to_global(Vector3(-6.0, 9.0, -5.0)), to_global(Vector3.ZERO), Vector3.UP)
	_lights.append(moon)

	# Kahramanların yüzünü aydınlatan sıcak ön ışık.
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.92, 0.8)
	key.light_energy = 0.8
	add_child(key)
	key.look_at_from_position(to_global(Vector3(2.5, 4.5, 9.0)), to_global(Vector3(0.0, 1.0, 0.0)), Vector3.UP)
	_lights.append(key)

	# Kulübe kapısından sızan ateş ışığı.
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.76, 0.4)
	fire.light_energy = 1.0
	fire.omni_range = 5.5
	fire.position = Vector3(-5.9, 1.3, -2.2)
	add_child(fire)
	_lights.append(fire)


func _place(model: PackedScene, at: Vector3, turn_deg: float, size: float) -> void:
	var node := model.instantiate() as Node3D
	node.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(turn_deg)).scaled(Vector3.ONE * size), at)
	add_child(node)


func _find_animation_player(root: Node) -> AnimationPlayer:
	for child in root.get_children():
		if child is AnimationPlayer:
			return child
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null
