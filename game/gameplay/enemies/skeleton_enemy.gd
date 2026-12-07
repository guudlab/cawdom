class_name SkeletonEnemy
extends AiEnemy
## Kemik muhafız (bölüm 3): yavaş ama dayanıklı. Yanına gelince önünde dar ve
## uzun bir yay belirir, hazırlık bitince kılıcını savurur. Kılıç ve ok kemiği
## kırar; buzdan doğduğu için buz az işler.
## Model: Meshy AI ile üretildi (assets/characters/meshy/skeleton).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.skeleton()]


func display_name() -> String:
	return "Kafatası Ork"


func kind() -> String:
	return "skeleton"
