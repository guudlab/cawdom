class_name ImpEnemy
extends AiEnemy
## Kor iblisi (bölüm 4): hızlı ve saldırgan. Yakına gelince yerde önünden
## uzanan bir şerit belirir; hazırlık bitince şerit boyunca ileri atılır ve
## ucuna varır. Şeritten yana kaçan kurtulur. Ateşten doğmuştur: ateş az
## işler, buz söndürür.
## Model: Quaternius "Cute Animated Monsters" (CC0).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.imp()]


func display_name() -> String:
	return "Kor İblisi"


func kind() -> String:
	return "imp"


func texture_path() -> String:
	return "res://assets/characters/enemies/enemy_imp/enemy_imp_texture.png"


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
	return Vector3(1.0 + 0.1 * progress, squash, 1.0 + 0.1 * progress)
