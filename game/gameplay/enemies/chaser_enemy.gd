class_name ChaserEnemy
extends AiEnemy
## Kovalayan düşman (Dikencik): yakın dövüşçü. Oyuncunun dibine girer ve
## önündeki yaya vurur.


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.chaser()]


func display_name() -> String:
	return "Dikencik"
