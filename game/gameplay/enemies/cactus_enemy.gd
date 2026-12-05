class_name CactusEnemy
extends AiEnemy
## Dikenli kaktüs (bölüm 5): yavaş ve dayanıklı. Yanına gelince kendi çevresinde
## bir daire belirir ve şişer; hazırlık bitince çevresine diken saçar. Dairenin
## dışına çıkan kurtulur. Ateşte iyi yanar.
## Model: Quaternius "Ultimate Monsters" (CC0), big_cactoro.


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.cactus()]


func display_name() -> String:
	return "Sombrerolu Kaktüs"


func kind() -> String:
	return "cactus"


func texture_path() -> String:
	return "res://assets/characters/um/atlas_monsters.png"


func clip_names() -> Dictionary:
	return {
		&"idle": &"Idle",
		&"walk": &"Walk",
		&"windup": &"Duck",
		&"strike": &"Punch",
		&"recover": &"Idle",
		&"hit": &"HitReact",
		&"die": &"Death",
	}


## Diken saçmadan önce şişer (PLACEHOLDER: modelin hazırlık klibi yok).
func _pose_scale(progress: float) -> Vector3:
	var swell := 1.0 + 0.22 * progress
	return Vector3(swell, 1.0 + 0.1 * progress, swell)
