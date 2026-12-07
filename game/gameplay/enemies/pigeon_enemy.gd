class_name PigeonEnemy
extends AiEnemy
## Zirve güvercini (bölüm 8): sürü halinde gelir, canı az ama çok hızlıdır.
## Yakında kısa bir şerit boyunca gagasıyla dalar.
## Model: Meshy AI ile üretildi (assets/characters/meshy/pigeon).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.pigeon()]


func display_name() -> String:
	return "Zirve Güvercini"


func kind() -> String:
	return "pigeon"


func _hover_height() -> float:
	return 0.7


## Saldırıdan önce gerilir (PLACEHOLDER: modelin hazırlık klibi kısa).
func _pose_scale(progress: float) -> Vector3:
	var squash := 1.0 - 0.14 * progress
	return Vector3(1.0 + 0.1 * progress, squash, 1.0 + 0.1 * progress)
