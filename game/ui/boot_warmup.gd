class_name BootWarmup
extends Node
## Açılışta, stüdyo logosu dururken (motorun açılış görüntüsüyle aynı kare),
## ilk kullanımda donma yapan işleri önceden yapar:
##   1. Arayüz gölgelendiricilerini (düğme, plaka, ödül kartı, yıldız parıltısı,
##      perde...) ekranın altında görünmeden bir kez çizer: gl_compatibility
##      çizicisi gölgelendiriciyi ilk çizildiği anda derler, telefonda bu
##      sayfanın ya da ödül animasyonunun ilk açılışında bir an donma demektir.
##   2. Lobinin ağır 3B sayfalarını (Krallık adası, kahraman sahnesi) kurar ve
##      bir kez ekran dışında çizer (bkz. LobbyScreen.prewarm_steps).
## Her adım ayrı karede çalışır; bitince `finished` yayılır ve açılış
## animasyonu (StudioIntro) o zaman başlar. Böylece bekleme, oyuncuya logo
## biraz daha uzun duruyormuş gibi görünür; oyunun ortasında donma olmaz.
##
## Yalnızca görseldir; oyun durumuna dokunmaz. Ekransız süreçte bir şey yapmaz.

signal finished()

## Her adımdan sonra beklenen kare (çizimin gerçekten yapılması için).
const FRAMES_PER_STEP: int = 2
## Arayüz gölgelendiricileri (dosyadan). Koddan kurulanlar ShaderBank'tan gelir.
const CANVAS_SHADERS: Array[String] = [
	"res://ui/theme/button_skin.gdshader",
	"res://ui/theme/plate.gdshader",
	"res://ui/theme/bar_skin.gdshader",
	"res://ui/theme/star_shine.gdshader",
	"res://ui/widgets/card_sweep.gdshader",
	"res://ui/lobby/reward_beam.gdshader",
	"res://ui/lobby/card_halo.gdshader",
	"res://ui/lobby/season_rail.gdshader",
	"res://ui/lobby/season_icon.gdshader",
	"res://ui/lobby/badge_shine.gdshader",
	"res://ui/lobby/hero_select_backdrop.gdshader",
	"res://ui/hud/boon_card.gdshader",
	"res://ui/hud/boon_candy.gdshader",
]

var _steps: Array[Callable] = []
var _done: bool = false


## `steps`: arayüz ısınmasından sonra sırayla, birer karede çağrılacak işler.
static func start(parent: Node, steps: Array[Callable]) -> BootWarmup:
	var warmup := BootWarmup.new()
	warmup.name = "BootWarmup"
	warmup._steps = steps
	parent.add_child(warmup)
	return warmup


## Isınma bitti mi (bittiyse `finished` beklenmez).
func is_done() -> bool:
	return _done


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		_finish.call_deferred()
		return
	_run()


func _run() -> void:
	var started := Time.get_ticks_msec()
	var canvas := _draw_canvas_shaders()
	await _frames(FRAMES_PER_STEP)
	canvas.queue_free()
	var times: Array[String] = ["arayüz %d" % (Time.get_ticks_msec() - started)]
	for step in _steps:
		var at := Time.get_ticks_msec()
		if step.is_valid():
			step.call()
		await _frames(FRAMES_PER_STEP)
		times.append("%s %d" % [step.get_object().name if step.get_object() is Node else "?", Time.get_ticks_msec() - at])
	print("[ısınma] açılış ısınması %d ms (%s)" % [Time.get_ticks_msec() - started, ", ".join(times)])
	_finish()


func _finish() -> void:
	_done = true
	finished.emit()
	queue_free()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## Her arayüz gölgelendiricisi için küçük, neredeyse saydam bir kare. En alta
## (CanvasLayer -100) konur: üstündeki açılış ekranı onu örter.
func _draw_canvas_shaders() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = "UiShaderWarmup"
	layer.layer = -100
	add_child(layer)
	var shaders: Array[Shader] = []
	for path in CANVAS_SHADERS:
		var shader := load(path) as Shader
		if shader != null:
			shaders.append(shader)
	for code in [ModeCurtain.BACKDROP_SHADER, UiPortrait.MASK_SHADER,
			StudioIntro.SHINE_SHADER]:
		if (code as String).strip_edges().begins_with("shader_type canvas_item"):
			shaders.append(ShaderBank.of(code))
	shaders.append(CostumeLook.canvas_shader())
	var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var white := ImageTexture.create_from_image(image)
	for i in shaders.size():
		var rect := TextureRect.new()
		rect.texture = white
		rect.position = Vector2(i * 4, 0)
		rect.size = Vector2(4, 4)
		rect.modulate.a = 0.02
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var material := ShaderMaterial.new()
		material.shader = shaders[i]
		rect.material = material
		layer.add_child(rect)
	return layer


## 3B gölgelendiriciler (dosyadan); kendi sayfaları ilk açıldığında derlenirdi.
const SPATIAL_SHADERS: Array[String] = [
	"res://assets/kingdom/ground/hex_ground.gdshader",
	"res://assets/environment/ground/ground.gdshader",
	"res://assets/environment/canyon/lava.gdshader",
]


## Kapalı bir sayfanın 3B görünümünü bir kez, ekranda göstermeden çizdirir.
## Kameranın önüne kısa süreliğine sayfaların kendi gölgelendiricileriyle
## küçük örnek düzlemler de konur. Görünümün eski güncelleme kipine döner.
static func render_once(viewport: SubViewport, samples_parent: Node) -> void:
	if viewport == null or not viewport.is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var tree := viewport.get_tree()
	var old_mode := viewport.render_target_update_mode
	var resized := viewport.size.x < 16 or viewport.size.y < 16
	if resized:
		viewport.size = Vector2i(320, 180)
	var samples := _spatial_samples(viewport.get_camera_3d())
	for sample in samples:
		samples_parent.add_child(sample)
	if old_mode != SubViewport.UPDATE_ALWAYS:
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	for i in FRAMES_PER_STEP:
		await tree.process_frame
	for sample in samples:
		sample.queue_free()
	if is_instance_valid(viewport) and viewport.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		viewport.render_target_update_mode = old_mode


static func _spatial_samples(camera: Camera3D) -> Array[MeshInstance3D]:
	var samples: Array[MeshInstance3D] = []
	if camera == null:
		return samples
	var shaders: Array[Shader] = []
	for path in SPATIAL_SHADERS:
		var shader := load(path) as Shader
		if shader != null:
			shaders.append(shader)
	shaders.append(CostumeLook.spatial_shader())
	var forward := -camera.global_basis.z
	var center := camera.global_position + forward * 3.0
	for i in shaders.size():
		var sample := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(0.05, 0.05)
		var material := ShaderMaterial.new()
		material.shader = shaders[i]
		plane.material = material
		sample.mesh = plane
		sample.position = center + camera.global_basis.x * (0.06 * i)
		samples.append(sample)
	return samples
