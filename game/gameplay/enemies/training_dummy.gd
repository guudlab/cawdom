class_name TrainingDummy
extends Enemy
## Eğitim kuklası: hareket etmeyen ve saldırmayan düşman. Yalnızca eğitim
## modunda (`--training`) etkindir; ağ doğrulama testleri bunu kullanır.

var _respawn_tick: int = -1
var _shown_health: int = -1
var _flash_left: float = 0.0

@onready var label: Label3D = $Label
@onready var body: MeshInstance3D = $Body


func _ready() -> void:
	super()
	health = Balance.DUMMY_MAX_HEALTH
	NetworkTime.on_tick.connect(_on_tick)


func max_health() -> int:
	return Balance.DUMMY_MAX_HEALTH


func radius() -> float:
	return Balance.DUMMY_RADIUS


func _on_damaged() -> void:
	if health == 0:
		_respawn_tick = NetworkTime.tick + Balance.DUMMY_RESPAWN_TICKS


func _on_tick(_delta: float, tick: int) -> void:
	if not multiplayer.is_server():
		return
	if health == 0 and _respawn_tick >= 0 and tick >= _respawn_tick:
		health = Balance.DUMMY_MAX_HEALTH
		_respawn_tick = -1


func _process(delta: float) -> void:
	visible = active
	if health != _shown_health:
		if _shown_health >= 0 and health < _shown_health:
			_flash_left = 0.12
		_shown_health = health
		label.text = "%d / %d" % [health, Balance.DUMMY_MAX_HEALTH]
		body.visible = health > 0
	if _flash_left > 0.0:
		_flash_left -= delta
	body.scale = Vector3.ONE * (1.15 if _flash_left > 0.0 else 1.0)
