class_name BatEnemy
extends AiEnemy
## Sis yarasası (bölüm 2): hızlı ve canı az. Oyuncuya yaklaşınca yerde önünden
## uzanan bir şerit belirir; hazırlık bitince şerit boyunca dalar ve ucuna varır.
## Şeritten yana kaçan kurtulur. Ateşe değil buza zayıftır.
## Model: Meshy AI ile üretildi (assets/characters/meshy/bat).


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.bat()]


func display_name() -> String:
	return "Sis Kabarcığı"


func kind() -> String:
	return "bat"


func _hover_height() -> float:
	return 0.55
