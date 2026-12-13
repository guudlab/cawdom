class_name RuleView
extends Node3D
## Bölüm kuralının sahnedeki görünüşü (bkz. ChapterRuleDirector): Savun'da
## vahanın totemi, Fener yak'ta fenerler ve ekranı örten sis. Yalnızca
## görseldir; durumu kural yöneticisinden okur. Yuvalar kendi düğümleridir (RuleNest).
##
## Sis yalnızca görüntüdür (sunucu mantığı değişmez): oyuncuların, yanan
## fenerlerin ve saldırıya hazırlanan düşmanların çevresi açık kalır; böylece
## kırmızı uyarı alanları hiç gizlenmez.

const SAND: Color = Color("e9c48a")
const SAND_DARK: Color = Color("c99a5e")
const TURQUOISE: Color = Color("38c6b4")
const RED: Color = Color("e0553f")
const GOLD: Color = Color("ffc93a")
const GLOW: Color = Color("ffd65a")
const INK: Color = Color("3a2a22")

var rules: ChapterRuleDirector

var _totem: Node3D
var _totem_orb: Node3D
var _totem_light: OmniLight3D
var _totem_ring: Node3D
var _shown_type: String = ""
var _shown_chapter: int = -1
var _shown_health: int = -1
var _shake_left: float = 0.0
var _fall: float = 0.0
var _time: float = 0.0
var _lanterns: Array[Node3D] = []
var _fog_layer: CanvasLayer
var _fog: ColorRect
var _fog_strength: float = 0.0

## Sisin açık delikleri en çok bu kadar (gölgelendiricideki dizi boyu).
const MAX_HOLES: int = 24
const FOG_COLOR: Color = Color(0.09, 0.15, 0.17)
const LANTERN_LIT: Color = Color("ffb347")
const LANTERN_DARK: Color = Color("4b5a66")


func _process(delta: float) -> void:
	_time += delta
	if rules == null or rules.hunt == null:
		return
	var type := rules.rule_type()
	if type != _shown_type or rules.hunt.chapter != _shown_chapter:
		_shown_type = type
		_shown_chapter = rules.hunt.chapter
		_rebuild()
	if _totem != null:
		_update_totem(delta)
	if not _lanterns.is_empty():
		_update_lanterns()
	_update_fog(delta)


func _rebuild() -> void:
	if _totem != null:
		_totem.queue_free()
		_totem = null
	for lantern in _lanterns:
		lantern.queue_free()
	_lanterns.clear()
	if _shown_type == ChapterRules.LANTERNS:
		for point in ChapterRules.lantern_points(_shown_chapter):
			var lantern := build_lantern(ChapterRules.light_radius(_shown_chapter))
			lantern.position = point
			add_child(lantern)
			_lanterns.append(lantern)
	if _shown_type == ChapterRules.DEFEND:
		_totem = build_totem()
		_totem.position = ChapterRules.totem_point(_shown_chapter)
		add_child(_totem)
		_totem_orb = _totem.get_node("Orb") as Node3D
		_totem_light = _totem.get_node("Glow") as OmniLight3D
		_totem_ring = _totem.get_node("Ring") as Node3D
		_shown_health = -1
		_fall = 0.0


func _update_totem(delta: float) -> void:
	var health := rules.totem_health
	if _shown_health >= 0 and health < _shown_health:
		_shake_left = 0.2
	_shown_health = health
	var ratio := float(health) / float(maxi(rules.totem_max, 1))
	var standing := health > 0 or rules.totem_max <= 1
	_fall = move_toward(_fall, 0.0 if standing else 1.0, delta * 2.0)
	var body := _totem.get_node("Body") as Node3D
	body.rotation.z = deg_to_rad(78.0) * _fall * _fall
	body.position.y = -0.3 * _fall
	_totem_orb.visible = standing
	_totem_light.visible = standing
	_totem_ring.visible = standing
	_totem_orb.position.y = 3.75 + 0.12 * sin(_time * 2.2)
	_totem_light.light_energy = (0.8 + 1.0 * ratio) * (1.0 + 0.15 * sin(_time * 3.0))
	_totem_ring.scale = Vector3.ONE * (1.0 + 0.03 * sin(_time * 2.4))
	if _shake_left > 0.0:
		_shake_left -= delta
		var t := _shake_left * 70.0
		body.position.x = sin(t) * 0.07
		body.position.z = cos(t * 1.3) * 0.05
	else:
		body.position.x = 0.0
		body.position.z = 0.0


## Vaha Totemi: kumtaşından üç oyma blok (yüzleri turkuaz ve kırmızı boyalı),
## tepesinde kanatlar ve altın çanak; çanağın üstünde süzülen ışık küresi.
## Yerde altın halka. Yüksekliği ~4 m.
static func build_totem() -> Node3D:
	var root := Node3D.new()
	root.name = "Totem"
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	_box(body, Vector3(1.7, 0.35, 1.7), Vector3(0, 0.175, 0), SAND_DARK)
	_box(body, Vector3(1.35, 0.25, 1.35), Vector3(0, 0.47, 0), SAND)
	var y := 0.6
	var heights := [0.95, 0.85, 0.75]
	var widths := [1.0, 0.92, 0.84]
	for i in 3:
		var h: float = heights[i]
		var w: float = widths[i]
		_box(body, Vector3(w, h, w), Vector3(0, y + h * 0.5, 0), SAND if i % 2 == 0 else SAND_DARK)
		_face(body, w, h, y, i)
		y += h
	# Kanatlar ve çanak.
	for side: float in [-1.0, 1.0]:
		var wing := _box(body, Vector3(0.9, 0.22, 0.32), Vector3(side * 0.75, y - 0.35, 0), TURQUOISE)
		wing.rotation.z = side * deg_to_rad(-18.0)
		_box(body, Vector3(0.35, 0.18, 0.34), Vector3(side * 1.15, y - 0.2, 0), RED).rotation.z = side * deg_to_rad(-30.0)
	_cylinder(body, 0.55, 0.32, 0.28, Vector3(0, y + 0.14, 0), GOLD)
	var orb := RuleProps.orb(0.34, Color("fff0a8"))
	orb.name = "Orb"
	orb.position = Vector3(0, 3.75, 0)
	root.add_child(orb)
	var halo := RuleProps.orb(0.5, Color(1.0, 0.85, 0.35, 0.28))
	orb.add_child(halo)
	var glow := RuleProps.light(GLOW, 6.5, 1.6)
	glow.name = "Glow"
	glow.position = Vector3(0, 3.6, 0)
	root.add_child(glow)
	var ring := Node3D.new()
	ring.name = "Ring"
	root.add_child(ring)
	ring.add_child(GroundFx.node(GroundFx.ring(1.9, 2.05, Color(1.0, 0.84, 0.35, 0.9), 0.0, 360.0, 4), 0.08))
	return root


## Bloğun ön ve arka yüzüne boyalı yüz: kaşlar, gözler, ağız.
static func _face(parent: Node3D, w: float, h: float, base: float, index: int) -> void:
	var accent := TURQUOISE if index % 2 == 0 else RED
	for z: float in [1.0, -1.0]:
		var front := z * (w * 0.5 + 0.02)
		var mid := base + h * 0.5
		_box(parent, Vector3(w * 0.8, 0.09, 0.06), Vector3(0, mid + h * 0.28, front), accent)
		for x: float in [-1.0, 1.0]:
			_box(parent, Vector3(0.2, 0.16, 0.06), Vector3(x * w * 0.22, mid + h * 0.1, front), Color.WHITE)
			_box(parent, Vector3(0.1, 0.1, 0.08), Vector3(x * w * 0.22, mid + h * 0.1, front), INK)
		_box(parent, Vector3(w * 0.5, 0.12 if index != 1 else 0.2, 0.06), Vector3(0, mid - h * 0.22, front), accent)
		if index == 1:
			_box(parent, Vector3(w * 0.32, 0.06, 0.08), Vector3(0, mid - h * 0.22, front), Color.WHITE)


static func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	return mat


static func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node


static func _cylinder(parent: Node3D, top: float, bottom: float, height: float, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 16
	mesh.material = _material(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node


# --- Fener yak ----------------------------------------------------------------


func _update_lanterns() -> void:
	var progress := rules.lanterns
	for i in _lanterns.size():
		var value := progress[i] if i < progress.size() else 0.0
		var lantern := _lanterns[i]
		var lit := value >= 1.0
		var flame := lantern.get_node("Flame") as MeshInstance3D
		var light := lantern.get_node("Light") as OmniLight3D
		var mat := flame.mesh.surface_get_material(0) as StandardMaterial3D
		var flicker := 1.0 + 0.12 * sin(_time * 9.0 + float(i) * 2.0) * sin(_time * 5.3 + float(i))
		mat.albedo_color = LANTERN_LIT.lerp(Color("fff0a8"), 0.3 * flicker) if lit \
				else LANTERN_DARK.lerp(LANTERN_LIT, value * 0.8)
		flame.scale = Vector3.ONE * ((1.0 + 0.08 * flicker) if lit else (0.75 + 0.25 * value))
		light.visible = value > 0.0
		light.light_energy = (2.2 * flicker) if lit else value * 1.2
		(lantern.get_node("Ring") as Node3D).visible = not lit
		var fill := lantern.get_node("Fill") as MeshInstance3D
		fill.visible = value > 0.0 and not lit
		if fill.visible:
			fill.mesh = GroundFx.sector(ChapterRules.light_radius(_shown_chapter), 180.0 * value,
				Color(1.0, 0.8, 0.35, 0.45), 3)


## Fener: taş kaide, koyu ahşap direk, dört köşe çubuklu fener kafesi ve
## sivri çatı; içinde alev küresi (sönükken gri-mavi). Yerde yakma halkası.
static func build_lantern(light_reach: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Lantern"
	var stone := Color("6b6f63")
	var wood := Color("5a3b2a")
	var metal := Color("2f3b44")
	_cylinder(root, 0.42, 0.5, 0.3, Vector3(0, 0.15, 0), stone)
	_cylinder(root, 0.3, 0.38, 0.18, Vector3(0, 0.39, 0), stone.lightened(0.08))
	_box(root, Vector3(0.16, 1.5, 0.16), Vector3(0, 1.2, 0), wood)
	_box(root, Vector3(0.62, 0.08, 0.62), Vector3(0, 1.98, 0), metal)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_box(root, Vector3(0.06, 0.62, 0.06), Vector3(x * 0.26, 2.3, z * 0.26), metal)
	_box(root, Vector3(0.62, 0.08, 0.62), Vector3(0, 2.63, 0), metal)
	var roof := CylinderMesh.new()
	roof.top_radius = 0.0
	roof.bottom_radius = 0.48
	roof.height = 0.42
	roof.radial_segments = 4
	roof.material = _material(Color("c4553a"))
	var roof_node := MeshInstance3D.new()
	roof_node.mesh = roof
	roof_node.position = Vector3(0, 2.88, 0)
	roof_node.rotation.y = PI * 0.25
	root.add_child(roof_node)
	_cylinder(root, 0.05, 0.05, 0.16, Vector3(0, 3.15, 0), metal)
	var flame := RuleProps.orb(0.2, LANTERN_DARK)
	flame.name = "Flame"
	flame.position = Vector3(0, 2.3, 0)
	# Her fenerin alevi kendi malzemesini taşır (renk ayrı değişir).
	flame.mesh = flame.mesh.duplicate()
	flame.mesh.surface_set_material(0, (flame.mesh.surface_get_material(0) as Material).duplicate())
	root.add_child(flame)
	var light := RuleProps.light(LANTERN_LIT, 6.0, 2.0)
	light.name = "Light"
	light.position = Vector3(0, 2.3, 0)
	root.add_child(light)
	var ring := GroundFx.node(GroundFx.ring(light_reach, light_reach + 0.16, Color(1.0, 0.8, 0.35, 0.95), 0.0, 360.0, 4), 0.07)
	ring.name = "Ring"
	root.add_child(ring)
	var fill := GroundFx.node(GroundFx.sector(light_reach, 1.0, Color(1.0, 0.8, 0.35, 0.45), 3), 0.06)
	fill.name = "Fill"
	root.add_child(fill)
	return root


## Sis: oyuncuların, yanan fenerlerin ve hazırlanan düşmanların çevresi açık.
## Bütün fenerler yanınca (ya da av bitince) yavaşça kalkar.
func _update_fog(delta: float) -> void:
	var hunting := rules.hunt.phase == HuntRules.Phase.FIGHT or rules.hunt.phase == HuntRules.Phase.INTERMISSION
	var want := _shown_type == ChapterRules.LANTERNS and hunting \
			and ChapterRules.lit_count(rules.lanterns) < rules.lanterns.size()
	_fog_strength = move_toward(_fog_strength, 1.0 if want else 0.0, delta * (0.8 if want else 0.5))
	if _fog_strength <= 0.0:
		if _fog_layer != null:
			_fog_layer.visible = false
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	if _fog_layer == null:
		_build_fog()
	_fog_layer.visible = true
	var holes := PackedVector4Array()
	var chapter := _shown_chapter
	for node in get_tree().get_nodes_in_group(&"players"):
		var avatar := node as Player
		if avatar != null and avatar.peer_id != 0:
			_add_hole(holes, camera, avatar.global_position, ChapterRules.sight_radius(chapter))
	var points := ChapterRules.lantern_points(chapter)
	for i in mini(points.size(), rules.lanterns.size()):
		var value := rules.lanterns[i]
		# Sönük fener de yakından seçilir; yandıkça açtığı alan büyür.
		var reach := lerpf(1.6, ChapterRules.reveal_radius(chapter), clampf(value, 0.0, 1.0))
		_add_hole(holes, camera, points[i], reach)
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as AiEnemy
		if enemy == null or not enemy.is_targetable() or enemy.state != EnemyBrain.State.WINDUP:
			continue
		var strike := enemy.stats()
		var center := enemy.aim_point if strike.shape == EnemyStats.Shape.CIRCLE \
				else enemy.global_position + enemy.facing * strike.strike_range * 0.5
		_add_hole(holes, camera, center, strike.strike_range + 1.2)
	var mat := _fog.material as ShaderMaterial
	var count := mini(holes.size(), MAX_HOLES)
	holes.resize(MAX_HOLES)
	mat.set_shader_parameter("holes", holes)
	mat.set_shader_parameter("hole_count", count)
	mat.set_shader_parameter("strength", _fog_strength)
	mat.set_shader_parameter("fog_color", FOG_COLOR)
	mat.set_shader_parameter("canvas_size", _fog.size)


## Dünyadaki dairenin ekrandaki elipsi: merkez ve iki yarıçap (piksel).
func _add_hole(holes: PackedVector4Array, camera: Camera3D, at: Vector3, radius: float) -> void:
	if holes.size() >= MAX_HOLES or camera.is_position_behind(at):
		return
	var ground := Vector3(at.x, 0.4, at.z)
	var center := camera.unproject_position(ground)
	var rx := (camera.unproject_position(ground + Vector3(radius, 0.0, 0.0)) - center).length()
	var near := camera.unproject_position(ground + Vector3(0.0, 0.0, radius))
	var far := camera.unproject_position(ground - Vector3(0.0, 0.0, radius))
	var ry := maxf((near - far).length() * 0.5, 1.0)
	# Karakterin gövdesi yukarı uzanır: elipsin merkezi biraz yukarıda.
	holes.append(Vector4(center.x, (near.y + far.y) * 0.5 - ry * 0.15, maxf(rx, 1.0), ry * 1.15))


func _build_fog() -> void:
	_fog_layer = CanvasLayer.new()
	# Dünyanın üstünde, arayüzün (HUD, can göstergeleri) altında.
	_fog_layer.layer = -1
	add_child(_fog_layer)
	_fog = ColorRect.new()
	_fog.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = FOG_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	_fog.material = mat
	_fog_layer.add_child(_fog)


const FOG_SHADER: String = """shader_type canvas_item;
uniform vec4 holes[24];
uniform int hole_count = 0;
uniform float strength = 1.0;
uniform vec3 fog_color = vec3(0.09, 0.15, 0.17);
uniform vec2 canvas_size = vec2(1280.0, 720.0);
void fragment() {
	// Delikler tuval (canvas) koordinatında: UV x tuvalin boyu.
	vec2 p = UV * canvas_size;
	float open = 1.0;
	for (int i = 0; i < hole_count; i++) {
		vec4 h = holes[i];
		float d = length((p - h.xy) / h.zw);
		open = min(open, smoothstep(0.6, 1.15, d));
	}
	float swirl = 0.05 * sin(p.x * 0.018 + p.y * 0.027 + TIME * 0.6) * sin(p.y * 0.015 - p.x * 0.008 - TIME * 0.4);
	COLOR = vec4(fog_color + vec3(swirl), 0.9 * open * strength);
}"""
