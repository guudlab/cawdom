class_name HywirlEnemy
extends AiEnemy
## Fırtına ruhu (bölüm 10): uzakta süzülür, oyuncunun bulunduğu yere nişan
## alır ve oraya kızgın bir kor topu atar. Buz onu söndürür.
## Model: Quaternius "Ultimate Monsters" (CC0), flying_hywirl.


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.hywirl()]


func display_name() -> String:
	return "Fırtına Ruhu"


func kind() -> String:
	return "hywirl"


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
	return Color(1.0, 0.82, 0.35)


func _hover_height() -> float:
	return 0.5


## Saldırıdan önce gerilir (PLACEHOLDER: modelin hazırlık klibi kısa).
func _pose_scale(progress: float) -> Vector3:
	var squash := 1.0 - 0.14 * progress
	return Vector3(1.0 + 0.1 * progress, squash, 1.0 + 0.1 * progress)
