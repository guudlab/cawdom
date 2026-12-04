class_name DragonBoss
extends BossEnemy
## Bölüm 4 bossu (Kül Ejderi). Üç saldırıyı sırayla kullanır: önüne uzun bir
## ateş nefesi (koninin dışına kaçmak gerekir), uzaktaki oyuncunun noktasına
## lav topu ve çevresine kor iblisi çağırma (çağırılanları HuntDirector
## doğurur). Canı yarıya inince öfkelenir.
## Model: Quaternius "Animated Monster Pack" (CC0); havada süzülür.

const DRAGON_ATTACK_NAMES: Array[String] = ["ATEŞ NEFESİ", "LAV TOPU", "İBLİS ÇAĞRISI"]


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.dragon_breath(), EnemyStats.dragon_lava(), EnemyStats.dragon_summon()]


func display_name() -> String:
	return "Kül Ejderi"


func kind() -> String:
	return "ash_dragon"


func attack_names() -> Array[String]:
	return DRAGON_ATTACK_NAMES


func clip_names() -> Dictionary:
	return {
		&"idle": &"DragonArmature|Dragon_Flying",
		&"walk": &"DragonArmature|Dragon_Flying",
		&"windup": &"DragonArmature|Dragon_Flying",
		&"strike": &"DragonArmature|Dragon_Attack",
		&"recover": &"DragonArmature|Dragon_Flying",
		&"hit": &"DragonArmature|Dragon_Hit",
		&"die": &"DragonArmature|Dragon_Death",
	}


func _projectile_color() -> Color:
	return Color(1.0, 0.45, 0.1)


func _hover_height() -> float:
	return 0.5


func _pose_scale(progress: float) -> Vector3:
	var grow := 1.0 + 0.1 * progress
	return Vector3(grow, grow, grow)
