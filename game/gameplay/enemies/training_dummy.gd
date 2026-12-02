class_name TrainingDummy
extends Node3D
## Eğitim kuklası: yalnızca sunucuda simüle edilen en basit düşman. Canı
## sunucuya aittir ve StateSynchronizer ile istemcilere eşitlenir.
##
## PLACEHOLDER: Faz 2'de davranış arketipleri olan gerçek düşmanlarla
## değiştirilecek. Şimdilik hareket etmez ve saldırmaz.

signal damaged(amount: int, health_left: int)

var health: int = Balance.DUMMY_MAX_HEALTH

## Sunucuda toplam alınan hasar (doğrulama testleri için).
var total_damage_taken: int = 0

var _respawn_tick: int = -1
var _shown_health: int = -1
var _flash_left: float = 0.0

@onready var label: Label3D = $Label
@onready var body: MeshInstance3D = $Body


func _ready() -> void:
	add_to_group(&"enemies")
	NetworkTime.on_tick.connect(_on_tick)


## Yalnızca sunucu çağırır.
func take_damage(amount: int) -> void:
	if not multiplayer.is_server() or health <= 0 or amount <= 0:
		return
	health = maxi(0, health - amount)
	total_damage_taken += amount
	damaged.emit(amount, health)
	if health == 0:
		_respawn_tick = NetworkTime.tick + Balance.DUMMY_RESPAWN_TICKS


func _on_tick(_delta: float, tick: int) -> void:
	if not multiplayer.is_server():
		return
	if health == 0 and _respawn_tick >= 0 and tick >= _respawn_tick:
		health = Balance.DUMMY_MAX_HEALTH
		_respawn_tick = -1


func _process(delta: float) -> void:
	if health != _shown_health:
		if _shown_health >= 0 and health < _shown_health:
			_flash_left = 0.12
		_shown_health = health
		label.text = "%d / %d" % [health, Balance.DUMMY_MAX_HEALTH]
		body.visible = health > 0
	if _flash_left > 0.0:
		_flash_left -= delta
	body.scale = Vector3.ONE * (1.15 if _flash_left > 0.0 else 1.0)
