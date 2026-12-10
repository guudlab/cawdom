class_name ShowdownDirector
extends Node
## Kuzgun Kapışı yöneticisi: 10 kişilik tekli kapışmanın haritadaki işleri.
## Maçın durumunu (geri sayım, dövüş, sonuç) DuelDirector yürütür; bu düğüm
## her tick'te ondan çağrılır ve şunları yapar:
##
##  - Maç başında herkesi kenardaki halkaya dizer, sandıkları ve canavar
##    kamplarını kurar.
##  - Güvenli alanı daraltır; dışında kalan saniyede bir zehir hasarı alır.
##  - Yere düşeni eler (sırası yazılır), taşıdığı Güç Tüyü yere saçılır.
##  - Kırılan sandıktan ve ölen canavardan Güç Tüyü düşürür; değen alır.
##
## Yalnızca sunucu karar verir. Alan, tüyler, akış ve sıralar istemcilere
## eşitlenir; arayüz bunları okur.
##
## Rakipler yapay zekâdır (yuvaları negatif kimlikli, bkz. CompanionRules)
## ama hiçbir yerde öyle yazılmaz: gerçek oyuncu gibi ad, seviye ve kahraman
## taşırlar (bkz. RivalNames, PlayerRoster).

static var current: ShowdownDirector

@export var roster: PlayerRoster
@export var combat_server: CombatServer
@export var enemy_root: Node
@export var duel: DuelDirector
@export var hunt: HuntDirector

# --- Eşitlenen durum ---
## Güvenli alanın yarıçapı (metre; merkez haritanın ortası).
var zone_radius: float = 43.0
## Dövüşün başından beri geçen tick (alan buna göre daralır).
var fight_ticks: int = 0
## Ayaktaki oyuncu sayısı.
var alive: int = 0
## Yerdeki Güç Tüyleri: (x, adet, z, kimlik).
var feathers: PackedVector4Array = PackedVector4Array()
## Son düşürmeler, en yenisi sonda: "düşüren\tdüşen" (düşüren "Zehir" ya da "Canavar" olabilir).
var feed: PackedStringArray = PackedStringArray()
## Yuva başına sıra (0: hâlâ oyunda ya da yuva boş).
var ranks: PackedInt32Array = PackedInt32Array()
## Kazananın yuvası (yoksa -1).
var winner_slot: int = -1

# --- Yalnızca bu cihaz (odayı açan; arayüz okur) ---
var local_rank: int = 0
var local_trophy_delta: int = 0
var local_pass_points: int = 0
var local_reward_shown: bool = false

# --- Yalnızca sunucu ---
## Doğrulama testleri için sayaçlar.
var eliminations: int = 0
var crates_broken: int = 0
var feathers_taken: int = 0
var zone_hits: int = 0
var matches_finished: int = 0

const FEED_SIZE: int = 4
const ZONE_NAME: String = "Zehir"
const MONSTER_NAME: String = "Canavar"

var _crates: Array[ShowdownCrate] = []
## Kamptaki canavar -> kampın merkezi (yalnızca kampın yakınındakine saldırır).
var _camp_of: Dictionary = {}
var _feather_serial: int = 0
## Yuva -> seviye farkı (rakipler oyuncunun seviyesinin çevresinde).
var _level_offset: Dictionary = {}
var _rng := RandomNumberGenerator.new()


## Kuzgun Kapışı açık mı (bu süreçte bilinen eşitlenmiş duruma göre).
static func is_on() -> bool:
	return DuelDirector.current != null and DuelDirector.current.enabled and DuelDirector.current.showdown


## Maç başlamadan önce (bekleme, 3-2-1) herkes yerinde durur.
static func is_waiting() -> bool:
	if not is_on():
		return false
	var phase := DuelDirector.current.phase
	return phase == DuelRules.Phase.WAITING or phase == DuelRules.Phase.COUNTDOWN


## Rakibin seviyesi: odadaki en yüksek gerçek oyuncu seviyesinin çevresinde.
static func companion_level(slot: int, top: int) -> int:
	if current == null or not is_on():
		return top
	return clampi(top + int(current._level_offset.get(slot, 0)), 1, ProgressionRules.max_level())


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	var spots := ShowdownRules.crate_spots()
	for child in enemy_root.get_children():
		if child is ShowdownCrate:
			var crate := child as ShowdownCrate
			# Yeri sabittir: sunucu ve istemci aynı listeden kurar.
			if _crates.size() < spots.size():
				crate.position = spots[_crates.size()]
			_crates.append(crate)
	ranks.resize(Session.SLOTS)
	_rng.randomize()
	combat_server.enemy_killed.connect(_on_enemy_killed)
	NetworkEvents.on_server_start.connect(_on_server_start)


func _on_server_start() -> void:
	clear_map()
	feathers = PackedVector4Array()
	feed = PackedStringArray()
	ranks = PackedInt32Array()
	ranks.resize(Session.SLOTS)
	winner_slot = -1
	alive = 0
	fight_ticks = 0
	zone_radius = ShowdownRules.zone_radius(0)
	eliminations = 0
	crates_broken = 0
	feathers_taken = 0
	zone_hits = 0
	matches_finished = 0
	local_reward_shown = false
	local_rank = 0
	# Rakiplerin seviyesi oyuncununkinin çevresinde (bkz. ProgressService).
	for slot in Session.SLOTS:
		_level_offset[slot] = _rng.randi_range(-3, 1)


## Sunucu: sandıkları ve kamp canavarlarını kaldırır.
func clear_map() -> void:
	if not multiplayer.is_server():
		return
	for crate in _crates:
		crate.remove()
	for enemy: AiEnemy in _camp_of.keys():
		if is_instance_valid(enemy):
			enemy.despawn()
	_camp_of.clear()


## Sunucu (DuelDirector'dan): yeni maç. Herkes halkaya dizilir, canı dolar,
## tüyleri sıfırlanır; sandıklar ve canavarlar yerine konur.
func start_match(players: Array[Player], tick: int) -> void:
	combat_server.clear()
	clear_map()
	feathers = PackedVector4Array()
	feed = PackedStringArray()
	ranks = PackedInt32Array()
	ranks.resize(Session.SLOTS)
	winner_slot = -1
	fight_ticks = 0
	zone_radius = ShowdownRules.zone_radius(0)
	local_reward_shown = false
	local_rank = 0
	var ordered := players.duplicate()
	ordered.sort_custom(func(a: Player, b: Player) -> bool: return a.slot < b.slot)
	# Oyuncu her maçta halkanın başka bir yerinden başlar.
	var shift := _rng.randi_range(0, ShowdownRules.player_count() - 1)
	for i in ordered.size():
		var avatar: Player = ordered[i]
		avatar.power_feathers = 0
		avatar.last_hit_by = 0
		avatar.spawn_point = ArenaMap.resolve(ShowdownRules.spawn_point(i + shift), Balance.PLAYER_RADIUS)
		avatar.restore()
		avatar.spawn_guard_until_tick = tick + ShowdownRules.countdown_ticks() + ShowdownRules.spawn_shield_ticks()
	alive = ordered.size()
	var spots := ShowdownRules.crate_spots()
	for i in mini(_crates.size(), spots.size()):
		_crates[i].place(spots[i])
	_spawn_camps()
	print("[showdown] yeni maç: %d oyuncu, %d sandık, %d canavar" % [ordered.size(),
		mini(_crates.size(), spots.size()), _camp_of.size()])


func _spawn_camps() -> void:
	if hunt == null:
		return
	var used: Dictionary = {}
	for camp in ShowdownRules.camps():
		var at: Vector3 = camp["at"]
		var kinds: Array[String] = camp["kinds"]
		for i in kinds.size():
			var pool := hunt.pool(kinds[i])
			var index: int = used.get(kinds[i], 0)
			if index >= pool.size():
				continue
			used[kinds[i]] = index + 1
			var enemy := pool[index]
			var offset := Vector3(cos(TAU * i / kinds.size()), 0.0, sin(TAU * i / kinds.size())) * 1.6
			enemy.spawn_at(at + offset, ShowdownRules.monster_health())
			_camp_of[enemy] = at


## Sunucu (DuelDirector'dan): dövüşün bir tick'i.
func server_tick(delta: float, players: Array[Player], tick: int) -> void:
	fight_ticks += 1
	zone_radius = ShowdownRules.zone_radius(fight_ticks)
	var standing: Array[Player] = []
	for avatar in players:
		if avatar.is_targetable():
			standing.append(avatar)
	# Zehirli alan: dışında kalan saniyede bir hasar alır.
	if ShowdownRules.zone_hurts_on(fight_ticks):
		var damage := ShowdownRules.zone_damage(fight_ticks)
		for avatar in standing:
			if ShowdownRules.outside_zone(avatar.position, zone_radius):
				avatar.last_hit_by = Player.LAST_HIT_ZONE
				avatar.take_damage(damage, true)
				zone_hits += 1
	_tick_camps(delta, tick, standing)
	_tick_feathers(standing)
	_check_eliminations(players)


## Kamp canavarları yalnızca kamplarının yakınındaki oyuncuya saldırır; uzaktaki
## oyuncunun peşinden haritayı dolaşmazlar.
func _tick_camps(delta: float, tick: int, standing: Array[Player]) -> void:
	var reach := ShowdownRules.monster_aggro_radius()
	for enemy: AiEnemy in _camp_of.keys():
		if not enemy.is_targetable():
			continue
		var home: Vector3 = _camp_of[enemy]
		var targets: Array[Vector3] = []
		for avatar in standing:
			if Vector2(avatar.position.x - home.x, avatar.position.z - home.z).length() <= reach:
				targets.append(avatar.position)
		if targets.is_empty() and enemy.position.distance_to(home) > 1.5:
			# Kimse yoksa kampına döner.
			enemy.server_tick(delta, tick, targets)
			enemy.position = enemy.position.move_toward(Vector3(home.x, enemy.position.y, home.z), delta * 2.5)
			continue
		enemy.server_tick(delta, tick, targets)


func _tick_feathers(standing: Array[Player]) -> void:
	if feathers.is_empty():
		return
	var list := feathers
	var changed := false
	for avatar in standing:
		var i := ShowdownRules.touched_feather(list, avatar.position)
		if i < 0:
			continue
		# Tüy en yüksek sayıdayken de yerden alınır; yalnızca sayı ve güç artmaz.
		feathers_taken += avatar.add_feathers(int(list[i].y))
		list.remove_at(i)
		changed = true
	if changed:
		feathers = list


## Yere düşen oyuncu elenir: sırası yazılır, tüyleri saçılır, akışa düşer.
func _check_eliminations(players: Array[Player]) -> void:
	var standing := 0
	for avatar in players:
		if avatar.is_targetable():
			standing += 1
	for avatar in players:
		if avatar.is_targetable() or avatar.slot >= ranks.size() or ranks[avatar.slot] != 0:
			continue
		var list := ranks
		list[avatar.slot] = ShowdownRules.rank_on_elimination(standing)
		ranks = list
		eliminations += 1
		drop_feathers(avatar.position, ShowdownRules.death_drop(avatar.power_feathers))
		avatar.power_feathers = 0
		_add_feed(_killer_name(avatar), avatar.shown_name())
		print("[showdown] elendi: %s (%d.) düşüren=%s, ayakta %d" % [avatar.shown_name(),
			list[avatar.slot], _killer_name(avatar), standing])
	alive = standing


func _killer_name(victim: Player) -> String:
	if victim.last_hit_by == Player.LAST_HIT_ZONE:
		return ZONE_NAME
	var killer := roster.avatars.get(victim.last_hit_by) as Player
	if killer == null or killer == victim:
		return MONSTER_NAME
	return killer.shown_name()


func _add_feed(killer: String, victim: String) -> void:
	var list := feed
	list.append("%s\t%s" % [killer, victim])
	while list.size() > FEED_SIZE:
		list.remove_at(0)
	feed = list


## Sunucu: `at` çevresine `count` tüy bırakır (birden çoksa küçük bir halkada).
func drop_feathers(at: Vector3, count: int) -> void:
	var list := feathers
	# Çok tüy tek tek yere saçılır ama en fazla 5 küme olur (her küme birkaç tüy).
	var piles := clampi(count, 1, 5)
	var per := ceili(float(count) / float(piles))
	var left := count
	for i in piles:
		var amount := mini(per, left)
		if amount <= 0:
			break
		left -= amount
		var spread := Vector3.ZERO if piles == 1 \
				else Vector3(cos(TAU * i / piles), 0.0, sin(TAU * i / piles)) * 1.3
		var point := ArenaMap.resolve(at + spread, 0.4)
		_feather_serial += 1
		list.append(Vector4(point.x, float(amount), point.z, float(_feather_serial)))
	feathers = list


func _on_enemy_killed(_attacker: int, _boss: bool, at: Vector3) -> void:
	if not multiplayer.is_server() or not is_on() or not DuelDirector.is_fighting():
		return
	if _is_crate_at(at):
		crates_broken += 1
	drop_feathers(at, 1)


func _is_crate_at(at: Vector3) -> bool:
	for crate in _crates:
		if crate.position.distance_to(at) < 0.1:
			return true
	return false


## Sunucu (DuelDirector'dan): maç bitti. Ayakta kalanlar sıralanır (tek kalan
## 1. olur; bu cihazın oyuncusu elendiyse maç onun için biter, kalanlar o anki
## sıraya göre yazılmaz). Ödül (test modu) bu cihazın oyuncusuna yazılır.
func finish(players: Array[Player]) -> void:
	matches_finished += 1
	# Bitiren düşüş bu tick'te olduysa önce o yazılır.
	_check_eliminations(players)
	var standing: Array[Player] = []
	for avatar in players:
		if avatar.is_targetable():
			standing.append(avatar)
	if standing.size() == 1:
		var list := ranks
		list[standing[0].slot] = 1
		ranks = list
		winner_slot = standing[0].slot
	clear_map()
	for avatar in players:
		if avatar.peer_id <= 0 or avatar.peer_id != multiplayer.get_unique_id():
			continue
		var rank := ranks[avatar.slot] if avatar.slot < ranks.size() and ranks[avatar.slot] > 0 else 1
		local_rank = rank
		local_trophy_delta = ShowdownRules.trophies(rank)
		local_pass_points = ShowdownRules.pass_points(rank)
		if TestSave.applies_to(avatar.peer_id, multiplayer.get_unique_id()):
			# PLACEHOLDER (TEST MODU): kupa ve Sezon Yolu puanı cihazda tutulur.
			var save := TestSave.shared()
			local_pass_points = SeasonRules.showdown_points(rank, bool(save.season_state().get("royal", false)))
			local_reward_shown = true
			save.add_duel_result(local_trophy_delta, local_pass_points)
		print("[showdown] maç bitti: %s %d. oldu, kupa %+d, YP +%d" % [avatar.shown_name(), rank,
			local_trophy_delta, local_pass_points])
	if local_rank == 0:
		print("[showdown] maç bitti: kazanan yuva %d" % winner_slot)


## Arayüz: yuvanın sırası (0: hâlâ oyunda).
func rank_of(slot: int) -> int:
	return ranks[slot] if slot >= 0 and slot < ranks.size() else 0


## Arayüz: son düşürmeler [[düşüren, düşen], ...], en yenisi sonda.
func feed_rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	for line in feed:
		rows.append(line.split("\t"))
	return rows
