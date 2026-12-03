class_name BossEnemy
extends AiEnemy
## İlk boss (Bramble King). İki saldırıyı sırayla kullanır: önündeki geniş yaya
## vuran darbe ve uzaktaki oyuncunun bulunduğu noktada patlayan diken alanı.
## Canı oyuncu sayısına göre artar (bkz. HuntRules.boss_health_scale).
##
## PLACEHOLDER: Tek aşamalı (faz geçişi yok).

## Saldırıların arayüzde gösterilen adları (`attacks()` sırasıyla).
const ATTACK_NAMES: Array[String] = ["DİKEN DARBESİ", "DİKEN PATLAMASI"]


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.boss_slam(), EnemyStats.boss_burst()]


func display_name() -> String:
	return "Bramble King"


## Hazırlanmakta olduğu saldırının adı.
func attack_name() -> String:
	return ATTACK_NAMES[posmod(attack_index, ATTACK_NAMES.size())]
