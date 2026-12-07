class_name YetiBoss
extends BossEnemy
## Bölüm 3 bossu (Buz Devi). Üç saldırıyı sırayla kullanır: kendi çevresinde
## büyük bir yer sarsıntısı (dairenin dışına kaçmak gerekir), uzaktaki oyuncunun
## noktasına buz kayası ve çevresine kemik muhafız çağırma (çağırılanları
## HuntDirector doğurur). Canı yarıya inince Diken Kral gibi öfkelenir.
## Model: Meshy AI ile üretildi (assets/characters/meshy/frost_giant).

const YETI_ATTACK_NAMES: Array[String] = ["YER SARSINTISI", "BUZ KAYASI", "KEMİK ÇAĞRISI"]


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.yeti_quake(), EnemyStats.yeti_rock(), EnemyStats.yeti_summon()]


func display_name() -> String:
	return "Buz Devi"


func kind() -> String:
	return "frost_giant"


func attack_names() -> Array[String]:
	return YETI_ATTACK_NAMES


func _pose_scale(progress: float) -> Vector3:
	var grow := 1.0 + 0.12 * progress
	return Vector3(grow, grow, grow)
