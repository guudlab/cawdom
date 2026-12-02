class_name SpitterEnemy
extends AiEnemy
## Tüküren düşman: menzilli. Uzakta durur, oyuncunun bulunduğu noktaya nişan
## alır (yerde kırmızı daire) ve kısa süre sonra o noktaya vurur. Canı azdır;
## yanına gidip hızlıca indirmek gerekir.


func _make_stats() -> EnemyStats:
	return EnemyStats.spitter()
