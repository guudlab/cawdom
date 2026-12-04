class_name SkeletonEnemy
extends AiEnemy
## Kemik muhafız (bölüm 3): yavaş ama dayanıklı. Yanına gelince önünde dar ve
## uzun bir yay belirir, hazırlık bitince kılıcını savurur. Kılıç ve ok kemiği
## kırar; buzdan doğduğu için buz az işler.
## Model: Quaternius "Animated Monster Pack" (CC0).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.skeleton()]


func display_name() -> String:
	return "Kemik Muhafız"


func kind() -> String:
	return "skeleton"


func clip_names() -> Dictionary:
	return {
		&"idle": &"SkeletonArmature|Skeleton_Idle",
		&"walk": &"SkeletonArmature|Skeleton_Running",
		&"windup": &"SkeletonArmature|Skeleton_Attack",
		&"strike": &"SkeletonArmature|Skeleton_Attack",
		&"recover": &"SkeletonArmature|Skeleton_Idle",
		&"hit": &"SkeletonArmature|Skeleton_Idle",
		&"die": &"SkeletonArmature|Skeleton_Death",
	}
