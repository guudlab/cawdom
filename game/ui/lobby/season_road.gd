class_name SeasonRoad
extends Control
## Sezon Yolu'nun "kasaba yolu" görünümü (Kaan, 2026-12-09): yandan kayan 3B
## bir kasaba meydanı; pembe parke taşı yolun üstünde her basamak bir düğüm.
##   - Düğümde yolda altın/pembe disk, üstünde parlak ödül küresi (ücretsiz
##     şerit) ve üstünde miktar etiketi; alınmışsa yeşil tik, alınabilirse "AL".
##   - Düğümün altında, çimende küçük Kraliyet kartı (kilitli ya da alınabilir).
##   - Altta büyük numaralı sayfa düğmeleri: her sayfa PAGE basamak; dokununca
##     yol oraya kayar.
## Dünya CC0 modellerden kurulur (assets/season_road, bkz. LICENSES-CC0.md);
## yol, çimen ve su kodla çizilir. Kaydırma ScrollContainer'la yapılır, kamera
## kaydırmayı izler (dik izdüşüm: dünya x'i ekranda doğrusal kayar).

signal tier_pressed(track: String, tier: int)

## Basamaklar arası dünya birimi.
const STEP: float = 6.0
## Bir basamağın ekranda kapladığı genişlik (tuval pikseli).
const TIER_PX: float = 250.0
## Sayfa (alt düğme) başına basamak.
const PAGE: int = 5
const PAD: float = 9.0
const ORB: float = 116.0
const NAV_H: float = 112.0
## Ödül görünümü (taslak karşılaştırma için): "a" kaide, "b" sade disk, "c" kart.
static var look: String = "b"
const PITCH: float = 52.0
const INK: Color = Color("2b1d44")
const ORB_SHADER: Shader = preload("res://ui/lobby/reward_orb.gdshader")
const CARD_SHADER: Shader = preload("res://ui/lobby/reward_card.gdshader")
const LOCK_BADGE: Texture2D = preload("res://assets/ui/icons/lock_badge.svg")
const MODELS: String = "res://assets/season_road/"
const CLOUD: String = "res://assets/kingdom/cloud_big.gltf"
const ORB_FILL: Dictionary = {"gold": Color("ffc933"), "chest": Color("ffb43a"), "materials": Color("6fdc8c"),
	"item": Color("ff8a4c"), "costume": Color("ff6fa8"), "shards": Color("b48cff"),
	"feathers": Color("4fc3ff"), "gems": Color("58a8ff"), "level_points": Color("c45cff")}

var _state: Dictionary = {}
var _reached: int = 0
var _count: int = 0
var _built: bool = false
var _container: SubViewportContainer
var _viewport: SubViewport
var _world: Node3D
var _camera: Camera3D
var _scroll: ScrollContainer
var _strip: Control
var _nav: HBoxContainer
var _progress_lit: MeshInstance3D
var _progress_dim: MeshInstance3D
var _discs: Array[MeshInstance3D] = []
var _k: float = 40.0
var _ground_y: float = 300.0
var _rng := RandomNumberGenerator.new()
var _cache: Dictionary = {}
var _lit_material: StandardMaterial3D
var _dim_material: StandardMaterial3D


func _init() -> void:
	name = "SeasonRoad"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--road-look="):
			look = arg.trim_prefix("--road-look=")
	clip_contents = true
	_container = SubViewportContainer.new()
	_container.name = "World"
	_container.stretch = true
	_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_container)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_container.add_child(_viewport)

	_scroll = ScrollContainer.new()
	_scroll.name = "Tiers"
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_bottom = -NAV_H
	add_child(_scroll)
	_strip = Control.new()
	_strip.name = "Strip"
	_strip.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.add_child(_strip)
	_scroll.get_h_scroll_bar().value_changed.connect(func(_v: float) -> void: _follow())

	var nav_back := ColorRect.new()
	nav_back.name = "NavBack"
	nav_back.color = Color(0.11, 0.13, 0.22, 0.94)
	nav_back.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nav_back.offset_top = -NAV_H
	nav_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(nav_back)
	_nav = HBoxContainer.new()
	_nav.name = "Pages"
	_nav.alignment = BoxContainer.ALIGNMENT_CENTER
	_nav.add_theme_constant_override("separation", 18)
	_nav.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_nav.offset_top = -NAV_H
	add_child(_nav)
	resized.connect(_relayout)


## Basamakları ve dünyayı gösterir. `state`: SeasonRules.state_of.
func show_state(state: Dictionary, reached: int) -> void:
	_state = state
	_reached = reached
	_count = SeasonRules.tier_count()
	if not _built:
		_built = true
		_build_world()
	_update_progress()
	_relayout()


## Kaydırmayı bu basamak ekranın solundan ikinci sırada olacak şekilde ayarlar.
func scroll_to_tier(tier: int, animate: bool = false) -> void:
	var target := maxf(0.0, (_tier_x(tier) - (-PAD)) * _k - size.x * 0.3)
	if animate and not LocalProfile.reduce_effects:
		create_tween().tween_property(_scroll, "scroll_horizontal", int(target), 0.35) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_scroll.scroll_horizontal = int(target)
		_follow()


## Orta noktası `tier` basamağının küresi olan dünya noktasının ekran konumu
## (ipucu eli için).
func orb_global_position(tier: int) -> Vector2:
	return _strip.get_global_transform() * Vector2((_tier_x(tier) + PAD) * _k, _ground_y - 84.0)


func _tier_x(tier: int) -> float:
	return float(tier - 1) * STEP


# --- Yerleşim -----------------------------------------------------------------

func _relayout() -> void:
	if not _built or size.x <= 0.0:
		return
	var view_h := size.y - NAV_H
	_k = TIER_PX / STEP
	_camera.size = size.x / _k
	var length := _tier_x(_count) + PAD * 2.0
	_strip.custom_minimum_size = Vector2(length * _k, view_h)
	_ground_y = _road_screen_y()
	_follow()
	_rebuild_overlay()
	_rebuild_nav()


func _follow() -> void:
	if _camera == null:
		return
	var center := -PAD + (float(_scroll.scroll_horizontal) + size.x * 0.5) / _k
	var look := Vector3(center, 0.0, _look_z())
	var pitch := deg_to_rad(PITCH)
	_camera.look_at_from_position(look + Vector3(0, sin(pitch), cos(pitch)) * 50.0, look)
	_highlight_page()


## Kameranın baktığı z. Dik izdüşümde zemindeki dz farkı ekranda
## dz * sin(eğim) birim aşağı kayar; yol (z = 0) _ground_y pikselinde dursun.
func _look_z() -> float:
	return (size.y * 0.5 - _ground_y) / (_k * sin(deg_to_rad(PITCH)))


## Yolun ekrandaki yüksekliği: etiketler üstte, Kraliyet kartları altta sığsın.
func _road_screen_y() -> float:
	var view_h := size.y - NAV_H
	return clampf(view_h * 0.42, 200.0, view_h - 250.0)


# --- 3B dünya -----------------------------------------------------------------

func _piece(model: String, at: Vector3, yaw: float = 0.0, scale: float = 1.0) -> Node3D:
	var path := MODELS + model + (".gltf" if ResourceLoader.exists(MODELS + model + ".gltf") else ".glb")
	if model == "cloud_big":
		path = CLOUD
	if not _cache.has(path):
		_cache[path] = load(path)
	var scene := _cache[path] as PackedScene
	if scene == null:
		return Node3D.new()
	var node := scene.instantiate() as Node3D
	node.position = at
	node.rotation_degrees.y = yaw
	node.scale = Vector3.ONE * scale
	_world.add_child(node)
	return node


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m


func _box(size3: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size3
	mesh.mesh = box
	mesh.material_override = _mat(color)
	mesh.position = at
	_world.add_child(mesh)
	return mesh


func _build_world() -> void:
	_rng.seed = 20261209
	_world = Node3D.new()
	_world.name = "Town"
	_viewport.add_child(_world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2f6f86")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e6eeff")
	env.ambient_light_energy = 0.24
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_world.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -24, 0)
	sun.light_energy = 0.52
	sun.light_color = Color("fff3dc")
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.55
	sun.directional_shadow_max_distance = 60.0
	_world.add_child(sun)

	var x0 := -PAD - 30.0
	var x1 := _tier_x(_count) + PAD + 30.0
	var length := x1 - x0
	var mid := (x0 + x1) * 0.5
	_box(Vector3(length, 0.2, 30), Vector3(mid, -0.1, 0), Color("4cb83a"))
	_box(Vector3(length, 0.2, 5), Vector3(mid, -0.25, -10.5), Color("2d6c88"))
	_box(Vector3(length, 0.2, 3.0), Vector3(mid, -0.06, 9.3), Color("e8c070"))
	_box(Vector3(length, 0.2, 8), Vector3(mid, -0.2, 14.0), Color("1fa6d8"))
	# Arka teraslar.
	var x := x0
	while x < x1:
		var w := _rng.randf_range(4.2, 6.0)
		var h := _rng.randf_range(0.7, 1.1)
		var at := Vector3(x + w * 0.5, 0, -6.4)
		_box(Vector3(w, h, 3.0), at + Vector3(0, h * 0.5 - 0.02, 0), Color("6a7d8c"))
		_box(Vector3(w - 0.06, 0.18, 2.94), at + Vector3(0, h + 0.07, 0), Color("4cb83a"))
		_piece(["bush", "hedge", "tree-high-round", "bush", "tree"][_rng.randi() % 5], at + Vector3(_rng.randf_range(-1.0, 1.0), h + 0.1, -0.5), _rng.randf_range(0, 360), 1.9)
		x += w + _rng.randf_range(1.2, 2.4)
	# Yol: parke taşı (shader), altın ilerleme şeridi.
	var road := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(length, 16)
	road.mesh = plane
	var shader := Shader.new()
	shader.code = ROAD_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	road.material_override = material
	road.position = Vector3(mid, 0.02, 0)
	_world.add_child(road)
	_lit_material = _mat(Color("ffcc33"))
	_dim_material = _mat(Color("b0507a"))
	_progress_dim = _box(Vector3(1, 0.045, 0.34), Vector3.ZERO, Color("b0507a"))
	_progress_lit = _box(Vector3(1, 0.05, 0.34), Vector3.ZERO, Color("ffcc33"))
	for tier in range(1, _count + 1):
		var disc := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 1.05
		cyl.bottom_radius = 1.15
		cyl.height = 0.75 if look == "a" else 0.22
		cyl.radial_segments = 32
		disc.mesh = cyl
		disc.position = Vector3(_tier_x(tier), cyl.height * 0.5, 0)
		_world.add_child(disc)
		_discs.append(disc)
	# Süsler: her basamak arasında arkada ve önde birer-ikişer parça; plaza
	# çıkıntılarında çeşme ve tezgâhlar; her sayfa başında kemerli kapı.
	var back_set: Array[String] = ["lantern", "stall-red", "stall-bench", "cart", "lantern", "stall-green", "tree-crooked", "bench"]
	var front_set: Array[String] = ["tree-high-round", "tree", "streetlight", "cart-high", "tree-high", "bush", "hedge-large", "stall-green"]
	for tier in range(0, _count + 2):
		var tx := _tier_x(tier) + STEP * 0.5
		var lobe := posmod(tier, 3)
		if lobe == 0:
			_piece("bench", Vector3(tx, 0.02, -4.2), 180.0, 1.4)
		else:
			_piece(back_set[_rng.randi() % back_set.size()], Vector3(tx + _rng.randf_range(-0.6, 0.6), 0.02, -3.6), _rng.randf_range(150, 210), 1.45)
		_piece(front_set[_rng.randi() % front_set.size()], Vector3(tx + _rng.randf_range(-1.2, 1.2), 0.02, 5.4 + _rng.randf_range(-0.4, 0.6)), _rng.randf_range(0, 360), 1.9)
		_piece(["tree", "tree-high-round", "bush"][_rng.randi() % 3], Vector3(tx + _rng.randf_range(-2.0, 2.0), 0.02, 7.4), _rng.randf_range(0, 360), 1.8)
		if tier >= 1 and posmod(tier - 1, PAGE) == 0 and tier > 1:
			var gx := _tier_x(tier) - STEP * 0.5
			_piece("wall-arch", Vector3(gx, 0.02, -2.6), 90.0, 1.7)
			_piece("wall-arch", Vector3(gx, 0.02, 2.6), 90.0, 1.7)
			_piece("banner-red" if posmod((tier - 1) / PAGE, 2) == 0 else "banner-green", Vector3(gx + 0.2, 0.02, -3.6), 90.0, 1.7)
	for c: Array in [[-PAD - 14.0, 1.0, -2.0, 3.2], [-PAD - 13.0, 3.0, 4.0, 3.6], [-PAD - 15.0, 2.0, 9.0, 3.6], [-PAD - 12.5, 2.0, -7.0, 2.7]]:
		_piece("cloud_big", Vector3(c[0], c[1], c[2]), _rng.randf_range(0, 360), c[3])

	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.size = 40.0
	_camera.far = 200.0
	_viewport.add_child(_camera)


func _update_progress() -> void:
	var step := SeasonRules.tier_progress(int(_state.get("points", 0)))
	var walked := -PAD - 30.0
	if _reached >= _count:
		walked = _tier_x(_count) + PAD + 30.0
	elif _reached > 0:
		walked = _tier_x(_reached) + STEP * float(step[0]) / float(maxi(step[1], 1))
	var start := -PAD - 30.0
	var end := _tier_x(_count) + PAD + 30.0
	(_progress_lit.mesh as BoxMesh).size = Vector3(maxf(walked - start, 0.01), 0.05, 0.34)
	_progress_lit.position = Vector3((start + walked) * 0.5, 0.06, 0)
	(_progress_dim.mesh as BoxMesh).size = Vector3(end - start, 0.045, 0.34)
	_progress_dim.position = Vector3((start + end) * 0.5, 0.055, 0)
	for i in _discs.size():
		_discs[i].material_override = _lit_material if i + 1 <= _reached else _dim_material


const ROAD_SHADER: String = """
shader_type spatial;
uniform vec3 cobble_a : source_color = vec3(0.93, 0.62, 0.62);
uniform vec3 cobble_b : source_color = vec3(0.88, 0.56, 0.58);
uniform vec3 grout : source_color = vec3(0.74, 0.42, 0.48);
uniform vec3 curb : source_color = vec3(0.66, 0.32, 0.42);
uniform vec3 curb_top : source_color = vec3(0.95, 0.68, 0.68);

float box_sdf(vec2 p, vec2 c, vec2 half_size, float r) {
	vec2 d = abs(p - c) - half_size + vec2(r);
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

float shape(vec2 p) {
	float d = abs(p.y) - 1.75;
	// Basamak aralarında sırayla arkaya ve öne taşan küçük meydanlar.
	float cell = floor((p.x - 3.0) / 6.0);
	float lx = p.x - (cell * 6.0 + 6.0);
	float k = mod(cell, 3.0);
	if (k < 0.5) {
		d = min(d, box_sdf(vec2(lx, p.y), vec2(0.0, -2.4), vec2(2.4, 2.0), 1.2));
	} else if (k < 1.5) {
		d = min(d, box_sdf(vec2(lx, p.y), vec2(0.0, 2.5), vec2(2.2, 1.9), 1.2));
	}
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


# --- Arayüz katmanı -----------------------------------------------------------

func _rebuild_overlay() -> void:
	for child in _strip.get_children():
		_strip.remove_child(child)
		child.queue_free()
	var first_claim := 0
	for tier in range(1, _count + 1):
		if SeasonRules.can_claim(_state, tier, "free"):
			first_claim = tier
			break
	for tier in range(1, _count + 1):
		var x := (_tier_x(tier) + PAD) * _k
		_strip.add_child(_free_node(tier, Vector2(x, _ground_y), tier == first_claim))
		_strip.add_child(_royal_node(tier, Vector2(x, _ground_y + 150.0)))
		if tier == first_claim:
			continue
		var number := Ui.text(str(tier), 28, Color("8c2f5a"), true)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.size = Vector2(80, 36)
		number.position = Vector2(x - 40, _ground_y + 34)
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_strip.add_child(number)


## Yumuşak yazı gölgesi (kontur yok).
static func _soft(label: Label, strength: float = 0.3) -> void:
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_constant_override("shadow_outline_size", 0)
	label.add_theme_color_override("font_shadow_color", Color(0.1, 0.05, 0.2, strength))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 2)


## Konturu soyulmuş ödül resmi (assets/ui/rewards/flat), yoksa asıl resim.
static func _picture(reward: Dictionary, side: float) -> TextureRect:
	var rect := RewardArt.picture(reward, side)
	if rect.texture != null and rect.texture.resource_path != "":
		var flat := rect.texture.resource_path.replace("/rewards/", "/rewards/flat/")
		if flat != rect.texture.resource_path and ResourceLoader.exists(flat):
			rect.texture = load(flat)
	return rect


## Yerde yumuşak gölge.
func _shadow(center: Vector2, width: float) -> TextureRect:
	var shadow := _glow(Color(0.12, 0.06, 0.2, 0.32), width)
	shadow.size = Vector2(width, width * 0.32)
	shadow.position = center - shadow.size * 0.5
	return shadow


func _free_node(tier: int, ground: Vector2, take: bool) -> Control:
	var reward := SeasonRules.reward(tier, "free")
	var claimed := (_state.get("claimed_free", []) as Array).has(tier)
	var claimable := SeasonRules.can_claim(_state, tier, "free")
	var holder := Control.new()
	holder.name = "Free%d" % tier
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.position = ground
	var center := Vector2(0, -84)
	if claimable and not LocalProfile.reduce_effects:
		var glow := _glow(Color(1.0, 0.94, 0.6, 0.75), 240.0)
		glow.position = center - glow.size * 0.5
		holder.add_child(glow)
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.size = Vector2(ORB, ORB)
	button.position = center - button.size * 0.5
	for state_name: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state_name, StyleBoxEmpty.new())
	var picture_side := ORB * 0.78
	match look:
		"a":
			# Kaide: daire yok; ödül yoldaki kaidenin üstünde, altında gölge.
			holder.add_child(_shadow(Vector2(0, -6), ORB * 0.9))
			picture_side = ORB * 1.0
		"b":
			holder.add_child(_shadow(Vector2(0, -16), ORB * 0.95))
			button.add_child(_orb(_orb_fill(reward), ORB, claimed))
		"c":
			holder.add_child(_shadow(Vector2(0, -10), ORB * 0.95))
			button.size = Vector2(ORB * 0.92, ORB * 1.12)
			button.position = center - button.size * 0.5 + Vector2(0, 6)
			button.add_child(_flat_card(button.size, _orb_fill(reward), tier, claimed))
	var picture := _picture(reward, picture_side)
	picture.size = Vector2(picture_side, picture_side)
	picture.position = (button.size - picture.size) * 0.5
	if look == "a":
		picture.position.y -= 6.0
	if claimed:
		picture.modulate = Color(1, 1, 1, 0.55)
	button.add_child(picture)
	button.pressed.connect(func() -> void: tier_pressed.emit("free", tier))
	PressFeel.attach(button, &"ui_confirm" if claimable else &"ui_tap")
	holder.add_child(button)
	if claimed:
		holder.add_child(_check(Vector2(0, -18)))
	else:
		holder.add_child(_tag(reward, Vector2(button.position.x + button.size.x * 0.5, button.position.y - 4)))
	if take:
		var take_button := Ui.button("AL", ButtonSkin.Role.PRIMARY, 30, &"ui_confirm")
		take_button.name = "Take"
		take_button.custom_minimum_size = Vector2(150, 64)
		take_button.size = take_button.custom_minimum_size
		take_button.position = Vector2(-75, 22)
		take_button.mouse_filter = Control.MOUSE_FILTER_PASS
		take_button.pressed.connect(func() -> void: tier_pressed.emit("free", tier))
		holder.add_child(take_button)
	return holder


## Kontursuz, yumuşak geçişli kart yüzü.
func _flat_card(card: Vector2, fill: Color, tier: int, dim: bool) -> ColorRect:
	var face := ColorRect.new()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.size = card
	var material := ShaderMaterial.new()
	material.shader = CARD_SHADER
	material.set_shader_parameter("card_size", card)
	material.set_shader_parameter("radius", 18.0)
	material.set_shader_parameter("fill_top", fill.lightened(0.28))
	material.set_shader_parameter("fill_bottom", fill.darkened(0.08))
	material.set_shader_parameter("rim", fill.lightened(0.28))
	material.set_shader_parameter("rim_width", 0.0)
	material.set_shader_parameter("glow_center", Vector2(0.5, 0.45))
	material.set_shader_parameter("glow_radius", 0.4)
	material.set_shader_parameter("glow_strength", 0.45)
	material.set_shader_parameter("shine_phase", -tier * 0.22)
	material.set_shader_parameter("detail", 0.0)
	face.material = material
	if dim:
		face.modulate = Color(0.8, 0.8, 0.85)
	return face


func _royal_node(tier: int, center: Vector2) -> Control:
	var card := Vector2(108, 120)
	var reward := SeasonRules.reward(tier, "royal")
	var claimed := (_state.get("claimed_royal", []) as Array).has(tier)
	var claimable := SeasonRules.can_claim(_state, tier, "royal")
	var locked := not bool(_state.get("royal", false))
	var button := Button.new()
	button.name = "Royal%d" % tier
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	for state_name: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state_name, StyleBoxEmpty.new())
	button.size = card
	button.position = center - card * 0.5 + Vector2(0, 24)
	var picture_side := 70.0
	if look == "a":
		# Kaide görünümünde Kraliyet ödülü de kartsız: altın ışık halesi üstünde.
		var halo := _glow(Color(1.0, 0.78, 0.25, 0.85 if claimable else 0.55), 130.0)
		halo.position = card * 0.5 - halo.size * 0.5 + Vector2(0, -4)
		button.add_child(halo)
		picture_side = 84.0
	else:
		if claimable:
			var glow := _glow(Color(1.0, 0.9, 0.5, 0.8), 170.0)
			glow.position = card * 0.5 - glow.size * 0.5
			button.add_child(glow)
		var shadow := _shadow(Vector2(card.x * 0.5, card.y + 2), card.x * 1.05)
		button.add_child(shadow)
		button.add_child(_flat_card(card, Color("f3a93a"), tier, claimed))
	var picture := _picture(reward, picture_side)
	picture.size = Vector2(picture_side, picture_side)
	picture.position = Vector2(card.x * 0.5 - picture_side * 0.5, 14 if look != "a" else 6)
	if claimed:
		picture.modulate = Color(1, 1, 1, 0.5)
	button.add_child(picture)
	var label := Ui.text(RewardArt.short_label(reward), 19, Color.WHITE, true)
	_soft(label, 0.45)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(card.x + 40, 26)
	label.position = Vector2(-20, card.y - 32)
	button.add_child(label)
	var ribbon := Ui.panel(Ui.padded(Ui.box(Color("e2465a"), Color("e2465a"), 9.0, 0.0), 8, 1, 8, 2))
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ribbon_text := Ui.text("KRALİYET", 13, Color.WHITE, true)
	ribbon.add_child(ribbon_text)
	button.add_child(ribbon)
	ribbon.reset_size()
	ribbon.position = Vector2(card.x * 0.5 - ribbon.size.x * 0.5, -10)
	if claimed:
		button.add_child(_check(Vector2(card.x - 22, card.y - 26)))
	elif locked:
		var lock := TextureRect.new()
		lock.texture = LOCK_BADGE
		lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock.size = Vector2(40, 40)
		lock.pivot_offset = lock.size * 0.5
		lock.rotation_degrees = 14.0
		lock.position = Vector2(card.x - 28, -14)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(lock)
	button.pressed.connect(func() -> void: tier_pressed.emit("royal", tier))
	PressFeel.attach(button, &"ui_confirm" if claimable else &"ui_tap")
	return button


func _orb_fill(reward: Dictionary) -> Color:
	var kind := str(reward.get("type", ""))
	if kind == "currency":
		kind = str(reward.get("id", ""))
	return ORB_FILL.get(kind, Color("ffc933"))


func _orb(fill: Color, side: float, dim: bool) -> ColorRect:
	var orb := ColorRect.new()
	orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orb.size = Vector2(side, side)
	var material := ShaderMaterial.new()
	material.shader = ORB_SHADER
	material.set_shader_parameter("fill", fill)
	material.set_shader_parameter("side", side)
	material.set_shader_parameter("outline_px", 0.0)
	material.set_shader_parameter("flat_look", 1.0)
	material.set_shader_parameter("dim", 0.35 if dim else 0.0)
	orb.material = material
	return orb


func _tag(reward: Dictionary, bottom_center: Vector2) -> Control:
	const BLUE: Color = Color("2a9fe0")
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := Ui.box(BLUE, BLUE, 10.0, 0.0)
	box.shadow_color = Color(0.1, 0.05, 0.2, 0.25)
	box.shadow_size = 4
	box.shadow_offset = Vector2(0, 3)
	var tag := Ui.panel(Ui.padded(box, 8, 1, 12, 2))
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := Ui.hbox(4)
	tag.add_child(row)
	var kind := str(reward.get("type", ""))
	if kind == "gold" or kind == "currency" or kind == "shards":
		var icon := _picture(reward, 28.0)
		icon.custom_minimum_size = Vector2(28, 28)
		row.add_child(icon)
	var label := Ui.text(RewardArt.short_label(reward), 23, Color.WHITE, true)
	_soft(label)
	row.add_child(label)
	holder.add_child(tag)
	tag.reset_size()
	tag.position = bottom_center - Vector2(tag.size.x * 0.5, tag.size.y + 10)
	var tail := Polygon2D.new()
	tail.color = BLUE
	var b := bottom_center + Vector2(0, -11)
	tail.polygon = PackedVector2Array([b + Vector2(-8, 0), b + Vector2(8, 0), b + Vector2(0, 9)])
	holder.add_child(tail)
	return holder


func _check(at: Vector2) -> Control:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.position = at
	var disc := _orb(Color("3fcf5a"), 44.0, false)
	disc.position = Vector2(-22, -22)
	holder.add_child(disc)
	var icon := Ui.icon_rect("check", 26.0, Color.WHITE)
	icon.position = Vector2(-13, -13)
	holder.add_child(icon)
	return holder


func _glow(color: Color, side: float) -> TextureRect:
	var gradient := Gradient.new()
	gradient.set_color(0, color)
	gradient.set_color(1, Color(color, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 128
	texture.height = 128
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.size = Vector2(side, side)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


# --- Alt sayfa düğmeleri ------------------------------------------------------

func _page_count() -> int:
	return ceili(float(_count) / float(PAGE))


func _current_page() -> int:
	return clampi(_reached / PAGE, 0, _page_count() - 1)


func _rebuild_nav() -> void:
	for child in _nav.get_children():
		_nav.remove_child(child)
		child.queue_free()
	for page in _page_count():
		var big := page == _current_page()
		var side := 98.0 if big else 82.0
		var button := Button.new()
		button.name = "Page%d" % (page + 1)
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(side, side)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for state_name: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			button.add_theme_stylebox_override(state_name, StyleBoxEmpty.new())
		var done := (page + 1) * PAGE <= _reached
		button.add_child(_orb(Color("ffc933") if big else (Color("3f6fd8") if not done else Color("2f9fd0")), side, false))
		var number := Ui.text(str(page + 1), 44 if big else 38, Color.WHITE, true)
		_soft(number, 0.35)
		number.set_anchors_preset(Control.PRESET_FULL_RECT)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(number)
		if done:
			var check := _check(Vector2(side - 12, side - 14))
			check.scale = Vector2.ONE * 0.6
			button.add_child(check)
		button.pressed.connect(func() -> void: scroll_to_tier(page * PAGE + 1, true))
		PressFeel.attach(button, &"ui_tap")
		_nav.add_child(button)
	_highlight_page()


## Ekranın ortasındaki sayfanın düğmesi hafifçe büyür.
func _highlight_page() -> void:
	if _nav == null or _nav.get_child_count() == 0:
		return
	var center_tier := int(round((float(_scroll.scroll_horizontal) + size.x * 0.5) / _k - PAD) / STEP) + 1
	var page := clampi((center_tier - 1) / PAGE, 0, _nav.get_child_count() - 1)
	for i in _nav.get_child_count():
		var button := _nav.get_child(i) as Control
		button.pivot_offset = button.custom_minimum_size * 0.5
		button.scale = Vector2.ONE * (1.12 if i == page else 1.0)
