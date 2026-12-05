class_name CyclopsBoss
extends BossEnemy
## Bölüm 5 bossu (Tek Göz). Üç saldırıyı sırayla kullanır: gözünden önüne uzun
## bir ışın (şeridin dışına kaçmak gerekir), kendi çevresine yer tepmesi ve
## çevresine kum yengeci çağırma (çağırılanları HuntDirector doğurur). Canı
## yarıya inince öfkelenir.
## Model: Quaternius "Cute Animated Monsters" (CC0).

const CYCLOPS_ATTACK_NAMES: Array[String] = ["GÖZ IŞINI", "YER TEPMESİ", "YENGEÇ ÇAĞRISI"]


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.cyclops_beam(), EnemyStats.cyclops_stomp(), EnemyStats.cyclops_summon()]


func display_name() -> String:
	return "Tek Göz"


func kind() -> String:
	return "cyclops"


func attack_names() -> Array[String]:
	return CYCLOPS_ATTACK_NAMES


func texture_path() -> String:
	return "res://assets/characters/bosses/boss_cyclops/boss_cyclops_texture.png"


func clip_names() -> Dictionary:
	return {
		&"idle": &"MonsterArmature|Idle",
		&"walk": &"MonsterArmature|Walk",
		&"windup": &"MonsterArmature|Jump",
		&"strike": &"MonsterArmature|Bite_InPlace",
		&"recover": &"MonsterArmature|Idle",
		&"hit": &"MonsterArmature|HitRecieve",
		&"die": &"MonsterArmature|Death",
	}


func _pose_scale(progress: float) -> Vector3:
	var grow := 1.0 + 0.12 * progress
	return Vector3(grow, grow, grow)
