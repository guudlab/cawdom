class_name NetMetrics
extends Node
## Ağ doğrulama ölçümleri. Yerel oyuncunun tahmininin sunucu tarafından ne
## kadar düzeltildiğini izler ve istenirse `METRIC` satırları olarak yazdırır.
## Bu satırları tools/net_check.py okur.

@export var roster: PlayerRoster
@export var combat_server: CombatServer
@export var hunt: HuntDirector
@export var rewards: RewardService
@export var revives: ReviveServer

## Sunucunun yerel tahmini düzelttiği kare sayısı ve en büyük düzeltme (metre).
var correction_count: int = 0
var max_correction: float = 0.0
## Henüz sayılmamış düzeltmeler: {tick, excess, line}. Yere düşme ve yeniden
## doğma haberi (can, spawn_serial) konumdan sonra gelebilir; düzeltmeden
## hemen sonra böyle bir haber gelirse düzeltme beklenen sayılır.
var _pending_corrections: Array[Dictionary] = []
## Bundan büyük düzeltmeler ayrıntısıyla yazdırılır (metre).
const BIG_CORRECTION: float = 0.3
## netfox saat eşitlemesinin saati sıfırladığı (panic) sayı.
var panic_count: int = 0
## İstemci sürecinin durakladığı (kare gelmediği) sayı. Süreç bir süre
## çalışamazsa (yoğun işlemci, model yükleme, arka plan) netfox saati ileri
## atlatır ve geride kalan tahmin sunucu durumuna oturur; bu bir tahmin
## hatası değil, duraklamanın sonucudur.
var stall_count: int = 0

var _last_position: Vector3
var _last_tick: int = -1
## Bir önceki tick döngüsünün sonundaki tick (duraklama ölçümü için).
var _loop_tick: int = -1
var _has_last: bool = false
var _was_downed: bool = false
var _spawn_serial: int = -1
var _duel_phase: int = -1
var _down_change_tick: int = -100000

const DOWN_SETTLE_TICKS: int = 15
## Düello ışınlaması sayılan sıçrama: en az bu kadar uzun ve doğuş noktasına
## bu kadar yakın (gecikme sırasında oyuncu doğuştan biraz yürümüş olabilir).
const TELEPORT_MIN_JUMP: float = 1.5
const TELEPORT_SPAWN_RADIUS: float = 3.0
const JOIN_SETTLE_TICKS: int = 30
## Bir karede bundan fazla tick geçtiyse süreç durakladı sayılır (0.5 sn).
const STALL_TICKS: int = 15


func _ready() -> void:
	NetworkTime.after_tick_loop.connect(_after_tick_loop)
	NetworkTimeSynchronizer.on_panic.connect(func(offset: float) -> void:
		panic_count += 1
		print("[metrics] saat sıfırlandı: fark %.0f ms" % (offset * 1000.0)))
	roster.avatar_released.connect(func(_id: int) -> void: _has_last = false)
	# Yeniden bağlanınca karakter sunucudaki yerine bir kez atlar (istemci o
	# ana kadar nerede olduğunu bilmez); bu da tahmin hatası sayılmaz.
	roster.avatar_assigned.connect(func(avatar: Player) -> void:
		if avatar.peer_id == multiplayer.get_unique_id():
			_down_change_tick = NetworkTime.tick + JOIN_SETTLE_TICKS - DOWN_SETTLE_TICKS)
	if LaunchOptions.metrics_at > 0.0:
		get_tree().create_timer(LaunchOptions.metrics_at).timeout.connect(print_metrics)


func _after_tick_loop() -> void:
	var tick := NetworkTime.tick
	if _loop_tick >= 0 and tick - _loop_tick > STALL_TICKS:
		stall_count += 1
		print("[metrics] süreç durakladı: %d tick (tick %d -> %d)" % [tick - _loop_tick, _loop_tick, tick])
		_down_change_tick = tick
	_loop_tick = tick
	var avatar := roster.local_avatar()
	if avatar == null:
		_has_last = false
		return
	# Yere düşme ve kalkma sunucunun kararıdır; istemci bunu bir gecikme kadar
	# geç öğrenir ve o arada tahminle yürüdüğü yol geri alınır. Bu beklenen bir
	# düzeltmedir, tahmin hatası sayılmaz.
	if avatar.is_downed() != _was_downed:
		_was_downed = avatar.is_downed()
		_down_change_tick = tick
	# Sunucu karakteri doğuş noktasına taşıdı (düelloda yeniden doğma, yeni maç):
	# beklenen bir sıçramadır.
	if avatar.spawn_serial != _spawn_serial:
		if _spawn_serial >= 0:
			_down_change_tick = tick
		_spawn_serial = avatar.spawn_serial
	# Yeni düello maçı başlarken herkes kendi tarafına ışınlanır. Sonradan katılan
	# istemci spawn_serial'i ışınlamadan önce görebilir, bu yüzden aşama
	# değişimi de beklenen sıçrama sayılır.
	var duel_phase := DuelDirector.current.phase if DuelDirector.is_on() else -1
	if duel_phase != _duel_phase:
		_duel_phase = duel_phase
		_down_change_tick = tick
	# Yerdeki karakter yürümez; konumunu yalnızca sunucu değiştirir (düelloda
	# yeniden doğma ışınlaması, can bilgisinden önce gelebilir).
	var settling := tick - _down_change_tick <= DOWN_SETTLE_TICKS or avatar.is_downed()
	_settle_corrections(tick)
	# Düelloda sunucu karakteri kendi doğuş noktasına ışınlar (maç başı, yeniden
	# doğma). Bunun haberi (spawn_serial, aşama) konumla aynı pakette gelmez,
	# kayıplı ağda konumdan sonra gelebilir. Doğuş noktasına doğru büyük sıçrama
	# beklenen ışınlamadır, tahmin hatası sayılmaz.
	if not settling and _has_last and _duel_teleport(avatar):
		_down_change_tick = tick
		settling = true
	if _has_last and tick > _last_tick and not settling:
		# Bir karede karakter en fazla (hız x geçen süre) kadar ilerleyebilir.
		# Fazlası, sunucunun tahmini düzelttiği (reconciliation) anlamına gelir.
		# Kaçınma sırasında izin verilen hız daha yüksektir.
		var top_speed := HeroCatalog.speed(avatar.hero)
		if tick - avatar.dodge_tick <= Balance.DODGE_TICKS + (tick - _last_tick):
			top_speed = Balance.DODGE_SPEED
		# Sıçrayış ve atılış: hareketin kendi hızı (bkz. SkillMotion).
		var skill := avatar.skill()
		if skill.moves() and tick - avatar.last_skill_tick <= skill.motion_ticks + (tick - _last_tick):
			top_speed = maxf(top_speed, skill.attack_range / (skill.motion_ticks * NetworkTime.ticktime))
		var allowed := top_speed * NetworkTime.ticktime * (tick - _last_tick)
		var moved := avatar.position.distance_to(_last_position)
		var excess := moved - allowed
		if excess > 0.01:
			var line := ""
			if excess > BIG_CORRECTION:
				# Teşhis: doğrulama aracı başarısız olunca bu satırları gösterir.
				line = "[metrics] büyük düzeltme %.3f m tick=%d önceki=%d (%.2f,%.2f)->(%.2f,%.2f) düştü=%s kaçınma=%d can=%d düşman=%d saat_farkı=%.0fms rtt=%.0fms panik=%d" % [
					excess, tick, _last_tick, _last_position.x, _last_position.z, avatar.position.x,
					avatar.position.z, avatar.is_downed(), avatar.dodge_tick, avatar.health,
					get_tree().get_nodes_in_group("enemies").size(),
					NetworkTimeSynchronizer.remote_offset * 1000.0, rtt_ms(), panic_count]
			_pending_corrections.append({"tick": tick, "excess": excess, "line": line})
	_last_position = avatar.position
	_last_tick = tick
	_has_last = true


## Bekleyen düzeltmeler: ardından yere düşme / doğma haberi geldiyse
## (`_down_change_tick` düzeltmenin hemen sonrasındaysa) atılır, yeterince
## beklendiyse sayılır.
func _settle_corrections(tick: int, flush: bool = false) -> void:
	var remaining: Array[Dictionary] = []
	for entry in _pending_corrections:
		var at: int = entry["tick"]
		if _down_change_tick >= at and _down_change_tick - at <= DOWN_SETTLE_TICKS:
			continue
		if flush or tick - at > DOWN_SETTLE_TICKS:
			correction_count += 1
			max_correction = maxf(max_correction, float(entry["excess"]))
			if str(entry["line"]) != "":
				print(entry["line"])
		else:
			remaining.append(entry)
	_pending_corrections = remaining


## Karakter bu karede kendi takımının doğuş noktalarından birinin yakınına
## sıçradı mı (düello)?
func _duel_teleport(avatar: Player) -> bool:
	if not DuelDirector.is_on():
		return false
	var flat := Vector2(avatar.position.x, avatar.position.z)
	var before := Vector2(_last_position.x, _last_position.z)
	if flat.distance_to(before) < TELEPORT_MIN_JUMP:
		return false
	var team := DuelDirector.team_of(avatar)
	for index in Session.MAX_PLAYERS / 2:
		var spawn := DuelRules.spawn_point(team, index)
		if flat.distance_to(Vector2(spawn.x, spawn.z)) <= TELEPORT_SPAWN_RADIUS:
			return true
	return false


func rtt_ms() -> float:
	return NetworkTimeSynchronizer.rtt * 1000.0


func print_metrics() -> void:
	var role := "server" if multiplayer.is_server() else "client"
	var id := multiplayer.get_unique_id()
	print("METRIC role=%s peer=%d tick=%d" % [role, id, NetworkTime.tick])
	var peer_ids := roster.avatars.keys()
	peer_ids.sort()
	for peer_id: int in peer_ids:
		var p := roster.avatars[peer_id].position
		print("METRIC role=%s peer=%d avatar=%d x=%.4f z=%.4f" % [role, id, peer_id, p.x, p.z])
	for peer_id: int in peer_ids:
		print("METRIC role=%s peer=%d player=%d health=%d" % [
			role, id, peer_id, roster.avatars[peer_id].health])
	var active_enemies := 0
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var dummy := node as TrainingDummy
		if dummy != null and dummy.active:
			print("METRIC role=%s peer=%d dummy=%s health=%d" % [role, id, dummy.name, dummy.health])
		elif node is AiEnemy and (node as Enemy).is_targetable():
			active_enemies += 1
	print("METRIC role=%s peer=%d hunt_phase=%s wave=%d active_enemies=%d" % [
		role, id, HuntRules.Phase.keys()[hunt.phase], hunt.wave, active_enemies])
	# Savaş Lütufları: yuva başına seçilen lütuflar (sunucu ve istemci aynı görmeli).
	var boon_server := BoonServer.current
	if boon_server != null:
		for avatar: Player in roster.slots:
			if avatar.peer_id != 0:
				# Kapışmada 10 yuva var, lütuf listesi 4 yuvalık (av): dışarıdakiler "-".
				var owned := boon_server.slot_boons[avatar.slot] if avatar.slot < boon_server.slot_boons.size() else ""
				print("METRIC role=%s peer=%d boon_slot=%d boons=%s" % [
					role, id, avatar.slot, owned if owned != "" else "-"])
		if multiplayer.is_server():
			print("METRIC role=server peer=1 boon_rounds=%d boon_picks=%d boon_auto=%d boon_rerolls=%d boon_triggers=%d boon_evolutions=%d boon_deals=%d boon_deals_taken=%d" % [
				boon_server.rounds_opened, boon_server.picks_made, boon_server.auto_picks,
				boon_server.rerolls_used, combat_server.boon_triggers, boon_server.evolutions_made,
				boon_server.deals_offered, boon_server.deals_taken])
	# Kahraman pasifleri ve Çatlama kombosu (bkz. CombatServer.passive_triggers).
	if multiplayer.is_server() and combat_server != null:
		print("METRIC role=server peer=1 passive_steadfast=%d passive_keen_eye=%d passive_ember_chain=%d shatters=%d" % [
			int(combat_server.passive_triggers.get(HeroCatalog.PASSIVE_STEADFAST, 0)),
			int(combat_server.passive_triggers.get(HeroCatalog.PASSIVE_KEEN_EYE, 0)),
			int(combat_server.passive_triggers.get(HeroCatalog.PASSIVE_EMBER_CHAIN, 0)),
			combat_server.shatters])
	# Hızlı ifadeler ve Karga Yoldaş'ın topladığı altın.
	if EmoteServer.current != null:
		print("METRIC role=%s peer=%d emotes_seen=%d pickups_seen=%d" % [
			role, id, EmoteServer.current.emotes_seen,
			CoinDrops.current.pickups_seen if CoinDrops.current != null else 0])
		if multiplayer.is_server():
			print("METRIC role=server peer=1 emotes_sent=%d emotes_limited=%d coins_dropped=%d coins_collected=%d" % [
				EmoteServer.current.emotes_sent, EmoteServer.current.emotes_limited,
				CoinDrops.current.coins_dropped, CoinDrops.current.coins_collected])
	# Bölüm kuralı (yuva, totem, fener): eşitlenen durum herkeste aynı olmalı.
	var rules := ChapterRuleDirector.current
	if rules != null and rules.is_on():
		print("METRIC role=%s peer=%d rule=%s rule_state=%s" % [role, id, rules.rule_type(), rules.state_text()])
		if multiplayer.is_server():
			print("METRIC role=server peer=1 rule_done=%d" % rules.done_total)
	var duel := DuelDirector.current
	if duel != null and duel.enabled:
		print("METRIC role=%s peer=%d duel_phase=%s score_0=%d score_1=%d winner=%d" % [
			role, id, DuelRules.Phase.keys()[duel.phase], duel.score_0, duel.score_1, duel.winner])
		if multiplayer.is_server():
			print("METRIC role=server peer=1 knockdowns=%d respawns=%d matches=%d pvp_hits=%d pvp_blocked=%d duel_ready=%d cover_cuts=%d" % [
				duel.knockdowns, duel.respawns, duel.matches_finished, combat_server.pvp_hits,
				combat_server.pvp_blocked, duel.ready_count, combat_server.cover_cuts])
	if multiplayer.is_server():
		print("METRIC role=server peer=1 hits=%d" % combat_server.hits_resolved)
		print("METRIC role=server peer=1 ready_count=%d companion_hits=%d" % [
			hunt.ready_count, combat_server.companion_hits])
		print("METRIC role=server peer=1 player_hits=%d strikes_dodged=%d enemy_strikes=%d skill_hits=%d waves_cleared=%d victories=%d defeats=%d" % [
			combat_server.player_hits, combat_server.strikes_dodged, combat_server.enemy_strikes, combat_server.skill_hits,
			hunt.waves_cleared, hunt.victories, hunt.defeats])
		print("METRIC role=server peer=1 sword_hits=%d bow_hits=%d staff_hits=%d burn_hits=%d chills=%d" % [
			int(combat_server.weapon_hits.get("sword", 0)), int(combat_server.weapon_hits.get("bow", 0)),
			int(combat_server.weapon_hits.get("staff", 0)), combat_server.burn_hits,
			combat_server.chills_applied])
		# Toygar ve Saksağan: balta, bıçaklar, inen sıçrayışlar ve pasifler.
		print("METRIC role=server peer=1 axe_hits=%d knife_hits=%d leaps_landed=%d passive_blood_rage=%d passive_first_blood=%d" % [
			int(combat_server.weapon_hits.get("axe", 0)), int(combat_server.weapon_hits.get("knives", 0)),
			combat_server.leaps_landed,
			int(combat_server.passive_triggers.get(HeroCatalog.PASSIVE_BLOOD_RAGE, 0)),
			int(combat_server.passive_triggers.get(HeroCatalog.PASSIVE_FIRST_BLOOD, 0))])
		print("METRIC role=server peer=1 grants_persisted=%d grants_failed=%d revives=%d" % [
			rewards.grants_persisted, rewards.grants_failed, revives.revives])
		print("METRIC role=server peer=1 stalls=%d" % stall_count)
	else:
		_settle_corrections(NetworkTime.tick, true)
		print("METRIC role=client peer=%d rtt_ms=%.1f corrections=%d max_correction=%.4f stalls=%d" % [
			id, rtt_ms(), correction_count, max_correction, stall_count
		])
