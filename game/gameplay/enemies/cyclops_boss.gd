class_name CyclopsBoss
extends BossEnemy
## Bölüm 5 bossu (Totem Şefi). Üç saldırıyı sırayla kullanır: gözünden önüne uzun
## bir ışın (şeridin dışına kaçmak gerekir), kendi çevresine yer tepmesi ve
## çevresine kum yengeci çağırma (çağırılanları HuntDirector doğurur). Canı
## yarıya inince öfkelenir.
## Model: Meshy AI ile üretildi (assets/characters/meshy/cyclops).

const CYCLOPS_ATTACK_NAMES: Array[String] = ["TOTEM IŞINI", "YER TEPMESİ", "KERTENKELE ÇAĞRISI"]


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.cyclops_beam(), EnemyStats.cyclops_stomp(), EnemyStats.cyclops_summon()]


func display_name() -> String:
	return "Totem Şefi"


func kind() -> String:
	return "cyclops"


func attack_names() -> Array[String]:
	return CYCLOPS_ATTACK_NAMES


func _pose_scale(progress: float) -> Vector3:
	var grow := 1.0 + 0.12 * progress
	return Vector3(grow, grow, grow)
