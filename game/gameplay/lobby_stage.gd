class_name LobbyStage
extends Node3D
## Lobi ekranının arkasındaki 3B sahne: karga köyü ve ortada büyük, tek başına
## duran seçili kahraman. İki yanındaki boş yuvalar arkadaş davetidir (simgeleri
## LobbyScreen çizer). Arenadan uzakta durur ve kendi kamerası vardır;
## oyun başlayınca tümüyle gizlenir (çizilmez, ışıkları kapanır).
##
## Yalnızca görseldir. Ekransız süreçte hiçbir şey kurmaz.
##
## PLACEHOLDER: Sahne, eldeki arena modellerinden (kulübe, ağaç, sandık, çit)
## kurulmuş geçici bir düzenlemedir; gerçek krallık görünümü sonraki fazda gelecek.

## Sahne arenanın görüş alanına girmesin diye uzağa kurulur.
const STAGE_ORIGIN: Vector3 = Vector3(0.0, 0.0, 300.0)
const HERO_SCALE: float = HeroCatalog.MODEL_SCALE
## Seçili kahraman sahnenin önünde, ortada durur; diğerleri gizlidir.
const HERO_SPOT: Vector3 = Vector3(0.0, 0.0, 1.5)
const HERO_SIZE: float = 1.3
## Kahramanın iki yanındaki arkadaş davet yuvalarının yeri (zeminde).
const INVITE_SPOTS: Array[Vector3] = [Vector3(-1.9, 0.0, 0.9), Vector3(1.9, 0.0, 0.9)]
## Başın üstü (ölçeklenmemiş model yüksekliği; seviye etiketi buraya konur).
const HEAD_HEIGHT: float = 1.6
## Kamera yakın ve hafif yukarıdan bakar: kahraman ön planda ve büyük görünür.
const CAMERA_POSITION: Vector3 = Vector3(0.0, 2.4, 8.4)
const CAMERA_TARGET: Vector3 = Vector3(0.0, 0.85, 0.0)
const MOVE_SECONDS: float = 0.3
## Bekleme animasyonu yüzünü kapatan kahramanlar (asayı yüzünün önünde tutuyor)
## lobide duruş pozunda kalır ve hafifçe salınır.
const REST_POSE_HEROES: Array[String] = []
## Parmakla döndürme: yatay sürüklemede piksel başına dönüş (radyan).
const SPIN_PER_PIXEL: float = 0.011
## Bırakınca süzülmenin en yüksek hızı (radyan/sn) ve yavaşlama katsayısı (1/sn).
const SPIN_MAX_SPEED: float = 14.0
const SPIN_FRICTION: float = 4.5
## Döndürme bittikten bu kadar saniye sonra kahraman arkası ya da yanı dönük
## kaldıysa (SPIN_RETURN_ANGLE'dan fazla) yavaşça yüzünü kameraya döner.
const SPIN_RETURN_DELAY: float = 1.2
const SPIN_RETURN_ANGLE: float = deg_to_rad(35.0)
## Geri dönüşün hızı (1/sn; büyüdükçe daha çabuk döner).
const SPIN_RETURN_RATE: float = 3.0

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
## Seçili kahramanın parmakla verilen dönüşü (Y ekseni, radyan) ve süzülme hızı.
var _spin: float = 0.0
var _spin_speed: float = 0.0
var _spin_held: bool = false
## Döndürme durduktan beri geçen süre ve kahraman şu an öne dönüyor mu.
var _spin_idle: float = 0.0
var _spin_returning: bool = false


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
	if _spin_held:
		return
	if absf(_spin_speed) > 0.3:
		_spin += _spin_speed * delta
		_spin_speed *= exp(-SPIN_FRICTION * delta)
		_spin_idle = 0.0
		_apply_spin()
		return
	_spin_speed = 0.0
	_spin_idle += delta
	if not _spin_returning and _spin_idle >= SPIN_RETURN_DELAY and absf(_spin) > SPIN_RETURN_ANGLE:
		_spin_returning = true
	if _spin_returning:
		# Kısa yoldan öne döner (_spin her zaman -PI..PI arasındadır).
		_spin = lerpf(_spin, 0.0, 1.0 - exp(-SPIN_RETURN_RATE * delta))
		if absf(_spin) < 0.005:
			_spin = 0.0
			_spin_returning = false
		_apply_spin()


## Oyuncu kahramana basıp yana sürükledi: `pixels` kadar döndürür.
func spin_drag(pixels: float) -> void:
	_spin_held = true
	_spin_speed = 0.0
	_spin_idle = 0.0
	_spin_returning = false
	_spin += pixels * SPIN_PER_PIXEL
	_apply_spin()


## Parmak kalktı: son sürükleme hızıyla (piksel/sn) bir süre süzülür.
func spin_release(pixels_per_second: float) -> void:
	_spin_held = false
	_spin_idle = 0.0
	_spin_speed = clampf(pixels_per_second * SPIN_PER_PIXEL, -SPIN_MAX_SPEED, SPIN_MAX_SPEED)


## Seçili kahramanın parmakla verilen dönüşü (test ve ekran görüntüsü için).
func spin_angle() -> float:
	return _spin


func _apply_spin() -> void:
	_spin = wrapf(_spin, -PI, PI)
	if _built and _selected >= 0 and _selected < _heroes.size():
		_heroes[_selected].rotation.y = _spin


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


## Seçili kahramanı ortada gösterir, diğerlerini gizler. Değişince yeni
## kahraman küçük bir zıplamayla belirir.
func set_selected(hero: int, animate: bool = true) -> void:
	var changed := hero != _selected
	_selected = hero
	if changed:
		# Yeni kahraman yüzü kameraya dönük gelir.
		_spin = 0.0
		_spin_speed = 0.0
		_spin_returning = false
	if not _built:
		return
	for i in _heroes.size():
		var node := _heroes[i]
		node.rotation.y = _spin if i == hero else 0.0
		node.visible = i == hero
		node.position = HERO_SPOT
		node.scale = Vector3.ONE * HERO_SIZE
		(_rings[i].mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(Ui.GOLD, 0.95)
	if animate and changed and visible:
		var node := _heroes[hero]
		node.scale = Vector3.ONE * HERO_SIZE * 0.82
		create_tween().tween_property(node, "scale", Vector3.ONE * HERO_SIZE, MOVE_SECONDS) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Kahramanın başının üstünün ekrandaki yeri (seviye ve ad etiketi için).
func hero_head(hero: int) -> Vector2:
	if not _built or hero < 0 or hero >= _heroes.size():
		return Vector2.ZERO
	var node := _heroes[hero]
	return camera.unproject_position(node.global_position + Vector3(0.0, HEAD_HEIGHT * HERO_SIZE, 0.0))


## Arkadaş davet yuvasının (0 sol, 1 sağ) zemindeki yerinin ekrandaki karşılığı.
func invite_anchor(slot: int) -> Vector2:
	if not _built:
		return Vector2.ZERO
	return camera.unproject_position(to_global(INVITE_SPOTS[slot]))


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
