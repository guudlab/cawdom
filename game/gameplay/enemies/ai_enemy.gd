class_name AiEnemy
extends Enemy
## Yapay zekâlı düşmanların ortak tabanı: en yakın oyuncuya yaklaşır, saldırıya
## hazırlanır (yerde kırmızı uyarı alanı belirir), vurur ve toparlanır. Karar
## mantığı EnemyBrain'dedir ve yalnızca sunucuda çalışır. Arketipler (kovalayan,
## tüküren, boss) yalnızca saldırılarının sayılarını ve görselini değiştirir.
##
## PLACEHOLDER: Modellerin animasyonu yok; vurulma, basit bir ölçek değişimiyle
## gösterilir. Yol bulma yok; engellerin çevresinden basit dolanma var.

## Sunucuda, vuruş anında yayılır. Hasarı CombatServer hesaplar.
signal struck(enemy: AiEnemy, tick: int)

# --- Eşitlenen durum (health ve active tabandadır) ---
var facing: Vector3 = Vector3(0.0, 0.0, 1.0)
var state: int = EnemyBrain.State.IDLE
## Hazırlık başında kilitlenen nişan noktası (menzilli saldırıların uyarı alanı).
var aim_point: Vector3 = Vector3.ZERO
## Sıradaki saldırının `attacks()` içindeki sırası (birden çok saldırısı olanlar için).
var attack_index: int = 0

# Yalnızca sunucu.
var _state_ticks: int = 0
var _max_health: int = 0

var _shown_health: int = -1
var _flash_left: float = 0.0

var _attacks: Array[EnemyStats] = []
var _telegraphs: Array[MeshInstance3D] = []

@onready var visual: Node3D = $Visual
@onready var body: Node3D = $Visual/Body
@onready var label: Label3D = $Label
@onready var _body_scale: Vector3 = body.scale


func _ready() -> void:
	super()
	# Her saldırının uyarı alanı, o saldırının sayılarından üretilir.
	for attack in attacks():
		var node := TelegraphMesh.build(attack)
		visual.add_child(node)
		_telegraphs.append(node)


## Arketipin saldırıları. Alt sınıflar `_make_attacks` ile belirler.
func attacks() -> Array[EnemyStats]:
	if _attacks.is_empty():
		_attacks = _make_attacks()
	return _attacks


## Sıradaki saldırının sayıları (can, yarıçap ve hız tüm saldırılarda aynıdır).
func stats() -> EnemyStats:
	var all := attacks()
	return all[posmod(attack_index, all.size())]


func _make_attacks() -> Array[EnemyStats]:
	return [EnemyStats.chaser()]


func max_health() -> int:
	return _max_health if _max_health > 0 else stats().max_health


func radius() -> float:
	return stats().radius


## Sunucu: düşmanı havuzdan çıkarıp verilen noktada canlandırır. `health_scale`
## oyuncu sayısına göre can çarpanıdır.
func spawn_at(point: Vector3, health_scale: float = 1.0) -> void:
	position = ArenaMap.resolve(point, radius())
	facing = Vector3(0.0, 0.0, 1.0)
	attack_index = 0
	_max_health = maxi(1, roundi(float(stats().max_health) * health_scale))
	health = _max_health
	state = EnemyBrain.State.IDLE
	_state_ticks = 0
	active = true


## Sunucu: düşmanı havuza geri koyar.
func despawn() -> void:
	active = false
	health = 0
	state = EnemyBrain.State.IDLE
	_state_ticks = 0


## Sunucu: bir tick'lik yapay zekâ. `targets` hayattaki oyuncuların konumları,
## `other_positions` ve `other_radii` diğer canlı düşmanlardır (üst üste binmemek için).
func server_tick(
	delta: float,
	tick: int,
	targets: Array[Vector3],
	other_positions: Array[Vector3] = [],
	other_radii: Array[float] = []
) -> void:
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
	if state == EnemyBrain.State.CHASE:
		position = EnemyBrain.separate(position, radius(), other_positions, other_radii)
	if result["strike"]:
		struck.emit(self, tick)
		# Vuruştan sonra sıradaki saldırıya geç.
		attack_index = posmod(attack_index + 1, attacks().size())


func _process(delta: float) -> void:
	visible = active and health > 0
	if not visible:
		_shown_health = -1
		for node in _telegraphs:
			node.visible = false
		return
	visual.rotation.y = atan2(-facing.x, -facing.z)
	var current := posmod(attack_index, _telegraphs.size())
	for i in _telegraphs.size():
		var node := _telegraphs[i]
		node.visible = state == EnemyBrain.State.WINDUP and i == current
		if node.visible and node.top_level:
			# Daire, düşmanın değil nişan noktasının üstünde durur.
			node.global_position = Vector3(aim_point.x, 0.04, aim_point.z)
	if health != _shown_health:
		if _shown_health >= 0 and health < _shown_health:
			_flash_left = 0.12
		_shown_health = health
		label.text = "%d" % health
	if _flash_left > 0.0:
		_flash_left -= delta
	body.scale = _body_scale * (1.15 if _flash_left > 0.0 else 1.0)
