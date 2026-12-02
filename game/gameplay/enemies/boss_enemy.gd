class_name BossEnemy
extends AiEnemy
## İlk boss (Bramble King). İki saldırıyı sırayla kullanır: önündeki geniş yaya
## vuran darbe ve uzaktaki oyuncunun bulunduğu noktada patlayan diken alanı.
## Canı oyuncu sayısına göre artar (bkz. HuntRules.boss_health_scale).
##
## PLACEHOLDER: Tek aşamalı (faz geçişi yok) ve animasyonsuz.


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.boss_slam(), EnemyStats.boss_burst()]
