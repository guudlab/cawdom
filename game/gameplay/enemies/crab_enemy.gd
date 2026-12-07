class_name CrabEnemy
extends AiEnemy
## Kum yengeci (bölüm 5): hızlı ve sert kabuklu. Yakına gelince önünde kısa bir
## şerit belirir; hazırlık bitince şerit boyunca atılır. Kılıç kabuğunda
## zorlanır, buz kabuğu çatlatır.
## Model: Meshy AI ile üretildi (assets/characters/meshy/crab).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.crab()]


func display_name() -> String:
	return "Kum Kertenkelesi"


func kind() -> String:
	return "crab"
