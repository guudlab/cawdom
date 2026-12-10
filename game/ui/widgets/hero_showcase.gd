class_name HeroShowcase
extends Control
## Kahramanlar penceresindeki sahne: kahramanın kendi 3B modeli (bekleme
## animasyonuyla) çimen bir adacığın üstünde, arkasında sınıf renginde ışık ve
## iki sancak. Model ayrı bir SubViewport'ta çizilir; pencere kapalıyken
## çizilmez ve animasyonu durur.
##
## Ekransız süreçte (testler, sunucu) model kurulmaz; hazır portre gösterilir.

const HERO_SCALE: float = HeroCatalog.MODEL_SCALE
## Bekleme animasyonu yüzünü kapatan kahramanlar duruş pozunda kalır ve salınır
## (bkz. LobbyStage).
const REST_POSE_HEROES: Array[String] = []
## Sınıf renkleri: [açık, koyu, sancak resmi].
const LOOKS: Dictionary = {
	"hero_knight": [Color("7cc4ff"), Color("2a5fd0"), "banner_blue"],
	"hero_archer": [Color("9af0b4"), Color("1f9a78"), "banner_green"],
	"hero_mage": [Color("ffc27a"), Color("d8503c"), "banner_red"],
	"hero_barbarian": [Color("ffd08a"), Color("b8652a"), "banner_yellow"],
	"hero_shadow": [Color("c3b4ff"), Color("4b3cb4"), "banner_blue"],
}
const DEFAULT_LOOK: Array = [Color("ffe08a"), Color("d88f1c"), "banner_yellow"]

var _hero: int = 0
var _model: Node3D
var _portrait: TextureRect
var _swaying: bool = false
var _time: float = 0.0


func _init(hero: int, box: Vector2) -> void:
	_hero = hero
	name = "Showcase%d" % hero
	custom_minimum_size = box
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look: Array = LOOKS.get(HeroCatalog.id_of(hero), DEFAULT_LOOK)

	# Köşeleri yuvarlak fon: içindekiler bu kutuya kırpılır.
	var back := Panel.new()
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_theme_stylebox_override("panel", Ui.box(look[1], look[1], 18.0, 0.0))
	back.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var gradient := Gradient.new()
	gradient.set_color(0, look[0])
	gradient.set_color(1, look[1])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.55)
	texture.fill_to = Vector2(1.05, 1.0)
	texture.width = 128
	texture.height = 64
	var glow := TextureRect.new()
	glow.texture = texture
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(glow)
	var rays := SunRays.new(Color(1, 1, 1, 0.2), box.x * 0.75)
	rays.count = 16
	rays.glow = 0.0
	rays.position = Vector2(box.x * 0.5, box.y * 0.55)
	back.add_child(rays)
	for side: float in [0.0, 1.0]:
		var banner := UiArt.sprite(str(look[2]), Vector2(66, 88))
		banner.position = Vector2(14.0 + side * (box.x - 94.0), -6.0)
		back.add_child(banner)
	var pedestal := UiArt.sprite("pedestal", Vector2(box.x * 0.6, box.x * 0.6 * 224.0 / 384.0))
	pedestal.position = Vector2(box.x * 0.2, box.y - pedestal.size.y * 0.7)
	back.add_child(pedestal)

	if DisplayServer.get_name() == "headless" or not _build_model(back, box):
		_portrait = UiArt.picture(Ui.portrait(HeroCatalog.id_of(hero) + "_full"), Vector2(box.y, box.y))
		_portrait.position = Vector2((box.x - box.y) * 0.5, -box.y * 0.08)
		back.add_child(_portrait)
	visibility_changed.connect(_on_visibility)
	_on_visibility()


## Kahramana kostümünü giydirir ("" klasik görünüş).
func set_costume(costume_id: String) -> void:
	if _model != null:
		CostumeLook.apply(_model, costume_id)
	if _portrait != null:
		_portrait.material = CostumeLook.portrait_material(costume_id)


func _build_model(parent: Control, box: Vector2) -> bool:
	var scene := load(HeroCatalog.model_path(_hero)) as PackedScene
	if scene == null:
		return false
	var container := SubViewportContainer.new()
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(container)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.size = Vector2i(box)
	container.add_child(viewport)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("e6ecff")
	environment.ambient_light_energy = 0.55
	world.environment = environment
	viewport.add_child(world)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.95, 0.86)
	key.light_energy = 0.95
	viewport.add_child(key)
	key.look_at_from_position(Vector3(2.5, 4.5, 7.0), Vector3(0.0, 0.8, 0.0), Vector3.UP)
	_model = scene.instantiate() as Node3D
	# Modeller +Z'ye (kameraya) bakar.
	_model.scale = Vector3.ONE * HERO_SCALE
	viewport.add_child(_model)
	if HeroCatalog.id_of(_hero) in REST_POSE_HEROES:
		_swaying = true
	else:
		var player := _find_animation_player(_model)
		if player != null and player.has_animation(&"idle"):
			player.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
			player.play(&"idle")
			player.seek(float(_hero) * 0.7, true)
	var camera := Camera3D.new()
	camera.fov = 26.0
	viewport.add_child(camera)
	# Ayaklar adacığın üstüne gelsin diye kamera biraz yukarıdan bakar.
	camera.look_at_from_position(Vector3(0.0, 1.3, 5.0), Vector3(0.0, 0.8, 0.0), Vector3.UP)
	return true


func _process(delta: float) -> void:
	if not _swaying or _model == null or LocalProfile.reduce_effects:
		return
	_time += delta
	_model.scale = Vector3(1.0, 1.0 + 0.012 * sin(_time * 2.2), 1.0) * HERO_SCALE
	_model.rotation.y = 0.06 * sin(_time * 1.1)


## Gizliyken animasyon da durur.
func _on_visibility() -> void:
	process_mode = Node.PROCESS_MODE_INHERIT if is_visible_in_tree() else Node.PROCESS_MODE_DISABLED


func _find_animation_player(root: Node) -> AnimationPlayer:
	for child in root.get_children():
		if child is AnimationPlayer:
			return child
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null
