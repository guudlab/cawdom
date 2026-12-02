class_name SpitterEnemy
extends AiEnemy
## Tüküren düşman (Mossback): menzilli. Uzakta durur, oyuncunun bulunduğu
## noktaya nişan alır (yerde kırmızı daire) ve kısa süre sonra o noktaya vurur.
## Canı azdır; yanına gidip hızlıca indirmek gerekir.


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.spitter()]


func display_name() -> String:
	return "Mossback"


func _lobs_projectile() -> bool:
	return true
