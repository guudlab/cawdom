class_name MonkrooseEnemy
extends AiEnemy
## Kudurmuş gelincik (bölüm 9): sert ve inatçı. Önünde bir şerit belirir,
## hazırlık bitince şerit boyunca saldırır. Buz onu kolay çatlatır.
## Model: Quaternius "Ultimate Monsters" (CC0), big_monkroose.


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.monkroose()]


func display_name() -> String:
	return "Kudurmuş Gelincik"


func kind() -> String:
	return "monkroose"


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


## Saldırıdan önce gerilir (PLACEHOLDER: modelin hazırlık klibi kısa).
func _pose_scale(progress: float) -> Vector3:
	var squash := 1.0 - 0.14 * progress
	return Vector3(1.0 + 0.1 * progress, squash, 1.0 + 0.1 * progress)
