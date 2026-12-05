class_name SlimeEnemy
extends AiEnemy
## Zehir balçığı (bölüm 2): yavaş yürür, oyuncunun yanına gelince kendi
## çevresinde mor-yeşil bir daire belirir ve şişer; hazırlık bitince patlar ve
## kendisi de ölür. Uzaktan öldürülürse patlamaz. Ateşe zayıftır.
## Model: Quaternius "Ultimate Monsters" (CC0), big_frog.


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.slime()]


func display_name() -> String:
	return "Zehir Kurbağası"


func kind() -> String:
	return "slime"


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


## Patlamadan önce şişer ve titrer.
func _pose_scale(progress: float) -> Vector3:
	if progress <= 0.0:
		return Vector3.ONE
	var swell := 1.0 + 0.45 * progress + sin(progress * 40.0) * 0.04 * progress
	return Vector3(swell, swell, swell)


func texture_path() -> String:
	return "res://assets/characters/um/atlas_monsters.png"
