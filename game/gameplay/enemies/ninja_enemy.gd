class_name NinjaEnemy
extends AiEnemy
## Gölge ninja (bölüm 10): çok hızlı ve uzun atılır. Önünde uzun bir şerit
## belirir; hazırlığı kısadır, şeritten hemen çıkmak gerekir.
## Model: Meshy AI ile üretildi (assets/characters/meshy/ninja).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.ninja()]


func display_name() -> String:
	return "Gölge Ninja"


func kind() -> String:
	return "ninja"


## Saldırıdan önce gerilir (PLACEHOLDER: modelin hazırlık klibi kısa).
func _pose_scale(progress: float) -> Vector3:
	var squash := 1.0 - 0.14 * progress
	return Vector3(1.0 + 0.1 * progress, squash, 1.0 + 0.1 * progress)
