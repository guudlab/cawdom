class_name BeeEnemy
extends AiEnemy
## Öfkeli arı (bölüm 6): sürü hâlinde gelir; canı az, çok hızlı. Yakına gelince
## önünde kısa bir şerit belirir ve iğnesiyle atılır. Ok ve buz kolay düşürür.
## Model: Quaternius "Cute Animated Monsters" (CC0).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.bee()]


func display_name() -> String:
	return "Öfkeli Arı"


func kind() -> String:
	return "bee"


func texture_path() -> String:
	return "res://assets/characters/enemies/enemy_bee/enemy_bee_texture.png"


func clip_names() -> Dictionary:
	return {
		&"idle": &"MonsterArmature|Flying",
		&"walk": &"MonsterArmature|Flying",
		&"windup": &"MonsterArmature|Flying",
		&"strike": &"MonsterArmature|Bite_Front",
		&"recover": &"MonsterArmature|Flying",
		&"hit": &"MonsterArmature|Flying",
		&"die": &"MonsterArmature|Death",
	}


func _hover_height() -> float:
	return 0.7


## İğneyle atılmadan önce geri çekilip gerilir.
func _pose_scale(progress: float) -> Vector3:
	var squash := 1.0 - 0.14 * progress
	return Vector3(1.0 + 0.1 * progress, squash, 1.0 + 0.1 * progress)
