class_name HuntDirector
extends Node
## Av yöneticisi: dalgaları başlatır, düşmanları havuzdan çıkarır, zaferi ve
## yenilgiyi belirler. Yalnızca sunucuda karar verir; `phase` ve `wave`
## istemcilere eşitlenir ve arayüzde gösterilir.
##
## Eğitim modunda (`--training`) av çalışmaz, yerine eğitim kuklaları etkindir.

## Sunucu: av zaferle ya da yenilgiyle bitti. `players` o anda odada olan oyunculardır. `waves_cleared` bu avda temizlenen
## dalga sayısı, `boss_defeated` avın bossu yenildi mi. Ödül bu sinyalle hesaplanır.
signal hunt_ended(hunt_id: String, players: Array[Player], victory: bool,
		waves_cleared: int, boss_defeated: bool)

@export var roster: PlayerRoster
@export var combat_server: CombatServer
@export var enemy_root: Node

# --- Eşitlenen durum ---
var phase: int = HuntRules.Phase.WAITING
var wave: int = 0
## Sonuç ekranında "Tekrar oyna" diyen oyuncu sayısı.
var ready_count: int = 0
## Hazır olmayanlar beklenirken yeni avın en geç başlayacağı tick.
var restart_deadline_tick: int = 0

# --- Yalnızca sunucu ---
var waves_cleared: int = 0
var victories: int = 0
var defeats: int = 0

var _phase_ticks: int = 0
var _test_down_done: bool = false
## Sunucu: "Tekrar oyna" diyen oyuncular (peer id). RPC tick dışında gelir,
## bu yüzden önce `_ready_requests`e yazılır ve tick içinde işlenir.
var _ready_peers: Dictionary = {}
var _ready_requests: Array[int] = []
## Oyuncu cihazı (yalnızca `--hunt-bot` testi): bu av sonunda hazır isteği gönderildi mi.
var _bot_ready_sent: bool = false
var _chasers: Array[ChaserEnemy] = []
var _spitters: Array[SpitterEnemy] = []
var _bosses: Array[BossEnemy] = []
var _dummies: Array[TrainingDummy] = []


func _ready() -> void:
	for child in enemy_root.get_children():
		if child is AiEnemy:
			(child as AiEnemy).struck.connect(_on_enemy_struck)
		if child is ChaserEnemy:
			_chasers.append(child as ChaserEnemy)
		elif child is SpitterEnemy:
			_spitters.append(child as SpitterEnemy)
		elif child is BossEnemy:
			_bosses.append(child as BossEnemy)
		elif child is TrainingDummy:
			_dummies.append(child as TrainingDummy)
	for wave_def: Array in Balance.HUNT_WAVES:
		assert(_chasers.size() >= (wave_def[0] as int) and _spitters.size() >= (wave_def[1] as int)
				and _bosses.size() >= (wave_def[2] as int),
			"Düşman havuzu tek oyunculu en büyük dalgaya yetmeli")
	NetworkTime.on_tick.connect(_on_tick)
	roster.peer_rebound.connect(_on_peer_rebound)
	NetworkEvents.on_server_start.connect(_on_server_start)


func wave_count() -> int:
	return Balance.HUNT_WAVES.size()


## Şu anki dalgada boss var mı? (Arayüz için; `wave` eşitlenir.)
func is_boss_wave() -> bool:
	return wave >= 0 and wave < wave_count() and (Balance.HUNT_WAVES[wave][2] as int) > 0


func alive_enemy_count() -> int:
	var count := 0
	for enemy in _ai_enemies():
		if enemy.is_targetable():
			count += 1
	return count


func _ai_enemies() -> Array[AiEnemy]:
	var all: Array[AiEnemy] = []
	all.append_array(_chasers)
	all.append_array(_spitters)
	all.append_array(_bosses)
	return all


## Dalganın `index`. düşmanının doğuş noktası: arenanın üst yarısında, merkezden
## `distance` uzaklıkta bir yay.
static func spawn_point(index: int, count: int, distance: float = 8.0) -> Vector3:
	var t := 0.5 if count <= 1 else float(index) / float(count - 1)
	var angle := lerpf(-0.9, 0.9, t)
	return Vector3(sin(angle) * distance, 0.0, -cos(angle) * distance)


## İstemci: sonuç ekranında "Tekrar oyna"ya basıldı. Sunucuya bildirir.
func request_play_again() -> void:
	if multiplayer.is_server():
		_on_play_again_request(multiplayer.get_unique_id())
	else:
		_play_again.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _play_again() -> void:
	if multiplayer.is_server():
		_on_play_again_request(multiplayer.get_remote_sender_id())


## Kopan oyuncu geri geldi: "Tekrar oyna" oyu yeni bağlantısına geçer.
func _on_peer_rebound(old_peer_id: int, new_peer_id: int) -> void:
	if _ready_peers.erase(old_peer_id):
		_ready_peers[new_peer_id] = true


func _on_play_again_request(peer_id: int) -> void:
	if not _ready_requests.has(peer_id):
		_ready_requests.append(peer_id)


## Test botu sonuç ekranında kendiliğinden "Tekrar oyna" der; böylece hazır
## akışı av doğrulamasında (tools/hunt_check.py) uçtan uca denenir.
func _bot_play_again() -> void:
	if not LaunchOptions.hunt_bot:
		return
	var ended := phase == HuntRules.Phase.VICTORY or phase == HuntRules.Phase.DEFEAT
	if ended and not _bot_ready_sent:
		_bot_ready_sent = true
		request_play_again()
	elif not ended:
		_bot_ready_sent = false


func _on_server_start() -> void:
	phase = HuntRules.Phase.WAITING
	wave = 0
	_phase_ticks = 0
	waves_cleared = 0
	_test_down_done = false
	_ready_peers.clear()
	_ready_requests.clear()
	ready_count = 0
	victories = 0
	defeats = 0
	for enemy in _ai_enemies():
		enemy.despawn()
	for dummy in _dummies:
		dummy.active = LaunchOptions.training
		dummy.health = dummy.max_health()
	if not Session.duel:
		print("[hunt] %s" % ("eğitim modu: kuklalar etkin, av kapalı" if LaunchOptions.training else "av modu"))


func _on_tick(delta: float, tick: int) -> void:
	# Eğitim ve düello modunda av çalışmaz.
	if LaunchOptions.training or DuelDirector.is_on():
		return
	# Bekleme odası: oda sahibi başlatana kadar oyun durur.
	if RoomGate.is_gathering():
		return
	if not multiplayer.is_server() or Session.host_plays:
		_bot_play_again()
	if not multiplayer.is_server():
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
		var living: Array[AiEnemy] = []
		for enemy in _ai_enemies():
			if enemy.is_targetable():
				living.append(enemy)
		for enemy in living:
			var other_positions: Array[Vector3] = []
			var other_radii: Array[float] = []
			for other in living:
				if other != enemy:
					other_positions.append(other.position)
					other_radii.append(other.radius())
			enemy.server_tick(delta, tick, targets, other_positions, other_radii)

	_update_ready(players)
	var before := phase
	var result := HuntRules.step(
		phase, wave, _phase_ticks, players.size(), alive.size(), alive_enemy_count(),
		wave_count(), not LaunchOptions.hunt_once, ready_count)
	var changed: bool = result["phase"] != phase or result["wave"] != wave
	phase = result["phase"]
	wave = result["wave"]
	_phase_ticks = result["phase_ticks"]

	# Yalnızca test (`--test-down`): iki oyuncu odadayken, bir dalga arasının
	# başında ilk oyuncuyu bir kez yere düşür. Dalga arası seçilir ki diğer
	# oyuncunun onu kaldırmaya zamanı olsun ve test zamanlamaya bağlı kalmasın.
	if LaunchOptions.test_down and not _test_down_done and players.size() >= 2 \
			and phase == HuntRules.Phase.INTERMISSION and _phase_ticks == 1:
		_test_down_done = true
		players[0].take_damage(players[0].health)
		print("[hunt] test: oyuncu %d yere düşürüldü (tick %d)" % [players[0].peer_id, tick])

	if result["wave_cleared"]:
		waves_cleared += 1
		# Dalga arası nefes: yerdekiler kalkar, ayaktakiler biraz iyileşir.
		for avatar in players:
			if avatar.is_downed():
				avatar.revive()
			else:
				# Dayanıklılık: dalga arasında iki kat iyileşme.
				avatar.heal(Balance.HUNT_WAVE_CLEAR_HEAL * (2 if avatar.has_perk("dayaniklilik") else 1))
	if result["victory"]:
		victories += 1
		# Av kimliği ödülün tek seferlik verilmesini sağlar (bkz. RewardService).
		hunt_ended.emit(_new_hunt_id(), players, true, wave_count(), has_boss())
	if result["defeat"]:
		defeats += 1
		hunt_ended.emit(_new_hunt_id(), players, false, wave, false)
	if result["victory"] or result["defeat"]:
		restart_deadline_tick = tick + Balance.HUNT_RESTART_DELAY_TICKS
	if result["reset"]:
		_ready_peers.clear()
		ready_count = 0
		for enemy in _ai_enemies():
			enemy.despawn()
		combat_server.clear()
		for avatar in players:
			avatar.restore()
		# Bekleme odası: av bitince yeni av yerine herkes odaya döner.
		var ended := before == HuntRules.Phase.VICTORY or before == HuntRules.Phase.DEFEAT
		if ended and RoomGate.is_room():
			RoomGate.current.regather()
			phase = HuntRules.Phase.WAITING
			wave = 0
			_phase_ticks = 0
			changed = true
	if result["spawn_wave"]:
		_spawn_wave(wave, players.size())
	if changed:
		print("[hunt] canlar=%s" % [players.map(func(p: Player) -> int: return p.health)])
		print("[hunt] durum=%s dalga=%d/%d" % [
			HuntRules.Phase.keys()[phase], wave + 1, wave_count()])


func _new_hunt_id() -> String:
	return "hunt-" + Crypto.new().generate_random_bytes(12).hex_encode()


## Avın son dalgalarından birinde boss var mı.
func has_boss() -> bool:
	for wave_def: Array in Balance.HUNT_WAVES:
		if (wave_def[2] as int) > 0:
			return true
	return false


## Hazır isteklerini işler. Yalnızca av bitmişken ve odadaki oyunculardan
## gelen istekler sayılır; odadan çıkan oyuncu sayımdan düşer.
func _update_ready(players: Array[Player]) -> void:
	var ended := phase == HuntRules.Phase.VICTORY or phase == HuntRules.Phase.DEFEAT
	var present: Dictionary = {}
	for avatar in players:
		present[avatar.peer_id] = true
	if ended:
		# Yoldaşlar her zaman hazırdır.
		for peer_id: int in present.keys():
			if CompanionRules.is_companion(peer_id):
				_ready_peers[peer_id] = true
		for peer_id in _ready_requests:
			if present.has(peer_id):
				_ready_peers[peer_id] = true
				print("[hunt] tekrar oyna: peer %d hazır" % peer_id)
			else:
				print("[hunt] tekrar oyna isteği yok sayıldı: peer %d odada değil" % peer_id)
	_ready_requests.clear()
	for peer_id: int in _ready_peers.keys():
		if not present.has(peer_id):
			_ready_peers.erase(peer_id)
	ready_count = _ready_peers.size()


## Dalgayı doğurur. Düşman sayısı ve boss'un canı odadaki oyuncu sayısına göre
## artar; sayı, hazır havuzun büyüklüğünü aşamaz.
func _spawn_wave(index: int, player_count: int) -> void:
	var wave_def: Array = Balance.HUNT_WAVES[index]
	var chasers := HuntRules.scaled_count(wave_def[0], player_count, _chasers.size())
	var spitters := HuntRules.scaled_count(wave_def[1], player_count, _spitters.size())
	var bosses := mini(wave_def[2], _bosses.size())
	# Elitler önce kovalayanlardan, sonra tükürenlerden seçilir.
	var elites: int = wave_def[3] if wave_def.size() > 3 else 0
	for i in chasers:
		_chasers[i].spawn_at(spawn_point(i, chasers, 8.0), 1.0, i < elites)
	# Tükürenler kovalayanların arkasında doğar.
	for i in spitters:
		_spitters[i].spawn_at(spawn_point(i, spitters, 11.0), 1.0, chasers + i < elites)
	for i in bosses:
		_bosses[i].spawn_at(spawn_point(i, bosses, 10.0), HuntRules.boss_health_scale(player_count))
	print("[hunt] dalga %d: oyuncu=%d kovalayan=%d tüküren=%d boss=%d elit=%d" % [
		index + 1, player_count, chasers, spitters, bosses, mini(elites, chasers + spitters)])


func _on_enemy_struck(enemy: AiEnemy, tick: int) -> void:
	var players: Array[Player] = []
	for avatar: Player in roster.avatars.values():
		players.append(avatar)
	combat_server.queue_enemy_strike(enemy, tick, players)
