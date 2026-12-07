class_name BunnyEnemy
extends AiEnemy
## Lanetli tavşan (bölüm 9): çok hızlı koşar, dibine girince zıplayıp
## çevresine çarpar (kendi çevresinde daire). Ateşte iyi yanar.
## Model: Meshy AI ile üretildi (assets/characters/meshy/bunny).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.bunny()]


func display_name() -> String:
	return "Lanetli Tavşan"


func kind() -> String:
	return "bunny"


## Saldırıdan önce gerilir (PLACEHOLDER: modelin hazırlık klibi kısa).
func _pose_scale(progress: float) -> Vector3:
	var squash := 1.0 - 0.14 * progress
	return Vector3(1.0 + 0.1 * progress, squash, 1.0 + 0.1 * progress)
