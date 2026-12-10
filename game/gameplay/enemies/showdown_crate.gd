class_name ShowdownCrate
extends Enemy
## Kuzgun Kapışı sandığı: hareket etmez, saldırmaz; canı bitince kırılır ve
## yerine Güç Tüyü düşer (bkz. ShowdownDirector). Yeri ShowdownRules.crate_spots
## listesinden sırasıyla gelir; sunucu ve istemci aynı yeri hesaplar, yalnızca
## can ve etkinlik eşitlenir.

## Kırılınca görselin küçülüp kaybolma süresi (sn).
const BREAK_SECONDS: float = 0.25

var _shown_health: int = -1
var _shake_left: float = 0.0
var _break_left: float = 0.0

@onready var body: Node3D = $Body


func _ready() -> void:
	super()
	visible = false


func max_health() -> int:
	return ShowdownRules.crate_health()


func radius() -> float:
	return 0.75


## Sandık yanmaz ve üşümez.
func apply_element(_element: int, _tick: int, _by_peer: int) -> void:
	pass


## Yalnızca sunucu: sandığı yerine koyar ve canını doldurur.
func place(at: Vector3) -> void:
	position = at
	health = max_health()
	clear_status()
	active = true


## Yalnızca sunucu: sandığı kaldırır (maç dışı).
func remove() -> void:
	active = false
	health = 0


func _process(delta: float) -> void:
	var alive := active and health > 0
	if health != _shown_health:
		if _shown_health > 0 and health < _shown_health:
			_shake_left = 0.18
			if health == 0:
				_break_left = BREAK_SECONDS
		_shown_health = health
	if _break_left > 0.0:
		_break_left -= delta
		visible = active
		body.scale = Vector3.ONE * maxf(_break_left / BREAK_SECONDS, 0.01) * 1.2
		return
	visible = alive
	if not alive:
		return
	if _shake_left > 0.0:
		_shake_left -= delta
		var t := _shake_left * 60.0
		body.position = Vector3(sin(t) * 0.06, 0.0, cos(t * 1.3) * 0.05)
		body.scale = Vector3.ONE * (1.0 + _shake_left * 0.5)
	else:
		body.position = Vector3.ZERO
		body.scale = Vector3.ONE
