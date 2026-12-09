extends SceneTree
## Yeni paraların (Mavi Elmas, Mavi Tüy, Seviye Puanı) 3B görünümlü ödül
## resimlerini kodla kurulan alçak poligon modellerden üretir. Çıktı, var olan
## assets/ui/rewards/reward_*.png resimleriyle aynı biçimdedir (256x256, şeffaf,
## mürekkep çizgili).
##
## Kullanım (ekran gerekir; sunucuda `xvfb-run` ile):
##   godot --path game -s tools/render_currency_art.gd -- [çıktı klasörü]

const SIZE: int = 256
const SUPERSAMPLE: int = 3
const INK: Color = Color("2b1a55")
const OUTLINE: int = 7

var _out: String = "res://assets/ui/rewards/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0].trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	await _shot("reward_gem", _gem(), Vector3(-0.0, 0.0, 0.0), 38.0, 20.0)
	await _shot("reward_feather", _feather(), Vector3(0, 0, 0), 62.0, -8.0)
	await _shot("reward_level_point", _level_point(), Vector3.ZERO, 22.0, 24.0)
	quit()


func _flat_material(color: Color, rough: float = 0.35, emit: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic_specular = 0.7
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit
	return m


## Brilyant kesim elmas: düz tabla, sekiz yüzlü taç, sivri alt.
func _gem() -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N: int = 8
	var table: Array[Vector3] = []
	var girdle: Array[Vector3] = []
	for i in N:
		var a := TAU * (float(i) + 0.5) / N
		table.append(Vector3(cos(a) * 0.52, 0.42, sin(a) * 0.52))
		var b := TAU * float(i) / N
		girdle.append(Vector3(cos(b) * 1.0, 0.0, sin(b) * 1.0))
	var tip := Vector3(0, -1.15, 0)
	var top := Vector3(0, 0.42, 0)
	var light := Color("8fe3ff")
	var mid := Color("3fb2ff")
	var deep := Color("1d6fe0")
	for i in N:
		var j := (i + 1) % N
		_tri(st, top, table[j], table[i], Color("c8f3ff"))
		_tri(st, table[i], table[j], girdle[j], light)
		_tri(st, table[i], girdle[j], girdle[i], mid.lerp(light, 0.3 * float(i % 2)))
		_tri(st, girdle[i], girdle[j], tip, deep if i % 2 == 0 else mid)
	st.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.material_override = _flat_material(Color.WHITE, 0.15)
	mesh.rotation_degrees = Vector3(30, 0, -10)
	var root := Node3D.new()
	root.add_child(mesh)
	return root


## Alçak poligon kuzgun tüyü: kıvrık sap, iki yana hafif katlanan bayrak,
## kenarlarında iki çentik; dipte koyu, uçta açık mavi.
func _feather() -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEG: int = 24
	var spine: Array[Vector3] = []
	for i in SEG + 1:
		var t := float(i) / SEG
		spine.append(Vector3(sin(t * 1.4) * 0.35, -1.25 + t * 2.6, 0.0))
	var left: Array[Vector3] = []
	var right: Array[Vector3] = []
	for i in SEG + 1:
		var t := float(i) / SEG
		var w := 0.0
		if t > 0.16:
			w = sin(PI * pow((t - 0.16) / 0.84, 0.55)) * 0.46
		var dir := Vector3.UP
		if i < SEG:
			dir = (spine[i + 1] - spine[i]).normalized()
		elif i > 0:
			dir = (spine[i] - spine[i - 1]).normalized()
		var side := Vector3(dir.y, -dir.x, 0.0)
		var droop := Vector3(0, -0.12, 0) * w
		left.append(spine[i] + side * w * (0.6 if i == 16 else 1.0) + droop + Vector3(0, 0, 0.08 * w))
		right.append(spine[i] - side * w * (0.55 if i == 11 else 0.72) + droop + Vector3(0, 0, 0.08 * w))
	for i in SEG:
		var t := float(i) / SEG
		var c := Color("2f7cf0").lerp(Color("8fe0ff"), t)
		var c2 := Color("1f5fd0").lerp(Color("5cc4ff"), t)
		_tri(st, spine[i], left[i], left[i + 1], c)
		_tri(st, spine[i], left[i + 1], spine[i + 1], c)
		_tri(st, spine[i], spine[i + 1], right[i + 1], c2)
		_tri(st, spine[i], right[i + 1], right[i], c2)
		# arka yüz
		_tri(st, spine[i], left[i + 1], left[i], c)
		_tri(st, spine[i], spine[i + 1], left[i + 1], c)
		_tri(st, spine[i], right[i + 1], spine[i + 1], c2)
		_tri(st, spine[i], right[i], right[i + 1], c2)
	st.generate_normals()
	var vane := MeshInstance3D.new()
	vane.mesh = st.commit()
	vane.material_override = _flat_material(Color.WHITE, 0.55)
	var root := Node3D.new()
	root.add_child(vane)
	# Sap: beyaz, ince silindir parçaları.
	for i in SEG:
		var a: Vector3 = spine[i]
		var b: Vector3 = spine[i + 1]
		var piece := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.05 * (1.0 - float(i + 1) / SEG) + 0.015
		cyl.bottom_radius = 0.05 * (1.0 - float(i) / SEG) + 0.015
		cyl.height = a.distance_to(b)
		cyl.radial_segments = 6
		piece.mesh = cyl
		piece.material_override = _flat_material(Color("eef8ff"), 0.4)
		piece.position = (a + b) * 0.5 + Vector3(0, 0, 0.04)
		piece.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))
		root.add_child(piece)
	root.rotation_degrees = Vector3(-10, 12, -36)
	return root


## Seviye Puanı: mor altıgen kristal, önünde kabartma yukarı ok.
func _level_point() -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var prism := CylinderMesh.new()
	prism.top_radius = 1.0
	prism.bottom_radius = 1.0
	prism.height = 0.55
	prism.radial_segments = 6
	prism.rings = 1
	body.mesh = prism
	body.material_override = _flat_material(Color("8a2fd6"), 0.3)
	body.rotation_degrees = Vector3(90, 0, 30)
	root.add_child(body)
	var bevel := MeshInstance3D.new()
	var cap := CylinderMesh.new()
	cap.top_radius = 0.78
	cap.bottom_radius = 0.98
	cap.height = 0.12
	cap.radial_segments = 6
	cap.rings = 1
	bevel.mesh = cap
	bevel.material_override = _flat_material(Color("b85cf5"), 0.3)
	bevel.rotation_degrees = Vector3(90, 0, 30)
	bevel.position = Vector3(0, 0, 0.33)
	root.add_child(bevel)
	# Ok: gövde + üçgen uç (beyaz-altın).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z0 := 0.36
	var z1 := 0.6
	var outline2d: Array[Vector2] = [Vector2(0, 0.62), Vector2(0.48, 0.08), Vector2(0.2, 0.08),
		Vector2(0.2, -0.55), Vector2(-0.2, -0.55), Vector2(-0.2, 0.08), Vector2(-0.48, 0.08)]
	var col := Color("fff6e0")
	var front: Array[Vector3] = []
	var back: Array[Vector3] = []
	for p in outline2d:
		front.append(Vector3(p.x, p.y, z1))
		back.append(Vector3(p.x, p.y, z0))
	# ön yüz (iki parça: uç üçgeni + gövde dörtgeni)
	_tri(st, front[0], front[6], front[1], col)
	_tri(st, front[2], front[5], front[3], col)
	_tri(st, front[3], front[5], front[4], col)
	for i in outline2d.size():
		var j := (i + 1) % outline2d.size()
		_tri(st, front[i], front[j], back[j], Color("ffd06a"))
		_tri(st, front[i], back[j], back[i], Color("ffd06a"))
	st.generate_normals()
	var arrow := MeshInstance3D.new()
	arrow.mesh = st.commit()
	arrow.material_override = _flat_material(Color.WHITE, 0.4)
	root.add_child(arrow)
	root.rotation_degrees = Vector3(-14, 22, 0)
	return root


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	# Düz gölgeleme için her üçgen kendi köşeleriyle eklenir.
	var n := (b - a).cross(c - a).normalized()
	for v in [a, b, c]:
		st.set_color(color)
		st.set_normal(n)
		st.add_vertex(v)


func _shot(shot_name: String, model: Node3D, look: Vector3, pitch: float, yaw: float) -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(SIZE, SIZE) * SUPERSAMPLE
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_8X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("e6ecff")
	environment.ambient_light_energy = 0.55
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	world.environment = environment
	viewport.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -35, 0)
	sun.light_energy = 0.95
	sun.light_color = Color("fff1d6")
	viewport.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10, 150, 0)
	fill.light_energy = 0.35
	fill.light_color = Color("bcd4ff")
	viewport.add_child(fill)
	viewport.add_child(model)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	viewport.add_child(camera)
	await process_frame
	var box := AABB()
	var first := true
	for mesh: MeshInstance3D in viewport.find_children("*", "MeshInstance3D", true, false):
		var part_box: AABB = mesh.global_transform * mesh.get_aabb()
		box = part_box if first else box.merge(part_box)
		first = false
	look = box.get_center()
	camera.size = maxf(box.size.x, box.size.y) * 1.18
	camera.look_at_from_position(look + Vector3(0, 0, 30), look)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	image = _ink_outline(image)
	image.save_png(ProjectSettings.globalize_path(_out + shot_name + ".png"))
	print("[para] ", shot_name)
	viewport.queue_free()


## Saydam olmayan alanın çevresine mürekkep rengi kalın çizgi ekler (diğer
## ödül resimlerindeki gibi).
func _ink_outline(source: Image) -> Image:
	var w := source.get_width()
	var h := source.get_height()
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var best := 0.0
			for dy in range(-OUTLINE, OUTLINE + 1):
				var yy := y + dy
				if yy < 0 or yy >= h:
					continue
				for dx in range(-OUTLINE, OUTLINE + 1):
					if dx * dx + dy * dy > OUTLINE * OUTLINE:
						continue
					var xx := x + dx
					if xx < 0 or xx >= w:
						continue
					best = maxf(best, source.get_pixel(xx, yy).a)
				if best >= 1.0:
					break
			var ink := Color(INK.r, INK.g, INK.b, best)
			var top := source.get_pixel(x, y)
			out.set_pixel(x, y, ink.blend(top))
	return out
