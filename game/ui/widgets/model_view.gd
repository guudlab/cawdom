class_name ModelView
extends SubViewportContainer
## Bir 3B modeli arayüzde saydam zeminle gösterir (tam sayfa ekranların
## "yıldızı": kahraman, silah, canavar). Model kendi SubViewport'unda çizilir,
## kamera modeli kutuya kendisi sığdırır; görünmezken çizilmez.
##
## Ekransız süreçte (testler, sunucu) model kurulmaz: `has_model()` false döner,
## çağıran yerine resim koyar.
##
## Seçenekler (`options`):
##   scale    model ölçeği (1)
##   units    ağ sınırlarının çarpanı; 0,01 ölçekli Meshy modelleri için 100 (1)
##   fill     modelin kutuyu doldurma oranı (0,86)
##   pitch    kameranın yukarıdan bakışı, model boyuna oran (0,18)
##   lift     bakış noktasını yukarı kaydırır, model boyuna oran (0)
##   yaw      modelin dönüklüğü, derece (0)
##   tilt     modelin kendi eğimi, derece (Vector3; yatık duran silahlar için)
##   lean     ekranda yana yatırma, derece (0)
##   spin     kendi ekseninde dönüş hızı, derece/sn (0: dönmez)
##   recentre modeli kendi ortasına al (kökeni tutuş noktası olan silahlar)
##   rim      arkadan vuran ışığın rengi (yoksa arka ışık olmaz)
##   idle     bekleme animasyonunu oynat (true)
##   tall     boya göre sığdır; silah ve kollar yanlardan taşabilir (false)

var model: Node3D
var _viewport: SubViewport
var _camera: Camera3D
var _pivot: Node3D
var _spinner: Node3D
var _options: Dictionary = {}


func _init(path: String, box: Vector2, options: Dictionary = {}) -> void:
	_options = options
	stretch = true
	custom_minimum_size = box
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if DisplayServer.get_name() == "headless":
		return
	var scene := load(path) as PackedScene if ResourceLoader.exists(path) else null
	if scene == null:
		return
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.size = Vector2i(box)
	add_child(_viewport)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("e6ecff")
	environment.ambient_light_energy = float(options.get("ambient", 0.55))
	world.environment = environment
	_viewport.add_child(world)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.95, 0.86)
	key.light_energy = float(options.get("key", 0.95))
	_viewport.add_child(key)
	key.look_at_from_position(Vector3(2.5, 4.5, 7.0), Vector3(0.0, 0.8, 0.0), Vector3.UP)
	if options.has("rim"):
		var rim := DirectionalLight3D.new()
		rim.light_color = options["rim"]
		rim.light_energy = 1.4
		_viewport.add_child(rim)
		rim.look_at_from_position(Vector3(-3.0, 3.0, -6.0), Vector3(0.0, 0.8, 0.0), Vector3.UP)
	_pivot = Node3D.new()
	_pivot.rotation_degrees.z = float(options.get("lean", 0.0))
	_viewport.add_child(_pivot)
	_spinner = Node3D.new()
	_spinner.rotation_degrees.y = float(options.get("yaw", 0.0))
	_pivot.add_child(_spinner)
	model = scene.instantiate() as Node3D
	model.scale = Vector3.ONE * float(options.get("scale", 1.0))
	if options.has("tilt"):
		model.rotation_degrees = options["tilt"]
	_spinner.add_child(model)
	if bool(options.get("idle", true)):
		var player := _animation_player(model)
		if player != null and player.has_animation(&"idle"):
			player.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
			player.play(&"idle")
	_camera = Camera3D.new()
	_camera.fov = 26.0
	_viewport.add_child(_camera)
	set_process(float(options.get("spin", 0.0)) != 0.0)


func has_model() -> bool:
	return model != null


func _ready() -> void:
	if model != null:
		resized.connect(fit)
		fit()


func _process(delta: float) -> void:
	if _spinner == null or LocalProfile.reduce_effects or not is_visible_in_tree():
		return
	_spinner.rotation_degrees.y = fmod(_spinner.rotation_degrees.y + float(_options.get("spin", 0.0)) * delta, 360.0)


## Kamerayı modele sığdırır. Modelin ağı değişince (ör. silah takılınca) yeniden çağrılır.
func fit() -> void:
	if model == null or not model.is_inside_tree():
		return
	var units := float(_options.get("units", 1.0))
	var bounds := _bounds()
	bounds = AABB(bounds.position * units, bounds.size * units)
	# Kutunun kendi boyutu: `resized` anında SubViewport henüz eski boyutunda olabilir.
	var box := size if size.x > 1.0 and size.y > 1.0 else Vector2(_viewport.size)
	var aspect := box.x / maxf(box.y, 1.0)
	var center := bounds.get_center()
	if bool(_options.get("recentre", false)):
		model.position -= _spinner.global_transform.basis.inverse() * center
		center = Vector3.ZERO
	var height := maxf(bounds.size.y, 0.01)
	var width := maxf(maxf(bounds.size.x, bounds.size.z), 0.01)
	# `tall`: yalnızca boya göre sığdır (kolları açık duran kahramanlar küçülmesin).
	var need := maxf(height, width / aspect)
	if bool(_options.get("tall", false)):
		# Boya göre sığdır; yalnızca çok dar kutuda (4:3 ekran) ene göre küçül.
		need = maxf(height, width / aspect * 0.6)
	var distance := (need * 0.5) / tan(deg_to_rad(_camera.fov * 0.5)) / float(_options.get("fill", 0.86))
	center.x = 0.0
	center.z = 0.0
	center.y += height * float(_options.get("lift", 0.0))
	var eye := center + Vector3(0.0, height * float(_options.get("pitch", 0.18)), distance)
	_camera.look_at_from_position(eye, center, Vector3.UP)


func _bounds() -> AABB:
	var out := AABB()
	var first := true
	for node in _pivot.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not mesh.visible:
			continue
		var box: AABB = mesh.global_transform * mesh.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out


func _animation_player(root: Node) -> AnimationPlayer:
	for child in root.get_children():
		if child is AnimationPlayer:
			return child
		var found := _animation_player(child)
		if found != null:
			return found
	return null
