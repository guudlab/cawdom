extends Node
## TASLAK (mockup): Sezon Yolu'nun "kasaba yolu" görünümü. Dünya CC0 3B
## modellerden (Kenney Fantasy Town Kit, KayKit City Builder Bits, KayKit
## Medieval Hexagon) kurulur; yol, çimen, su kodla çizilir. Üstüne oyunun kendi
## yazı tipleri ve ödül resimleri konur.
##
##   xvfb-run godot --path game --resolution 2532x1170 -s tools/season_road_preview_run.gd -- \
##       <model klasörü>[,<model klasörü>...] <çıktı.png> <resim klasörü>

const STEP: float = 6.0
const PATH_Z: float = 0.0
const INK: Color = Color("2b1d44")

var _index: Dictionary = {}
var _cache: Dictionary = {}
var _world: Node3D
var _camera: Camera3D
var _ui: Control
var _art: String = "/tmp/sp"
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_run.call_deferred()


func _scan(dir: String) -> void:
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".gltf") or file.ends_with(".glb"):
			var key := file.get_basename()
			if not _index.has(key):
				_index[key] = dir + "/" + file
	for sub in DirAccess.get_directories_at(dir):
		_scan(dir + "/" + sub)


func _model(model_name: String, at: Vector3, yaw: float = 0.0, scale: float = 1.0) -> Node3D:
	var path := str(_index.get(model_name, ""))
	if path == "":
		push_error("model yok: " + model_name)
		return Node3D.new()
	if not _cache.has(model_name):
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		document.append_from_file(path, state)
		var made := document.generate_scene(state) as Node3D
		for child in made.find_children("*", "", true, false):
			child.owner = made
		var packed := PackedScene.new()
		packed.pack(made)
		_cache[model_name] = packed
	var node := (_cache[model_name] as PackedScene).instantiate() as Node3D
	node.position = at
	node.rotation_degrees.y = yaw
	node.scale = Vector3.ONE * scale
	_world.add_child(node)
	return node


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	for dir in args[0].split(","):
		_scan(dir)
	var out := args[1]
	_art = args[2]
	_rng.seed = 11
	_build_world()
	_build_ui()
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("[yol] ", out)
	get_tree().quit()


# --- 3B dünya -----------------------------------------------------------------

func _mat(color: Color, rough: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


func _box(size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = _mat(color)
	mesh.position = at
	_world.add_child(mesh)
	return mesh


## Yüksek çimen terası: üstü çimen, yanı koyu toprak/taş.
func _terrace(center: Vector3, size: Vector2, height: float) -> void:
	_box(Vector3(size.x, height, size.y), center + Vector3(0, height * 0.5 - 0.02, 0), Color("6a7d8c"))
	_box(Vector3(size.x - 0.06, 0.18, size.y - 0.06), center + Vector3(0, height + 0.07, 0), Color("4cb83a"))
	_box(Vector3(size.x + 0.02, 0.08, size.y + 0.02), center + Vector3(0, height - 0.06, 0), Color("3a9a2e"))


func _build_world() -> void:
	_world = Node3D.new()
	add_child(_world)
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("2f6f86")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("e6eeff")
	environment.ambient_light_energy = 0.24
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.environment = environment
	_world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -24, 0)
	sun.light_energy = 0.52
	sun.light_color = Color("fff3dc")
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.55
	sun.directional_shadow_max_distance = 120.0
	_world.add_child(sun)

	# Zemin: çimen; arkada (uzakta) koyu su kanalı, önde (yakında) kumsal + su.
	_box(Vector3(90, 0.2, 30), Vector3(0, -0.1, 0), Color("4cb83a"))
	_box(Vector3(90, 0.2, 5), Vector3(0, -0.25, -10.5), Color("2d6c88"))
	_box(Vector3(90, 0.2, 3.0), Vector3(0, -0.06, 9.3), Color("e8c070"))
	_box(Vector3(90, 0.2, 6), Vector3(0, -0.2, 13.0), Color("1fa6d8"))
	# Arka teraslar (yükseltilmiş çimen bloklar).
	for i in range(-6, 7):
		var x := i * 7.4 + _rng.randf_range(-0.8, 0.8)
		_terrace(Vector3(x, 0, -6.4), Vector2(_rng.randf_range(4.2, 6.0), 3.0), _rng.randf_range(0.7, 1.1))
	# Yol: tek parça plaza şeridi (shader ile parke taşı + bordür).
	var road := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(90, 16)
	road.mesh = plane
	var shader := Shader.new()
	shader.code = ROAD_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	road.material_override = material
	road.position = Vector3(0, 0.02, 0)
	_world.add_child(road)
	# Altın ilerleme şeridi (alınan kısım) ve koyu şerit (kalan).
	_box(Vector3(60, 0.05, 0.34), Vector3(-30 + 3.0, 0.06, PATH_Z), Color("ffcc33"))
	_box(Vector3(60, 0.045, 0.34), Vector3(30 + 3.0, 0.055, PATH_Z), Color("b0507a"))

	# Süsler: yolun arkası (uzak) ve önü (yakın).
	var back: Array = [
		[-14.5, -3.6, "lantern", 0.0, 2.15], [-8.0, -3.9, "fountain-round", 0.0, 2.34], [-3.2, -3.6, "stall-red", 180.0, 1.95],
		[1.0, -3.8, "lantern", 0.0, 2.15], [5.6, -4.0, "stall-bench", 0.0, 2.15], [9.6, -3.8, "cart", 160.0, 2.15],
		[13.4, -3.6, "lantern", 0.0, 2.15], [-11.0, -6.3, "tree-high-round", 0.0, 2.54], [3.0, -6.6, "tree-high-round", 0.0, 2.92],
		[16.5, -6.2, "tree-high", 0.0, 2.73], [-1.0, -6.4, "hedge-large", 0.0, 2.15], [7.5, -6.6, "hedge-large", 0.0, 2.15],
		[-17.0, -6.4, "tree", 0.0, 2.54], [11.8, -6.4, "tree-high", 30.0, 1.95],
	]
	for entry: Array in back:
		_model(entry[2], Vector3(entry[0], 0.02 if entry[1] > -5.0 else 1.0, entry[1]), entry[3], entry[4])
	var front: Array = [
		[-12.0, 4.4, "tree-high-round", 0.0, 2.73], [-5.5, 4.8, "tree", 20.0, 1.95], [-6.4, 4.4, "lantern", 0.0, 1.95],
		[2.2, 5.2, "cart-high", 200.0, 2.34], [8.2, 4.6, "tree-high-round", 0.0, 2.92], [14.0, 4.8, "bench", 0.0, 1.6],
		[-1.4, 5.0, "stall-green", 0.0, 1.95], [-17.5, 4.6, "hedge-large", 0.0, 2.15], [18.5, 5.0, "tree", 0.0, 2.54],
	]
	for entry: Array in front:
		_model(entry[2], Vector3(entry[0], 0.02, entry[1]), entry[3], entry[4])
	# Arka sıra: teras üstünde çalı/ağaç dizisi; ön sıra: çalılar ve çiçekler.
	for i in range(-12, 13):
		var x := i * 3.1 + _rng.randf_range(-0.5, 0.5)
		_model(["bush", "hedge", "tree-high-round", "bush", "tree"][posmod(i, 5)], Vector3(x, 1.0, -7.2 + _rng.randf_range(-0.4, 0.4)), _rng.randf_range(0, 360), 1.9)
		if posmod(i, 3) != 0:
			_model(["tree", "tree-high-round", "bush"][posmod(i, 3)], Vector3(x + 1.2, 0.02, 7.2 + _rng.randf_range(-0.5, 0.5)), _rng.randf_range(0, 360), 1.8)
	# Bölge girişi: kemer + bulutlar (sol kenar).
	_model("wall-arch", Vector3(-18.4, 0.02, -2.6), 90.0, 2.6)
	_model("wall-arch", Vector3(-18.4, 0.02, 2.6), 90.0, 2.6)
	_model("banner-red", Vector3(-18.2, 0.02, -3.6), 90.0, 2.6)
	_model("banner-red", Vector3(-18.2, 0.02, 3.6), 90.0, 2.6)
	for c: Array in [[-23.0, 1.0, -2.0, 7.0], [-22.0, 3.0, 4.0, 8.0], [-24.0, 2.0, 9.0, 8.0], [-21.5, 2.0, -7.0, 6.0]]:
		_model("cloud_big", Vector3(c[0], c[1], c[2]), _rng.randf_range(0, 360), c[3] * 0.45)

	# Basamak düğümleri: yolda altın/taş disk; üstte parlak küre ödül.
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.size = 40.0
	_world.add_child(_camera)
	var look := Vector3(0.4, 0.0, 1.0)
	var pitch := deg_to_rad(52.0)
	_camera.look_at_from_position(look + Vector3(0, sin(pitch), cos(pitch)) * 50.0, look)


const ROAD_SHADER: String = """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 cobble_a : source_color = vec3(0.93, 0.62, 0.62);
uniform vec3 cobble_b : source_color = vec3(0.88, 0.56, 0.58);
uniform vec3 grout : source_color = vec3(0.74, 0.42, 0.48);
uniform vec3 curb : source_color = vec3(0.66, 0.32, 0.42);
uniform vec3 curb_top : source_color = vec3(0.95, 0.68, 0.68);

float box_sdf(vec2 p, vec2 c, vec2 half, float r) {
	vec2 d = abs(p - c) - half + vec2(r);
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

float shape(vec2 p) {
	float d = box_sdf(p, vec2(0.0, 0.0), vec2(60.0, 1.75), 0.6);
	d = min(d, box_sdf(p, vec2(-8.0, -2.4), vec2(3.2, 2.0), 1.4));
	d = min(d, box_sdf(p, vec2(5.0, 2.6), vec2(4.4, 2.0), 1.4));
	d = min(d, box_sdf(p, vec2(-14.0, 2.0), vec2(2.6, 1.8), 1.2));
	return d;
}

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

void fragment() {
	vec2 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz;
	float d = shape(p);
	if (d > 0.36) discard;
	// Altıgen parke: en yakın iki hücre merkezine uzaklık farkı = derz.
	vec2 q = p * 1.5;
	vec2 cell = floor(q);
	float f1 = 9.0; float f2 = 9.0; vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = cell + vec2(float(x), float(y));
			vec2 o = g + 0.5 + (hash2(g) - 0.5) * 0.55;
			float dist = length(q - o);
			if (dist < f1) { f2 = f1; f1 = dist; id = g; }
			else if (dist < f2) { f2 = dist; }
		}
	}
	float edge = smoothstep(0.04, 0.1, f2 - f1);
	vec3 stone = mix(cobble_a, cobble_b, hash2(id).x);
	vec3 col = mix(grout, stone, edge);
	if (d > 0.0) {
		col = d < 0.14 ? curb_top : curb;
	}
	ALBEDO = col;
	ROUGHNESS = 0.95;
}
"""


func _screen(at: Vector3) -> Vector2:
	return _camera.unproject_position(at)


# --- Arayüz -------------------------------------------------------------------

func _tex(path: String) -> Texture2D:
	if path.begins_with("res://"):
		return load(path) as Texture2D
	return ImageTexture.create_from_image(Image.load_from_file(path))


func _add(node: Control) -> Control:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(node)
	return node


func _pic(texture: Texture2D, side: float, center: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.size = Vector2(side, side)
	rect.position = center - rect.size * 0.5
	_add(rect)
	return rect


func _label(text: String, size: int, center: Vector2, color: Color = Color.WHITE, outline: int = 7) -> Label:
	var label := Ui.text(text, size, color, true)
	Ui.outline(label, outline)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(320, size + 18)
	label.position = center - label.size * 0.5
	_add(label)
	return label


## Parlak küre: ödülün rengiyle dolu, üstte beyaz parıltı, mürekkep çizgi.
func _orb(center: Vector2, radius: float, fill: Color, icon: Texture2D, icon_scale: float = 0.86) -> void:
	var orb := OrbDraw.new()
	orb.fill = fill
	orb.radius = radius
	orb.position = center
	_add(orb)
	_pic(icon, radius * 2.0 * icon_scale, center + Vector2(0, -2))


func _tag(text: String, icon: Texture2D, center: Vector2) -> void:
	var tag := Ui.panel(Ui.padded(Ui.box(Color("29b3f0"), INK, 8.0, 0.0), 8, 2, 12, 2))
	var row := Ui.hbox(4)
	tag.add_child(row)
	if icon != null:
		row.add_child(UiArt.picture(icon, Vector2(34, 34)))
	var label := Ui.text(text, 28, Color.WHITE, true)
	Ui.outline(label, 7)
	row.add_child(label)
	_add(tag)
	tag.reset_size()
	tag.position = center - Vector2(tag.size.x * 0.5, tag.size.y)
	var tail := Polygon2D.new()
	tail.color = Color("29b3f0")
	var b := center + Vector2(0, -1)
	tail.polygon = PackedVector2Array([b + Vector2(-10, 0), b + Vector2(10, 0), b + Vector2(0, 12)])
	_ui.add_child(tail)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ui)
	var view := get_viewport().get_visible_rect().size
	var gold := _tex("res://assets/ui/rewards/reward_gold.png")
	var feather := _tex(_art + "/reward_feather.png")
	var gem := _tex(_art + "/reward_gem.png")
	var level := _tex(_art + "/reward_level_point.png")
	var tiers: Array = [
		{"n": 1, "x": -12.0, "fill": Color("c45cff"), "icon": level, "tag": ["60", level], "done": true},
		{"n": 2, "x": -6.0, "fill": Color("ffc933"), "icon": gold, "tag": ["120", gold], "done": true},
		{"n": 3, "x": 0.0, "fill": Color("4fc3ff"), "icon": feather, "tag": ["40", feather], "current": true},
		{"n": 4, "x": 6.0, "fill": Color("ffc933"), "icon": _tex("res://assets/ui/rewards/reward_chest_wood.png"), "tag": ["Sandık", null]},
		{"n": 5, "x": 12.0, "fill": Color("c45cff"), "icon": level, "tag": ["80", level]},
		{"n": 6, "x": 18.0, "fill": Color("4fc3ff"), "icon": gem, "tag": ["10", gem]},
	]
	for tier: Dictionary in tiers:
		var ground := _screen(Vector3(tier["x"], 0.05, PATH_Z))
		var done: bool = tier.get("done", false)
		var current: bool = tier.get("current", false)
		var disc := DiscDraw.new()
		disc.position = ground
		disc.lit = done or current
		_add(disc)
		var orb_center := ground + Vector2(0, -78)
		if current:
			var glow := GlowDraw.new()
			glow.position = orb_center
			_add(glow)
		_orb(orb_center, 58.0, tier["fill"], tier["icon"])
		if done:
			var shadow := _pic(_check_tex(), 78.0, ground + Vector2(6, -8))
			shadow.modulate = Color(INK, 1.0)
			var check := _pic(_check_tex(), 66.0, ground + Vector2(4, -12))
			check.modulate = Color("3ddc4e")
		else:
			_tag(tier["tag"][0], tier["tag"][1], orb_center + Vector2(0, -70))
		_label(str(tier["n"] * 5 - 4 if false else tier["n"]), 30, ground + Vector2(0, 62), Color("b8507a"), 0)
		if current:
			var take := Ui.button("AL", ButtonSkin.Role.PRIMARY, 30, &"ui_confirm")
			take.custom_minimum_size = Vector2(150, 64)
			take.size = take.custom_minimum_size
			take.position = ground + Vector2(-75, 20)
			_add(take)
	_top_bar(view)
	_bottom_bar(view)
	_big_reward_card(view)
	_tooltip("Yeni kahraman için\nMavi Tüy topla!", _screen(Vector3(0, 0, 0)) + Vector2(170, -262))
	_hand(_screen(Vector3(0, 0, 0)) + Vector2(52, -70), 110.0)


func _check_tex() -> Texture2D:
	var svg := FileAccess.get_file_as_string("res://assets/ui/icons/check.svg")
	var image := Image.new()
	image.load_svg_from_string(svg, 4.0)
	return ImageTexture.create_from_image(image)


func _top_bar(view: Vector2) -> void:
	var strip := ColorRect.new()
	strip.color = Color("1d2333")
	strip.size = Vector2(view.x, 74)
	_add(strip)
	var back := Ui.icon_button("chevron_left", ButtonSkin.Role.NEUTRAL, 64.0, 30.0)
	back.position = Vector2(108, 6)
	_add(back)
	var title := _label("SEZON YOLU", 36, Vector2(330, 26))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.position.x = 190
	var sub := _label("KUZGUN ORMANI", 22, Vector2(330, 58), Color("ffd23f"), 6)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	sub.position.x = 190
	# YP sayacı (yıldız + sayı) başlığın yanında.
	_pic(_tex("res://assets/ui/rewards/star_gold.png"), 44, Vector2(560, 36))
	var yp := _label("260", 28, Vector2(640, 36))
	yp.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	yp.position.x = 590
	# Paralar sağda.
	var x := view.x - 108
	for entry: Array in [[_tex(_art + "/reward_gem.png"), "30"], [_tex(_art + "/reward_feather.png"), "85"], [_tex("res://assets/ui/rewards/reward_gold.png"), "2.574"]]:
		var pill := Ui.panel(Ui.padded(Ui.dark_box(22.0, 1.0), 6, 2, 16, 2))
		var row := Ui.hbox(6)
		pill.add_child(row)
		row.add_child(UiArt.picture(entry[0], Vector2(40, 40)))
		row.add_child(Ui.text(entry[1], 22, Color.WHITE, true))
		_add(pill)
		pill.reset_size()
		x -= pill.size.x + 10
		pill.position = Vector2(x, 14)


func _bottom_bar(view: Vector2) -> void:
	var strip := ColorRect.new()
	strip.color = Color(0.11, 0.14, 0.22, 0.92)
	strip.size = Vector2(view.x, 74)
	strip.position = Vector2(0, view.y - 74)
	_add(strip)
	var x := 150.0
	for i in 12:
		var medal := UiArt.sprite("medal_gold" if i == 0 else "medal_stone", Vector2(64 if i == 0 else 54, 64 if i == 0 else 54))
		medal.position = Vector2(x - medal.size.x * 0.5, view.y - 40 - medal.size.y * 0.5)
		_add(medal)
		var n := Ui.text(str(i + 1), 24, Color.WHITE, true)
		Ui.outline(n, 6)
		n.set_anchors_preset(Control.PRESET_FULL_RECT)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		medal.add_child(n)
		x += 108.0


func _big_reward_card(view: Vector2) -> void:
	var card := Ui.panel(Ui.padded(Ui.box(Color("3b2fb8"), INK, 10.0, 4.0), 14, 6, 14, 8))
	var column := Ui.vbox(0)
	card.add_child(column)
	var head := Ui.text("SONRAKİ BÜYÜK ÖDÜL", 17, Color("cfd6ff"), true)
	column.add_child(head)
	var row := Ui.hbox(8)
	column.add_child(row)
	row.add_child(UiArt.picture(_tex("res://assets/ui/rewards/star_gold.png"), Vector2(34, 34)))
	var at := Ui.text("700", 26, Color.WHITE, true)
	Ui.outline(at, 6)
	row.add_child(at)
	var name := Ui.text("YENİ KAHRAMAN", 24, Color.WHITE, true)
	Ui.outline(name, 6)
	column.add_child(name)
	_add(card)
	card.reset_size()
	card.position = Vector2(view.x - 108 - card.size.x - 70, view.y - 74 - card.size.y - 22)
	var hero := _pic(_tex("res://assets/ui/portraits/hero_archer_full.png"), 150, card.position + Vector2(card.size.x + 20, card.size.y * 0.45))
	hero.modulate = Color(0.12, 0.08, 0.3)
	_label("?", 54, card.position + Vector2(card.size.x + 20, card.size.y * 0.4))


func _tooltip(text: String, center: Vector2) -> void:
	var bubble := Ui.panel(Ui.padded(Ui.cream_card(14.0), 20, 8, 20, 10))
	var label := Ui.text(text, 22, INK, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.add_child(label)
	_add(bubble)
	bubble.reset_size()
	bubble.position = center - bubble.size * 0.5
	var tail := Polygon2D.new()
	tail.color = Ui.CREAM
	var b := bubble.position + Vector2(bubble.size.x * 0.3, bubble.size.y - 4)
	tail.polygon = PackedVector2Array([b + Vector2(-14, 0), b + Vector2(14, 0), b + Vector2(0, 18)])
	_ui.add_child(tail)


func _hand(tip: Vector2, side: float) -> void:
	var svg := FileAccess.get_file_as_string(_art + "/hand/hand_point_n.svg").replace("#000000", "#2b1d44")
	var image := Image.new()
	image.load_svg_from_string(svg, side / 32.0)
	for i in 2:
		var hand := TextureRect.new()
		hand.texture = ImageTexture.create_from_image(image)
		hand.size = Vector2(side, side)
		hand.pivot_offset = Vector2(side * 0.44, side * 0.06)
		hand.rotation_degrees = 235.0
		hand.position = tip - hand.pivot_offset + (Vector2(6, 10) if i == 0 else Vector2.ZERO)
		if i == 0:
			hand.modulate = Color(0.1, 0.05, 0.2, 0.35)
		_add(hand)


class OrbDraw extends Control:
	var fill: Color = Color.GOLD
	var radius: float = 50.0

	func _draw() -> void:
		draw_circle(Vector2(0, 6), radius + 4, Color(0.17, 0.11, 0.27, 0.35))
		draw_circle(Vector2.ZERO, radius + 4, Color("2b1d44"))
		draw_circle(Vector2.ZERO, radius, fill.darkened(0.25))
		draw_circle(Vector2(0, -radius * 0.08), radius * 0.9, fill)
		draw_circle(Vector2(0, -radius * 0.18), radius * 0.72, fill.lightened(0.18))
		var shine := PackedVector2Array()
		for i in 24:
			var a := PI + PI * float(i) / 23.0
			shine.append(Vector2(cos(a) * radius * 0.62, sin(a) * radius * 0.42 - radius * 0.38))
		draw_colored_polygon(shine, Color(1, 1, 1, 0.45))


class DiscDraw extends Control:
	var lit: bool = false

	func _draw() -> void:
		var top := Color("ffcf33") if lit else Color("c26a8f")
		var side := Color("e0a21c") if lit else Color("9c4870")
		_ellipse(Vector2(0, 8), Vector2(62, 26), side)
		_ellipse(Vector2.ZERO, Vector2(62, 26), top)
		_ellipse(Vector2(0, -2), Vector2(46, 18), top.lightened(0.15))

	func _ellipse(c: Vector2, r: Vector2, color: Color) -> void:
		var points := PackedVector2Array()
		for i in 40:
			var a := TAU * float(i) / 40.0
			points.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
		draw_colored_polygon(points, color)


class GlowDraw extends Control:
	func _draw() -> void:
		for i in 12:
			var r := 120.0 - i * 8.0
			draw_circle(Vector2.ZERO, r, Color(1.0, 0.95, 0.55, 0.06))
