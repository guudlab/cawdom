class_name MushroomEnemy
extends AiEnemy
## Çürük mantar (bölüm 6): yanına gelince kendi çevresinde bir daire belirir;
## hazırlık bitince spor püskürtür ve yerde birkaç saniye kalan bir zehir
## bulutu bırakır (bkz. HuntDirector.clouds). Bulutun içinde kalmamak gerekir.
## Model: Meshy AI ile üretildi (assets/characters/meshy/mushroom).
## klibi var; yürüme ve hazırlık gövdenin oynamasıyla gösterilir.


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.mushroom()]


func display_name() -> String:
	return "Dikenli Mantar"


func kind() -> String:
	return "mushroom"


## Spor püskürtmeden önce şişer ve titrer.
func _pose_scale(progress: float) -> Vector3:
	if progress <= 0.0:
		return Vector3.ONE
	var swell := 1.0 + 0.35 * progress + sin(progress * 36.0) * 0.04 * progress
	return Vector3(swell, 1.0 - 0.12 * progress, swell)
