class_name GlacierWingBoss
extends BossEnemy
## Bölüm 8 bossu (Zirve Hükümdarı). Üç saldırıyı sırayla kullanır: önüne uzun
## bir buz soluğu (şerit), kanatlarıyla önündeki geniş yayı süpürme ve güvercin
## sürüsü çağırma. Canı yarıya inince öfkelenir.
## Model: Meshy AI ile üretildi (assets/characters/meshy/glacier_wing).

const GLACIER_WING_ATTACK_NAMES: Array[String] = ["BUZ SOLUĞU", "KANAT SAVURMASI", "SÜRÜ ÇAĞRISI"]


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.glacier_wing_beam(), EnemyStats.glacier_wing_sweep(), EnemyStats.glacier_wing_summon()]


func display_name() -> String:
	return "Zirve Hükümdarı"


func kind() -> String:
	return "glacier_wing"


func attack_names() -> Array[String]:
	return GLACIER_WING_ATTACK_NAMES


func _pose_scale(progress: float) -> Vector3:
	var grow := 1.0 + 0.12 * progress
	return Vector3(grow, grow, grow)
