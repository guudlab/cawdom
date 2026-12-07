class_name BlueDemonEnemy
extends AiEnemy
## Buz iblisi (bölüm 8): ağır ve dayanıklı. Yakına gelince önündeki geniş yayı
## silahıyla süpürür. Ateşte erir, buz ona pek işlemez.
## Model: Meshy AI ile üretildi (assets/characters/meshy/blue_demon).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.blue_demon()]


func display_name() -> String:
	return "Buz İblisi"


func kind() -> String:
	return "blue_demon"


## Saldırıdan önce gerilir (PLACEHOLDER: modelin hazırlık klibi kısa).
func _pose_scale(progress: float) -> Vector3:
	var squash := 1.0 - 0.14 * progress
	return Vector3(1.0 + 0.1 * progress, squash, 1.0 + 0.1 * progress)
