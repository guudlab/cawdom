class_name CactusEnemy
extends AiEnemy
## Dikenli kaktüs (bölüm 5): yavaş ve dayanıklı. Yanına gelince kendi çevresinde
## bir daire belirir ve şişer; hazırlık bitince çevresine diken saçar. Dairenin
## dışına çıkan kurtulur. Ateşte iyi yanar.
## Model: Meshy AI ile üretildi (assets/characters/meshy/cactus).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.cactus()]


func display_name() -> String:
	return "Sombrerolu Kaktüs"


func kind() -> String:
	return "cactus"


## Diken saçmadan önce şişer.
func _pose_scale(progress: float) -> Vector3:
	var swell := 1.0 + 0.22 * progress
	return Vector3(swell, 1.0 + 0.1 * progress, swell)
