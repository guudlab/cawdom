class_name AlienEnemy
extends AiEnemy
## Uzaylı gözcü (bölüm 7): uzakta durur, oyuncunun bulunduğu yere nişan alır
## (yerde daire) ve oraya yeşil bir enerji topu atar. Buz onu yavaşlatıp kırar.
## Model: Quaternius "Ultimate Monsters" (CC0), big_alien.


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.alien()]


func display_name() -> String:
	return "Uzaylı Gözcü"


func kind() -> String:
	return "alien"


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


func _lobs_projectile() -> bool:
	return true


func _projectile_color() -> Color:
	return Color(0.6, 1.0, 0.5)


## Saldırıdan önce gerilir (PLACEHOLDER: modelin hazırlık klibi kısa).
func _pose_scale(progress: float) -> Vector3:
	var squash := 1.0 - 0.14 * progress
	return Vector3(1.0 + 0.1 * progress, squash, 1.0 + 0.1 * progress)
