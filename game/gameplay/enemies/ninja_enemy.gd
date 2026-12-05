class_name NinjaEnemy
extends AiEnemy
## Gölge ninja (bölüm 10): çok hızlı ve uzun atılır. Önünde uzun bir şerit
## belirir; hazırlığı kısadır, şeritten hemen çıkmak gerekir.
## Model: Quaternius "Ultimate Monsters" (CC0), big_ninja.


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.ninja()]


func display_name() -> String:
	return "Gölge Ninja"


func kind() -> String:
	return "ninja"


func texture_path() -> String:
	return "res://assets/characters/um/atlas_monsters.png"


func clip_names() -> Dictionary:
	return {
		&"idle": &"Idle",
		&"walk": &"Walk",
		&"windup": &"Duck",
		&"strike": &"Weapon",
		&"recover": &"Idle",
		&"hit": &"HitReact",
		&"die": &"Death",
	}


## Saldırıdan önce gerilir (PLACEHOLDER: modelin hazırlık klibi kısa).
func _pose_scale(progress: float) -> Vector3:
	var squash := 1.0 - 0.14 * progress
	return Vector3(1.0 + 0.1 * progress, squash, 1.0 + 0.1 * progress)
