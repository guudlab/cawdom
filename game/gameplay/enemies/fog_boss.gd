class_name FogBoss
extends BossEnemy
## Bölüm 2 bossu (Sis Canavarı). Üç saldırıyı sırayla kullanır: önündeki geniş
## yaya dokunaç darbesi, uzaktaki oyuncunun noktasına zehir yağmuru ve çevresine
## zehir balçığı çağırma (çağırılanları HuntDirector doğurur). Canı yarıya
## inince Diken Kral gibi öfkelenir.
## Model: Quaternius "Cute Animated Monsters" (CC0). Modelin yalnızca uçma ve
## vurulma klibi var; hazırlık gövdenin şişmesiyle gösterilir (PLACEHOLDER).

const FOG_ATTACK_NAMES: Array[String] = ["DOKUNAÇ DARBESİ", "ZEHİR YAĞMURU", "BALÇIK ÇAĞRISI"]


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.fog_sweep(), EnemyStats.fog_rain(), EnemyStats.fog_summon()]


func display_name() -> String:
	return "Sis Canavarı"


func kind() -> String:
	return "fog_beast"


func attack_names() -> Array[String]:
	return FOG_ATTACK_NAMES


func texture_path() -> String:
	return "res://assets/characters/bosses/boss_fog_beast/boss_fog_beast_texture.png"


func clip_names() -> Dictionary:
	return {
		&"idle": &"MonsterArmature|Flying",
		&"walk": &"MonsterArmature|Flying",
		&"windup": &"MonsterArmature|Flying",
		&"strike": &"MonsterArmature|HitRecieve",
		&"recover": &"MonsterArmature|Flying",
		&"hit": &"MonsterArmature|HitRecieve",
		&"die": &"MonsterArmature|HitRecieve",
	}


func _hover_height() -> float:
	return 0.5


func _pose_scale(progress: float) -> Vector3:
	var grow := 1.0 + 0.16 * progress
	return Vector3(grow, grow, grow)
