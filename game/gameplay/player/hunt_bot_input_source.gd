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


func _threat() -> ChaserEnemy:
	for node in _tree.get_nodes_in_group(&"enemies"):
		var chaser := node as ChaserEnemy
		if chaser != null and chaser.is_targetable() \
				and chaser.state == EnemyBrain.State.WINDUP \
				and chaser.position.distance_to(_avatar.position) <= DANGER_DISTANCE:
			return chaser
	return null


func get_movement() -> Vector2:
	var threat := _threat()
	if threat != null:
		# Tehditten uzağa kaç.
		var away := _avatar.position - threat.position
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
