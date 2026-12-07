class_name MonkrooseEnemy
extends AiEnemy
## Kudurmuş gelincik (bölüm 9): sert ve inatçı. Önünde bir şerit belirir,
## hazırlık bitince şerit boyunca saldırır. Buz onu kolay çatlatır.
## Model: Meshy AI ile üretildi (assets/characters/meshy/monkroose).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.monkroose()]


func display_name() -> String:
	return "Kudurmuş Gelincik"


func kind() -> String:
	return "monkroose"


## Saldırıdan önce gerilir (PLACEHOLDER: modelin hazırlık klibi kısa).
func _pose_scale(progress: float) -> Vector3:
	var squash := 1.0 - 0.14 * progress
	return Vector3(1.0 + 0.1 * progress, squash, 1.0 + 0.1 * progress)
