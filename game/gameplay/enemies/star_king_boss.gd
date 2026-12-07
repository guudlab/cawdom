class_name StarKingBoss
extends BossEnemy
## Bölüm 7 bossu (Yıldız Kralı). Üç saldırıyı sırayla kullanır: uzaktaki
## oyuncunun üstüne göktaşı yağdırır, kendi çevresinde yıldız patlaması yapar ve
## uzaylı gözcü çağırır. Canı yarıya inince öfkelenir.
## Model: Meshy AI ile üretildi (assets/characters/meshy/star_king).

const STAR_KING_ATTACK_NAMES: Array[String] = ["GÖKTAŞI YAĞMURU", "YILDIZ PATLAMASI", "GÖZCÜ ÇAĞRISI"]


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.star_king_rain(), EnemyStats.star_king_burst(), EnemyStats.star_king_summon()]


func display_name() -> String:
	return "Yıldız Kralı"


func kind() -> String:
	return "star_king"


func attack_names() -> Array[String]:
	return STAR_KING_ATTACK_NAMES


func _pose_scale(progress: float) -> Vector3:
	var grow := 1.0 + 0.12 * progress
	return Vector3(grow, grow, grow)
