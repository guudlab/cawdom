extends Node
## TASLAK (mockup) aracı: yeni Sezon Yolu haritasını KayKit 3B modelleriyle kurar,
## üstüne oyunun kendi arayüz parçalarını (düğmeler, kartlar, simgeler) koyar ve
## ekran görüntüsü alır. Onaydan sonra gerçek pencereye taşınacak.
##
## Kullanım (ekran gerekir):
##   xvfb-run godot --path game --resolution 2532x1170 -s tools/season_map_preview_run.gd -- \
##       <hex paketi klasörü> <çıktı.png> [yeni para resimleri klasörü]

const GRASS_TINT: Color = Color(0.4, 0.62, 0.38)
const NATURE_TINT: Color = Color(0.7, 0.85, 0.66)
const HEX_W: float = 2.0
const HEX_ROW: float = 1.7320508
const NODE_STEP: int = 2
const CARD_SHADER: Shader = preload("res://ui/lobby/reward_card.gdshader")
const LOCK_BADGE: Texture2D = preload("res://assets/ui/icons/lock_badge.svg")
const ROYAL_FACE: Array[Color] = [Color("ffd86a"), Color("f08a24"), Color("fff0b0")]

var _index: Dictionary = {}
var _cache: Dictionary = {}
var _world: Node3D
var _camera: Camera3D
var _ui: Control
var _art_dir: String = "/tmp/sp"
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_run.call_deferred()


func _scan(dir: String) -> void:
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".gltf"):
			_index[file.get_basename()] = dir + "/" + file
	for sub in DirAccess.get_directories_at(dir):
		_scan(dir + "/" + sub)


func _model(model_name: String, at: Vector3, yaw: float = 0.0, scale: float = 1.0, tint: Color = Color.WHITE) -> Node3D:
	var path := str(_index.get(model_name, ""))
	if path == "":
		push_error("model yok: " + model_name)
		return Node3D.new()
	if not _cache.has(model_name):
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		document.append_from_file(path, state)
		var made := document.generate_scene(state) as Node3D
		var packed := PackedScene.new()
		for child in made.find_children("*", "", true, false):
			child.owner = made
		packed.pack(made)
		_cache[model_name] = packed
	var node := (_cache[model_name] as PackedScene).instantiate() as Node3D
	node.position = at
	node.rotation_degrees.y = yaw
	node.scale = Vector3.ONE * scale
	if tint != Color.WHITE:
		for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			for surface in mesh.mesh.get_surface_count():
				var material := mesh.mesh.surface_get_material(surface).duplicate() as BaseMaterial3D
				material.albedo_color = tint
				mesh.set_surface_override_material(surface, material)
	_world.add_child(node)
	return node


func _hex(col: int, row: int) -> Vector3:
	return Vector3(col * HEX_W + (HEX_W * 0.5 if posmod(row, 2) == 1 else 0.0), 0.0, row * HEX_ROW)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_scan(args[0])
	var out := args[1]
	if args.size() > 2:
		_art_dir = args[2]
	_rng.seed = 7
	_build_world()
	_build_ui()
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(out)
	print("[harita] ", out)
	get_tree().quit()


# --- 3B dünya -----------------------------------------------------------------

func _build_world() -> void:
	_world = Node3D.new()
	add_child(_world)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("7fd0ff")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("dfe8ff")
	environment.ambient_light_energy = 0.55
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.environment = environment
	_world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 0.9
	sun.light_color = Color("fff1d6")
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.45
	_world.add_child(sun)

	# Satır 0 yol; eksi satırlar uzak (ekranın üstü), artı satırlar yakın.
	# Basamaklar yolda her iki altıgende bir (sütun -10, -8 ... ); ödül resmi
	# hemen üstteki satırda durduğu için orası boş bırakılır.
	var node_cols: Array[int] = []
	for i in range(-6, 6):
		node_cols.append(i * 2 + 1)
	for row in range(-9, 8):
		for col in range(-16, 16):
			var at := _hex(col, row)
			if row == 0:
				_model("hex_road_A", at, 0.0, 1.0, GRASS_TINT)
				continue
			var water := (row >= 3 and col >= 3 and col <= 9 and col + row >= 7) or (row <= -2 and row >= -3 and col >= 9 and col <= 12)
			if water:
				_model("hex_water", at)
				continue
			_model("hex_grass", at, 0.0, 1.0, GRASS_TINT)
			if row == -1 or (row == 1 and node_cols.has(col)):
				if _rng.randf() < 0.25 and not node_cols.has(col) and not node_cols.has(col - 1):
					_model(["barrel", "crate_A_big", "sack", "rock_single_A", "resource_lumber", "flag_yellow"][_rng.randi() % 6], at + Vector3(_rng.randf_range(-0.4, 0.4), 0, _rng.randf_range(-0.3, 0.3)), _rng.randf_range(0, 360))
				continue
			var roll := _rng.randf()
			if row <= -5:
				_model(["mountain_A_grass_trees", "mountain_B_grass_trees", "mountain_C_grass_trees", "trees_A_large", "trees_B_large"][_rng.randi() % 5], at, _rng.randf_range(0, 360), 1.0, NATURE_TINT)
			elif row <= -2 and roll < 0.28:
				_model(["building_windmill_yellow", "building_tavern_green", "building_home_A_blue", "building_home_B_red", "building_market_blue", "building_well_blue", "building_church_red", "building_lumbermill_yellow", "building_blacksmith_blue", "building_tower_A_blue"][_rng.randi() % 10], at, 180.0 + _rng.randf_range(-40, 40))
			elif roll < 0.72:
				_model(["trees_A_large", "trees_B_large", "trees_A_medium", "trees_B_medium", "trees_A_small", "trees_B_small", "tree_single_A", "tree_single_B", "rock_single_C", "trees_A_large"][_rng.randi() % 10], at, _rng.randf_range(0, 360), 1.0, NATURE_TINT)
	# Bölge kapısı: bölge 1 ile 2 arası (basamak 10 ile 11) kale ve bayraklar.
	_model("building_castle_blue", _hex(-4, -2), 180.0)
	_model("flag_blue", _hex(-4, 0) + Vector3(0.0, 0.0, -0.75))
	_model("flag_blue", _hex(-4, 0) + Vector3(0.0, 0.0, 0.75))
	_road()

	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.size = 34.0
	_world.add_child(_camera)
	var look := Vector3(1.0, 0.0, 1.8)
	var pitch := deg_to_rad(48.0)
	_camera.look_at_from_position(look + Vector3(0, sin(pitch), cos(pitch)) * 40.0, look)


## Yol: altıgenlerin üstünde, kenarı koyu taş, ortası açık toprak şerit.
func _road() -> void:
	for layer: Array in [[1.5, 0.02, Color("5e3f27")], [1.28, 0.035, Color("8f6c47")], [0.55, 0.045, Color("9c7a52")]]:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(80.0, 0.04, layer[0])
		mesh.mesh = box
		var material := StandardMaterial3D.new()
		material.albedo_color = layer[2]
		material.roughness = 0.9
		mesh.material_override = material
		mesh.position = Vector3(0, layer[1], 0)
		_world.add_child(mesh)
	# yol kenarında taşlar
	for i in range(-40, 40):
		for side in [-1.0, 1.0]:
			if _rng.randf() < 0.5:
				_model("rock_single_A", Vector3(i * 0.9 + _rng.randf_range(-0.3, 0.3), 0.0, side * 0.82), _rng.randf_range(0, 360), _rng.randf_range(0.35, 0.55))


func _screen(at: Vector3) -> Vector2:
	return _camera.unproject_position(at)


# --- Arayüz -------------------------------------------------------------------

func _tex(path: String) -> Texture2D:
	if path.begins_with("res://"):
		return load(path) as Texture2D
	return ImageTexture.create_from_image(Image.load_from_file(path))


func _pic(texture: Texture2D, side: float, center: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.size = Vector2(side, side)
	rect.position = center - rect.size * 0.5
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(rect)
	return rect


func _label(text: String, size: int, center: Vector2, color: Color = Color.WHITE, outline: int = 6) -> Label:
	var label := Ui.text(text, size, color, true)
	Ui.outline(label, outline)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(260, size + 16)
	label.position = center - label.size * 0.5
	_ui.add_child(label)
	return label


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)
	var view := get_viewport().get_visible_rect().size

	# Basamaklar: yol üzerinde her iki altıgende bir. 10 ve 11 alınmış, 12 sırada.
	var tiers: Array = [
		{"n": 10, "col": -5, "art": "res://assets/ui/rewards/reward_gold.png", "label": "120", "done": true,
			"royal": ["res://assets/ui/rewards/reward_chest_platinum.png", "Platin"]},
		{"n": 11, "col": -3, "art": "res://assets/ui/rewards/reward_chest_wood.png", "label": "Tahta", "done": true},
		{"n": 12, "col": -1, "art": _art_dir + "/reward_level_point.png", "label": "60", "current": true,
			"royal": [_art_dir + "/reward_gem.png", "25"]},
		{"n": 13, "col": 1, "art": _art_dir + "/reward_feather.png", "label": "40", "big": true},
		{"n": 14, "col": 3, "art": "res://assets/ui/rewards/reward_gold.png", "label": "150",
			"royal": ["res://assets/ui/rewards/reward_chest_diamond.png", "Elmas"]},
	]
	# Yolun alınmış kısmı: altın tozlu iz yerine düğümler arasına altın şerit.
	for tier: Dictionary in tiers:
		var ground := _screen(_hex(tier["col"], 0) + Vector3.ZERO)
		var done: bool = tier.get("done", false)
		var current: bool = tier.get("current", false)
		if current:
			var glow := _pic(_radial_glow(), 230.0, ground + Vector2(0, -70))
			glow.modulate = Color(1, 0.95, 0.6, 0.9)
		var medal := UiArt.sprite("medal_gold" if done or current else "medal_stone", Vector2(70, 70))
		medal.position = ground - Vector2(35, 35)
		_ui.add_child(medal)
		var number := Ui.text(str(tier["n"]), 24, Color.WHITE, true)
		number.set_anchors_preset(Control.PRESET_FULL_RECT)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		Ui.outline(number, 6)
		medal.add_child(number)
		var side := 118.0 if tier.get("big", false) else 104.0
		var art := _pic(_tex(tier["art"]), side, ground + Vector2(0, -98))
		var amount := _label(tier["label"], 26, ground + Vector2(0, -36))
		if done:
			art.modulate = Color(1, 1, 1, 0.55)
			amount.modulate = Color(1, 1, 1, 0.55)
			var check := _pic(ButtonSkin.glyph("check") if ButtonSkin.has_art("glyph_check") else Ui.icon("check"), 44.0, ground + Vector2(34, -60))
			check.modulate = Color("7ee0a1")
		if current:
			var take := Ui.button("AL", ButtonSkin.Role.PRIMARY, 28, &"ui_confirm")
			take.custom_minimum_size = Vector2(120, 62)
			take.size = take.custom_minimum_size
			take.position = ground + Vector2(-60, 26)
			_ui.add_child(take)
			amount.position.y -= 4
		if tier.has("royal"):
			_royal_card(tier["royal"], ground + Vector2(0, 205))
	_new_hero_milestone(_screen(_hex(5, 0) + Vector3.ZERO))
	_top_bar(view)
	_region_strip(view)
	# İpucu: tüyü gösteren balon ve el.
	var medal_at := _screen(_hex(1, 0))
	_tooltip("Yeni kahraman için\nMavi Tüy topla!", medal_at + Vector2(0, 160), true)
	_hand(medal_at + Vector2(4, 30), 110.0)


func _radial_glow() -> Texture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 0.9))
	gradient.set_color(1, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 256
	texture.height = 256
	return texture


func _royal_card(royal: Array, center: Vector2) -> void:
	var card := Vector2(132, 148)
	var holder := Control.new()
	holder.size = card
	holder.position = center - card * 0.5
	_ui.add_child(holder)
	var back := Panel.new()
	back.size = card
	var style := Ui.box(Ui.INK, Ui.INK, 18.0, 0.0)
	style.shadow_color = Color(Ui.INK, 0.6)
	style.shadow_size = 1
	style.shadow_offset = Vector2(0, 6)
	back.add_theme_stylebox_override("panel", style)
	holder.add_child(back)
	var face := ColorRect.new()
	face.position = Vector2(4, 4)
	face.size = card - Vector2(8, 8)
	var material := ShaderMaterial.new()
	material.shader = CARD_SHADER
	material.set_shader_parameter("card_size", face.size)
	material.set_shader_parameter("radius", 14.0)
	material.set_shader_parameter("fill_top", Color("9c88ff"))
	material.set_shader_parameter("fill_bottom", Color("6650e2"))
	material.set_shader_parameter("rim", Color("cfc4ff"))
	material.set_shader_parameter("rim_width", 5.0)
	material.set_shader_parameter("glow_center", Vector2(0.5, 0.42))
	material.set_shader_parameter("glow_radius", 0.42)
	material.set_shader_parameter("glow_strength", 0.9)
	face.material = material
	holder.add_child(face)
	var ribbon := Ui.panel(Ui.padded(Ui.box(Ui.RED, Ui.INK, 10.0, 3.0), 8, 0, 8, 1))
	var ribbon_text := Ui.text("KRALİYET", 15, Color.WHITE, true)
	Ui.outline(ribbon_text, 4)
	ribbon.add_child(ribbon_text)
	holder.add_child(ribbon)
	ribbon.position = Vector2(card.x * 0.5 - 46, -12)
	var picture := TextureRect.new()
	picture.texture = _tex(royal[0])
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size = Vector2(92, 92)
	picture.position = Vector2(card.x * 0.5 - 46, 16)
	holder.add_child(picture)
	var label := Ui.text(royal[1], 22, Color.WHITE, true)
	Ui.outline(label, 6)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(card.x, 30)
	label.position = Vector2(0, card.y - 44)
	holder.add_child(label)
	var lock := TextureRect.new()
	lock.texture = LOCK_BADGE
	lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lock.size = Vector2(48, 48)
	lock.pivot_offset = lock.size * 0.5
	lock.rotation_degrees = 14.0
	lock.position = Vector2(card.x - 38, -16)
	holder.add_child(lock)


func _new_hero_milestone(ground: Vector2) -> void:
	var medal := UiArt.sprite("medal_stone", Vector2(70, 70))
	medal.position = ground - Vector2(35, 35)
	_ui.add_child(medal)
	var number := Ui.text("15", 24, Color.WHITE, true)
	number.set_anchors_preset(Control.PRESET_FULL_RECT)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Ui.outline(number, 6)
	medal.add_child(number)
	var rays := _pic(_radial_glow(), 260.0, ground + Vector2(0, -120))
	rays.modulate = Color(0.6, 0.85, 1.0, 0.9)
	var hero := _pic(load("res://assets/ui/portraits/hero_archer_full.png") as Texture2D, 170.0, ground + Vector2(0, -130))
	hero.modulate = Color(0.12, 0.08, 0.3, 1.0)
	_label("?", 64, ground + Vector2(0, -140))
	var ribbon := Ui.panel(Ui.padded(Ui.box(Color("4cc9f0"), Ui.INK, 12.0, 4.0), 12, 0, 12, 2))
	var text := Ui.text("YENİ KAHRAMAN", 18, Color.WHITE, true)
	Ui.outline(text, 5)
	ribbon.add_child(text)
	_ui.add_child(ribbon)
	ribbon.position = ground + Vector2(-82, -62)


func _region_sign(at: Vector2) -> void:
	var sign := UiArt.sprite("banner_blue", Vector2(110, 146))
	sign.position = at - Vector2(55, 120)
	_ui.add_child(sign)
	var label := _label("BÖLGE 2", 22, at + Vector2(0, 40))
	var sub := _label("Sis Bataklığı", 17, at + Vector2(0, 64), Color("ffe9a8"), 5)


func _top_bar(view: Vector2) -> void:
	var shade := TextureRect.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.14, 0.1, 0.27, 0.8))
	gradient.set_color(1, Color(0.14, 0.1, 0.27, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = gradient
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.size = Vector2(view.x, 130)
	_ui.add_child(shade)
	var top := Ui.hbox(14)
	top.position = Vector2(108, 14)
	top.size = Vector2(view.x - 216, 70)
	_ui.add_child(top)
	var back := Ui.icon_button("chevron_left", ButtonSkin.Role.NEUTRAL, 68.0, 30.0)
	top.add_child(back)
	var titles := Ui.vbox(-6)
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(titles)
	var title := Ui.text("SEZON YOLU", 34, Color.WHITE, true)
	Ui.outline(title, 7)
	titles.add_child(title)
	var subtitle := Ui.text("Sezon 1: Kuzgun Şenliği · 25 gün", 17, Color.WHITE, true)
	Ui.outline(subtitle, 5)
	titles.add_child(subtitle)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	# YP: yıldız + çubuk
	var yp := UiArt.picture(load("res://assets/ui/rewards/star_gold.png") as Texture2D, Vector2(52, 52))
	yp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var yp_text := Ui.text("YP", 15, Ui.INK, true)
	yp_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	yp_text.offset_top = 4.0
	yp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	yp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	yp.add_child(yp_text)
	top.add_child(yp)
	var bar_box := Control.new()
	bar_box.custom_minimum_size = Vector2(170, 28)
	bar_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(bar_box)
	var bar := UiBar.new(28.0, Color("5fd06a"))
	bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar.ratio = 0.6
	bar_box.add_child(bar)
	var bar_text := Ui.text("60 / 100", 16, Color.WHITE, true)
	bar_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Ui.outline(bar_text, 4)
	bar_box.add_child(bar_text)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(12, 0)
	top.add_child(gap)
	for entry: Array in [[load("res://assets/ui/rewards/reward_gold.png"), "2.574"],
			[_tex(_art_dir + "/reward_feather.png"), "85"], [_tex(_art_dir + "/reward_gem.png"), "30"]]:
		var pill := Ui.panel(Ui.padded(Ui.dark_box(26.0, 1.0), 6, 3, 18, 3))
		pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var row := Ui.hbox(6)
		pill.add_child(row)
		var icon := UiArt.picture(entry[0], Vector2(42, 42))
		row.add_child(icon)
		var amount := Ui.text(entry[1], 22, Color.WHITE, true)
		row.add_child(amount)
		top.add_child(pill)
	var royal := Ui.button("Kraliyet Yolu", ButtonSkin.Role.PRIMARY, 22)
	royal.custom_minimum_size = Vector2(196, 60)
	royal.size = royal.custom_minimum_size
	royal.position = Vector2(view.x - 108 - 196, 96)
	_ui.add_child(royal)


func _region_strip(view: Vector2) -> void:
	var names := ["Kuzgun Ormanı", "Sis Bataklığı", "Kor Kanyonu", "Taç Kalesi"]
	var row := Ui.hbox(12)
	row.position = Vector2(108, view.y - 38 - 64)
	row.size = Vector2(view.x - 216, 58)
	_ui.add_child(row)
	for i in 4:
		var role := ButtonSkin.Role.PRIMARY if i == 1 else ButtonSkin.Role.QUIET
		var button := Ui.button("%d  %s" % [i + 1, names[i]], role, 19)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 58)
		if i == 0:
			button.text = "✓  " + names[i]
		row.add_child(button)


func _tooltip(text: String, center: Vector2, tail_up: bool = false) -> void:
	var bubble := Ui.panel(Ui.padded(Ui.cream_card(18.0), 22, 10, 22, 12))
	var label := Ui.text(text, 22, Ui.INK, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.add_child(label)
	_ui.add_child(bubble)
	bubble.reset_size()
	bubble.position = center - bubble.size * 0.5
	var tail := Polygon2D.new()
	tail.color = Ui.CREAM
	var edge := bubble.position + Vector2(bubble.size.x * 0.5, 4 if tail_up else bubble.size.y - 4)
	var point := Vector2(0, -18 if tail_up else 18)
	tail.polygon = PackedVector2Array([edge + Vector2(-14, 0), edge + Vector2(14, 0), edge + point])
	_ui.add_child(tail)


func _hand(tip: Vector2, side: float) -> void:
	var svg := FileAccess.get_file_as_string(_art_dir + "/hand/hand_point_n.svg")
	svg = svg.replace("#000000", "#2b1d44")
	var image := Image.new()
	image.load_svg_from_string(svg, side / 32.0)
	var shadow := TextureRect.new()
	shadow.texture = ImageTexture.create_from_image(image)
	shadow.modulate = Color(0.1, 0.05, 0.2, 0.35)
	var hand := TextureRect.new()
	hand.texture = ImageTexture.create_from_image(image)
	# Kenney elinin işaret parmağı sol üstte (yaklaşık 0.22, 0.1).
	for item: TextureRect in [shadow, hand]:
		item.size = Vector2(side, side)
		item.pivot_offset = Vector2(side * 0.44, side * 0.06)
		item.rotation_degrees = -12.0
		item.position = tip - item.pivot_offset
		_ui.add_child(item)
	shadow.position += Vector2(6, 10)
