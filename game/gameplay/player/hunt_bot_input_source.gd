class_name HuntBotInputSource
extends InputSource
## Av doğrulama testi için bot: en yakın düşmana yürür ve saldırır; düşman
## saldırıya hazırlanırken yakınındaysa kaçınır. Yalnızca testlerde kullanılır.

const ATTACK_DISTANCE: float = 1.7
const STOP_DISTANCE: float = 1.3
const DANGER_DISTANCE: float = 3.0

var _avatar: Player
var _tree: SceneTree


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
		elif enemy.position.distance_to(_avatar.position) <= DANGER_DISTANCE:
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
	var enemy := _nearest()
	if enemy == null:
		return Vector2.ZERO
	var to_enemy := enemy.position - _avatar.position
	var flat := Vector2(to_enemy.x, to_enemy.z)
	if flat.length() <= STOP_DISTANCE:
		return Vector2.ZERO
	return flat.normalized()


func get_attack() -> bool:
	if _threat() != null:
		return false
	var enemy := _nearest()
	return enemy != null and enemy.position.distance_to(_avatar.position) <= ATTACK_DISTANCE + enemy.radius()


func get_dodge() -> bool:
	return _threat() != null


## İki ya da daha fazla düşman yeteneğin menzilindeyse kullan.
func get_skill() -> bool:
	if _threat() != null:
		return false
	var close := 0
	for node in _tree.get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy != null and enemy.is_targetable() \
				and enemy.position.distance_to(_avatar.position) <= Balance.SKILL_RADIUS:
			close += 1
	return close >= 2
