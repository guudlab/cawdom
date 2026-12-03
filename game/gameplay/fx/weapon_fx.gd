class_name WeaponFx
extends Node3D
## Menzilli saldırıların ve uzak özel güçlerin efekti: buz okunun izi, buz
## yelpazesi, ateş büyüsünün patlaması ve meteor. Kılıcın hilali ve dönen darbe
## PlayerVisual'dadır.
##
## Yalnızca görseldir. Nişan, sunucunun kullandığı kuralla (CombatRules) ve
## ekrandaki düşman konumlarıyla hesaplanır; isabet ve hasar sunucudandır.

const ARROW_SECONDS: float = 0.14
const BLAST_SECONDS: float = 0.34
const METEOR_FALL_SECONDS: float = 0.18
const METEOR_SECONDS: float = 0.55
const FROST: Color = Color(0.62, 0.9, 1.0)
const FIRE: Color = Color(1.0, 0.55, 0.15)
const ARROW_HEIGHT: float = 0.9
const METEOR_START_HEIGHT: float = 9.0

var player: Player

var _arrows: Array[MeshInstance3D] = []
var _arrow_left: float = 0.0
var _blast: Node3D
var _blast_left: float = 0.0
var _meteor: Node3D
var _meteor_rock: MeshInstance3D
var _meteor_left: float = 0.0
var _meteor_point: Vector3 = Vector3.ZERO


func _ready() -> void:
	top_level = true
	for i in maxi(Balance.FAN_ARROWS, 1):
		var box := BoxMesh.new()
		box.size = Vector3(0.09, 0.09, 1.0)
		box.material = GroundFx.material(Color(FROST, 0.95), 6)
		var arrow := MeshInstance3D.new()
		arrow.mesh = box
		arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arrow.visible = false
		add_child(arrow)
		_arrows.append(arrow)
	_blast = _make_blast(Balance.STAFF_BLAST_RADIUS)
	_meteor = _make_blast(Balance.METEOR_RADIUS)
	var sphere := SphereMesh.new()
	sphere.radius = 0.55
	sphere.height = 1.1
	sphere.material = GroundFx.material(Color(1.0, 0.45, 0.1, 1.0), 6)
	_meteor_rock = MeshInstance3D.new()
	_meteor_rock.mesh = sphere
	_meteor_rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_meteor_rock.visible = false
	add_child(_meteor_rock)


func _make_blast(radius: float) -> Node3D:
	var root := Node3D.new()
	root.visible = false
	add_child(root)
	for mesh: Mesh in [
		GroundFx.disc(radius, Color(FIRE, 0.4), 4),
		GroundFx.ring(radius - 0.2, radius, Color(1.0, 0.85, 0.35, 0.95), 0.0, 360.0, 5),
	]:
		root.add_child(GroundFx.node(mesh, 0.06))
	return root


## Saldırı ekranda gösterilecekken PlayerVisual çağırır.
func show_attack() -> void:
	var weapon := player.weapon()
	var targets := _targets()
	var origin := player.global_position
	var aim := CombatRules.auto_aim(origin, player.facing, weapon.attack_range,
		weapon.aim_half_angle_deg, targets[0], targets[1])
	match weapon.shape:
		WeaponStats.Shape.LINE:
			var direction := player.facing if aim < 0 else (targets[0][aim] as Vector3) - origin
			_hide_arrows()
			_shoot(_arrows[0], direction, weapon.attack_range, weapon.width, targets)
			_arrow_left = ARROW_SECONDS
		WeaponStats.Shape.BLAST:
			_blast.global_position = CombatRules.blast_point(origin, player.facing, aim,
				targets[0], weapon.fallback_distance)
			_blast_left = BLAST_SECONDS


## Uzak özel güç ekranda gösterilecekken PlayerVisual çağırır.
func show_skill() -> void:
	var skill := player.skill()
	var targets := _targets()
	var origin := player.global_position
	var aim := CombatRules.auto_aim(origin, player.facing, skill.attack_range,
		Balance.RANGED_AIM_HALF_ANGLE_DEG, targets[0], targets[1])
	match skill.shape:
		SkillStats.Shape.FAN:
			var center := player.facing if aim < 0 else (targets[0][aim] as Vector3) - origin
			_hide_arrows()
			for i in mini(skill.projectiles, _arrows.size()):
				var direction := SkillStats.fan_direction(center, i, skill.projectiles,
					skill.spread_half_angle_deg)
				_shoot(_arrows[i], direction, skill.attack_range, skill.radius, targets)
			_arrow_left = ARROW_SECONDS * 1.6
		SkillStats.Shape.METEOR:
			_meteor_point = CombatRules.blast_point(origin, player.facing, aim, targets[0],
				skill.fallback_distance)
			_meteor_left = METEOR_SECONDS + METEOR_FALL_SECONDS


## Ekrandaki canlı düşmanların konumları ve yarıçapları: [konumlar, yarıçaplar].
func _targets() -> Array:
	var positions: Array[Vector3] = []
	var radii: Array[float] = []
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null and enemy.is_targetable():
			positions.append(enemy.global_position)
			radii.append(enemy.radius())
	return [positions, radii]


func _shoot(arrow: MeshInstance3D, direction: Vector3, max_length: float, width: float, targets: Array) -> void:
	var origin := player.global_position
	var dir := Vector3(direction.x, 0.0, direction.z)
	if dir.length_squared() < 0.0001:
		dir = Vector3(0.0, 0.0, -1.0)
	dir = dir.normalized()
	var length := max_length
	var first := CombatRules.line_first_hit(origin, dir, max_length, width, targets[0], targets[1])
	if first >= 0:
		length = maxf(0.6, ((targets[0][first] as Vector3) - origin).dot(dir))
	var lift := Vector3(0.0, ARROW_HEIGHT, 0.0)
	var start := origin + lift + dir * 0.4
	var end := origin + lift + dir * length
	arrow.global_transform = Transform3D(
		Basis.looking_at(dir, Vector3.UP).scaled(Vector3(1.0, 1.0, maxf(start.distance_to(end), 0.1))),
		(start + end) * 0.5)
	arrow.visible = true


func _hide_arrows() -> void:
	for arrow in _arrows:
		arrow.visible = false


func _process(delta: float) -> void:
	if _arrow_left > 0.0:
		_arrow_left -= delta
		var alpha := 0.95 * clampf(_arrow_left / ARROW_SECONDS, 0.0, 1.0)
		for arrow in _arrows:
			((arrow.mesh as BoxMesh).material as StandardMaterial3D).albedo_color.a = alpha
		if _arrow_left <= 0.0:
			_hide_arrows()
	_fade_blast(_blast, _blast_left, BLAST_SECONDS)
	if _blast_left > 0.0:
		_blast_left -= delta

	# Meteor: önce gökten düşer, sonra yerde büyük bir patlama.
	_meteor_rock.visible = _meteor_left > METEOR_SECONDS
	if _meteor_rock.visible:
		var fall := 1.0 - (_meteor_left - METEOR_SECONDS) / METEOR_FALL_SECONDS
		_meteor_rock.global_position = _meteor_point + Vector3(0.0, lerpf(METEOR_START_HEIGHT, 0.3, fall), 0.0)
	_meteor.global_position = _meteor_point
	_fade_blast(_meteor, minf(_meteor_left, METEOR_SECONDS), METEOR_SECONDS)
	if _meteor_left > 0.0:
		_meteor_left -= delta


func _fade_blast(root: Node3D, left: float, total: float) -> void:
	root.visible = left > 0.0 and left <= total
	if not root.visible:
		return
	var t := 1.0 - clampf(left / total, 0.0, 1.0)
	var grow := lerpf(0.4, 1.0, sqrt(t))
	root.scale = Vector3(grow, 1.0, grow)
	for i in root.get_child_count():
		var part := root.get_child(i) as MeshInstance3D
		var mat := part.mesh.surface_get_material(0) as StandardMaterial3D
		mat.albedo_color.a = (0.45 if i == 0 else 0.95) * (1.0 - t)
