class_name HuntBotInputSource
extends InputSource
## Av doğrulama testi için bot: en yakın düşmana yürür ve saldırır; düşman
## saldırıya hazırlanırken yakınındaysa kaçınır. Menzilli silahla (yay, asa)
## mesafeyi korur ve düşmana dönüp ateş eder. Yalnızca testlerde kullanılır.

const ATTACK_DISTANCE: float = 1.7
const STOP_DISTANCE: float = 1.3
const DANGER_MARGIN: float = 0.9
const REVIVE_STOP_DISTANCE: float = 1.0
## Menzilli silahla düşmandan uzak durulacak en kısa mesafe ve menzilin
## kullanılacak oranı.
const RANGED_MIN_DISTANCE: float = 3.2
const RANGED_PREFERRED_RATIO: float = 0.7
## Yerinde durup düşmana dönmek için çok küçük bir adım (yalnızca yön değişir).
const TURN_STEP: float = 0.05

var _avatar: Player
var _tree: SceneTree
## Bu toplamada güç kullanılıyor mu (nişanın menzili ona göre seçilir).
var _skill_now: bool = false


func _init(avatar: Player, tree: SceneTree) -> void:
	_avatar = avatar
	_tree = tree


func _nearest() -> Enemy:
	var best: Enemy = null
	var best_distance := INF
	for node in _tree.get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null or not enemy.is_targetable():
			continue
		var d := _avatar.position.distance_squared_to(enemy.position)
		if d < best_distance:
			best_distance = d
			best = enemy
	return best


## Kaçınılması gereken düşman: hazırlanan ve vuruş alanı bota yakın olan.
func _threat() -> AiEnemy:
	for node in _tree.get_nodes_in_group(&"enemies"):
		var enemy := node as AiEnemy
		if enemy == null or not enemy.is_targetable() or enemy.state != EnemyBrain.State.WINDUP:
			continue
		if enemy.stats().shape == EnemyStats.Shape.CIRCLE:
			if enemy.aim_point.distance_to(_avatar.position) <= enemy.stats().strike_range + 1.0:
				return enemy
		elif enemy.position.distance_to(_avatar.position) <= enemy.stats().strike_range + DANGER_MARGIN:
			return enemy
	return null


## Tehdidin merkezi: dairesel vuruşta nişan noktası, yakın vuruşta düşmanın kendisi.
func _threat_center(threat: AiEnemy) -> Vector3:
	if threat.stats().shape == EnemyStats.Shape.CIRCLE:
		return threat.aim_point
	return threat.position


func get_movement() -> Vector2:
	var threat := _threat()
	if threat != null:
		# Tehditten uzağa kaç.
		var away := _avatar.position - _threat_center(threat)
		var flat_away := Vector2(away.x, away.z)
		return flat_away.normalized() if flat_away.length() > 0.01 else Vector2(1, 0)
	# Yerdeki takım arkadaşı her şeyden önce gelir: yanına git ve kaldır.
	var friend := _downed_friend()
	if friend != null:
		return _walk_to(friend.position, REVIVE_STOP_DISTANCE)
	var enemy := _nearest()
	if enemy == null:
		return Vector2.ZERO
	var weapon := _avatar.weapon()
	if weapon.shape == WeaponStats.Shape.ARC:
		return _walk_to(enemy.position, STOP_DISTANCE)
	var to_enemy := enemy.position - _avatar.position
	var flat := Vector2(to_enemy.x, to_enemy.z)
	var distance := flat.length()
	if distance < RANGED_MIN_DISTANCE + enemy.radius():
		# Çok yakın: geri çekil.
		return _walk_to(_avatar.position - to_enemy, 0.0)
	if distance > weapon.attack_range * RANGED_PREFERRED_RATIO + enemy.radius():
		return _walk_to(enemy.position, 0.0)
	# Menzilde: yerinde düşmana dön.
	return flat.normalized() * TURN_STEP if distance > 0.01 else Vector2.ZERO


## Hedefe yürür; önünde engel varsa çevresinden dolanır.
func _walk_to(target: Vector3, stop_distance: float) -> Vector2:
	var to_target := target - _avatar.position
	var flat := Vector2(to_target.x, to_target.z)
	if flat.length() <= stop_distance:
		return Vector2.ZERO
	var steered := ArenaMap.steer(
		_avatar.position, Vector3(flat.x, 0.0, flat.y), Balance.PLAYER_RADIUS)
	return Vector2(steered.x, steered.z)


func _downed_friend() -> Player:
	for node in _tree.get_nodes_in_group(&"players"):
		var other := node as Player
		if other != null and other != _avatar and other.peer_id != 0 and other.is_downed():
			return other
	return null


func get_attack() -> bool:
	if _threat() != null:
		return false
	var enemy := _nearest()
	if enemy == null:
		return false
	var weapon := _avatar.weapon()
	if weapon.shape == WeaponStats.Shape.ARC:
		return enemy.position.distance_to(_avatar.position) <= ATTACK_DISTANCE + enemy.radius()
	var positions: Array[Vector3] = [enemy.position]
	var radii: Array[float] = [enemy.radius()]
	return CombatRules.auto_aim(_avatar.position, _avatar.facing, weapon.attack_range,
		weapon.aim_half_angle_deg, positions, radii) >= 0


func get_dodge() -> bool:
	return _threat() != null


## Yakın güçte iki ya da daha fazla düşman menzildeyse, uzak güçlerde
## nişan konisinde bir düşman varsa kullan.
func get_skill() -> bool:
	_skill_now = _wants_skill()
	return _skill_now


func _wants_skill() -> bool:
	if _threat() != null:
		return false
	var skill := _avatar.skill()
	if skill.shape != SkillStats.Shape.NOVA:
		var enemy := _nearest()
		if enemy == null:
			return false
		var positions: Array[Vector3] = [enemy.position]
		var radii: Array[float] = [enemy.radius()]
		return CombatRules.auto_aim(_avatar.position, _avatar.facing, skill.attack_range,
			Balance.RANGED_AIM_HALF_ANGLE_DEG, positions, radii) >= 0
	var close := 0
	for node in _tree.get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null and enemy.is_targetable() \
				and enemy.position.distance_to(_avatar.position) <= Balance.SKILL_RADIUS:
			close += 1
	return close >= 2


## Menzilli bot elle nişan alır: en yakın düşmanın tam üstüne (oyuncunun
## kaydırarak nişan alması gibi). Böylece ağ testleri elle nişan yolunu da
## dener. Kılıçlı bot otomatik hedeflemeyi kullanır.
func get_aim() -> Vector2:
	var weapon := _avatar.weapon()
	if weapon.shape == WeaponStats.Shape.ARC:
		return Vector2.ZERO
	var enemy := _nearest()
	if enemy == null:
		return Vector2.ZERO
	var to_enemy := enemy.position - _avatar.position
	var flat := Vector2(to_enemy.x, to_enemy.z)
	if flat.length() < 0.5:
		return Vector2.ZERO
	var max_range := _avatar.skill().attack_range if _skill_now else weapon.attack_range
	if max_range <= 0.0:
		return Vector2.ZERO
	return (flat / max_range).limit_length(1.0)
