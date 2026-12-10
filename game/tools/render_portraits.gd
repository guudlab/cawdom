extends SceneTree
## Arayüzdeki portreleri ve boydan görselleri oyunun kendi modellerinden üretir.
## Yeni bir model geldiğinde yeniden çalıştırılır; çıktı depoya işlenir.
## Kahramanlar ve yeni (Meshy) bosslar artık tools/render_portraits_blender.py ile
## çizilir; burada yalnızca henüz eski modeli olanlar kaldı.
##
## Kullanım (ekran gerekir; sunucuda `xvfb-run` ile):
##   godot --path game -s tools/render_portraits.gd [-- ad1 ad2]   (adlar: yalnızca bunlar)
##
## Çıktı: assets/ui/portraits/<ad>.png (yüz, 256x256) ve <ad>_full.png (boydan, 512x512).

const OUT_DIR: String = "res://assets/ui/portraits/"
const FACE_SIZE: int = 256
const FULL_SIZE: int = 512
## Kenar yumuşatma için bu kat büyük çizilip küçültülür.
const SUPERSAMPLE: int = 3

## look: kameranın baktığı nokta (model ~1 birim boyundadır), distance: uzaklık,
## turn: modelin kameraya göre dönüşü (derece), rest: animasyonsuz düz duruş,
## texture: modele giydirilecek doku (isteğe bağlı).
const SUBJECTS: Array[Dictionary] = [
	{"name": "boss_old_root", "path": "res://assets/characters/um/big_mushroomking.glb",
		"texture": "res://assets/characters/um/atlas_monsters.png",
		"look": Vector3(0.0, 2.4, 0.0), "distance": 6.5, "turn": -14.0, "full": false},
	{"name": "boss_star_king", "path": "res://assets/characters/um/flying_goleling_evolved.glb",
		"texture": "res://assets/characters/um/atlas_monsters.png",
		"look": Vector3(0.0, 2.6, 0.0), "distance": 6.5, "turn": -14.0, "full": false},
	{"name": "boss_glacier_wing", "path": "res://assets/characters/um/flying_alpaking_evolved.glb",
		"texture": "res://assets/characters/um/atlas_monsters.png",
		"look": Vector3(0.0, 3.0, 0.0), "distance": 6.5, "turn": -14.0, "full": false},
	{"name": "boss_farm_lord", "path": "res://assets/characters/um/big_orc.glb",
		"texture": "res://assets/characters/um/atlas_monsters.png",
		"look": Vector3(0.0, 2.3, 0.0), "distance": 6.5, "turn": -14.0, "full": false},
	{"name": "boss_gold_dragon", "path": "res://assets/characters/um/flying_dragon_evolved.glb",
		"texture": "res://assets/characters/um/atlas_monsters.png",
		"look": Vector3(0.0, 2.8, 0.0), "distance": 6.5, "turn": -14.0, "full": false},
	{"name": "enemy_thornling", "path": "res://assets/characters/enemies/enemy_thornling/enemy_thornling.glb",
		"look": Vector3(0.0, 0.4, 0.0), "distance": 2.6, "turn": -14.0, "full": false},
	{"name": "enemy_mossback", "path": "res://assets/characters/enemies/enemy_mossback/enemy_mossback.glb",
		"look": Vector3(0.0, 0.4, 0.0), "distance": 2.6, "turn": -14.0, "full": false},
	# KayKit (CC0) kahramanları: 1,6 m boyunda, kendi iskeletleriyle.
	{"name": "hero_barbarian", "path": "res://assets/characters/heroes/hero_barbarian/hero_barbarian.glb",
		"look": Vector3(0.0, 1.13, 0.0), "distance": 2.5, "turn": -18.0, "full": true,
		"full_look": Vector3(0.0, 0.8, 0.0), "full_distance": 4.6},
	{"name": "hero_shadow", "path": "res://assets/characters/heroes/hero_shadow/hero_shadow.glb",
		"look": Vector3(0.0, 1.1, 0.0), "distance": 2.5, "turn": -18.0, "full": true,
		"full_look": Vector3(0.0, 0.8, 0.0), "full_distance": 4.6},
]

## Canavar Defteri'nin sıradan düşmanları (Meshy modelleri). "auto": geniş
## çerçevede çizilir, saydam kenarlar kırpılıp kareye oturtulur (bkz. `_fit`).
const BESTIARY: Array[String] = ["chaser", "spitter", "bat", "slime", "skeleton", "ghost", "imp",
	"flame_skull", "cactus", "crab", "mushroom", "bee", "alien", "squidle", "blue_demon", "pigeon",
	"bunny", "monkroose", "ninja", "hywirl"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var only := OS.get_cmdline_user_args()
	var subjects := SUBJECTS.duplicate()
	for kind in BESTIARY:
		subjects.append({"name": "enemy_" + kind,
			"path": "res://assets/characters/meshy/%s/%s.glb" % [kind, kind],
			"look": Vector3.ZERO, "distance": 0.0, "turn": 20.0, "full": false, "auto": true})
	for subject in subjects:
		var subject_name: String = subject["name"]
		if not only.is_empty() and not only.has(subject_name):
			continue
		await _render(subject, subject["look"], subject["distance"], 24.0, FACE_SIZE, subject_name)
		if subject["full"]:
			await _render(subject, subject.get("full_look", Vector3(0.0, 0.47, 0.0)),
				subject.get("full_distance", 2.75), 22.0, FULL_SIZE, subject_name + "_full")
	quit()


func _render(subject: Dictionary, look: Vector3, distance: float, fov: float, size: int, file: String) -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(size, size) * SUPERSAMPLE
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)

	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.86, 0.9, 1.0)
	environment.ambient_light_energy = 0.75
	var world := WorldEnvironment.new()
	world.environment = environment
	viewport.add_child(world)

	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.96, 0.88)
	key.light_energy = 1.05
	viewport.add_child(key)
	key.look_at_from_position(Vector3(1.5, 2.5, 3.0), Vector3.ZERO)

	var model := (load(subject["path"]) as PackedScene).instantiate() as Node3D
	model.rotation_degrees.y = subject["turn"]
	viewport.add_child(model)
	if subject.has("texture"):
		# Hazır (CC0) modellerin dokusu FBX'e gömülü değildir (bkz. AiEnemy.texture_path).
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load(subject["texture"])
		mat.roughness = 0.85
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = mat
	var player := _find_animation_player(model)
	# Bazı modellerin bekleme duruşunda silah yüzü kapatır; onlar düz duruşta çizilir.
	if player != null and player.has_animation(&"idle") and not subject.get("rest", false):
		player.play(&"idle")
		player.seek(0.4, true)
		player.pause()

	if subject.get("auto", false):
		# Meshy modelleri ~1-1,5 m boyundadır: geniş çerçevede çizilir, sonra
		# saydam kenarlar kırpılıp kareye oturtulur (bkz. aşağıda `_fit`).
		look = Vector3(0.0, 0.75, 0.0)
		distance = 6.0
	var camera := Camera3D.new()
	camera.fov = fov
	viewport.add_child(camera)
	camera.look_at_from_position(look + Vector3(0.0, 0.1, 1.0).normalized() * distance, look)
	camera.current = true

	for i in 4:
		await process_frame
	var image := viewport.get_texture().get_image()
	if subject.get("auto", false):
		image = _fit(image)
	image.resize(size, size, Image.INTERPOLATE_LANCZOS)
	var path := ProjectSettings.globalize_path(OUT_DIR + file + ".png")
	image.save_png(path)
	print("yazıldı: ", path)
	viewport.queue_free()
	await process_frame


## Saydam kenarları kırpar, modeli biraz boşlukla kareye ortalar.
func _fit(image: Image) -> Image:
	var used := image.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return image
	var side := int(maxf(used.size.x, used.size.y) * 1.12)
	var square := Image.create(side, side, false, image.get_format())
	square.fill(Color(0, 0, 0, 0))
	var at := Vector2i((side - used.size.x) / 2, side - used.size.y - int(side * 0.04))
	square.blit_rect(image, used, at)
	return square


func _find_animation_player(node: Node) -> AnimationPlayer:
	for child in node.get_children():
		if child is AnimationPlayer:
			return child
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null
