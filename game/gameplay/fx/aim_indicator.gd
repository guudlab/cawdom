class_name AimIndicator
extends Node3D
## Yerel oyuncunun nişan göstergesi: saldırı ya da özel güç düğmesi basılı
## tutulup kaydırılırken vuruş alanı yerde görünür.
##
## - Kılıç: kahramanın önünde açılan yay alanı, parmağın yönüne döner.
## - Ok: kahramandan menzil boyunca uzanan şerit.
## - Ateş asası ve meteor: menzil halkası içinde parmakla gezdirilen daire.
## - Dönen darbe: kahramanın çevresindeki daire (nişan gerekmez).
## - Buz yelpazesi: okların açıldığı dilim.
##
## Ölçüler isabeti hesaplayan kurallarla (WeaponStats, SkillStats) aynıdır.
## Bekleme süresindeyken gösterge soluk çizilir. Yalnızca görseldir; ağa
## hiçbir şey göndermez.

const ATTACK_COLOR: Color = Color(1.0, 0.98, 0.9)
const SKILL_COLOR: Color = Color(0.49, 0.78, 1.0)
const FILL_ALPHA: float = 0.42
const LINE_ALPHA: float = 0.95
## Bekleme süresindeyken renkler bu oranda soluklaşır.
const COOLING_FADE: float = 0.4
const LINE_WIDTH: float = 0.12
## Okun şeridi ince silahta da görülsün diye en az bu yarı genişlikte çizilir.
const MIN_STRIP_HALF_WIDTH: float = 0.32
const HEIGHT: float = 0.06
## Siper: şerit duvarda kesilince kısalır ve bu renge döner (atış engellenecek).
const BLOCKED_COLOR: Color = Color(1.0, 0.42, 0.36)
## Kısalan şerit bu adımlarla yeniden çizilir (metre; her karede değil).
const STRIP_STEP: float = 0.25

var player: Player

var _pivot: Node3D
var _spot: Node3D
var _signature: String = ""
## Gösterilen şeklin nişan noktası menzili (0: yön yeterli, nokta yok).
var _point_range: float = 0.0
var _needs_aim: bool = true
## Düz şerit (ok, atılış): tam boyu, yarı genişliği, renkleri ve şu an çizilen boy.
var _strip_range: float = 0.0
var _strip_half: float = 0.0
var _strip_fill: Color
var _strip_line: Color
var _strip_shown: float = -1.0
var _strip_nodes: Array[Node3D] = []


func _ready() -> void:
	top_level = true
	visible = false
	_pivot = Node3D.new()
	add_child(_pivot)
	_spot = Node3D.new()
	_pivot.add_child(_spot)


func _process(_delta: float) -> void:
	var kind := InputSource.Preview.NONE
	var aim := Vector2.ZERO
	var source := _source()
	if source != null and player.peer_id != 0 and not player.is_downed():
		kind = source.preview_kind()
		aim = source.preview_aim()
	if kind == InputSource.Preview.NONE:
		visible = false
		return
	_rebuild_if_needed(kind)
	if _needs_aim and not CombatRules.is_manual_aim(aim):
		visible = false
		return
	visible = true
	global_position = Vector3(player.global_position.x, 0.0, player.global_position.z)
	if CombatRules.is_manual_aim(aim):
		var direction := CombatRules.aim_direction(aim)
		_pivot.rotation.y = atan2(-direction.x, -direction.z)
		_spot.position = Vector3(0.0, 0.0, -aim.limit_length(1.0).length() * _point_range)
		if _strip_range > 0.0:
			_update_strip(ArenaMap.cover_distance(player.global_position, Vector3(direction.x, 0.0, direction.z),
				_strip_range))


## Siper: şeridi ilk duvarda bitirir; kesildiyse kırmızıya döner.
func _update_strip(length: float) -> void:
	var blocked := length < _strip_range - 0.01
	length = maxf(STRIP_STEP, snappedf(length, STRIP_STEP)) if blocked else _strip_range
	if is_equal_approx(length, _strip_shown):
		return
	_strip_shown = length
	for node in _strip_nodes:
		node.queue_free()
	_strip_nodes.clear()
	var fill := Color(BLOCKED_COLOR, _strip_fill.a) if blocked else _strip_fill
	var line := Color(BLOCKED_COLOR, _strip_line.a) if blocked else _strip_line
	for mesh: ArrayMesh in [GroundFx.strip(length, _strip_half, fill, 3),
			GroundFx.strip_outline(length, _strip_half, LINE_WIDTH, line, 4)]:
		var node := GroundFx.node(mesh, HEIGHT)
		_pivot.add_child(node)
		_strip_nodes.append(node)


func _source() -> InputSource:
	if player == null or player.input == null or not player.is_local():
		return null
	return player.input.source


## Şekli yalnızca kahraman, alan çarpanı ya da hazır olma durumu değişince
## yeniden kurar.
func _rebuild_if_needed(kind: int) -> void:
	var ready := _is_ready(kind)
	var signature := "%d:%d:%.3f:%s" % [kind, player.hero, player.skill_area_scale(), ready]
	if signature == _signature:
		return
	_signature = signature
	for parent: Node in [self, _pivot, _spot]:
		for child in parent.get_children():
			if child != _pivot and child != _spot:
				child.queue_free()
	_spot.position = Vector3.ZERO
	var base := ATTACK_COLOR if kind == InputSource.Preview.ATTACK else SKILL_COLOR
	var fade := 1.0 if ready else COOLING_FADE
	var fill := Color(base, FILL_ALPHA * fade)
	var line := Color(base, LINE_ALPHA * fade)
	_point_range = 0.0
	_needs_aim = true
	_strip_range = 0.0
	_strip_shown = -1.0
	_strip_nodes.clear()
	if kind == InputSource.Preview.ATTACK:
		_build_attack(player.weapon(), fill, line)
	else:
		_build_skill(player.skill(), fill, line)


func _is_ready(kind: int) -> bool:
	if kind == InputSource.Preview.ATTACK:
		return CombatRules.cooldown_ready(player.last_attack_tick, NetworkTime.tick,
			player.weapon().cooldown_ticks)
	return player.skill_cooldown_ratio() <= 0.0


func _build_attack(weapon: WeaponStats, fill: Color, line: Color) -> void:
	match weapon.shape:
		WeaponStats.Shape.ARC:
			_add_sector(weapon.attack_range, weapon.half_angle_deg, fill, line)
		WeaponStats.Shape.LINE:
			_set_strip(weapon.attack_range, maxf(weapon.width, MIN_STRIP_HALF_WIDTH), fill, line)
		WeaponStats.Shape.BLAST:
			_add_target(weapon.attack_range, weapon.width, fill, line)


func _build_skill(skill: SkillStats, fill: Color, line: Color) -> void:
	var area := player.skill_area_scale()
	match skill.shape:
		SkillStats.Shape.NOVA:
			# Dönen darbe kahramanın çevresine vurur; yön gerekmez.
			_needs_aim = false
			_add(self, GroundFx.disc(skill.radius * area, fill, 3))
			_add(self, GroundFx.ring(skill.radius * area - LINE_WIDTH * 1.5, skill.radius * area, line, 0.0, 360.0, 4))
		SkillStats.Shape.FAN:
			# Okların açıldığı dilim; her okun genişliği kadar pay bırakılır.
			_add_sector(skill.attack_range, skill.spread_half_angle_deg + 4.0, fill, line)
		SkillStats.Shape.METEOR, SkillStats.Shape.LEAP:
			# Sıçrayış: menzil halkası ve iniş alanı (meteorla aynı nişan).
			_add_target(skill.attack_range, skill.radius * area, fill, line)
		SkillStats.Shape.DASH:
			# Atılış: Gölgenin geçeceği şerit.
			_set_strip(skill.attack_range, skill.radius * area, fill, line)


## Düz şerit: boyu her karede siperlere göre ayarlanır (bkz. _update_strip).
func _set_strip(length: float, half: float, fill: Color, line: Color) -> void:
	_strip_range = length
	_strip_half = half
	_strip_fill = fill
	_strip_line = line
	_update_strip(length)


func _add_sector(radius: float, half_angle_deg: float, fill: Color, line: Color) -> void:
	_add(_pivot, GroundFx.sector(radius, half_angle_deg, fill, 3))
	_add(_pivot, GroundFx.sector_outline(radius, half_angle_deg, LINE_WIDTH, line, 4))


## Menzil halkası (kahramanın çevresinde) ve parmakla gezdirilen vuruş dairesi.
func _add_target(max_range: float, radius: float, fill: Color, line: Color) -> void:
	_point_range = max_range
	_add(self, GroundFx.ring(max_range - LINE_WIDTH, max_range, Color(line, line.a * 0.45), 0.0, 360.0, 2))
	_add(self, GroundFx.disc(max_range, Color(fill, fill.a * 0.25), 1))
	_add(_spot, GroundFx.disc(radius, fill, 3))
	_add(_spot, GroundFx.ring(radius - LINE_WIDTH * 1.5, radius, line, 0.0, 360.0, 4))


func _add(parent: Node3D, mesh: ArrayMesh) -> void:
	parent.add_child(GroundFx.node(mesh, HEIGHT))
