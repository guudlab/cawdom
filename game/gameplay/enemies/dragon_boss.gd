class_name DragonBoss
extends BossEnemy
## Bölüm 4 bossu (Kül Ejderi). Üç saldırıyı sırayla kullanır: önüne uzun bir
## ateş nefesi (koninin dışına kaçmak gerekir), uzaktaki oyuncunun noktasına
## lav topu ve çevresine kor iblisi çağırma (çağırılanları HuntDirector
## doğurur). Canı yarıya inince öfkelenir.
## Model: Meshy AI ile üretildi (assets/characters/meshy/ash_dragon).

const DRAGON_ATTACK_NAMES: Array[String] = ["ATEŞ NEFESİ", "LAV TOPU", "İBLİS ÇAĞRISI"]


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.dragon_breath(), EnemyStats.dragon_lava(), EnemyStats.dragon_summon()]


func display_name() -> String:
	return "Kül Ejderi"


func kind() -> String:
	return "ash_dragon"


func attack_names() -> Array[String]:
	return DRAGON_ATTACK_NAMES


func _projectile_color() -> Color:
	return Color(1.0, 0.45, 0.1)


func _pose_scale(progress: float) -> Vector3:
	var grow := 1.0 + 0.1 * progress
	return Vector3(grow, grow, grow)
