class_name SlimeEnemy
extends AiEnemy
## Zehir balçığı (bölüm 2): yavaş yürür, oyuncunun yanına gelince kendi
## çevresinde mor-yeşil bir daire belirir ve şişer; hazırlık bitince patlar ve
## kendisi de ölür. Uzaktan öldürülürse patlamaz. Ateşe zayıftır.
## Model: Quaternius "Animated Monster Pack" (CC0).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.slime()]


func display_name() -> String:
	return "Zehir Balçığı"


func kind() -> String:
	return "slime"


func clip_names() -> Dictionary:
	return {
		&"idle": &"Armature|Slime_Idle",
		&"walk": &"Armature|Slime_Walk",
		&"windup": &"Armature|Slime_Attack",
		&"strike": &"Armature|Slime_Attack",
		&"recover": &"Armature|Slime_Idle",
		&"hit": &"Armature|Slime_Idle",
		&"die": &"Armature|Slime_Death",
	}


## Patlamadan önce şişer ve titrer.
func _pose_scale(progress: float) -> Vector3:
	if progress <= 0.0:
		return Vector3.ONE
	var swell := 1.0 + 0.45 * progress + sin(progress * 40.0) * 0.04 * progress
	return Vector3(swell, swell, swell)
