class_name ChaserEnemy
extends AiEnemy
## Kovalayan düşman: yakın dövüşçü. Oyuncunun dibine girer ve önündeki yaya vurur.


func _make_stats() -> EnemyStats:
	return EnemyStats.chaser()
