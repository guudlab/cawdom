class_name StarKingBoss
extends BossEnemy
## Bölüm 7 bossu (Yıldız Kralı). Üç saldırıyı sırayla kullanır: uzaktaki
## oyuncunun üstüne göktaşı yağdırır, kendi çevresinde yıldız patlaması yapar ve
## uzaylı gözcü çağırır. Canı yarıya inince öfkelenir.
## Model: Quaternius "Ultimate Monsters" (CC0), flying_goleling_evolved.

const STAR_KING_ATTACK_NAMES: Array[String] = ["GÖKTAŞI YAĞMURU", "YILDIZ PATLAMASI", "GÖZCÜ ÇAĞRISI"]


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.star_king_rain(), EnemyStats.star_king_burst(), EnemyStats.star_king_summon()]


func display_name() -> String:
	return "Yıldız Kralı"


func kind() -> String:
	return "star_king"


func attack_names() -> Array[String]:
	return STAR_KING_ATTACK_NAMES


func texture_path() -> String:
	return "res://assets/characters/um/atlas_monsters.png"


func clip_names() -> Dictionary:
	return {
		&"idle": &"Flying_Idle",
		&"walk": &"Fast_Flying",
		&"windup": &"Flying_Idle",
		&"strike": &"Punch",
		&"recover": &"Flying_Idle",
		&"hit": &"HitReact",
		&"die": &"Death",
	}


func _hover_height() -> float:
	return 0.3


func _pose_scale(progress: float) -> Vector3:
	var grow := 1.0 + 0.12 * progress
	return Vector3(grow, grow, grow)
