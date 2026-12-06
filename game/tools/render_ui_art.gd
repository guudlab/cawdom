extends SceneTree
## Pencerelerdeki (Sezon Yolu, Karga Kulesi, Kahramanlar) 3B görünümlü resimleri
## CC0 KayKit modellerinden üretir. Çıktı depoya işlenir; oyun yalnızca PNG'leri
## kullanır, model paketleri depoya girmez.
##
## Kullanım (ekran gerekir; sunucuda `xvfb-run` ile):
##   godot --path game -s tools/render_ui_art.gd -- <hex paketi> <zindan paketi> [ad ...]
## Paketler: github.com/KayKit-Game-Assets/KayKit-Medieval-Hexagon-Pack-1.0 ve
## KayKit-Dungeon-Remastered-1.0 depolarının indirildiği klasörler.
## Çıktı: assets/ui/art/<ad>.png

const OUT_DIR: String = "res://assets/ui/art/"
## Kenar yumuşatma için bu kat büyük çizilip küçültülür.
const SUPERSAMPLE: int = 2
## Paketin çimeni fosfor yeşilidir; oyunun yeşiline çekilir.
const GRASS_TINT: Color = Color(0.62, 0.95, 0.6)

## size: çıktı pikseli. view: kameranın gördüğü yükseklik (birim; dik izdüşüm).
## pitch/yaw: kameranın bakış açısı (derece). look: baktığı nokta.
## parts: [model, konum, dönüş (derece), ölçek, çimen boyansın mı].
## gray: taş rengine çevir (kilitli basamak madalyonu).
## fit: kamera modeli kendisi ortalar ve kadraja sığdırır (view/look yok sayılır).
var _shots: Array[Dictionary] = [
	{"name": "tower_floor", "size": Vector2i(288, 256), "view": 2.5, "pitch": 16.0, "look": Vector3(0, 0.88, 0),
		"parts": [["building_tower_base_blue", Vector3.ZERO, 200.0, Vector3(2.3, 1, 2.3)]]},
	{"name": "tower_ground", "size": Vector2i(384, 256), "view": 3.3, "pitch": 16.0, "look": Vector3(0, 1.0, 0),
		"parts": [["hex_grass", Vector3(0, 0, 0), 30.0, Vector3(1.9, 0.6, 1.9), true],
			["rock_single_B", Vector3(-1.25, 0.6, 0.7), 0.0, Vector3.ONE * 2.2],
			["tree_single_A", Vector3(1.3, 0.6, -0.2), 0.0, Vector3.ONE * 2.2],
			["tree_single_B", Vector3(-1.35, 0.6, -0.5), 0.0, Vector3.ONE * 1.7],
			["rock_single_D", Vector3(1.1, 0.6, 1.0), 40.0, Vector3.ONE * 1.8]]},
	{"name": "cloud_a", "fit": true, "size": Vector2i(320, 192), "view": 2.6, "pitch": 14.0, "yaw": 20.0, "look": Vector3(0, 0.9, 0),
		"parts": [["cloud_big", Vector3.ZERO, 0.0, Vector3.ONE]]},
	{"name": "cloud_b", "fit": true, "size": Vector2i(256, 160), "view": 1.7, "pitch": 14.0, "yaw": -30.0, "look": Vector3(0, 0.5, 0),
		"parts": [["cloud_small", Vector3.ZERO, 0.0, Vector3.ONE]]},
	{"name": "road", "size": Vector2i(380, 200), "view_width": 4.0, "pitch": 48.0, "look": Vector3(0, 0.2, 0),
		"parts": [["hex_road_A", Vector3(-6, 0, 0), 0.0, Vector3(1, 0.4, 1), true], ["hex_road_A", Vector3(-4, 0, 0), 0.0, Vector3(1, 0.4, 1), true],
			["hex_road_A", Vector3(-2, 0, 0), 0.0, Vector3(1, 0.4, 1), true], ["hex_road_A", Vector3(0, 0, 0), 0.0, Vector3(1, 0.4, 1), true],
			["hex_road_A", Vector3(2, 0, 0), 0.0, Vector3(1, 0.4, 1), true], ["hex_road_A", Vector3(4, 0, 0), 0.0, Vector3(1, 0.4, 1), true],
			["hex_road_A", Vector3(6, 0, 0), 0.0, Vector3(1, 0.4, 1), true]]},
	{"name": "medal_gold", "size": Vector2i(160, 160), "view": 0.44, "pitch": 62.0, "look": Vector3(0, 0.05, 0),
		"parts": [["coin", Vector3.ZERO, 0.0, Vector3.ONE]]},
	{"name": "medal_stone", "size": Vector2i(160, 160), "view": 0.44, "pitch": 62.0, "look": Vector3(0, 0.05, 0), "gray": true,
		"parts": [["coin", Vector3.ZERO, 0.0, Vector3.ONE]]},
	{"name": "pedestal", "size": Vector2i(384, 224), "view": 2.2, "pitch": 24.0, "look": Vector3(0, 0.3, 0),
		"parts": [["hex_grass", Vector3.ZERO, 30.0, Vector3(1.25, 0.55, 1.25), true]]},
	{"name": "banner_red", "fit": true, "size": Vector2i(192, 256), "view": 3.5, "pitch": 6.0, "yaw": 12.0, "look": Vector3(0, 1.6, 0),
		"parts": [["banner_shield_red", Vector3.ZERO, 0.0, Vector3.ONE]]},
	{"name": "banner_blue", "fit": true, "size": Vector2i(192, 256), "view": 3.5, "pitch": 6.0, "yaw": 12.0, "look": Vector3(0, 1.6, 0),
		"parts": [["banner_shield_blue", Vector3.ZERO, 0.0, Vector3.ONE]]},
	{"name": "banner_yellow", "fit": true, "size": Vector2i(192, 256), "view": 3.5, "pitch": 6.0, "yaw": 12.0, "look": Vector3(0, 1.6, 0),
		"parts": [["banner_shield_yellow", Vector3.ZERO, 0.0, Vector3.ONE]]},
	{"name": "banner_green", "fit": true, "size": Vector2i(192, 256), "view": 3.5, "pitch": 6.0, "yaw": 12.0, "look": Vector3(0, 1.6, 0),
		"parts": [["banner_shield_green", Vector3.ZERO, 0.0, Vector3.ONE]]},
	{"name": "crest", "fit": true, "size": Vector2i(256, 224), "view": 2.0, "pitch": 4.0, "yaw": 8.0, "look": Vector3(0, 0.83, 0),
		"parts": [["sword_shield_gold", Vector3.ZERO, 0.0, Vector3.ONE]]},
]
var _index: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _scan(dir: String) -> void:
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".gltf") or file.ends_with(".glb"):
			_index[file.get_basename().trim_suffix(".gltf")] = dir + "/" + file
	for sub in DirAccess.get_directories_at(dir):
		_scan(dir + "/" + sub)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("Kullanım: -- <hex paketi klasörü> <zindan paketi klasörü> [ad ...]")
		quit(1)
		return
	_scan(args[0])
	_scan(args[1])
	var only := args.slice(2)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for shot in _shots:
		if only.is_empty() or only.has(shot["name"]):
			await _render(shot)
	quit()


func _render(shot: Dictionary) -> void:
	var size: Vector2i = shot["size"]
	var viewport := SubViewport.new()
	viewport.size = size * SUPERSAMPLE
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("dfe8ff")
	environment.ambient_light_energy = 0.5
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	world.environment = environment
	viewport.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -38, 0)
	sun.light_energy = 0.85
	sun.light_color = Color("fff1d6")
	viewport.add_child(sun)
	for part: Array in shot["parts"]:
		var path := str(_index.get(part[0], ""))
		if path == "":
			push_error("Model bulunamadı: %s" % part[0])
			continue
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		document.append_from_file(path, state)
		var node := document.generate_scene(state) as Node3D
		node.position = part[1]
		node.rotation_degrees.y = part[2]
		node.scale = part[3]
		viewport.add_child(node)
		if part.size() > 4 and part[4]:
			for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
				for surface in mesh.mesh.get_surface_count():
					var material := mesh.mesh.surface_get_material(surface).duplicate() as BaseMaterial3D
					material.albedo_color = GRASS_TINT
					mesh.set_surface_override_material(surface, material)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	if shot.has("view_width"):
		camera.keep_aspect = Camera3D.KEEP_WIDTH
		camera.size = shot["view_width"]
	else:
		camera.size = shot["view"]
	viewport.add_child(camera)
	var pitch := deg_to_rad(float(shot.get("pitch", 20.0)))
	var yaw := deg_to_rad(float(shot.get("yaw", 0.0)))
	var look: Vector3 = shot["look"]
	if shot.get("fit", false):
		var box := AABB()
		var first := true
		for mesh: MeshInstance3D in viewport.find_children("*", "MeshInstance3D", true, false):
			var part_box: AABB = mesh.global_transform * mesh.get_aabb()
			box = part_box if first else box.merge(part_box)
			first = false
		look = box.get_center()
		camera.size = maxf(box.size.y, box.size.x * float(size.y) / float(size.x)) * 1.12 + box.size.z * 0.25
	var back := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	camera.look_at_from_position(look + back * 30.0, look)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	if shot.get("gray", false):
		for y in size.y:
			for x in size.x:
				var pixel := image.get_pixel(x, y)
				var light := pixel.get_luminance()
				image.set_pixel(x, y, Color(light * 0.74, light * 0.76, light * 0.95, pixel.a))
	image.save_png(ProjectSettings.globalize_path(OUT_DIR + str(shot["name"]) + ".png"))
	print("[ui-art] ", shot["name"])
	viewport.queue_free()
