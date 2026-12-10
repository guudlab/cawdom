class_name HuntSummary
extends Node
## Av sonu özeti: her oyuncunun verdiği ve aldığı hasar, kaldırma ve yere düşme
## sayısı, avın süresi ve yıldızı. İstatistiği yalnızca sunucu tutar; av bitince
## oyunculara gönderir ve istemci sonuç ekranında gösterir.
##
## Ödülü etkilemez (bkz. RewardService); yalnızca gösterim içindir.

## İstemci (ve oynayan oda sahibi): av bitti, özet geldi. Sözlük:
##   victory: bool, ticks: int (av süresi), stars: int,
##   rows: Array[Dictionary] (slot, hero, name, damage, taken, revives, downs)
signal summary_received(summary: Dictionary)

@export var hunt: HuntDirector
@export var combat_server: CombatServer
@export var revive_server: ReviveServer
@export var roster: PlayerRoster

## Doğrulama testleri için: gönderilen özet sayısı.
var summaries_sent: int = 0

# peer_id -> {"damage", "taken", "revives", "downs"}
var _stats: Dictionary[int, Dictionary] = {}
var _last_phase: int = HuntRules.Phase.WAITING
var _start_tick: int = 0
## Bu avda takımın yendiği düşmanlar: tür -> sayı (Canavar Defteri).
var _kind_kills: Dictionary = {}


func _ready() -> void:
	combat_server.enemy_damaged.connect(_on_enemy_damaged)
	combat_server.enemy_killed.connect(_on_enemy_killed)
	combat_server.enemy_kind_killed.connect(_on_enemy_kind_killed)
	combat_server.player_damaged.connect(_on_player_damaged)
	revive_server.revived.connect(_on_revived)
	NetworkTime.after_tick.connect(_after_tick)
	NetworkEvents.on_server_start.connect(_reset)


func _reset() -> void:
	_stats.clear()
	_kind_kills.clear()
	_last_phase = HuntRules.Phase.WAITING
	_start_tick = NetworkTime.tick
	summaries_sent = 0


func _entry(peer_id: int) -> Dictionary:
	if not _stats.has(peer_id):
		_stats[peer_id] = {"damage": 0, "taken": 0, "revives": 0, "downs": 0, "kills": 0, "boss_kills": 0}
	return _stats[peer_id]


## Sunucu: oyuncunun bu avdaki sayaçları (görevler için; bkz. QuestService).
func stats_of(peer_id: int) -> Dictionary:
	return _entry(peer_id).duplicate()


## Sunucu: bu avda takımın yendiği düşmanlar {tür: sayı} (bkz. BestiaryRules).
func kind_kills() -> Dictionary:
	return _kind_kills.duplicate()


func _on_enemy_kind_killed(_attacker_peer: int, kind: String, _at: Vector3) -> void:
	if DuelDirector.is_on():
		return
	_kind_kills[kind] = int(_kind_kills.get(kind, 0)) + 1


func _on_enemy_killed(attacker_peer: int, boss: bool, _at: Vector3) -> void:
	if attacker_peer == 0 or DuelDirector.is_on():
		return
	var entry := _entry(attacker_peer)
	entry["kills"] += 1
	if boss:
		entry["boss_kills"] += 1


func _on_enemy_damaged(attacker_peer: int, amount: int) -> void:
	if attacker_peer != 0 and hunt.phase == HuntRules.Phase.FIGHT:
		_entry(attacker_peer)["damage"] += amount


func _on_player_damaged(peer_id: int, amount: int, downed: bool) -> void:
	var entry := _entry(peer_id)
	entry["taken"] += amount
	if downed:
		entry["downs"] += 1


func _on_revived(helper_peer: int, _target_peer: int) -> void:
	if helper_peer != 0:
		_entry(helper_peer)["revives"] += 1


## Av durumundaki geçişleri izler: yeni av başlarken sayaçları sıfırlar, av
## bitince özeti gönderir. HuntDirector'a dokunmadan, eşitlenen `phase` üzerinden.
func _after_tick(_delta: float, tick: int) -> void:
	if not multiplayer.is_server():
		return
	var phase := hunt.phase
	if phase == _last_phase:
		return
	var previous := _last_phase
	_last_phase = phase
	var ended := phase == HuntRules.Phase.VICTORY or phase == HuntRules.Phase.DEFEAT
	if ended:
		_send(phase == HuntRules.Phase.VICTORY, tick - _start_tick)
	elif phase == HuntRules.Phase.INTERMISSION and previous != HuntRules.Phase.FIGHT:
		# Yeni av (ilk dalganın hazırlığı).
		_stats.clear()
		_kind_kills.clear()
		_start_tick = tick
	elif phase == HuntRules.Phase.WAITING:
		_stats.clear()
		_kind_kills.clear()


func _send(victory: bool, ticks: int) -> void:
	var rows: Array[Dictionary] = []
	var total_downs := 0
	for avatar in roster.slots:
		if avatar.peer_id == 0:
			continue
		var entry := _entry(avatar.peer_id)
		total_downs += entry["downs"] as int
		rows.append({
			"slot": avatar.slot, "hero": avatar.hero, "name": avatar.shown_name(),
			"damage": entry["damage"], "taken": entry["taken"],
			"revives": entry["revives"], "downs": entry["downs"],
		})
	var stars := HuntScore.stars(victory, total_downs, rows.size())
	# Karga Kulesi: ulaşılan kat (sonuç ekranı başlığı için; av için 0).
	var floor_number := hunt.last_floor if hunt.tower else 0
	summaries_sent += 1
	print("[summary] zafer=%s süre=%d tick yıldız=%d oyuncu=%d" % [victory, ticks, stars, rows.size()])
	for avatar in roster.slots:
		var peer_id := avatar.peer_id
		if peer_id == 0:
			continue
		# Oda sahibi kendi sürecindedir; RPC yerine doğrudan bildir.
		if peer_id == multiplayer.get_unique_id():
			summary_received.emit(_summary(victory, ticks, stars, rows, floor_number))
		elif multiplayer.get_peers().has(peer_id):
			_client_summary.rpc_id(peer_id, victory, ticks, stars, rows, floor_number)


@rpc("authority", "call_remote", "reliable")
func _client_summary(victory: bool, ticks: int, stars: int, rows: Array, floor_number: int) -> void:
	var clean: Array[Dictionary] = []
	for row: Variant in rows:
		if row is Dictionary and clean.size() < Session.MAX_PLAYERS:
			clean.append(row as Dictionary)
	summary_received.emit(_summary(victory, ticks, stars, clean, floor_number))


static func _summary(victory: bool, ticks: int, stars: int, rows: Array[Dictionary],
		floor_number: int = 0) -> Dictionary:
	return {
		"tower_floor": maxi(floor_number, 0),
		"victory": victory,
		"ticks": maxi(ticks, 0),
		"stars": clampi(stars, 0, HuntScore.MAX_STARS),
		"rows": rows,
	}
