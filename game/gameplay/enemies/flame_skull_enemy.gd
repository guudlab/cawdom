class_name FlameSkullEnemy
extends AiEnemy
## Alev kafatası (bölüm 4): uzakta süzülür, oyuncunun bulunduğu noktaya nişan
## alır (yerde daire) ve oraya ateş topu atar. Kılıç kemiği kırar, buz söndürür;
## ateşe dayanıklıdır.
## Model: Quaternius "Ultimate Monsters" (CC0), flying_ghost_skull.


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.flame_skull()]


func display_name() -> String:
	return "Alev Kafatası"


func kind() -> String:
	return "flame_skull"


func texture_path() -> String:
	return "res://assets/characters/um/atlas_monsters.png"


func clip_names() -> Dictionary:
	return {
		&"idle": &"Flying_Idle",
		&"walk": &"Fast_Flying",
		&"windup": &"Flying_Idle",
		&"strike": &"Headbutt",
		&"recover": &"Flying_Idle",
		&"hit": &"HitReact",
		&"die": &"Death",
	}


func _lobs_projectile() -> bool:
	return true


func _projectile_color() -> Color:
	return Color(1.0, 0.55, 0.15)


func _hover_height() -> float:
	return 0.6


## Atıştan önce büyür (PLACEHOLDER: modelin hazırlık klibi yok).
func _pose_scale(progress: float) -> Vector3:
	var grow := 1.0 + 0.15 * progress
	return Vector3(grow, grow, grow)
