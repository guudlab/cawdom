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
## Yalnızca sunucu, kule: bir kat geçildi. Rekor her katta kaydedilir; koşu
## yarıda bırakılsa (oyundan çıkma, uygulama kapanması) ilerleme kaybolmaz.
signal tower_floor_cleared(floor_number: int, players: Array[Player])

## Sahnedeki av yöneticisi (arayüz okur).
static var current: HuntDirector


## Av başlangıcının geri sayımı `tick` anında sürüyor mu? Sürerken oyuncular
## yürüyemez, kaçamaz, saldıramaz (bkz. Player._rollback_tick). Sunucuda ve
## istemcinin tahmininde aynı eşitlenmiş `start_tick`e bakılır.
static func is_counting(tick: int) -> bool:
	return current != null and not LaunchOptions.training and not DuelDirector.is_on() \
			and not RoomGate.is_gathering() and tick < current.start_tick

@export var roster: PlayerRoster
@export var combat_server: CombatServer
@export var enemy_root: Node
## Savaş Lütufları: dalga arasında kart seçimi (yalnızca av).
@export var boons: BoonServer

# --- Eşitlenen durum ---
var phase: int = HuntRules.Phase.WAITING
var wave: int = 0
## Av bossu yenilerek bittiyse bir sonraki bölümün sırası (yoksa -1). Sonuç
## ekranındaki "Sonraki bölüm" düğmesi buna bakar.
var next_chapter: int = -1
## Sonuç ekranında "Tekrar oyna" diyen oyuncu sayısı.
var ready_count: int = 0
## Hazır olmayanlar beklenirken yeni avın en geç başlayacağı tick.
var restart_deadline_tick: int = 0
## Yeni avın 3-2-1 geri sayımının bittiği tick ("Başla!"). Bundan önceki
## tick'lerde oyuncular yerinde bekler ve ilk dalga doğmaz (bkz. is_counting).
## Sunucu av sıfırlanırken yazar; istemcide arayüz sayımı buna göre gösterir.
var start_tick: int = 0
## Eğitim Avı: ilk dalga, oyuncu öğreticide yürümeyi, saldırmayı ve yeteneği
## öğrenene kadar doğmaz (Kaan 2026-12-10). İstemcinin TutorialCoach'u
## request_tutorial_start ile açar; test botunda hemen açıktır.
var _tutorial_open: bool = false
## Eğitim Avı öğretici aşaması (Kaan 2026-12-13): istemcinin TutorialCoach'u
## ilerletir. TARGET: oyuncunun önünde tek bir canavar doğar ve kıpırdamadan
## bekler (saldırı ve ulti ona öğretilir). STRIKE: canavar oyuncuya saldırır ama
## kırmızı uyarı alanı yarıdayken donar; oyuncu ATIL'a basınca vuruş iner.
enum TutorialStage { NONE, TARGET, STRIKE }
var _tutorial_stage: int = TutorialStage.NONE
var _tutorial_dodges: Dictionary = {}
## Öğretici sürerken canavarın canı bu oranın altına inmez: saldırı ve ulti
## onu öldürmesin (öğretici bitince bu taban kalkar ve oyuncu onu bitirir).
const TUTORIAL_ENEMY_FLOOR: float = 0.25
## Öğretici canavarı oyuncunun bu kadar önünde doğar (metre).
const TUTORIAL_ENEMY_DISTANCE: float = 4.5
## Uyarı alanı bu oranda dolunca, oyuncu atılana kadar donar.
const TUTORIAL_HOLD: float = 0.55
## Öğretici canavarının türü (Bölüm 1'in ilk dalgasındaki kovalayan).
const TUTORIAL_ENEMY_KIND: String = "chaser"
## Oynanan av bölümü (bkz. HuntChapters). Sunucu odayı açarken Session'dan alır.
## Bölüm değişince harita (engeller) da değişir; istemcide eşitleme tetikler.
var chapter: int = 0:
	set(value):
		chapter = value
		ArenaMap.use_hunt_layout(map_name())

## Avın zorluk kademesi (bkz. DifficultyRules; kulede hep Normal). Sunucu
## odayı açarken Session'dan alır; düşman canı, vuruşu, elitler ve ödül buna göre.
var tier: int = 0

## Karga Kulesi: bu oda kule koşusu mu (sonsuz kat, her kat bir dalga). Sunucu
## Session'dan alır (bkz. TowerRules).
var tower: bool = false:
	set(value):
		tower = value
		ArenaMap.use_hunt_layout(map_name())
## Kulede koşunun başladığı kat (1'den). Şu anki kat: `tower_start + wave`.
var tower_start: int = 1
## Kulede bu haftanın kuralları (arayüz gösterir; etkiyi sunucu uygular).
var tower_rules: PackedStringArray = PackedStringArray()
## Kulede son koşunun geçtiği en yüksek kat (sonuç ekranı için; 0: hiçbiri).
var last_floor: int = 0
## Günün Avı: bu oda günün boss puanı koşusu mu (bkz. DailyRules). Sunucu
## Session'dan alır. Tek dalga, tek boss; boss ölmez, verilen hasar puandır.
var daily: bool = false:
	set(value):
		daily = value
		ArenaMap.use_hunt_layout(map_name())
## Günün Avı: günün kuralı (TowerRules kuralı; arayüz gösterir).
var daily_rule: String = ""
## Günün Avı: takımın bu koşudaki puanı (bossa verilen toplam hasar).
var daily_score: int = 0
## Günün Avı: sürenin dolduğu tick (0: koşu başlamadı).
var daily_end_tick: int = 0
## Sunucu: Günün Avı'nın günü (tarih; koşu başlarken sabitlenir).
var daily_day: String = ""
## Sunucu: kule koşusu bir sonraki tick'te yarıda bırakılacak (bkz. end_tower_run).
var _retreat_requested: bool = false

## Sunucu: kulenin haftalık kurallarının etkisi (bkz. Player.boon). Kule
## dışında boş.
static var rule_effects: Dictionary = {}

## Yerdeki zehir bulutları (çürük mantar bırakır): her biri (x, bitiş tick'i, z).
## Sunucu hasarı verir; istemci yalnızca çizer (bkz. HazardMarker).
var clouds: PackedVector3Array = PackedVector3Array()
## Haritadaki güçlendirme küreleri: her biri (x, tür, z, bitiş tick'i). Sunucu
## verir ve alınca siler; istemci çizer (bkz. PickupMarker, PowerupRules).
var pickups: PackedVector4Array = PackedVector4Array()
## Alınan güçlendirme sayısı (sunucu; ağ testleri için).
var pickups_taken: int = 0
var _drop_serial: int = 0
## Hayattaki elitler ve son konumları: ölünce yerlerine küre düşer.
var _elites: Dictionary = {}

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
## Bu dalgada boss doğdu mu (boss yenilince kalan düşmanlar dağılır).
var _boss_spawned: bool = false
## "Sonraki bölüm" istendi (tick içinde işlenir).
var _next_requested: bool = false
## Oyuncu cihazı (yalnızca `--hunt-bot` testi): bu av sonunda hazır isteği gönderildi mi.
var _bot_ready_sent: bool = false
## Test botunun sonuç ekranında geçirdiği tick sayısı.
var _bot_ended_ticks: int = 0
## Test botu sonuç ekranında bu kadar bekleyip basar (en kısa gösterimden sonra).
const BOT_READY_DELAY_TICKS: int = Balance.HUNT_RESULTS_MIN_TICKS + 15
## Tür -> o türün havuzu (Array[AiEnemy]). Bosslar kendi türleriyle durur
## ("bramble_king", "fog_beast").
var _pools: Dictionary = {}
var _dummies: Array[TrainingDummy] = []


func _ready() -> void:
	current = self
	for child in enemy_root.get_children():
		# Hazine Kargası dalgaya sayılmaz (bkz. TreasureCrowServer).
		if child is TreasureCrowEnemy:
			continue
		if child is AiEnemy:
			(child as AiEnemy).struck.connect(_on_enemy_struck)
			(child as AiEnemy).damaged.connect(_on_enemy_damaged.bind(child))
		if child is AiEnemy:
			var enemy := child as AiEnemy
			if not _pools.has(enemy.kind()):
				_pools[enemy.kind()] = [] as Array[AiEnemy]
			(_pools[enemy.kind()] as Array[AiEnemy]).append(enemy)
		elif child is TrainingDummy:
			_dummies.append(child as TrainingDummy)
	for index in HuntChapters.count():
		for wave in HuntChapters.wave_count(index):
			for kind: String in HuntChapters.KINDS:
				assert(_pool(kind).size() >= HuntChapters.wave_amount(index, wave, kind),
					"Düşman havuzu tek oyunculu en büyük dalgaya yetmeli")
			assert(_pool(HuntChapters.boss_kind(index)).size() >= HuntChapters.wave_amount(index, wave, "boss"),
				"Bölümün boss havuzu eksik")
	NetworkTime.on_tick.connect(_on_tick)
	roster.peer_rebound.connect(_on_peer_rebound)
	roster.peer_admitting.connect(_on_peer_admitting)
	NetworkEvents.on_server_start.connect(_on_server_start)


## Kulede kat sınırı yoktur; dalga sayısı pratikte bitmez.
const TOWER_FLOORS: int = 9999


func wave_count() -> int:
	if daily:
		return 1
	return TOWER_FLOORS if tower else HuntChapters.wave_count(chapter)


## Kulede şu anki kat (1'den); kule dışında 0.
## Oynanan haritanın adı: kulede kulenin kendi haritası, avda bölümünki.
func map_name() -> String:
	return TowerRules.map_name() if tower else HuntChapters.map_name(chapter)


func floor_number() -> int:
	return tower_start + wave if tower else 0


## Şu anki dalgada boss var mı? (Arayüz için; `wave` eşitlenir.)
func is_boss_wave() -> bool:
	if daily:
		return true
	if tower:
		return TowerRules.is_boss_floor(floor_number())
	return HuntChapters.is_boss_wave(chapter, wave)


## Bossun geldiği bölüm (adı, portresi, sözleri). Kulede katın bölümü.
func boss_chapter() -> int:
	return TowerRules.block_chapter(floor_number()) if tower else chapter


func _boss_kind() -> String:
	return HuntChapters.boss_kind(boss_chapter())


## Dalganın düşmanları: tür -> sayı, "boss", "elite" (tek oyuncu için).
func _wave_amounts(index: int) -> Dictionary:
	if tower:
		return TowerRules.floor_wave(tower_start + index, rule_effects)
	if daily:
		return {"boss": 1, "elite": 0}
	var result: Dictionary = {}
	for kind: String in HuntChapters.KINDS + ["boss", "elite"]:
		result[kind] = HuntChapters.wave_amount(chapter, index, kind)
	return result


## Büyük haritada sıradaki dalga, oyuncular yerine varmayı mı bekliyor? Her
## süreç eşitlenen konumlardan kendisi hesaplar (arayüz, işaret ve test botu için).
func needs_advance() -> bool:
	if tower or daily or phase != HuntRules.Phase.INTERMISSION or HuntChapters.wave_gate(chapter, wave) <= 0.0:
		return false
	var positions: Array[Vector3] = []
	for avatar: Player in roster.avatars.values():
		if avatar.is_targetable():
			positions.append(avatar.position)
	return not positions.is_empty() and not HuntChapters.gate_reached(chapter, wave, positions)


## Sıradaki dalganın yeri ve oraya ne kadar yaklaşılması gerektiği.
func advance_point() -> Vector3:
	return HuntChapters.wave_anchor(chapter, wave)


func advance_radius() -> float:
	return HuntChapters.wave_gate(chapter, wave)


## Bölümün adı ve bossunun adı (arayüz için).
func chapter_name() -> String:
	if daily:
		return "Günün Avı"
	if HuntChapters.tutorial:
		return "Eğitim Avı"
	var text := HuntChapters.display_name(chapter)
	if not tower and tier > DifficultyRules.NORMAL:
		text += " · " + DifficultyRules.display_name(tier)
	return text


func boss_name() -> String:
	return HuntChapters.text(boss_chapter(), "boss_name", "Boss")


## Türün havuzu (Kuzgun Kapışı'nın canavar kampları da buradan alır).
func pool(kind: String) -> Array[AiEnemy]:
	return _pool(kind)


## Havuzdaki bütün düşmanlar.
func all_enemies() -> Array[AiEnemy]:
	return _ai_enemies()


func _pool(kind: String) -> Array[AiEnemy]:
	if _pools.has(kind):
		return _pools[kind]
	return [] as Array[AiEnemy]


func alive_enemy_count() -> int:
	var count := 0
	for enemy in _ai_enemies():
		if enemy.is_targetable():
			count += 1
	return count


## Bölüm kuralının dalgayı bekleten hedefleri (ör. uyanık yuva; bkz. ChapterRuleDirector).
func _rule_targets() -> int:
	return ChapterRuleDirector.current.extra_alive() if ChapterRuleDirector.current != null else 0


## Bölüm kuralı sıradaki dalgayı bekletiyor mu (Fener yak: boss, fenerler yanınca)?
func _rule_gate() -> bool:
	return ChapterRuleDirector.current == null or ChapterRuleDirector.current.gate_open(wave)


func _rule_lost() -> bool:
	return ChapterRuleDirector.current != null and ChapterRuleDirector.current.lost()


func _ai_enemies() -> Array[AiEnemy]:
	var all: Array[AiEnemy] = []
	for pool: Array[AiEnemy] in _pools.values():
		all.append_array(pool)
	return all


## Dalganın `index`. düşmanının doğuş noktası: arenanın üst yarısında, merkezden
## `distance` uzaklıkta bir yay.
static func spawn_point(index: int, count: int, distance: float = 8.0) -> Vector3:
	var t := 0.5 if count <= 1 else float(index) / float(count - 1)
	var angle := lerpf(-0.9, 0.9, t)
	return Vector3(sin(angle) * distance, 0.0, -cos(angle) * distance)


## İstemci: sonuç ekranında "Sonraki bölüm"e basıldı. Hazır sayılır ve yeni
## av (ya da oda) bir sonraki bölümle açılır. Karar sunucunundur: yalnızca bu
## av bossu yenilerek bittiyse geçerlidir.
func request_next_chapter() -> void:
	if multiplayer.is_server():
		_on_next_chapter_request(multiplayer.get_unique_id())
	else:
		_next_chapter.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _next_chapter() -> void:
	if multiplayer.is_server():
		_on_next_chapter_request(multiplayer.get_remote_sender_id())


func _on_next_chapter_request(peer_id: int) -> void:
	_next_requested = true
	_on_play_again_request(peer_id)


## İstemci: Eğitim Avı'nın öğretici adımları bitti, canavarlar gelebilir.
func request_tutorial_start() -> void:
	if multiplayer.is_server():
		_open_tutorial()
	else:
		_tutorial_start.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _tutorial_start() -> void:
	if multiplayer.is_server():
		_open_tutorial()


func _open_tutorial() -> void:
	_tutorial_open = true
	_tutorial_stage = TutorialStage.NONE
	# Öğretici canavarı normal canıyla dalgaya katılır.
	var enemy := tutorial_enemy()
	if enemy != null:
		enemy.windup_hold = -1
		enemy.min_health = 0


## İstemci: öğretici bir sonraki aşamaya geçti (bkz. TutorialStage).
func request_tutorial_stage(stage: int) -> void:
	if multiplayer.is_server():
		_set_tutorial_stage(stage)
	else:
		_tutorial_stage_rpc.rpc_id(1, stage)


@rpc("any_peer", "call_remote", "reliable")
func _tutorial_stage_rpc(stage: int) -> void:
	if multiplayer.is_server():
		_set_tutorial_stage(stage)


func _set_tutorial_stage(stage: int) -> void:
	if not waiting_for_tutorial() or stage <= _tutorial_stage:
		return
	_tutorial_stage = stage
	var avatars: Array = roster.avatars.values()
	if stage == TutorialStage.TARGET and tutorial_enemy() == null and not avatars.is_empty():
		var pool := _pool(TUTORIAL_ENEMY_KIND)
		if pool.is_empty():
			return
		var hero := avatars[0] as Player
		var ahead := Vector3(hero.facing.x, 0.0, hero.facing.z)
		ahead = ahead.normalized() if ahead.length_squared() > 0.01 else Vector3(0.0, 0.0, -1.0)
		var enemy: AiEnemy = pool.back()
		enemy.spawn_at(hero.position + ahead * TUTORIAL_ENEMY_DISTANCE, _chapter_health())
		enemy.min_health = maxi(1, ceili(float(enemy.max_health()) * TUTORIAL_ENEMY_FLOOR))
		enemy.facing = -ahead
		print("[hunt] eğitim: hedef canavar doğdu")
	elif stage == TutorialStage.STRIKE:
		_tutorial_dodges.clear()
		for avatar: Player in avatars:
			_tutorial_dodges[avatar] = avatar.dodge_tick


## Eğitim Avı'nın öğretici canavarı (yoksa null). İstemcide de çalışır.
func tutorial_enemy() -> AiEnemy:
	if not HuntChapters.tutorial or not waiting_for_tutorial() and not _tutorial_open:
		return null
	var pool := _pool(TUTORIAL_ENEMY_KIND)
	if pool.is_empty():
		return null
	var enemy: AiEnemy = pool.back()
	return enemy if enemy.is_targetable() else null


## Sunucu: dalga öncesi öğretici canavarını yürütür. Hedef aşamasında kıpırdamaz;
## saldırı aşamasında uyarı alanı yarıda donar, oyuncu atılınca vuruş iner.
func _tick_tutorial_enemy(delta: float, tick: int, alive: Array[Player], targets: Array[Vector3]) -> void:
	var enemy := tutorial_enemy()
	if enemy == null:
		return
	var goals: Array[Vector3] = []
	enemy.windup_hold = -1
	if _tutorial_stage >= TutorialStage.STRIKE:
		goals = targets
		var dodged := false
		for avatar in alive:
			if avatar.dodge_tick != int(_tutorial_dodges.get(avatar, avatar.dodge_tick)):
				dodged = true
		if not dodged:
			enemy.windup_hold = int(float(enemy.stats().windup_ticks) * TUTORIAL_HOLD)
	enemy.server_tick(delta, tick, goals)


## Eğitim Avı ilk dalgayı öğreticiyi bekliyor mu (arayüz için)?
func waiting_for_tutorial() -> bool:
	return HuntChapters.tutorial and not _tutorial_open and phase == HuntRules.Phase.INTERMISSION and wave == 0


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
## Katılan oyuncuya bölümü (dolayısıyla haritanın duvarlarını) hemen ve
## güvenilir biçimde bildirir; yuva bildiriminden önce varır. Eşitleme bölümü
## yalnızca tam durumlarda gönderdiği için istemci bazen birkaç saniye orman
## haritasıyla (duvarsız) yürüyüp sunucuyla ayrışıyordu (bölüm 6'da batı
## duvarından geçip 2-3 m düzeltme).
func _on_peer_admitting(peer_id: int) -> void:
	_client_chapter.rpc_id(peer_id, chapter)


@rpc("authority", "call_remote", "reliable")
func _client_chapter(value: int) -> void:
	chapter = value


func _on_peer_rebound(old_peer_id: int, new_peer_id: int) -> void:
	if _ready_peers.erase(old_peer_id):
		_ready_peers[new_peer_id] = true


func _on_play_again_request(peer_id: int) -> void:
	if not _ready_requests.has(peer_id):
		_ready_requests.append(peer_id)


## Test botu sonuç ekranında kendiliğinden "Tekrar oyna" der; böylece hazır
## akışı av doğrulamasında (tools/hunt_check.py) uçtan uca denenir. Gerçek bir
## oyuncu gibi biraz bekler: sonuç ekranının en kısa süresi dolduktan sonra
## basmak, hazır olunduğu tick'te yeni avın başladığı yolu da dener.
func _bot_play_again() -> void:
	if not LaunchOptions.hunt_bot:
		return
	var ended := phase == HuntRules.Phase.VICTORY or phase == HuntRules.Phase.DEFEAT
	if not ended:
		_bot_ready_sent = false
		_bot_ended_ticks = 0
		return
	_bot_ended_ticks += 1
	if not _bot_ready_sent and _bot_ended_ticks > BOT_READY_DELAY_TICKS:
		_bot_ready_sent = true
		# Sonraki bölüm açıldıysa bot oraya geçer (düğmenin uçtan uca denemesi).
		if next_chapter >= 0:
			request_next_chapter()
		else:
			request_play_again()


func _on_server_start() -> void:
	_apply_mode()
	last_floor = 0
	phase = HuntRules.Phase.WAITING
	wave = 0
	_phase_ticks = 0
	waves_cleared = 0
	_test_down_done = false
	_ready_peers.clear()
	_ready_requests.clear()
	_next_requested = false
	next_chapter = -1
	_boss_spawned = false
	ready_count = 0
	victories = 0
	defeats = 0
	for enemy in _ai_enemies():
		enemy.despawn()
	for dummy in _dummies:
		dummy.active = LaunchOptions.training
		dummy.health = dummy.max_health()
	if not Session.duel:
		print("[hunt] %s" % ("eğitim modu: kuklalar etkin, av kapalı" if LaunchOptions.training
				else _mode_text()))


## Sunucu: av mı kule mi, hangi bölüm ya da kattan (Session'dan). Yeni av ya da
## koşu başlarken çağrılır.
func _apply_mode() -> void:
	tower = Session.tower and not Session.duel
	daily = Session.daily and not Session.duel and not tower
	daily_score = 0
	daily_end_tick = 0
	if daily:
		daily_day = LootRules.today_utc()
		daily_rule = DailyRules.rule_id(daily_day)
		tower_start = 1
		tower_rules = PackedStringArray()
		rule_effects = TowerRules.effects([daily_rule] if daily_rule != "" else [])
		chapter = DailyRules.boss_chapter(daily_day)
	elif tower:
		tower_start = maxi(Session.tower_start, 1)
		var week := QuestRules.week_of(LootRules.today_utc())
		var ids := TowerRules.weekly_rule_ids(week)
		tower_rules = PackedStringArray(ids)
		rule_effects = TowerRules.effects(ids)
		chapter = TowerRules.map_chapter()
	else:
		tower_start = 1
		tower_rules = PackedStringArray()
		rule_effects = {}
		chapter = HuntChapters.clamp_index(Session.chapter)
	# Eğitim Avı: ilk açılışta Bölüm 1'in kısa sürümü (hep tek kişilik, cihazda).
	HuntChapters.tutorial = Session.tutorial and not tower and not daily and not Session.duel and chapter == 0
	if not daily:
		daily_rule = ""
	tier = DifficultyRules.NORMAL if tower or daily else DifficultyRules.clamp_tier(Session.tier)
	# Bölüm değiştiyse ("Sonraki bölüm") herkese hemen ve güvenilir bildir.
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server() and not multiplayer.get_peers().is_empty():
		_client_chapter.rpc(chapter)


func _mode_text() -> String:
	if daily:
		return "günün avı: %s, boss %s (bölüm %d), kural %s, lütuflar %s" % [daily_day,
				_boss_kind(), chapter + 1, daily_rule, BoonRules.encode(DailyRules.boons(daily_day))]
	if tower:
		return "kule modu: kat %d'den, kurallar %s" % [tower_start, ",".join(tower_rules)]
	if HuntChapters.tutorial:
		return "eğitim avı: bölüm 1'in kısa sürümü (%d dalga)" % wave_count()
	return "av modu, bölüm %d: %s, kademe %s" % [chapter + 1, HuntChapters.display_name(chapter), DifficultyRules.display_name(tier)]


func _on_tick(delta: float, tick: int) -> void:
	# Eğitim ve düello modunda av çalışmaz.
	if LaunchOptions.training or DuelDirector.is_on():
		return
	# Bekleme odası: oda sahibi başlatana kadar oyun durur.
	if RoomGate.is_gathering():
		return
	# Geçiş perdesi açıkken (ilk açılış, bu cihaz kurdu) geri sayım bekler.
	if Session.curtain_up and Session.host_plays and multiplayer.is_server() and start_tick > tick:
		start_tick = tick + 1 + Balance.HUNT_COUNTDOWN_TICKS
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

	if _retreat_requested:
		_retreat_requested = false
		if tower and (phase == HuntRules.Phase.FIGHT or phase == HuntRules.Phase.INTERMISSION):
			_retreat(players, tick)
			return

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
			var goals := ChapterRuleDirector.current.targets_for(enemy, targets) \
					if ChapterRuleDirector.current != null else targets
			enemy.server_tick(delta, tick, goals, other_positions, other_radii)
		if daily:
			_tick_daily(tick)
		_end_boss_wave_if_boss_down()
		_tick_clouds(tick, alive)
		_tick_elite_drops(tick)
	elif not clouds.is_empty():
		clouds = PackedVector3Array()
	if waiting_for_tutorial():
		_tick_tutorial_enemy(delta, tick, alive, targets)
	if phase == HuntRules.Phase.FIGHT or phase == HuntRules.Phase.INTERMISSION:
		_tick_heal_zones(tick, alive)
		_tick_pickups(tick, alive)
		if ChapterRuleDirector.current != null:
			ChapterRuleDirector.current.server_tick(tick, players.size(), alive, phase == HuntRules.Phase.FIGHT)
	elif not pickups.is_empty():
		pickups = PackedVector4Array()
		_elites.clear()

	_update_ready(players)
	# Günün Avı kendiliğinden yeniden başlamaz: her deneme bir hak ister, yeni
	# koşu ancak herkes "Tekrar dene" deyince başlar (oda da öyle döner).
	if daily and (phase == HuntRules.Phase.VICTORY or phase == HuntRules.Phase.DEFEAT) \
			and ready_count < players.size():
		_phase_ticks = mini(_phase_ticks, Balance.HUNT_RESTART_DELAY_TICKS - 2)
	# Lütuf seçimi: istekleri işler; herkes seçene kadar sıradaki dalga başlamaz.
	var picked := true
	if boons != null:
		boons.server_tick(tick)
		picked = boons.wave_may_start(tick)
	var before := phase
	var result := HuntRules.step(
		# Bölüm kuralı kaybedildiyse (totem yıkıldı) av, herkes düşmüş gibi biter.
		phase, wave, _phase_ticks, players.size(), 0 if _rule_lost() else alive.size(),
		alive_enemy_count() + _rule_targets(),
		# Eğitim Avı zaferden sonra yeniden başlamaz: oyuncu "Devam" der.
		wave_count(), not LaunchOptions.hunt_once and not HuntChapters.tutorial, ready_count,
		(tower or daily or HuntChapters.gate_reached(chapter, wave, targets)) and picked
				and tick >= start_tick and (_tutorial_open or not HuntChapters.tutorial) and _rule_gate())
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
		players[0].take_damage(players[0].health, true)
		print("[hunt] test: oyuncu %d yere düşürüldü (tick %d)" % [players[0].peer_id, tick])

	# Yalnızca test (`--tower-fall=N`): kulede N. kat başlayınca herkes yere
	# düşer; koşu bir sonraki tick'te yenilgiyle biter (rekor ve kayıt testi).
	if tower and LaunchOptions.tower_fall > 0 and phase == HuntRules.Phase.FIGHT \
			and _phase_ticks == 1 and floor_number() == LaunchOptions.tower_fall:
		for avatar in players:
			if avatar.is_targetable():
				avatar.take_damage(avatar.health, true)
		print("[tower] test: kat %d başında herkes yere düşürüldü" % floor_number())
	# Yalnızca test (`--tower-quit=N`): kulede N. kat başlayınca oyuncu koşuyu
	# yarıda bırakır (rekor her katta yazılır, ödül yine verilir).
	if tower and LaunchOptions.tower_quit > 0 and phase == HuntRules.Phase.FIGHT \
			and _phase_ticks == 1 and floor_number() == LaunchOptions.tower_quit:
		end_tower_run()
		print("[tower] test: kat %d başında koşu yarıda bırakıldı" % floor_number())

	if result["wave_cleared"]:
		waves_cleared += 1
		# Dalga arası nefes: yerdekiler kalkar, ayaktakiler biraz iyileşir.
		for avatar in players:
			if avatar.is_downed():
				avatar.revive()
			else:
				# Dayanıklılık: dalga arasında iki kat iyileşme. Taze Nefes lütfu ekler.
				avatar.heal(Balance.HUNT_WAVE_CLEAR_HEAL * (2 if avatar.has_perk("dayaniklilik") else 1)
						+ int(avatar.boon("wave_heal")))
		if tower:
			var cleared_floor := tower_start + wave - (0 if result["victory"] else 1)
			last_floor = maxi(last_floor, cleared_floor)
			print("[tower] kat %d geçildi" % cleared_floor)
			tower_floor_cleared.emit(cleared_floor, players)
		# Savaş Lütufları: son dalga değilse herkes bir kart seçer.
		if boons != null and not result["victory"]:
			boons.open_round(players, waves_cleared_this_hunt(), tick)
	if result["victory"]:
		victories += 1
		# Av kimliği ödülün tek seferlik verilmesini sağlar (bkz. RewardService).
		hunt_ended.emit(_new_hunt_id(), players, true, wave_count(), has_boss())
	if result["defeat"]:
		defeats += 1
		if tower:
			# Kule yenilgiyle biter: geçilen en yüksek kat rekor olur, sonraki
			# koşu geçilen son boss katının üstünden başlar.
			last_floor = tower_start + wave - 1
			Session.tower_start = maxi(Session.tower_start, TowerRules.start_floor(last_floor))
			print("[tower] koşu bitti: kat %d'e ulaşıldı (%d kat geçildi), sonraki başlangıç %d"
					% [last_floor, wave, Session.tower_start])
		hunt_ended.emit(_new_hunt_id(), players, false, wave, false)
	if result["victory"] or result["defeat"]:
		restart_deadline_tick = tick + Balance.HUNT_RESTART_DELAY_TICKS
		_next_requested = false
		next_chapter = chapter + 1 if result["victory"] and has_boss() and not HuntChapters.tutorial \
				and chapter + 1 < HuntChapters.count() else -1
	if _next_requested:
		_next_requested = false
		# `before`: istek yeni avın başladığı tick'e denk gelebilir (bkz. HuntRules.chosen_chapter).
		var chosen := HuntRules.chosen_chapter(before, next_chapter)
		if chosen >= 0 and Session.chapter != chosen:
			# Yeni av (ya da oda) bu bölümle açılır (bkz. aşağıdaki reset).
			Session.chapter = chosen
			print("[hunt] sonraki bölüm seçildi: %s" % HuntChapters.display_name(chosen))
	if result["reset"]:
		last_floor = 0
		# Oda sahibi bölümü odada değiştirmiş ya da "Sonraki bölüm" seçilmiş olabilir.
		_apply_mode()
		if ChapterRuleDirector.current != null:
			ChapterRuleDirector.current.reset_hunt(players.size())
		next_chapter = -1
		_boss_spawned = false
		_ready_peers.clear()
		ready_count = 0
		for enemy in _ai_enemies():
			enemy.despawn()
		combat_server.clear()
		# Lütuflar ve yerdeki altın yalnızca bir av sürer.
		if boons != null:
			boons.reset_hunt(players)
		if CoinDrops.current != null:
			CoinDrops.current.reset()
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
		elif phase == HuntRules.Phase.INTERMISSION:
			# Yeni av: 3-2-1 geri sayımı. İlk dalga sayım bitince doğar
			# (HUNT_WAVE_DELAY_TICKS sayımın içinde kalır).
			start_tick = tick + 1 + Balance.HUNT_COUNTDOWN_TICKS
			_tutorial_open = LaunchOptions.hunt_bot
			_tutorial_stage = TutorialStage.NONE
			print("[hunt] geri sayım başladı: tick %d -> %d" % [tick, start_tick])
	if result["spawn_wave"]:
		_spawn_wave(wave, players.size())
		if ChapterRuleDirector.current != null:
			ChapterRuleDirector.current.on_wave_spawned(wave, players.size(), tick)
		if wave == 0:
			_grant_start_boons(players)
		if daily:
			daily_score = 0
			daily_end_tick = tick + DailyRules.fight_ticks(LaunchOptions.daily_seconds)
		_drop_wave_pickup(tick)
	if changed:
		print("[hunt] canlar=%s" % [players.map(func(p: Player) -> int: return p.health)])
		if tower:
			print("[hunt] durum=%s kat=%d" % [HuntRules.Phase.keys()[phase], floor_number()])
		else:
			print("[hunt] durum=%s dalga=%d/%d" % [
				HuntRules.Phase.keys()[phase], wave + 1, wave_count()])


## Yalnızca sunucu, kule: oyuncu koşuyu yarıda bırakmak istiyor ("Koşuyu
## bitir"). Bir sonraki tick'te koşu yenilgi gibi biter: geçilen katlar rekor
## olur, koşunun ödülü (altın, XP) verilir ve sonuç ekranı açılır.
## Döner: koşu sürüyordu ve bitirilecek.
func end_tower_run() -> bool:
	if not multiplayer.is_server() or not tower:
		return false
	if phase != HuntRules.Phase.FIGHT and phase != HuntRules.Phase.INTERMISSION:
		return false
	_retreat_requested = true
	return true


## `end_tower_run` isteğini işler (bkz. _on_tick).
func _retreat(players: Array[Player], tick: int) -> void:
	defeats += 1
	last_floor = maxi(last_floor, tower_start + wave - 1)
	Session.tower_start = maxi(Session.tower_start, TowerRules.start_floor(last_floor))
	print("[tower] koşu yarıda bırakıldı: kat %d'e ulaşıldı, sonraki başlangıç %d"
			% [last_floor, Session.tower_start])
	phase = HuntRules.Phase.DEFEAT
	_phase_ticks = 0
	restart_deadline_tick = tick + Balance.HUNT_RESTART_DELAY_TICKS
	_next_requested = false
	next_chapter = -1
	hunt_ended.emit(_new_hunt_id(), players, false, maxi(last_floor - tower_start + 1, 0), false)


## Sunucu, Günün Avı: süre dolunca koşu biter. Boss ve yardımcıları
## havuza döner; dalga temizlenmiş sayılır ve av zaferle biter (puan kalır).
func _tick_daily(tick: int) -> void:
	if daily_end_tick <= 0 or tick < daily_end_tick:
		return
	daily_end_tick = 0
	_boss_spawned = false
	for enemy in _ai_enemies():
		if enemy.is_targetable():
			enemy.despawn()
	print("[daily] süre doldu: puan %d" % daily_score)


## Günün Avı: bossa verilen hasar puana eklenir; canı eşiğin altına inince
## (ya da bir vuruşta sıfıra inince) yeniden dolar: boss ölmez.
func _on_enemy_damaged(amount: int, health_left: int, enemy: AiEnemy) -> void:
	if not daily or phase != HuntRules.Phase.FIGHT or daily_end_tick <= 0:
		return
	if enemy.kind() != _boss_kind():
		return
	daily_score += amount
	if float(health_left) < float(enemy.max_health()) * DailyRules.refill_below():
		enemy.health = enemy.max_health()


## Avın başında herkese verilen lütuflar: Günün Avı'nda günün lütufları,
## testte `--boons`.
func _grant_start_boons(players: Array[Player]) -> void:
	if boons == null:
		return
	var levels: Dictionary = {}
	if daily:
		levels = DailyRules.boons(daily_day)
	elif LaunchOptions.start_boons != "":
		levels = BoonRules.decode(LaunchOptions.start_boons)
	if not levels.is_empty():
		boons.grant_all(players, levels)


func _new_hunt_id() -> String:
	return "hunt-" + Crypto.new().generate_random_bytes(12).hex_encode()


## Boss dalgasında boss(lar) yenilince avın kalanını bitirir: geride kalan
## düşmanlar (çoğu bossun çağırdığı yardımcılar) dağılır ve zafer gelir.
## Yoksa haritanın kenarında unutulan tek bir yardımcı avın bitmesini
## engelliyor, oyuncu "boss öldü ama av bitmedi" durumunda kalıyordu.
func _end_boss_wave_if_boss_down() -> void:
	if not _boss_spawned or not is_boss_wave():
		return
	for boss in _pool(_boss_kind()):
		if boss.is_targetable():
			return
	_boss_spawned = false
	var left := 0
	for enemy in _ai_enemies():
		if enemy.is_targetable():
			enemy.take_damage(enemy.health)
			left += 1
	print("[hunt] boss yenildi, kalan %d düşman dağıldı" % left)


## Bu avda temizlenen dalga sayısı (dalga arasında sıradaki dalganın sırası).
func waves_cleared_this_hunt() -> int:
	return wave if phase == HuntRules.Phase.INTERMISSION else wave + 1


## Avın son dalgalarından birinde boss var mı.
func has_boss() -> bool:
	return not tower and not daily and HuntChapters.has_boss(chapter)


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
## artar; sayı, hazır havuzun büyüklüğünü aşamaz. Elitler HuntChapters.KINDS
## sırasıyla (önce yakın dövüşçüler) seçilir.
func _spawn_wave(index: int, player_count: int) -> void:
	var amounts := _wave_amounts(index)
	# Kulede düşmanlar kat yükseldikçe (ve haftanın kuralıyla) dayanıklılaşır.
	var health := TowerRules.health_scale(tower_start + index, rule_effects) if tower \
			else _chapter_health()
	var elites_left := int(amounts.get("elite", 0))
	if not tower:
		elites_left += DifficultyRules.extra_elites(tier)
	var elites := 0
	var counts: Array[String] = []
	for kind: String in HuntChapters.KINDS:
		var pool := _pool(kind)
		var amount := int(amounts.get(kind, 0))
		var count := HuntRules.scaled_count(amount, player_count, pool.size())
		var distance: float = HuntChapters.SPAWN_DISTANCE.get(kind, 8.0)
		for i in count:
			var is_elite := elites_left > 0
			if is_elite:
				elites_left -= 1
				elites += 1
			var affix := DifficultyRules.affix_for(tier, index, elites) if is_elite and not tower \
					else DifficultyRules.NO_AFFIX
			pool[i].spawn_at(_wave_point(index, i, count, distance, pool[i].radius()), health, is_elite, affix)
			if is_elite:
				_elites[pool[i]] = pool[i].position
		if count > 0:
			counts.append("%s=%d" % [kind, count])
	var boss_pool := _pool(_boss_kind())
	var bosses := mini(int(amounts.get("boss", 0)), boss_pool.size())
	_boss_spawned = bosses > 0
	for i in bosses:
		boss_pool[i].spawn_at(_wave_point(index, i, bosses, HuntChapters.SPAWN_DISTANCE["boss"], boss_pool[i].radius()),
			HuntRules.boss_health_scale(player_count) * health)
	if bosses > 0:
		counts.append("boss=%d (%s)" % [bosses, _boss_kind()])
	if tower:
		print("[tower] kat %d: oyuncu=%d %s elit=%d can x%.2f" % [tower_start + index, player_count,
				" ".join(counts), elites, health])
	else:
		print("[hunt] dalga %d: oyuncu=%d %s elit=%d" % [index + 1, player_count, " ".join(counts), elites])


## Dalganın `i`. düşmanının doğuş noktası: dalganın yerine (bkz. HuntChapters.wave_anchor)
## göre yay, engellerin ve lavın dışına itilmiş.
func _wave_point(wave_index: int, i: int, count: int, distance: float, radius: float) -> Vector3:
	# Kulede düşmanlar hep haritanın ortasına göre kuzeyden gelir.
	var point := spawn_point(i, count, distance) if tower \
			else HuntChapters.wave_point(chapter, wave_index, i, count, distance)
	return ArenaMap.resolve(point, radius)


## Çağırma saldırısı: bossun çevresine havuzdaki boştaki `kind` türünden
## doğurur. Havuz doluysa daha az doğar (sınırsız çoğalma olmaz).
func _summon_around(enemy: AiEnemy, count: int, kind: String) -> void:
	var summoned := 0
	var distance := enemy.radius() + 1.6
	for helper in _pool(kind):
		if summoned >= count:
			break
		if helper.is_targetable():
			continue
		var angle := TAU * float(summoned) / float(count) + 0.6
		var point := enemy.position + Vector3(sin(angle), 0.0, cos(angle)) * distance
		helper.spawn_at(ArenaMap.resolve(point, helper.radius()), _chapter_health())
		summoned += 1
	print("[hunt] çağırma: %d %s doğdu" % [summoned, kind])


func _on_enemy_struck(enemy: AiEnemy, tick: int) -> void:
	var players: Array[Player] = []
	for avatar: Player in roster.avatars.values():
		players.append(avatar)
	var strike := enemy.stats()
	if strike.shape == EnemyStats.Shape.SUMMON:
		_summon_around(enemy, strike.summon_count, strike.summon_kind)
		return
	combat_server.queue_enemy_strike(enemy, tick, players)
	if ChapterRuleDirector.current != null:
		ChapterRuleDirector.current.on_enemy_struck(enemy)
	if strike.leaves_cloud:
		add_cloud(enemy.aim_point, tick + Balance.POISON_CLOUD_TICKS)


## Sunucu: yere zehir bulutu bırakır. En eski bulut, sınır dolunca silinir.
func add_cloud(at: Vector3, end_tick: int) -> void:
	var list := clouds
	if list.size() >= Balance.POISON_CLOUD_MAX:
		list.remove_at(0)
	list.append(Vector3(at.x, float(end_tick), at.z))
	clouds = list


## Sunucu: süresi biten bulutları siler; bulutun içindeki ayaktaki oyuncular
## her POISON_CLOUD_INTERVAL_TICKS'te hasar alır.
func _tick_clouds(tick: int, alive: Array[Player]) -> void:
	if clouds.is_empty():
		return
	var kept := PackedVector3Array()
	for cloud in clouds:
		if int(cloud.y) > tick:
			kept.append(cloud)
	if kept.size() != clouds.size():
		clouds = kept
	if tick % Balance.POISON_CLOUD_INTERVAL_TICKS != 0:
		return
	for avatar in alive:
		if in_cloud(avatar.position, clouds, tick):
			avatar.take_damage(Balance.POISON_CLOUD_DAMAGE)


## Nokta, süresi dolmamış bir bulutun içinde mi?
static func in_cloud(point: Vector3, list: PackedVector3Array, tick: int) -> bool:
	for cloud in list:
		if int(cloud.y) > tick and Vector2(point.x - cloud.x, point.z - cloud.z).length() \
				<= Balance.MUSHROOM_BURST_RADIUS + Balance.PLAYER_RADIUS * 0.5:
			return true
	return false


## Sunucu: haritanın iyileştiren alanında (vaha) duran ayaktaki oyuncular
## her OASIS_HEAL_INTERVAL_TICKS'te biraz iyileşir.
func _tick_heal_zones(tick: int, alive: Array[Player]) -> void:
	if tick % Balance.OASIS_HEAL_INTERVAL_TICKS != 0:
		return
	var zones := ArenaMap.heal_zones(map_name())
	if zones.is_empty():
		return
	for avatar in alive:
		if ArenaMap.in_zone(avatar.position, zones) and avatar.health < avatar.max_health():
			avatar.heal(Balance.OASIS_HEAL_AMOUNT)


## Sunucu: haritaya bir güçlendirme küresi bırakır. Sınır doluysa en eskisi gider.
func add_pickup(at: Vector3, kind: int, tick: int) -> void:
	var list := pickups
	if list.size() >= PowerupRules.MAX_PICKUPS:
		list.remove_at(0)
	var point := ArenaMap.resolve(at, 0.6)
	list.append(Vector4(point.x, float(kind), point.z, float(tick + PowerupRules.PICKUP_LIFETIME_TICKS)))
	pickups = list


## Dalga başında dalganın geldiği yere doğru, oyuncuların önüne bir küre.
func _drop_wave_pickup(tick: int) -> void:
	var anchor := HuntChapters.wave_anchor(chapter, wave)
	var toward := anchor.direction_to(Vector3(0.0, 0.0, 0.0)) if anchor.length() > 1.0 else Vector3(0.0, 0.0, 1.0)
	add_pickup(anchor + toward * 3.0 + Vector3(1.5, 0.0, 0.0), PowerupRules.wave_kind(chapter, wave), tick)


## Bölüm ve kademeye göre düşman canı çarpanı.
func _chapter_health() -> float:
	return HuntChapters.difficulty(chapter) * DifficultyRules.health(tier)


## Ölen elitin yerine küre düşer.
func _tick_elite_drops(tick: int) -> void:
	for enemy: AiEnemy in _elites.keys():
		if enemy.is_targetable():
			_elites[enemy] = enemy.position
			continue
		_elites.erase(enemy)
		# Zehirli elit (Zor/Kâbus) öldüğü yere zehir bulutu bırakır.
		if DifficultyRules.death_cloud(enemy.affix):
			add_cloud(enemy.position, tick + Balance.POISON_CLOUD_TICKS)
		_drop_serial += 1
		add_pickup(enemy.position, PowerupRules.drop_kind(_drop_serial), tick)


## Süresi biten küreleri siler; değen ayaktaki oyuncu etkiyi alır.
func _tick_pickups(tick: int, alive: Array[Player]) -> void:
	if pickups.is_empty():
		return
	var list := PackedVector4Array()
	for p in pickups:
		if p.w > tick:
			list.append(p)
	for avatar in alive:
		var i := PowerupRules.touched(list, avatar.position, tick)
		if i < 0:
			continue
		avatar.grant_buff(int(list[i].y), tick)
		pickups_taken += 1
		print("[hunt] güçlendirme: oyuncu=%d %s" % [avatar.peer_id, PowerupRules.NAMES[int(list[i].y)]])
		list.remove_at(i)
	if list != pickups:
		pickups = list
