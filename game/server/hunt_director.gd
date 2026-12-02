class_name HuntDirector
extends Node
## Av yöneticisi: dalgaları başlatır, düşmanları havuzdan çıkarır, zaferi ve
## yenilgiyi belirler. Yalnızca sunucuda karar verir; `phase` ve `wave`
## istemcilere eşitlenir ve arayüzde gösterilir.
##
## Eğitim modunda (`--training`) av çalışmaz, yerine eğitim kuklaları etkindir.

@export var roster: PlayerRoster
@export var combat_server: CombatServer
@export var enemy_root: Node

# --- Eşitlenen durum ---
var phase: int = HuntRules.Phase.WAITING
var wave: int = 0

# --- Yalnızca sunucu ---
var waves_cleared: int = 0
var victories: int = 0
var defeats: int = 0

var _phase_ticks: int = 0
var _chasers: Array[ChaserEnemy] = []
var _dummies: Array[TrainingDummy] = []


func _ready() -> void:
	for child in enemy_root.get_children():
		if child is ChaserEnemy:
			var chaser := child as ChaserEnemy
			chaser.struck.connect(_on_enemy_struck)
			_chasers.append(chaser)
		elif child is TrainingDummy:
			_dummies.append(child as TrainingDummy)
	assert(_chasers.size() >= (Balance.HUNT_WAVES.max() as int), "Havuz en büyük dalgaya yetmeli")
	NetworkTime.on_tick.connect(_on_tick)
	NetworkEvents.on_server_start.connect(_on_server_start)


func wave_count() -> int:
	return Balance.HUNT_WAVES.size()


func alive_enemy_count() -> int:
	var count := 0
	for chaser in _chasers:
		if chaser.is_targetable():
			count += 1
	return count


## Dalganın `index`. düşmanının doğuş noktası: arenanın üst kenarında bir yay.
static func spawn_point(index: int, count: int) -> Vector3:
	var t := 0.5 if count <= 1 else float(index) / float(count - 1)
	var angle := lerpf(-0.9, 0.9, t)
	return Vector3(sin(angle) * 8.0, 0.0, -cos(angle) * 8.0)


func _on_server_start() -> void:
	phase = HuntRules.Phase.WAITING
	wave = 0
	_phase_ticks = 0
	waves_cleared = 0
	victories = 0
	defeats = 0
	for chaser in _chasers:
		chaser.despawn()
	for dummy in _dummies:
		dummy.active = LaunchOptions.training
		dummy.health = dummy.max_health()
	print("[hunt] %s" % ("eğitim modu: kuklalar etkin, av kapalı" if LaunchOptions.training else "av modu"))


func _on_tick(delta: float, tick: int) -> void:
	if not multiplayer.is_server() or LaunchOptions.training:
		return

	var players: Array[Player] = []
	var alive: Array[Player] = []
	var targets: Array[Vector3] = []
	for avatar: Player in roster.avatars.values():
		players.append(avatar)
		if avatar.is_targetable():
			alive.append(avatar)
			targets.append(avatar.position)

	if phase == HuntRules.Phase.FIGHT:
		for chaser in _chasers:
			chaser.server_tick(delta, tick, targets)

	var result := HuntRules.step(
		phase, wave, _phase_ticks, players.size(), alive.size(), alive_enemy_count(),
		wave_count(), not LaunchOptions.hunt_once)
	var changed: bool = result["phase"] != phase or result["wave"] != wave
	phase = result["phase"]
	wave = result["wave"]
	_phase_ticks = result["phase_ticks"]

	if result["wave_cleared"]:
		waves_cleared += 1
	if result["victory"]:
		victories += 1
	if result["defeat"]:
		defeats += 1
	if result["reset"]:
		for chaser in _chasers:
			chaser.despawn()
		combat_server.clear()
		for avatar in players:
			avatar.restore()
	if result["spawn_wave"]:
		_spawn_wave(wave)
	if changed:
		print("[hunt] durum=%s dalga=%d/%d" % [
			HuntRules.Phase.keys()[phase], wave + 1, wave_count()])


func _spawn_wave(index: int) -> void:
	var count: int = Balance.HUNT_WAVES[index]
	for i in count:
		_chasers[i].spawn_at(spawn_point(i, count))


func _on_enemy_struck(enemy: ChaserEnemy, tick: int) -> void:
	var players: Array[Player] = []
	for avatar: Player in roster.avatars.values():
		players.append(avatar)
	combat_server.queue_enemy_strike(enemy, tick, players)
