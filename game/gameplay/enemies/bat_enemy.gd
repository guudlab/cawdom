class_name BatEnemy
extends AiEnemy
## Sis yarasası (bölüm 2): hızlı ve canı az. Oyuncuya yaklaşınca yerde önünden
## uzanan bir şerit belirir; hazırlık bitince şerit boyunca dalar ve ucuna varır.
## Şeritten yana kaçan kurtulur. Ateşe değil buza zayıftır.
## Model: Quaternius "Cute Animated Monsters" (CC0).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.bat()]


func display_name() -> String:
	return "Sis Yarasası"


func kind() -> String:
	return "bat"


func texture_path() -> String:
	return "res://assets/characters/enemies/enemy_bat/enemy_bat_texture.png"


func clip_names() -> Dictionary:
	return {
		&"idle": &"MonsterArmature|Flying",
		&"walk": &"MonsterArmature|Flying",
		&"windup": &"MonsterArmature|Flying",
		&"strike": &"MonsterArmature|Bite_Front",
		&"recover": &"MonsterArmature|Flying",
		&"hit": &"MonsterArmature|Flying",
		&"die": &"MonsterArmature|Death",
	}


func _hover_height() -> float:
	return 0.55


## Dalıştan önce geriye çekilip gerilir (PLACEHOLDER: modelin hazırlık klibi yok).
func _pose_scale(progress: float) -> Vector3:
	var squash := 1.0 - 0.18 * progress
	return Vector3(1.0 + 0.12 * progress, squash, 1.0 + 0.12 * progress)
