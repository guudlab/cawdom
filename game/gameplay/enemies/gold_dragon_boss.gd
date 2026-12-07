class_name GoldDragonBoss
extends BossEnemy
## Bölüm 10 bossu (Altın Ejder). Üç saldırıyı sırayla kullanır: önündeki
## yaya altın soluk, uzaktaki oyuncunun üstüne kor yağmuru ve gölge ninja
## çağırma. Canı yarıya inince öfkelenir.
## Model: Meshy AI ile üretildi (assets/characters/meshy/gold_dragon).

const GOLD_DRAGON_ATTACK_NAMES: Array[String] = ["ALTIN SOLUK", "KOR YAĞMURU", "NİNJA ÇAĞRISI"]


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.gold_dragon_breath(), EnemyStats.gold_dragon_rain(), EnemyStats.gold_dragon_summon()]


func display_name() -> String:
	return "Altın Ejder"


func kind() -> String:
	return "gold_dragon"


func attack_names() -> Array[String]:
	return GOLD_DRAGON_ATTACK_NAMES


func _pose_scale(progress: float) -> Vector3:
	var grow := 1.0 + 0.12 * progress
	return Vector3(grow, grow, grow)
