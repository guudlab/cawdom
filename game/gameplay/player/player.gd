class_name Player
extends Node3D
## Oyuncu karakteri. Sunucu otoriterdir: konum, yön ve saldırı zamanı sunucunun
## durumudur. Yerel oyuncu aynı kuralları kendi cihazında tahminle (client-side
## prediction) çalıştırır; sunucu farklı sonuç bulursa netfox geri sarıp
## düzeltir (reconciliation).

## Sunucuda, saldırı ilk kez kesinleştiğinde bir kez yayılır. Hasarı
## CombatServer hesaplar; istemcide hasar kodu çalışmaz.
signal melee_swing(player: Player)

## Bu yuvayı kontrol eden oyuncunun ağ kimliği; 0 ise yuva boştur.
## PlayerRoster tarafından atanır.
var peer_id: int = 0

## Yuvanın doğuş noktası. PlayerRoster tarafından atanır.
var spawn_point: Vector3 = Vector3.ZERO

const DEFAULT_FACING: Vector3 = Vector3(0.0, 0.0, -1.0)

# --- Geri sarılabilir durum (RollbackSynchronizer state_properties) ---
var facing: Vector3 = DEFAULT_FACING
var last_attack_tick: int = -100000

@onready var input: PlayerInput = $Input
@onready var attack_action: RewindableAction = $AttackAction
@onready var rollback_synchronizer: RollbackSynchronizer = $RollbackSynchronizer
@onready var visual: Node3D = $Visual
@onready var slash: Node3D = $Visual/Slash

var _slash_time_left: float = 0.0
var _needs_respawn: bool = false


func _ready() -> void:
	# Saldırının durumu değişirse (ör. sunucu reddederse) bu düğüm ilgili
	# tick'ten itibaren yeniden simüle edilir.
	attack_action.mutate(self)
	NetworkTime.after_tick_loop.connect(_after_tick_loop)
	slash.visible = false


## Yuvayı bir oyuncuya atar (0: boşalt). Boş yuva görünmez.
func assign(new_peer_id: int) -> void:
	peer_id = new_peer_id
	visible = new_peer_id != 0
	# Konum geri sarılabilir durumdur; sıfırlama sunucuda, tick içinde yapılır.
	_needs_respawn = true


func is_local() -> bool:
	return peer_id != 0 and peer_id == multiplayer.get_unique_id()


func _rollback_tick(delta: float, tick: int, _is_fresh: bool) -> void:
	if _needs_respawn and multiplayer.is_server():
		_needs_respawn = false
		position = spawn_point
		facing = DEFAULT_FACING

	position = MovementRules.step(
		position, input.movement, Balance.PLAYER_SPEED, delta, Balance.ARENA_HALF_EXTENT
	)
	facing = MovementRules.facing(facing, input.movement)

	if rollback_synchronizer.is_predicting():
		return

	var wants_attack := input.attack and CombatRules.cooldown_ready(
		last_attack_tick, tick, Balance.ATTACK_COOLDOWN_TICKS
	)
	attack_action.set_active(wants_attack)

	match attack_action.get_status():
		RewindableAction.CONFIRMING, RewindableAction.ACTIVE:
			last_attack_tick = tick
			# Hasar yalnızca sunucuda ve aynı saldırı için yalnızca bir kez
			# uygulanır; tick yeniden simüle edilse bile context bunu korur.
			if multiplayer.is_server() and not attack_action.has_context():
				attack_action.set_context(true)
				melee_swing.emit(self)
		RewindableAction.CANCELLING:
			attack_action.erase_context()


func _after_tick_loop() -> void:
	# Görsel efekt tick döngüsünün sonunda, kare başına en fazla bir kez oynar.
	if attack_action.has_confirmed():
		_slash_time_left = 0.15


func _process(delta: float) -> void:
	visual.rotation.y = atan2(-facing.x, -facing.z)
	if _slash_time_left > 0.0:
		_slash_time_left -= delta
	slash.visible = _slash_time_left > 0.0
