class_name SquidleEnemy
extends AiEnemy
## Yıldız mürekkepçisi (bölüm 7): hızlı uçar, yakına gelince önünde uzun bir
## şerit belirir ve şerit boyunca dalar. Ateş onu kolay düşürür.
## Model: Meshy AI ile üretildi (assets/characters/meshy/squidle).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.squidle()]


func display_name() -> String:
	return "Yıldız Mürekkepçisi"


func kind() -> String:
	return "squidle"


func _hover_height() -> float:
	return 0.5


## Saldırıdan önce gerilir (PLACEHOLDER: modelin hazırlık klibi kısa).
func _pose_scale(progress: float) -> Vector3:
	var squash := 1.0 - 0.14 * progress
	return Vector3(1.0 + 0.1 * progress, squash, 1.0 + 0.1 * progress)
