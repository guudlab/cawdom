class_name FarmLordBoss
extends BossEnemy
## Bölüm 9 bossu (Çiftlik Ağası). Üç saldırıyı sırayla kullanır: silahıyla
## önündeki geniş yayı süpürme, kendi çevresinde yer sarsıntısı ve lanetli tavşan
## çağırma. Canı yarıya inince öfkelenir.
## Model: Meshy AI ile üretildi (assets/characters/meshy/farm_lord).

const FARM_LORD_ATTACK_NAMES: Array[String] = ["TIRPAN SAVURMASI", "YER SARSINTISI", "TAVŞAN ÇAĞRISI"]


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.farm_lord_sweep(), EnemyStats.farm_lord_stomp(), EnemyStats.farm_lord_summon()]


func display_name() -> String:
	return "Çiftlik Ağası"


func kind() -> String:
	return "farm_lord"


func attack_names() -> Array[String]:
	return FARM_LORD_ATTACK_NAMES


func _pose_scale(progress: float) -> Vector3:
	var grow := 1.0 + 0.12 * progress
	return Vector3(grow, grow, grow)
