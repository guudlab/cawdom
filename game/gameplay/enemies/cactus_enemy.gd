class_name CactusEnemy
extends AiEnemy
## Dikenli kaktüs (bölüm 5): yavaş ve dayanıklı. Yanına gelince kendi çevresinde
## bir daire belirir ve şişer; hazırlık bitince çevresine diken saçar. Dairenin
## dışına çıkan kurtulur. Ateşte iyi yanar.
## Model: Quaternius "Cute Animated Monsters" (CC0).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.cactus()]


func display_name() -> String:
	return "Dikenli Kaktüs"


func kind() -> String:
	return "cactus"


func texture_path() -> String:
	return "res://assets/characters/enemies/enemy_cactus/enemy_cactus_texture.png"


func clip_names() -> Dictionary:
	return {
		&"idle": &"MonsterArmature|Idle",
		&"walk": &"MonsterArmature|Walk",
		&"windup": &"MonsterArmature|Jump",
		&"strike": &"MonsterArmature|Bite_InPlace",
		&"recover": &"MonsterArmature|Idle",
		&"hit": &"MonsterArmature|HitRecieve",
		&"die": &"MonsterArmature|Death",
	}


## Diken saçmadan önce şişer (PLACEHOLDER: modelin hazırlık klibi yok).
func _pose_scale(progress: float) -> Vector3:
	var swell := 1.0 + 0.22 * progress
	return Vector3(swell, 1.0 + 0.1 * progress, swell)
