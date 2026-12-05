class_name SkeletonEnemy
extends AiEnemy
## Kemik muhafız (bölüm 3): yavaş ama dayanıklı. Yanına gelince önünde dar ve
## uzun bir yay belirir, hazırlık bitince kılıcını savurur. Kılıç ve ok kemiği
## kırar; buzdan doğduğu için buz az işler.
## Model: Quaternius "Ultimate Monsters" (CC0), big_orc_skull.


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.skeleton()]


func display_name() -> String:
	return "Kafatası Ork"


func kind() -> String:
	return "skeleton"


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


func texture_path() -> String:
	return "res://assets/characters/um/atlas_monsters.png"
