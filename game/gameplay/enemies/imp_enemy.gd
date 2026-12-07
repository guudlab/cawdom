class_name ImpEnemy
extends AiEnemy
## Kor iblisi (bölüm 4): hızlı ve saldırgan. Yakına gelince yerde önünden
## uzanan bir şerit belirir; hazırlık bitince şerit boyunca ileri atılır ve
## ucuna varır. Şeritten yana kaçan kurtulur. Ateşten doğmuştur: ateş az
## işler, buz söndürür.
## Model: Meshy AI ile üretildi (assets/characters/meshy/imp).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.imp()]


func display_name() -> String:
	return "Kor İblisi"


func kind() -> String:
	return "imp"
