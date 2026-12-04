class_name SpitterEnemy
extends AiEnemy
## Tüküren düşman (Yosunsırt): menzilli. Uzakta durur, oyuncunun bulunduğu
## noktaya nişan alır (yerde kırmızı daire) ve kısa süre sonra o noktaya vurur.
## Canı azdır; yanına gidip hızlıca indirmek gerekir.


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.spitter()]


func display_name() -> String:
	return "Yosunsırt"


func kind() -> String:
	return "spitter"


func _lobs_projectile() -> bool:
	return true
