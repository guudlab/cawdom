class_name RuleView
extends Node3D
## Bölüm kuralının sahnedeki görünüşü (bkz. ChapterRuleDirector): Savun'da
## vahanın totemi. Yalnızca görseldir; durumu kural yöneticisinden okur.
## Yuvalar kendi düğümleridir (RuleNest).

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


func _rebuild() -> void:
	if _totem != null:
		_totem.queue_free()
		_totem = null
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
