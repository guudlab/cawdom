class_name FogBoss
extends BossEnemy
## Bölüm 2 bossu (Sis Canavarı). Üç saldırıyı sırayla kullanır: önündeki geniş
## yaya dokunaç darbesi, uzaktaki oyuncunun noktasına zehir yağmuru ve çevresine
## zehir balçığı çağırma (çağırılanları HuntDirector doğurur). Canı yarıya
## inince Diken Kral gibi öfkelenir.
## Model: Quaternius "Ultimate Monsters" (CC0), big_fish.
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
	return "res://assets/characters/um/atlas_monsters.png"


func clip_names() -> Dictionary:
	return {
		&"idle": &"Idle",
		&"walk": &"Walk",
		&"windup": &"Duck",
		&"strike": &"Punch",
		&"recover": &"Idle",
		&"hit": &"HitReact",
		&"die": &"Death",
	}


func _hover_height() -> float:
	return 0.0


func _pose_scale(progress: float) -> Vector3:
	var grow := 1.0 + 0.16 * progress
	return Vector3(grow, grow, grow)
