class_name TreasureCrowServer
extends Node
## Hazine Kargası'nın sunucu tarafı. Her yeni normal avın başında karganın
## gelip gelmeyeceği ve hangi dalgada geleceği seçilir (bkz.
## TreasureCrowRules.pick_wave). O dalga başladıktan biraz sonra karga
## oyuncuların yakınında belirir, kaçar; süre dolunca ya da dalga bitince
## uçup gider. Yakalanırsa odadaki her gerçek oyuncunun bu avdaki bonus
## altını artar (RewardService av ödülüne ekler). Kule, Günün Avı, eğitim
## avı ve düelloda karga gelmez.

## Her süreçte: karga belirdi ("spawn"), yakalandı ("caught", `gold` her
## oyuncunun aldığı altın) ya da kaçtı ("escaped").
signal event(kind: String, gold: int)

static var current: TreasureCrowServer

@export var hunt: HuntDirector
@export var roster: PlayerRoster
@export var combat_server: CombatServer
@export var crow: TreasureCrowEnemy

# --- Yalnızca sunucu ---
## Bu avda karganın geleceği dalga (-1: gelmeyecek).
var planned_wave: int = -1
## Doğrulama testleri için: bu süreçte kaç kez belirdi, yakalandı, kaçtı.
var spawned: int = 0
var caught: int = 0
var escaped: int = 0
## Yalnızca test: her avda gelsin (`--treasure-crow`).
static var force: bool = false

var _rng := RandomNumberGenerator.new()
var _last_phase: int = HuntRules.Phase.WAITING
var _fight_ticks: int = 0
var _alive_ticks: int = 0
var _wobble_seed: float = 0.0
## peer_id -> bu avda karga altını.
var _gold: Dictionary = {}


func _ready() -> void:
	current = self
	_rng.randomize()
	NetworkTime.on_tick.connect(_on_tick)
	combat_server.enemy_kind_killed.connect(_on_kind_killed)
	NetworkEvents.on_server_start.connect(_reset_hunt)
	roster.peer_rebound.connect(func(old_peer: int, new_peer: int) -> void:
		if _gold.has(old_peer):
			_gold[new_peer] = _gold[old_peer]
			_gold.erase(old_peer))
	if OS.get_cmdline_user_args().has("--treasure-crow") or OS.get_cmdline_args().has("--treasure-crow"):
		force = true


## Sunucu: oyuncunun bu avda kargadan aldığı altın.
func gold_of(peer_id: int) -> int:
	return int(_gold.get(peer_id, 0))


## Karga bu avda gelebilir mi (normal av).
func _allowed() -> bool:
	return not hunt.tower and not hunt.daily and not HuntChapters.tutorial \
			and not DuelDirector.is_on() and not ShowdownDirector.is_on() and not LaunchOptions.training


func _reset_hunt() -> void:
	_gold.clear()
	planned_wave = -1
	_fight_ticks = 0
	_alive_ticks = 0
	if crow != null and crow.active:
		crow.despawn()
	if not _allowed():
		return
	var roll := 0.0 if force else _rng.randf()
	planned_wave = TreasureCrowRules.pick_wave(HuntChapters.boss_waves(hunt.chapter),
			hunt.wave_count(), roll, _rng.randf())
	# Test (`--treasure-crow`): hep ilk dalgada gelir ki görüntü almak kolay olsun.
	if force and planned_wave >= 0:
		planned_wave = 0
	if planned_wave >= 0:
		print("[treasure] bu avda Hazine Kargası %d. dalgada gelecek" % (planned_wave + 1))


func _on_tick(delta: float, tick: int) -> void:
	if not multiplayer.is_server() or crow == null:
		return
	var phase := hunt.phase
	# Yeni av (ilk dalganın hazırlığı) ya da bekleme: plan yenilenir.
	if phase != _last_phase:
		var new_hunt := (phase == HuntRules.Phase.INTERMISSION and _last_phase != HuntRules.Phase.FIGHT) \
				or phase == HuntRules.Phase.WAITING
		_last_phase = phase
		if new_hunt:
			_reset_hunt()
	# Av bitince (zafer, yenilgi, bekleme) karga uçup gider. Dalga arasında
	# kalır: dalgaya sayılmaz, süresi dolana kadar kovalanabilir.
	var hunting := phase == HuntRules.Phase.FIGHT or phase == HuntRules.Phase.INTERMISSION
	if not hunting:
		_fight_ticks = 0
		if crow.is_targetable():
			_fly_away()
		return
	# Seçilen dalganın savaşı başlayınca sayaç işler; dalga erken biterse
	# karga dalga arasında gelir (sayaç sürer).
	if planned_wave >= 0 and (hunt.wave > planned_wave
			or (hunt.wave == planned_wave and phase == HuntRules.Phase.FIGHT) or _fight_ticks > 0):
		_fight_ticks += 1
		if _fight_ticks >= TreasureCrowRules.delay_ticks():
			_spawn()
	if crow.is_targetable():
		_alive_ticks += 1
		if _alive_ticks >= TreasureCrowRules.life_ticks():
			_fly_away()
			return
		var players: Array[Vector3] = []
		for avatar: Player in roster.avatars.values():
			if avatar.is_targetable():
				players.append(avatar.position)
		var wobble := sin(float(_alive_ticks) / Balance.TICKRATE * 1.7 + _wobble_seed) * 0.7
		var direction := TreasureCrowRules.flee_direction(crow.position, players, wobble)
		var moved := crow.flee(direction, delta, tick)
		# Duvara sıkıştıysa yana kaçar.
		if moved < TreasureCrowRules.speed() * delta * 0.3:
			crow.flee(direction.rotated(Vector3.UP, PI * 0.5 * (1.0 if _wobble_seed > PI else -1.0)), delta, tick)


func _spawn() -> void:
	planned_wave = -1
	var center := Vector3.ZERO
	var count := 0
	for avatar: Player in roster.avatars.values():
		if avatar.is_targetable():
			center += avatar.position
			count += 1
	if count > 0:
		center /= count
	# Ekranda görünsün diye oyuncuların sağında ya da solunda, biraz ileride belirir.
	var angle := (0.0 if _rng.randf() < 0.5 else PI) + _rng.randf_range(-0.45, 0.45)
	var point := center + Vector3(cos(angle), 0.0, sin(angle)) * 4.5
	if force:
		point = center + Vector3(3.0, 0.0, -1.5)
	# Kalabalık takımda biraz daha dayanıklı (boss can çarpanı ve bölüm zorluğu).
	crow.spawn_at(point, HuntRules.boss_health_scale(roster.avatars.size()) * HuntChapters.difficulty(hunt.chapter))
	_alive_ticks = 0
	_wobble_seed = _rng.randf() * TAU
	spawned += 1
	print("[treasure] Hazine Kargası belirdi: %s" % crow.position)
	_client_event.rpc("spawn", 0)


func _fly_away() -> void:
	crow.despawn()
	escaped += 1
	print("[treasure] Hazine Kargası kaçtı")
	_client_event.rpc("escaped", 0)


func _on_kind_killed(_attacker_peer: int, kind: String, _at: Vector3) -> void:
	if not multiplayer.is_server() or kind != crow.kind():
		return
	caught += 1
	var amount := TreasureCrowRules.gold()
	for avatar: Player in roster.avatars.values():
		if avatar.peer_id == 0 or CompanionRules.is_companion(avatar.peer_id):
			continue
		_gold[avatar.peer_id] = gold_of(avatar.peer_id) + amount
	print("[treasure] Hazine Kargası yakalandı: herkese +%d altın" % amount)
	_client_event.rpc("caught", amount)


@rpc("authority", "call_local", "reliable")
func _client_event(kind: String, gold: int) -> void:
	event.emit(kind, gold)
