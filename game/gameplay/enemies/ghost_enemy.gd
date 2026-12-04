class_name GhostEnemy
extends AiEnemy
## Buz hayaleti (bölüm 3): uzakta süzülür, oyuncunun bulunduğu noktaya nişan
## alır (yerde daire) ve oraya buz küresi atar. Ateşte erir; buz ve kılıç
## içinden geçer.
## Model: Quaternius "Cute Animated Monsters" (CC0).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.ghost()]


func display_name() -> String:
	return "Buz Hayaleti"


func kind() -> String:
	return "ghost"


func texture_path() -> String:
	return "res://assets/characters/enemies/enemy_ghost/enemy_ghost_texture.png"


func clip_names() -> Dictionary:
	return {
		&"idle": &"MonsterArmature|Idle",
		&"walk": &"MonsterArmature|Walk",
		&"windup": &"MonsterArmature|Idle",
		&"strike": &"MonsterArmature|Bite_InPlace",
		&"recover": &"MonsterArmature|Idle",
		&"hit": &"MonsterArmature|HitRecieve",
		&"die": &"MonsterArmature|Death",
	}


func _lobs_projectile() -> bool:
	return true


func _projectile_color() -> Color:
	return Color(0.7, 0.9, 1.0)


func _hover_height() -> float:
	return 0.35


## Atıştan önce gerilip büyür (PLACEHOLDER: modelin hazırlık klibi yok).
func _pose_scale(progress: float) -> Vector3:
	var grow := 1.0 + 0.15 * progress
	return Vector3(grow, grow, grow)
