class_name WeaponFx
extends Node3D
## Menzilli saldırıların ve uzak özel güçlerin efekti: uçan buz okları ve izleri,
## buz yelpazesi, uçan ateş topu ve patlaması, gökten düşen meteor. Kılıcın
## hilali ve dönen darbe PlayerVisual'dadır.
##
## Yalnızca görseldir. Nişan, sunucunun kullandığı kuralla (CombatRules) ve
## ekrandaki düşman konumlarıyla hesaplanır; isabet ve hasar sunucudandır.
## Mermiler kısa sürede (0,2 sn altında) varır; hasar sayısıyla arası açılmaz.

## Okun ve ateş topunun hızı (metre/saniye). Yalnızca görseldir.
const ARROW_SPEED: float = 55.0
const BOLT_SPEED: float = 38.0
const TRAIL_SECONDS: float = 0.18
## İz okun arkasında en fazla bu uzunlukta kalır; atış noktasına kadar uzanan
## uzun bir çizgi, yürüyen kahramandan kopuk görünür.
const TRAIL_MAX_LENGTH: float = 2.6
const BLAST_SECONDS: float = 0.34
const METEOR_FALL_SECONDS: float = 0.22
const METEOR_SECONDS: float = 0.55
const SCORCH_SECONDS: float = 0.9
const FROST: Color = Color(0.62, 0.9, 1.0)
const FIRE: Color = Color(1.0, 0.55, 0.15)
const ARROW_HEIGHT: float = 0.9
const METEOR_START_HEIGHT: float = 9.0
## Yerel oyuncunun meteoru yere çarpınca kamera bu kadar sarsılır.
const METEOR_SHAKE: float = 0.55

var player: Player

## Uçan oklar: her biri {node, trail, start, end, left, total, hit}.
var _arrows: Array[Dictionary] = []
var _blast: Node3D
var _blast_left: float = 0.0
var _bolt: Node3D
var _bolt_trail: CPUParticles3D
var _bolt_from: Vector3 = Vector3.ZERO
var _bolt_to: Vector3 = Vector3.ZERO
var _bolt_left: float = 0.0
var _bolt_total: float = 0.0
var _meteor: Node3D
## Bu meteorun alan çarpanı (yetenek dalı; bkz. Player.skill_area_scale).
var _meteor_area: float = 1.0
var _meteor_rock: Node3D
var _meteor_trail: CPUParticles3D
var _meteor_marker: MeshInstance3D
var _meteor_left: float = 0.0
var _meteor_point: Vector3 = Vector3.ZERO
var _meteor_landed: bool = true
var _scorch: MeshInstance3D
var _scorch_left: float = 0.0


func _ready() -> void:
	top_level = true
	for i in maxi(Balance.FAN_ARROWS, 1):
		_arrows.append(_make_arrow())
	_blast = _make_blast(Balance.STAFF_BLAST_RADIUS)
	_meteor = _make_blast(Balance.METEOR_RADIUS)

	_bolt = _make_fireball(0.26)
	_bolt_trail = _make_trail(0.35)
	_bolt.add_child(_bolt_trail)

	_meteor_rock = _make_fireball(0.6)
	_meteor_trail = _make_trail(0.9)
	_meteor_rock.add_child(_meteor_trail)

	# Meteorun düşeceği yer: düşerken yerde daralan kırmızı halka.
	_meteor_marker = GroundFx.node(GroundFx.ring(Balance.METEOR_RADIUS - 0.16, Balance.METEOR_RADIUS,
		Color(1.0, 0.35, 0.15, 0.9), 0.0, 360.0, 5), 0.07)
	_meteor_marker.top_level = true
	_meteor_marker.visible = false
	add_child(_meteor_marker)

	# Meteordan sonra yerde bir süre kalan is lekesi.
	_scorch = GroundFx.node(GroundFx.disc(Balance.METEOR_RADIUS * 0.55, Color(0.2, 0.12, 0.07, 0.25), 2), 0.045)
	_scorch.top_level = true
	_scorch.visible = false
	add_child(_scorch)


func _make_arrow() -> Dictionary:
	var root := Node3D.new()
	root.visible = false
	add_child(root)
	# Gövde ve uç: -Z yönüne bakar.
	var shaft := BoxMesh.new()
	shaft.size = Vector3(0.07, 0.07, 0.75)
	shaft.material = GroundFx.material(Color(0.92, 0.98, 1.0, 1.0), 7)
	var shaft_node := MeshInstance3D.new()
	shaft_node.mesh = shaft
	shaft_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(shaft_node)
	var head := PrismMesh.new()
	head.size = Vector3(0.26, 0.32, 0.08)
	head.material = GroundFx.material(Color(0.55, 0.88, 1.0, 1.0), 7)
	var head_node := MeshInstance3D.new()
	head_node.mesh = head
	head_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Prizmanın sivri ucu +Y'dedir; -Z'ye çevrilir ve yatırılır.
	head_node.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.0, -0.45))
	root.add_child(head_node)
	# İz: atış noktasından okun arkasına uzanan, sönen buz çizgisi.
	var trail_mesh := BoxMesh.new()
	trail_mesh.size = Vector3(0.12, 0.03, 1.0)
	trail_mesh.material = GroundFx.material(Color(FROST, 0.6), 6)
	var trail := MeshInstance3D.new()
	trail.mesh = trail_mesh
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.top_level = true
	trail.visible = false
	add_child(trail)
	return {"node": root, "trail": trail, "start": Vector3.ZERO, "end": Vector3.ZERO,
		"left": 0.0, "total": 0.0, "trail_left": 0.0, "hit": false}


func _make_blast(radius: float) -> Node3D:
	var root := Node3D.new()
	root.visible = false
	root.top_level = true
	add_child(root)
	for mesh: Mesh in [
		GroundFx.disc(radius, Color(FIRE, 0.4), 4),
		GroundFx.ring(radius - 0.2, radius, Color(1.0, 0.85, 0.35, 0.95), 0.0, 360.0, 5),
	]:
		root.add_child(GroundFx.node(mesh, 0.06))
	return root


## Parlak çekirdekli, hâleli ateş topu.
func _make_fireball(radius: float) -> Node3D:
	var root := Node3D.new()
	root.visible = false
	root.top_level = true
	add_child(root)
	for layer: Array in [[radius, Color(1.0, 0.95, 0.7, 1.0)], [radius * 1.7, Color(1.0, 0.45, 0.1, 0.45)]]:
		var sphere := SphereMesh.new()
		sphere.radius = layer[0]
		sphere.height = (layer[0] as float) * 2.0
		sphere.radial_segments = 12
		sphere.rings = 6
		sphere.material = GroundFx.material(layer[1], 7)
		var node := MeshInstance3D.new()
		node.mesh = sphere
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
	return root


## Ateş topunun arkasında kalan kor izi (sürekli yayar).
func _make_trail(size: float) -> CPUParticles3D:
	var p := FxKit.emitter(14, 0.32, [Color(1.0, 0.9, 0.5), Color(1.0, 0.45, 0.1), Color(0.6, 0.12, 0.05)], size, true, false)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0.0, 1.0, 0.0)
	p.scale_amount_min = 0.5
	return p


## Saldırı ekranda gösterilecekken PlayerVisual çağırır.
func show_attack() -> void:
	var weapon := player.weapon()
	var targets := _targets()
	var origin := player.global_position
	var manual := CombatRules.is_manual_aim(player.attack_aim)
	var aim := -1 if manual else _aim(origin, weapon.attack_range, weapon.aim_half_angle_deg, targets)
	match weapon.shape:
		WeaponStats.Shape.LINE:
			var direction := player.facing if aim < 0 else (targets[0][aim] as Vector3) - origin
			if manual:
				direction = CombatRules.aim_direction(player.attack_aim)
			_shoot(_arrows[0], direction, weapon.attack_range, weapon.width, targets)
		WeaponStats.Shape.BLAST:
			if manual:
				_bolt_to = CombatRules.aimed_point(origin, player.attack_aim, weapon.attack_range)
			else:
				_bolt_to = CombatRules.blast_point(origin, player.facing, aim,
					targets[0], weapon.fallback_distance)
			_bolt_from = origin + Vector3(0.0, 1.1, 0.0) + player.facing.normalized() * 0.4
			_bolt_total = maxf(0.05, _bolt_from.distance_to(_bolt_to) / BOLT_SPEED)
			_bolt_left = _bolt_total
			_bolt.global_position = _bolt_from
			_bolt.visible = true
			_bolt_trail.emitting = true


## Uzak özel güç ekranda gösterilecekken PlayerVisual çağırır.
func show_skill() -> void:
	var skill := player.skill()
	var targets := _targets()
	var origin := player.global_position
	var manual := CombatRules.is_manual_aim(player.skill_aim)
	var aim := -1 if manual else _aim(origin, skill.attack_range, Balance.RANGED_AIM_HALF_ANGLE_DEG, targets)
	match skill.shape:
		SkillStats.Shape.FAN:
			var center := player.facing if aim < 0 else (targets[0][aim] as Vector3) - origin
			if manual:
				center = CombatRules.aim_direction(player.skill_aim)
			for i in mini(skill.projectiles, _arrows.size()):
				var direction := SkillStats.fan_direction(center, i, skill.projectiles,
					skill.spread_half_angle_deg)
				_shoot(_arrows[i], direction, skill.attack_range, skill.radius, targets)
			_burst(FxBursts.Kind.FROST, origin + Vector3(0.0, ARROW_HEIGHT, 0.0) + center.normalized() * 0.6, 1.2)
		SkillStats.Shape.METEOR:
			if manual:
				_meteor_point = CombatRules.aimed_point(origin, player.skill_aim, skill.attack_range)
			else:
				_meteor_point = CombatRules.blast_point(origin, player.facing, aim, targets[0],
					skill.fallback_distance)
			_meteor_left = METEOR_SECONDS + METEOR_FALL_SECONDS
			# Yetenek dalı (Alev Çemberi) patlama alanını büyütür.
			_meteor_area = player.skill_area_scale()
			_meteor_landed = false
			_meteor_trail.emitting = true


## Otomatik hedeflemede oyuncunun döndüğü hedef: menzildeki en yakın düşman
## (Player ile aynı kural); yoksa baktığı yöndeki koni. -1: hedef yok, bakış
## yönüne atılır. Elle nişan sunucudan gelen nişanla çizilir (bkz. Player.attack_aim).
func _aim(origin: Vector3, max_range: float, half_angle_deg: float, targets: Array) -> int:
	var nearest := CombatRules.nearest_in_range(origin, max_range, targets[0], targets[1])
	if nearest >= 0:
		return nearest
	return CombatRules.auto_aim(origin, player.facing, max_range, half_angle_deg, targets[0], targets[1])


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


func _shoot(arrow: Dictionary, direction: Vector3, max_length: float, width: float, targets: Array) -> void:
	var origin := player.global_position
	var dir := Vector3(direction.x, 0.0, direction.z)
	if dir.length_squared() < 0.0001:
		dir = Vector3(0.0, 0.0, -1.0)
	dir = dir.normalized()
	# Siper (Kapışma ve Düello): ok ilk duvarda durur.
	max_length = ArenaMap.cover_distance(origin, dir, max_length)
	var length := max_length
	var first := CombatRules.line_first_hit(origin, dir, max_length, width, targets[0], targets[1])
	if first >= 0:
		length = maxf(0.6, ((targets[0][first] as Vector3) - origin).dot(dir))
	var lift := Vector3(0.0, ARROW_HEIGHT, 0.0)
	var start := origin + lift + dir * 0.4
	var end := origin + lift + dir * length
	arrow["start"] = start
	arrow["end"] = end
	arrow["total"] = maxf(0.04, start.distance_to(end) / ARROW_SPEED)
	arrow["left"] = arrow["total"]
	arrow["trail_left"] = (arrow["total"] as float) + TRAIL_SECONDS
	arrow["hit"] = first >= 0
	var node := arrow["node"] as Node3D
	node.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), start)
	node.visible = true


func _process(delta: float) -> void:
	for arrow in _arrows:
		_update_arrow(arrow, delta)
	_update_bolt(delta)
	_fade_blast(_blast, _blast_left, BLAST_SECONDS)
	if _blast_left > 0.0:
		_blast_left -= delta
	_update_meteor(delta)
	_scorch.visible = _scorch_left > 0.0
	if _scorch.visible:
		_scorch_left -= delta
		var mat := _scorch.mesh.surface_get_material(0) as StandardMaterial3D
		mat.albedo_color.a = 0.25 * clampf(_scorch_left / (SCORCH_SECONDS * 0.5), 0.0, 1.0)


func _update_arrow(arrow: Dictionary, delta: float) -> void:
	var trail_left: float = arrow["trail_left"]
	if trail_left <= 0.0:
		return
	var node := arrow["node"] as Node3D
	var trail := arrow["trail"] as MeshInstance3D
	var start: Vector3 = arrow["start"]
	var end: Vector3 = arrow["end"]
	var left: float = arrow["left"]
	var total: float = arrow["total"]
	var head := end
	if left > 0.0:
		left -= delta
		arrow["left"] = left
		var t := 1.0 - clampf(left / total, 0.0, 1.0)
		head = start.lerp(end, t)
		node.global_position = head
		if left <= 0.0:
			node.visible = false
			if arrow["hit"]:
				_burst(FxBursts.Kind.FROST, end, 0.8)
	trail_left -= delta
	arrow["trail_left"] = trail_left
	var tail := start
	if start.distance_to(head) > TRAIL_MAX_LENGTH:
		tail = head - (head - start).normalized() * TRAIL_MAX_LENGTH
	var length := tail.distance_to(head)
	trail.visible = trail_left > 0.0 and length > 0.05
	if trail.visible:
		var dir := (end - start).normalized()
		trail.global_transform = Transform3D(
			Basis.looking_at(dir, Vector3.UP) * Basis.from_scale(Vector3(1.0, 1.0, length)),
			(tail + head) * 0.5)
		var mat := (trail.mesh as BoxMesh).material as StandardMaterial3D
		mat.albedo_color.a = 0.6 * clampf(trail_left / TRAIL_SECONDS, 0.0, 1.0)


func _update_bolt(delta: float) -> void:
	if _bolt_left <= 0.0:
		return
	_bolt_left -= delta
	var t := 1.0 - clampf(_bolt_left / _bolt_total, 0.0, 1.0)
	# Hafif bir yay çizerek uçar.
	_bolt.global_position = _bolt_from.lerp(_bolt_to + Vector3(0.0, 0.5, 0.0), t) \
			+ Vector3(0.0, sin(t * PI) * 0.6, 0.0)
	if _bolt_left <= 0.0:
		_bolt.visible = false
		_bolt_trail.emitting = false
		_blast.global_position = _bolt_to
		_blast_left = BLAST_SECONDS
		# Sık atılan temel saldırı: küçük patlama, ekranı beyaza boğmaz.
		_burst(FxBursts.Kind.EXPLOSION, _bolt_to + Vector3(0.0, 0.5, 0.0), 0.7)
		_burst(FxBursts.Kind.FLASH, _bolt_to + Vector3(0.0, 0.7, 0.0), 0.4)


func _update_meteor(delta: float) -> void:
	var falling := _meteor_left > METEOR_SECONDS
	_meteor_rock.visible = falling
	_meteor_marker.visible = falling
	if falling:
		var fall := 1.0 - (_meteor_left - METEOR_SECONDS) / METEOR_FALL_SECONDS
		# Yandan gelir: dikey düşüş ekranda yalnızca küçülen bir top gibi görünür.
		var sky := _meteor_point + Vector3(-2.5, METEOR_START_HEIGHT, -3.0)
		_meteor_rock.global_position = sky.lerp(_meteor_point + Vector3(0.0, 0.3, 0.0), fall * fall)
		_meteor_marker.global_position = _meteor_point
		var shrink := lerpf(1.0, 0.85, fall) * _meteor_area
		_meteor_marker.scale = Vector3(shrink, 1.0, shrink)
	elif not _meteor_landed and _meteor_left > 0.0:
		_land_meteor()
	_meteor.global_position = _meteor_point
	_fade_blast(_meteor, minf(_meteor_left, METEOR_SECONDS), METEOR_SECONDS, _meteor_area)
	if _meteor_left > 0.0:
		_meteor_left -= delta


func _land_meteor() -> void:
	_meteor_landed = true
	_meteor_trail.emitting = false
	var at := _meteor_point
	_burst(FxBursts.Kind.FLASH, at + Vector3(0.0, 0.8, 0.0), 1.8)
	_burst(FxBursts.Kind.EXPLOSION, at + Vector3(0.0, 0.6, 0.0), 1.9)
	_burst(FxBursts.Kind.DEBRIS, at + Vector3(0.0, 0.3, 0.0), 1.0)
	_burst(FxBursts.Kind.DUST, at + Vector3(0.0, 0.1, 0.0), 2.2)
	_scorch.global_position = at + Vector3(0.0, 0.045, 0.0)
	_scorch.scale = Vector3(_meteor_area, 1.0, _meteor_area)
	_scorch_left = SCORCH_SECONDS
	if player.is_local():
		CameraShake.add(METEOR_SHAKE)


func _burst(kind: FxBursts.Kind, at: Vector3, size: float) -> void:
	if FxBursts.current != null:
		FxBursts.current.burst(kind, at, size)


func _fade_blast(root: Node3D, left: float, total: float, size: float = 1.0) -> void:
	root.visible = left > 0.0 and left <= total
	if not root.visible:
		return
	var t := 1.0 - clampf(left / total, 0.0, 1.0)
	var grow := lerpf(0.4, 1.0, sqrt(t)) * size
	root.scale = Vector3(grow, 1.0, grow)
	for i in root.get_child_count():
		var part := root.get_child(i) as MeshInstance3D
		var mat := part.mesh.surface_get_material(0) as StandardMaterial3D
		mat.albedo_color.a = (0.45 if i == 0 else 0.95) * (1.0 - t)
