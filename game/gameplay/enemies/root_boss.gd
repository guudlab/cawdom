class_name RootBoss
extends BossEnemy
## Bölüm 6 bossu (Mantar Kral). Üç saldırıyı sırayla kullanır: dallarıyla önünde
## geniş bir süpürme (yayın dışına kaçmak gerekir), uzaktaki oyuncunun altından
## kök dikenleri ve çevresine çürük mantar çağırma (çağırılanları HuntDirector
## doğurur). Canı yarıya inince öfkelenir.
## Model: Quaternius "Ultimate Monsters" (CC0), big_mushroomking.

const ROOT_ATTACK_NAMES: Array[String] = ["ŞAPKA SAVURMASI", "SPOR DİKENLERİ", "MANTAR ÇAĞRISI"]


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.old_root_sweep(), EnemyStats.old_root_spikes(), EnemyStats.old_root_summon()]


func display_name() -> String:
	return "Mantar Kral"


func kind() -> String:
	return "old_root"


func attack_names() -> Array[String]:
	return ROOT_ATTACK_NAMES


func texture_path() -> String:
	return "res://assets/characters/um/atlas_monsters.png"


func clip_names() -> Dictionary:
	return {
		&"idle": &"Idle",
		&"walk": &"Walk",
		&"windup": &"Duck",
		&"strike": &"Weapon",
		&"recover": &"Idle",
		&"hit": &"HitReact",
		&"die": &"Death",
	}


func _pose_scale(progress: float) -> Vector3:
	var grow := 1.0 + 0.12 * progress
	return Vector3(grow, grow, grow)
