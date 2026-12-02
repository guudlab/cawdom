class_name AiEnemy
extends Enemy
## Yapay zekâlı düşmanların ortak tabanı: en yakın oyuncuya yaklaşır, saldırıya
## hazırlanır (yerde kırmızı uyarı alanı belirir), vurur ve toparlanır. Karar
## mantığı EnemyBrain'dedir ve yalnızca sunucuda çalışır. Arketipler (kovalayan,
## tüküren) yalnızca sayılarını ve görselini değiştirir.
##
## PLACEHOLDER: Görsel geçicidir (düz renkli kutu). Düşmanlar birbirinin içinden
## geçebilir; ayrışma (separation) ve yol bulma sonraki adımdır.

## Sunucuda, vuruş anında yayılır. Hasarı CombatServer hesaplar.
signal struck(enemy: AiEnemy, tick: int)

# --- Eşitlenen durum (health ve active tabandadır) ---
var facing: Vector3 = Vector3(0.0, 0.0, 1.0)
var state: int = EnemyBrain.State.IDLE
## Hazırlık başında kilitlenen nişan noktası (menzilli düşmanların uyarı alanı).
var aim_point: Vector3 = Vector3.ZERO

# Yalnızca sunucu.
var _state_ticks: int = 0

var _shown_health: int = -1
var _flash_left: float = 0.0

var _stats: EnemyStats

@onready var visual: Node3D = $Visual
@onready var body: MeshInstance3D = $Visual/Body
@onready var telegraph: MeshInstance3D = $Visual/Telegraph
@onready var label: Label3D = $Label


## Arketipin sayıları. Alt sınıflar `_make_stats` ile belirler.
func stats() -> EnemyStats:
	if _stats == null:
		_stats = _make_stats()
	return _stats


func _make_stats() -> EnemyStats:
	return EnemyStats.chaser()


func max_health() -> int:
	return stats().max_health


func radius() -> float:
	return stats().radius


## Sunucu: düşmanı havuzdan çıkarıp verilen noktada canlandırır.
func spawn_at(point: Vector3) -> void:
	position = point
	facing = Vector3(0.0, 0.0, 1.0)
	health = max_health()
	state = EnemyBrain.State.IDLE
	_state_ticks = 0
	active = true


## Sunucu: düşmanı havuza geri koyar.
func despawn() -> void:
	active = false
	health = 0
	state = EnemyBrain.State.IDLE
	_state_ticks = 0


## Sunucu: bir tick'lik yapay zekâ. `targets` hayattaki oyuncuların konumlarıdır.
func server_tick(delta: float, tick: int, targets: Array[Vector3]) -> void:
	if not is_targetable():
		return
	var index := EnemyBrain.pick_target(position, targets)
	var target := targets[index] if index >= 0 else Vector3.ZERO
	var result := EnemyBrain.step(
		state, _state_ticks, position, facing, index >= 0, target, delta, stats(), aim_point)
	state = result["state"]
	_state_ticks = result["state_ticks"]
	position = result["position"]
	facing = result["facing"]
	aim_point = result["aim"]
	if result["strike"]:
		struck.emit(self, tick)


func _process(delta: float) -> void:
	visible = active and health > 0
	if not visible:
		_shown_health = -1
		return
	visual.rotation.y = atan2(-facing.x, -facing.z)
	telegraph.visible = state == EnemyBrain.State.WINDUP
	if telegraph.visible and stats().shape == EnemyStats.Shape.CIRCLE:
		# Daire, düşmanın değil nişan noktasının üstünde durur.
		telegraph.global_position = Vector3(aim_point.x, 0.03, aim_point.z)
	if health != _shown_health:
		if _shown_health >= 0 and health < _shown_health:
			_flash_left = 0.12
		_shown_health = health
		label.text = "%d" % health
	if _flash_left > 0.0:
		_flash_left -= delta
	body.scale = Vector3.ONE * (1.2 if _flash_left > 0.0 else 1.0)
