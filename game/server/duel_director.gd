class_name DuelDirector
extends Node
## Dost Düellosu yöneticisi (Faz 4B). Oda düello modundaysa (Session.duel)
## av yerine bu çalışır: takımları yuvadan belirler (bkz. DuelRules), maç
## süresini ve yere düşürme skorunu tutar, yere düşen oyuncuyu süre dolunca
## kendi tarafında yeniden doğurur.
##
## Yalnızca sunucu karar verir. `enabled`, `phase`, skorlar ve süre istemcilere
## eşitlenir; arayüz ve tahmin (en yakın rakibe dönme) bunları okur.
##
## Dost düellosu altın ve eşya vermez (sıralı arena Faz 4C). PLACEHOLDER (TEST
## MODU): odayı açan cihazdaki oyuncu kupa ve Sezon Yolu puanı kazanır; kayıt
## cihazdadır (TestSave). Gerçek kupa sunucu gelince Nakama'da tutulacak.

## Sahnedeki yönetici (her süreçte tek). Oyuncu ve görsel kod düello açık mı
## diye buna bakar.
static var current: DuelDirector

@export var roster: PlayerRoster
@export var combat_server: CombatServer
## Kuzgun Kapışı'nın haritadaki işleri (alan, sandık, tüy, eleme).
@export var showdown_director: ShowdownDirector

# --- Eşitlenen durum ---
## Bu oda düello modunda mı? Değişince harita düello yerleşimine geçer
## (ArenaMap.use_duel); istemcide eşitleme bunu tetikler.
var enabled: bool = false:
	set(value):
		enabled = value
		ArenaMap.use_duel(value, showdown)
## Bu oda Kuzgun Kapışı mı (10 kişilik tekli kapışma; bkz. ShowdownRules).
## Herkes kendi takımıdır, yere düşen elenir, son kalan kazanır.
var showdown: bool = false:
	set(value):
		showdown = value
		ArenaMap.use_duel(enabled, value)
## Takım başına oyuncu (1: 1v1, 2: 2v2).
var team_size: int = 1
var phase: int = DuelRules.Phase.WAITING
var score_0: int = 0
var score_1: int = 0
## Kalan maç süresi (sn) ve geri sayım (FIGHT öncesi, sn).
var seconds_left: int = 0
var countdown_left: int = 0
## Son maçın kazananı (takım ya da DuelRules.DRAW).
var winner: int = DuelRules.DRAW
var ready_count: int = 0
## Son maçta bu cihazdaki oyuncunun kazandığı kupa ve YP (test modu; yalnızca
## odayı açan süreçte dolar, arayüz okur). Maç başında sıfırlanır.
var local_trophy_delta: int = 0
var local_pass_points: int = 0
var local_reward_shown: bool = false

# --- Yalnızca sunucu ---
## Doğrulama testleri için sayaçlar.
var knockdowns: int = 0
var respawns: int = 0
var matches_finished: int = 0

var _phase_ticks: int = 0
## Yerdeki oyuncunun yere düştüğü tick (peer id -> tick).
var _downed_at: Dictionary = {}
var _ready_peers: Dictionary = {}
var _ready_requests: Array[int] = []
var _bot_ready_sent: bool = false


## Düello açık mı (bu süreçte bilinen eşitlenmiş duruma göre).
static func is_on() -> bool:
	return current != null and current.enabled


## Dövüş sürüyor mu (geri sayımda ve sonuçta oyuncular birbirine vuramaz).
static func is_fighting() -> bool:
	return is_on() and current.phase == DuelRules.Phase.FIGHT


## Oyuncunun takımı (yuvasından).
static func team_of(player: Player) -> int:
	# Kuzgun Kapışı'nda herkes kendi takımıdır.
	if current != null and current.showdown:
		return player.slot
	return DuelRules.team_of_slot(player.slot)


## İki oyuncu düşman mı (düello açık ve farklı takımlar).
static func are_rivals(a: Player, b: Player) -> bool:
	return is_on() and a != b and DuelRules.can_damage(team_of(a), team_of(b))


## Bu cihazın oyuncusu (yoksa null).
static func local_player(tree: SceneTree) -> Player:
	for node in tree.get_nodes_in_group(&"players"):
		var player := node as Player
		if player != null and player.is_local():
			return player
	return null


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	NetworkTime.on_tick.connect(_on_tick)
	NetworkEvents.on_server_start.connect(_on_server_start)
	# Oda kapanınca av haritasına dönülür.
	NetworkEvents.on_server_stop.connect(func() -> void: enabled = false)
	NetworkEvents.on_client_stop.connect(func() -> void: enabled = false)
	roster.peer_rebound.connect(func(old_peer: int, new_peer: int) -> void:
		if _ready_peers.erase(old_peer):
			_ready_peers[new_peer] = true)


func _on_server_start() -> void:
	showdown = Session.showdown and not Session.duel
	enabled = Session.duel or showdown
	team_size = clampi(Session.duel_size, 1, 2)
	DuelRules.match_seconds_override = LaunchOptions.duel_seconds
	phase = DuelRules.Phase.WAITING
	_phase_ticks = 0
	score_0 = 0
	score_1 = 0
	winner = DuelRules.DRAW
	knockdowns = 0
	respawns = 0
	matches_finished = 0
	_downed_at.clear()
	_ready_peers.clear()
	_ready_requests.clear()
	ready_count = 0
	seconds_left = DuelRules.seconds_left(phase, 0)
	if showdown:
		print("[showdown] Kuzgun Kapışı: %d oyuncu" % ShowdownRules.player_count())
	elif enabled:
		print("[duel] düello modu: %dv%d, %d sn maç" % [team_size, team_size, seconds_left])


## Oyuncunun takımına göre skoru.
func score_of(team: int) -> int:
	return score_0 if team == 0 else score_1


## İstemci: sonuç ekranında "Tekrar oyna".
func request_play_again() -> void:
	if multiplayer.is_server():
		_on_play_again(multiplayer.get_unique_id())
	else:
		_play_again.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _play_again() -> void:
	if multiplayer.is_server():
		_on_play_again(multiplayer.get_remote_sender_id())


func _on_play_again(peer_id: int) -> void:
	if not _ready_requests.has(peer_id):
		_ready_requests.append(peer_id)


func _on_tick(delta: float, tick: int) -> void:
	if not enabled:
		return
	# Bekleme odası: oda sahibi başlatana kadar oyun durur.
	if RoomGate.is_gathering():
		return
	if not multiplayer.is_server() or Session.host_plays:
		_bot_play_again()
	if not multiplayer.is_server():
		return

	var players: Array[Player] = []
	var sizes: Array[int] = [0, 0]
	for avatar: Player in roster.avatars.values():
		players.append(avatar)
		if not showdown:
			sizes[team_of(avatar)] += 1
	if showdown:
		_tick_showdown(players, delta, tick)
		return

	if phase == DuelRules.Phase.FIGHT:
		_track_knockdowns(players, tick)
	_respawn_due(players, tick)
	_update_ready(players)

	var was_finished := phase == DuelRules.Phase.FINISHED
	var result := DuelRules.step(phase, _phase_ticks, sizes, [score_0, score_1] as Array[int], ready_count)
	# Test (`--hunt-once`): ilk maç bitince sonuçta kalınır.
	if LaunchOptions.hunt_once and phase == DuelRules.Phase.FINISHED and result["reset"]:
		result = {"phase": phase, "phase_ticks": _phase_ticks + 1, "reset": false,
			"started": false, "finished": false, "winner": winner}
	var changed: bool = result["phase"] != phase
	phase = result["phase"]
	_phase_ticks = result["phase_ticks"]
	seconds_left = DuelRules.seconds_left(phase, _phase_ticks)
	countdown_left = maxi(0, ceili(float(DuelRules.countdown_ticks() - _phase_ticks) / float(Balance.TICKRATE))) \
			if phase == DuelRules.Phase.COUNTDOWN else 0

	if result["reset"]:
		_start_match(players)
		# Bekleme odası: maç bitince yeni maç yerine herkes odaya döner.
		if changed and result["phase"] == DuelRules.Phase.COUNTDOWN and RoomGate.is_room() \
				and was_finished:
			RoomGate.current.regather()
			phase = DuelRules.Phase.WAITING
			_phase_ticks = 0
			seconds_left = DuelRules.seconds_left(phase, 0)
			countdown_left = 0
	if result["finished"]:
		winner = result["winner"]
		matches_finished += 1
		print("[duel] maç bitti: skor %d-%d kazanan=%d" % [score_0, score_1, winner])
		_grant_test_rewards(players)
	if changed:
		print("[duel] durum=%s takımlar=%s" % [DuelRules.Phase.keys()[phase], sizes])


## Kuzgun Kapışı'nın bir tick'i: maçın durumu ShowdownRules ile ilerler,
## haritadaki işleri ShowdownDirector yapar.
func _tick_showdown(players: Array[Player], delta: float, tick: int) -> void:
	_update_ready(players)
	var standing := 0
	var humans := 0
	var human_standing := false
	for avatar in players:
		if avatar.is_targetable():
			standing += 1
		if avatar.peer_id > 0:
			humans += 1
			human_standing = human_standing or avatar.is_targetable()
	var ready_humans := 0
	for peer_id: int in _ready_peers.keys():
		if peer_id > 0:
			ready_humans += 1
	# Geçiş perdesi açıkken (ilk açılış, bu cihaz kurdu) geri sayım bekler.
	if Session.curtain_up and Session.host_plays and phase == DuelRules.Phase.COUNTDOWN:
		_phase_ticks = 0
	var result := ShowdownRules.step(phase, _phase_ticks, players.size(), standing, human_standing,
		ready_humans, humans)
	# Test (`--hunt-once`): ilk maç bitince sonuçta kalınır.
	if LaunchOptions.hunt_once and phase == DuelRules.Phase.FINISHED and result["reset"]:
		result = {"phase": phase, "phase_ticks": _phase_ticks + 1, "reset": false,
			"started": false, "finished": false}
	var changed: bool = result["phase"] != phase
	phase = result["phase"]
	_phase_ticks = result["phase_ticks"]
	countdown_left = maxi(0, ceili(float(ShowdownRules.countdown_ticks() - _phase_ticks) / float(Balance.TICKRATE))) \
			if phase == DuelRules.Phase.COUNTDOWN else 0
	seconds_left = 0
	if result["reset"]:
		_ready_peers.clear()
		ready_count = 0
		showdown_director.start_match(players, tick)
	if phase == DuelRules.Phase.FIGHT:
		showdown_director.server_tick(delta, players, tick)
	if result["finished"]:
		matches_finished += 1
		showdown_director.finish(players)
	if changed:
		print("[showdown] durum=%s ayakta=%d" % [DuelRules.Phase.keys()[phase], standing])


## Yeni maç: skor sıfırlanır, herkes canı dolu olarak kendi tarafında doğar.
func _start_match(players: Array[Player]) -> void:
	score_0 = 0
	score_1 = 0
	winner = DuelRules.DRAW
	local_reward_shown = false
	_downed_at.clear()
	_ready_peers.clear()
	ready_count = 0
	combat_server.clear()
	var index_in_team: Array[int] = [0, 0]
	var ordered := players.duplicate()
	ordered.sort_custom(func(a: Player, b: Player) -> bool: return a.slot < b.slot)
	for avatar: Player in ordered:
		var team := team_of(avatar)
		avatar.spawn_point = DuelRules.spawn_point(team, index_in_team[team])
		index_in_team[team] += 1
		avatar.restore()
		avatar.spawn_guard_until_tick = NetworkTime.tick + DuelRules.spawn_shield_ticks()


## Yeni yere düşenleri sayar: rakip takım bir puan alır.
func _track_knockdowns(players: Array[Player], tick: int) -> void:
	for avatar in players:
		if avatar.is_downed() and not _downed_at.has(avatar.peer_id):
			_downed_at[avatar.peer_id] = tick
			knockdowns += 1
			if team_of(avatar) == 0:
				score_1 += 1
			else:
				score_0 += 1
			print("[duel] yere düştü: oyuncu %d, skor %d-%d" % [avatar.peer_id, score_0, score_1])


## Süresi dolan yerdeki oyuncuyu kendi tarafında doğurur. Maç dışında
## (geri sayım, sonuç) yerde kalan da hemen kalkar.
func _respawn_due(players: Array[Player], tick: int) -> void:
	for avatar in players:
		if not avatar.is_downed():
			_downed_at.erase(avatar.peer_id)
			continue
		if not _downed_at.has(avatar.peer_id):
			_downed_at[avatar.peer_id] = tick
		var due := DuelRules.respawn_tick(int(_downed_at[avatar.peer_id]))
		if tick >= due or phase != DuelRules.Phase.FIGHT:
			_downed_at.erase(avatar.peer_id)
			avatar.restore()
			avatar.spawn_guard_until_tick = tick + DuelRules.spawn_shield_ticks()
			respawns += 1


func _update_ready(players: Array[Player]) -> void:
	var present: Dictionary = {}
	for avatar in players:
		present[avatar.peer_id] = true
	if phase == DuelRules.Phase.FINISHED:
		for peer_id: int in present.keys():
			if CompanionRules.is_companion(peer_id):
				_ready_peers[peer_id] = true
		for peer_id in _ready_requests:
			if present.has(peer_id):
				_ready_peers[peer_id] = true
	_ready_requests.clear()
	for peer_id: int in _ready_peers.keys():
		if not present.has(peer_id):
			_ready_peers.erase(peer_id)
	ready_count = _ready_peers.size()


## Test botu sonuçta kendiliğinden "Tekrar oyna" der (bkz. HuntDirector).
func _bot_play_again() -> void:
	if not LaunchOptions.hunt_bot:
		return
	var ended := phase == DuelRules.Phase.FINISHED
	if ended and not _bot_ready_sent:
		_bot_ready_sent = true
		request_play_again()
	elif not ended:
		_bot_ready_sent = false


## PLACEHOLDER (TEST MODU): odayı açan cihazdaki oyuncuya kupa ve YP yazar.
func _grant_test_rewards(players: Array[Player]) -> void:
	for avatar in players:
		if not TestSave.applies_to(avatar.peer_id, multiplayer.get_unique_id()):
			continue
		var team := team_of(avatar)
		var against_bots := false
		for other in players:
			if team_of(other) != team and CompanionRules.is_companion(other.peer_id):
				against_bots = true
		var result := 0
		if winner != DuelRules.DRAW:
			result = 1 if winner == team else -1
		var save := TestSave.shared()
		var royal := bool(save.season_state().get("royal", false))
		local_trophy_delta = TrophyRules.duel_delta(result, against_bots)
		local_pass_points = SeasonRules.duel_points(result > 0, royal)
		local_reward_shown = true
		save.add_duel_result(local_trophy_delta, local_pass_points)
		# Görevler: oynanan düello, galibiyet ve takımın yere serdiği rakip sayısı.
		save.add_quest_events(QuestService.duel_events(result > 0, score_of(team)))
		print("[duel] test kaydı: kupa %+d, YP +%d" % [local_trophy_delta, local_pass_points])
