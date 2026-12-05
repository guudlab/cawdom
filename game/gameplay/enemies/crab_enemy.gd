class_name CrabEnemy
extends AiEnemy
## Kum yengeci (bölüm 5): hızlı ve sert kabuklu. Yakına gelince önünde kısa bir
## şerit belirir; hazırlık bitince şerit boyunca atılır. Kılıç kabuğunda
## zorlanır, buz kabuğu çatlatır.
## Model: Quaternius "Cute Animated Monsters" (CC0).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.crab()]


func display_name() -> String:
	return "Kum Yengeci"


func kind() -> String:
	return "crab"


func texture_path() -> String:
	return "res://assets/characters/enemies/enemy_crab/enemy_crab_texture.png"


func clip_names() -> Dictionary:
	return {
		&"idle": &"MonsterArmature|Idle",
		&"walk": &"MonsterArmature|Walk",
		&"windup": &"MonsterArmature|Idle",
		&"strike": &"MonsterArmature|Bite_Front",
		&"recover": &"MonsterArmature|Idle",
		&"hit": &"MonsterArmature|HitRecieve",
		&"die": &"MonsterArmature|Death",
	}


## Atılmadan önce sinip gerilir (PLACEHOLDER: modelin hazırlık klibi yok).
func _pose_scale(progress: float) -> Vector3:
	var squash := 1.0 - 0.16 * progress
	return Vector3(1.0 + 0.12 * progress, squash, 1.0 + 0.12 * progress)
