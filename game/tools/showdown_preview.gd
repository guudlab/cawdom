extends SceneTree
## TASLAK aracı (oyuna girmez): Kuzgun Kapışı tekli modunun görünüşü. Gerçek
## oyunu Kum Harabeleri haritasında açar, sahneye 9 rakip kahraman, kırılır
## sandıklar, daralan zehir alanı ve mod arayüzünü ekleyip görüntü alır.
## Rakiplerin hepsi yapay zekâ olacak ama oyuncuya hiçbir yerde "bot" denmez.
##   xvfb-run godot --path game --resolution 1560x720 -s tools/showdown_preview.gd -- \
##       --solo --touch --chapter=5 --out=/tmp/showdown
## (Bölüm 5 açık olmalı: test kaydında chapters_cleared = 4.)

const RIVALS: Array[String] = ["AyazKurt", "zeynep07", "KaraPençe", "Mert_TR", "Gölgeİz",
	"ElifYıldız", "Baykuş34", "deniz.k", "Alpay"]
const CRATE: String = "res://assets/props/prop_crate_a.glb"
const FEATHER: String = "res://assets/ui/rewards/reward_feather.png"

var _elapsed: float = 0.0
var _done: bool = false
var _out: String = "/tmp/showdown"
var _zone_radius: float = 15.0
var _crates: Array[Vector3] = []
## Oyuncu başı can çubukları: ad, seviye, can sayısı, Güç Tüyü.
var _players: Array[Dictionary] = []
## Rakiplerin örnek can oranları (biri yeni hasar yemiş).
const RIVAL_HP: Array[float] = [1.0, 0.82, 0.38, 0.64, 1.0, 0.9, 0.55, 1.0, 0.2]
## Sandıkların canları (taslak): 1400 tam, biri vurulmuş, biri neredeyse kırık.
const CRATE_HP: Array[Dictionary] = [{"hp": 240, "trail": 240}, {"hp": 96, "trail": 150},
	{"hp": 240, "trail": 240}, {"hp": 180, "trail": 180}, {"hp": 240, "trail": 240},
	{"hp": 240, "trail": 240}, {"hp": 52, "trail": 52}]


func _initialize() -> void:
	(load("res://ui/studio_intro.gd") as Script).set("skip", true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.substr(6)
	DirAccess.make_dir_recursive_absolute(_out)
	var scene := (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene


func _process(delta: float) -> bool:
	_elapsed += delta
	if not _done and _elapsed > 9.0:
		_done = true
		_shoot()
	return false


func _shoot() -> void:
	var roster := root.find_child("PlayerRoster", true, false)
	var me: Node3D = roster.call("local_avatar") if roster != null else null
	if me == null:
		push_error("[kapışma] yerel oyuncu yok")
		quit()
		return
	var world := me.get_parent() as Node3D
	# Kuklaları, düşmanları ve Yoldaş'ı gizle: bu sahne tekli modu taklit eder.
	for node in root.find_children("*", "Node3D", true, false):
		var script := node.get_script() as Script
		if node == me or script == null:
			continue
		var path := script.resource_path
		if path.contains("/enemies/") or path.ends_with("player/player.gd"):
			(node as Node3D).visible = false
			node.set_process(false)
			node.set_physics_process(false)
	var center := Vector3(me.position.x, 0.0, me.position.z)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# Rakipler: oyuncunun çevresinde, gerçek oyuncu gibi ad ve seviye.
	var spots := [Vector3(-6.6, 0, -0.9), Vector3(5.8, 0, -2.4), Vector3(-4.6, 0, 1.4), Vector3(3.6, 0, 2.6),
		Vector3(3, 0, -12), Vector3(-3, 0, 11), Vector3(13, 0, -12), Vector3(-14, 0, -10), Vector3(16, 0, 9)]
	for i in RIVALS.size():
		var hero := rng.randi_range(0, HeroCatalog.count() - 1)
		var model := (load(HeroCatalog.model_path(hero)) as PackedScene).instantiate() as Node3D
		world.add_child(model)
		model.position = center + spots[i]
		model.rotation.y = rng.randf_range(0.0, TAU)
		_play_idle(model)
		var feathers := rng.randi_range(0, 4)
		var top_hp := int(round([130, 90, 80][hero % 3] * (1.0 + 0.08 * feathers)))
		var hp := int(top_hp * RIVAL_HP[i])
		_players.append({"at3": center + spots[i] + Vector3(0, 2.05, 0), "name": RIVALS[i],
			"level": rng.randi_range(3, 14), "hp": hp, "max": top_hp,
			"trail": mini(top_hp, hp + (30 if i == 2 else 0)), "feathers": feathers, "me": false})
	_players.append({"at3": me.position + Vector3(0, 2.05, 0), "name": "GizliŞövalye", "level": 3,
		"hp": 130, "max": 138, "trail": 130, "feathers": 3, "me": true})
	# Kırılır sandıklar: belli yerlerde, canı biten sandık Güç Tüyü düşürür.
	var crate_spots := [Vector3(-3.4, 0, -2.6), Vector3(8.2, 0, 0.8), Vector3(-8.2, 0, 1.0), Vector3(9, 0, -9),
		Vector3(1, 0, 12), Vector3(-7, 0, 12), Vector3(2.4, 0, 4.2)]
	for i in crate_spots.size():
		var crate := (load(CRATE) as PackedScene).instantiate() as Node3D
		world.add_child(crate)
		crate.position = center + crate_spots[i]
		crate.scale = Vector3.ONE * 0.9
		crate.rotation.y = rng.randf_range(-0.4, 0.4)
		_crates.append(center + crate_spots[i] + Vector3(0, 1.55, 0))
	# Kırılmış bir sandık: yerde parlayan Güç Tüyü.
	_pickup(world, center + Vector3(1.8, 0.0, -2.6))
	_pickup(world, center + Vector3(-1.2, 0.0, 3.2))
	# Daralan zehir alanı: halkanın dışı yeşil sis.
	_zone(world, center, _zone_radius)
	# Tekli modda takım kartı yok: HUD'daki Yoldaş kartı gizlenir.
	for label in root.find_children("*", "Label", true, false):
		if (label as Label).text == "Yoldaş":
			var box: Node = label
			while box != null and not box is PanelContainer:
				box = box.get_parent()
			if box != null:
				(box as Control).modulate.a = 0.0
	# Arayüz.
	var layer := CanvasLayer.new()
	layer.layer = 40
	root.add_child(layer)
	var hud := (load("res://tools/showdown_overlay.gd") as GDScript).new() as Control
	layer.add_child(hud)
	await process_frame
	var camera := root.get_viewport().get_camera_3d()
	var bars: Array = []
	for i in _crates.size():
		if camera.is_position_behind(_crates[i]):
			continue
		var item := CRATE_HP[i].duplicate()
		item["max"] = 240
		item["at"] = camera.unproject_position(_crates[i])
		bars.append(item)
	hud.call("set_crates", bars)
	var heads: Array = []
	for item in _players:
		if camera.is_position_behind(item["at3"]):
			continue
		var entry: Dictionary = item.duplicate()
		entry["at"] = camera.unproject_position(item["at3"])
		heads.append(entry)
	hud.call("set_players", heads)
	# Oyunun kendi baş üstü yazısı yerine yeni çubuklar çizilir.
	for node in root.find_children("*", "Control", true, false):
		var own := node.get_script() as Script
		if own != null and own.resource_path.ends_with("world_overlay.gd"):
			(node as Control).modulate.a = 0.0
	# Oyun başı: hedef yazısı ve 3-2-1.
	hud.call("show_start")
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out + "/0-baslangic.png")
	print("[kapışma] ", _out + "/0-baslangic.png")
	hud.call("hide_start")
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out + "/1-oyun-ici.png")
	print("[kapışma] ", _out + "/1-oyun-ici.png")
	# Kuşbakışı: haritanın tamamı, halka ve sandıklar.
	var top := Camera3D.new()
	world.add_child(top)
	top.projection = Camera3D.PROJECTION_ORTHOGONAL
	top.size = 44.0
	top.position = center + Vector3(0, 60, 30)
	top.look_at(center, Vector3.UP)
	top.make_current()
	hud.call("set_overview", true)
	for node in root.find_children("*", "Control", true, false):
		var script := node.get_script() as Script
		if script != null and (script.resource_path.ends_with("world_overlay.gd")
				or script.resource_path.ends_with("touch_controls.gd")):
			(node as Control).modulate.a = 0.0
	_zone_labels(world, center)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out + "/2-harita.png")
	print("[kapışma] ", _out + "/2-harita.png")
	quit()


func _play_idle(model: Node3D) -> void:
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player == null:
		return
	for anim_name in player.get_animation_list():
		if str(anim_name).to_lower().contains("idle"):
			player.play(anim_name)
			return


func _label(world: Node3D, at: Vector3, text: String, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = Ui.FONT_BODY
	label.font_size = 44
	label.outline_size = 14
	label.modulate = color
	label.outline_modulate = Color(Ui.NIGHT, 0.9)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.006
	label.position = at
	world.add_child(label)


func _feather_badge(world: Node3D, at: Vector3, count: int) -> void:
	var icon := Sprite3D.new()
	icon.texture = load(FEATHER)
	icon.pixel_size = 0.0028
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.no_depth_test = true
	icon.position = at + Vector3(-0.28, 0, 0)
	world.add_child(icon)
	var label := Label3D.new()
	label.text = "%d" % count
	label.font = Ui.FONT_DISPLAY
	label.font_size = 56
	label.outline_size = 16
	label.modulate = Color("7cc8ff")
	label.outline_modulate = Ui.NIGHT
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.006
	label.position = at + Vector3(0.22, 0, 0)
	world.add_child(label)


func _bar(world: Node3D, at: Vector3, ratio: float) -> void:
	var label := Label3D.new()
	var full := int(round(ratio * 8.0))
	label.text = "■".repeat(full) + "□".repeat(8 - full)
	label.font_size = 40
	label.outline_size = 8
	label.modulate = Color("ffc758") if ratio > 0.5 else Color("ff8a3d")
	label.outline_modulate = Ui.NIGHT
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.0045
	label.position = at
	world.add_child(label)


func _pickup(world: Node3D, at: Vector3) -> void:
	var icon := Sprite3D.new()
	icon.texture = load(FEATHER)
	icon.pixel_size = 0.0045
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.position = at + Vector3(0, 0.8, 0)
	world.add_child(icon)
	var glow := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.9
	disc.bottom_radius = 0.9
	disc.height = 0.04
	glow.mesh = disc
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.45, 0.78, 1.0, 0.55)
	glow.material_override = mat
	glow.position = at + Vector3(0, 0.05, 0)
	world.add_child(glow)


## Halkanın dışını kaplayan yarı saydam yeşil zemin ve halkanın kenarında duvar.
func _zone(world: Node3D, center: Vector3, radius: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outer := 80.0
	var steps := 96
	for i in steps:
		var a0 := TAU * float(i) / float(steps)
		var a1 := TAU * float(i + 1) / float(steps)
		var p0 := Vector3(cos(a0), 0, sin(a0))
		var p1 := Vector3(cos(a1), 0, sin(a1))
		st.add_vertex(p0 * radius)
		st.add_vertex(p0 * outer)
		st.add_vertex(p1 * radius)
		st.add_vertex(p1 * radius)
		st.add_vertex(p0 * outer)
		st.add_vertex(p1 * outer)
	var ring := MeshInstance3D.new()
	ring.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(0.36, 0.85, 0.3, 0.42)
	ring.material_override = mat
	ring.position = center + Vector3(0, 0.12, 0)
	world.add_child(ring)
	var wall := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 2.4
	cyl.cap_top = false
	cyl.cap_bottom = false
	cyl.radial_segments = 96
	wall.mesh = cyl
	var wall_mat := StandardMaterial3D.new()
	wall_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wall_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wall_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	wall_mat.albedo_color = Color(0.55, 1.0, 0.4, 0.35)
	wall.material_override = wall_mat
	wall.position = center + Vector3(0, 1.2, 0)
	world.add_child(wall)


func _zone_labels(world: Node3D, center: Vector3) -> void:
	_label(world, center + Vector3(0, 1, -_zone_radius - 3.0), "ZEHİR", Color("b6ff8a"))
