class_name FlameSkullEnemy
extends AiEnemy
## Alev kafatası (bölüm 4): uzakta süzülür, oyuncunun bulunduğu noktaya nişan
## alır (yerde daire) ve oraya ateş topu atar. Kılıç kemiği kırar, buz söndürür;
## ateşe dayanıklıdır.
## Model: Quaternius "Cute Animated Monsters" (CC0).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.flame_skull()]


func display_name() -> String:
	return "Alev Kafatası"


func kind() -> String:
	return "flame_skull"


func texture_path() -> String:
	return "res://assets/characters/enemies/enemy_flame_skull/enemy_flame_skull_texture.png"


## Kemik rengi kızıl ışıkta kayboluyordu; biraz sıcak ve koyu.
func _texture_tint() -> Color:
	return Color(1.0, 0.82, 0.7)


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
	return Color(1.0, 0.55, 0.15)


func _hover_height() -> float:
	return 0.6


## Atıştan önce büyür (PLACEHOLDER: modelin hazırlık klibi yok).
func _pose_scale(progress: float) -> Vector3:
	var grow := 1.0 + 0.15 * progress
	return Vector3(grow, grow, grow)
