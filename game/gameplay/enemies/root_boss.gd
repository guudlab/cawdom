class_name RootBoss
extends BossEnemy
## Bölüm 6 bossu (Yaşlı Kök). Üç saldırıyı sırayla kullanır: dallarıyla önünde
## geniş bir süpürme (yayın dışına kaçmak gerekir), uzaktaki oyuncunun altından
## kök dikenleri ve çevresine çürük mantar çağırma (çağırılanları HuntDirector
## doğurur). Canı yarıya inince öfkelenir.
## Model: Quaternius "Cute Animated Monsters" (CC0), Tree.

const ROOT_ATTACK_NAMES: Array[String] = ["DAL SÜPÜRMESİ", "KÖK DİKENLERİ", "MANTAR ÇAĞRISI"]


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.old_root_sweep(), EnemyStats.old_root_spikes(), EnemyStats.old_root_summon()]


func display_name() -> String:
	return "Yaşlı Kök"


func kind() -> String:
	return "old_root"


func attack_names() -> Array[String]:
	return ROOT_ATTACK_NAMES


func texture_path() -> String:
	return "res://assets/characters/bosses/boss_old_root/boss_old_root_texture.png"


## Yaprakları korunun mor ışığında fazla parlıyordu; biraz soluk ve çürük.
func _texture_tint() -> Color:
	return Color(0.78, 0.72, 0.82)


func clip_names() -> Dictionary:
	return {
		&"idle": &"MonsterArmature|Idle",
		&"walk": &"MonsterArmature|Walk",
		&"windup": &"MonsterArmature|Jump",
		&"strike": &"MonsterArmature|Bite_Front",
		&"recover": &"MonsterArmature|Idle",
		&"hit": &"MonsterArmature|HitRecieve",
		&"die": &"MonsterArmature|Death",
	}


func _pose_scale(progress: float) -> Vector3:
	var grow := 1.0 + 0.12 * progress
	return Vector3(grow, grow, grow)
