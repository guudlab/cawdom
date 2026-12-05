extends SceneTree
## Karga Yoldaş görünüşlerinin arayüz görsellerini oyunun kendi kargasından
## (CrowPet) üretir. Görünüş eklenince yeniden çalıştırılır; çıktı depoya işlenir.
##
## Kullanım (ekran gerekir; sunucuda `xvfb-run` ile):
##   godot --path game -s tools/render_pets.gd
##
## Çıktı: assets/ui/pets/crow_<görünüş>.png (256x256, saydam).

const OUT_DIR: String = "res://assets/ui/pets/"
const SIZE: int = 256
const SUPERSAMPLE: int = 3


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for id in PetRules.ids():
		await _render(id)
	quit()


func _render(id: String) -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(SIZE, SIZE) * SUPERSAMPLE
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.86, 0.9, 1.0)
	environment.ambient_light_energy = 0.8
	var world := WorldEnvironment.new()
	world.environment = environment
	viewport.add_child(world)
	var key := DirectionalLight3D.new()
	key.light_energy = 1.1
	viewport.add_child(key)
	key.look_at_from_position(Vector3(1.5, 2.5, 3.0), Vector3.ZERO)
	var crow := CrowPet.new()
	crow.set_skin(id)
	crow.rotation_degrees.y = 145.0
	crow.set_process(false)
	viewport.add_child(crow)
	var camera := Camera3D.new()
	camera.fov = 30.0
	viewport.add_child(camera)
	var look := Vector3(0.0, 0.12, 0.0)
	camera.look_at_from_position(look + Vector3(0.0, 0.35, 1.0).normalized() * 2.6, look)
	camera.current = true
	for i in 4:
		await process_frame
	var image := viewport.get_texture().get_image()
	image.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	var path := ProjectSettings.globalize_path(OUT_DIR + "crow_" + id + ".png")
	image.save_png(path)
	print("yazıldı: ", path)
	viewport.queue_free()
	await process_frame
