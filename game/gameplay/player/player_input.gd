class_name PlayerInput
extends Node
## Oyuncunun ağ üzerinden gönderilen girdisi. Bu düğümün sahibi (authority)
## oyuncunun kendisidir; karakterin geri kalanının sahibi sunucudur.
##
## Sunucu bu değerlere güvenmez: hareket vektörü MovementRules içinde
## sınırlanır, saldırı bekleme süresi sunucuda yeniden hesaplanır.

var movement: Vector2 = Vector2.ZERO
var attack: bool = false
var dodge: bool = false
var skill: bool = false
## Elle nişan yönü (birim vektör, x ve z). Sıfırsa en yakın düşmana dönülür.
## Sunucu bunu yalnızca bakış yönü olarak kullanır; isabeti kendisi hesaplar.
var aim: Vector2 = Vector2.ZERO

var source: InputSource


func _ready() -> void:
	NetworkTime.before_tick_loop.connect(_gather)


func _gather() -> void:
	if not is_multiplayer_authority() or source == null:
		return
	movement = source.get_movement()
	attack = source.get_attack()
	dodge = source.get_dodge()
	skill = source.get_skill()
	aim = source.get_aim().limit_length(1.0)
