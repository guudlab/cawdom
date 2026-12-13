class_name BoonServer
extends Node
## Savaş Lütuflarının seçimi. Avda bir dalga temizlenince (son dalga hariç)
## sunucu her oyuncuya kendi 3 kartını çeker ve yalnızca ona gönderir; oyuncu
## birini seçer ya da bir kez "Yenile" der. Herkes seçince (ya da süre dolunca,
## kalanlara rastgele kart verilerek) sıradaki dalga başlayabilir: HuntDirector
## dalga kapısında `all_picked()`e bakar. Av bitince lütuflar silinir.
##
## Kartı sunucu çeker ve seçimi doğrular; istemci yalnızca hangi kartı
## seçtiğini söyler. Takımın seçim durumu (`picking`) ve herkesin lütufları
## (`slot_boons`) eşitlenir. Yalnızca av modunda çalışır (düelloda yok).
##
## Kahramana özel lütuflar yalnızca o kahramana sunulur. Kuzgun Pazarlığı:
## BoonRules.deal_from_wave() dalgasından sonra, deal_chance ihtimalle kartlardan
## biri pazarlık kartı olur (oyuncu başına avda en çok 1 kez sunulur; Kule ve
## Günün Avı'nda yok). Süre dolunca otomatik seçim pazarlığı almaz.

## İstemci (ve oynayan oda sahibi): bu cihazın oyuncusuna yeni kartlar geldi.
signal offer_changed()

enum State { IDLE, CHOOSING, CHOSEN }

## Sahnedeki lütuf sunucusu (arayüz okur).
static var current: BoonServer

@export var roster: PlayerRoster

# --- Eşitlenen durum ---
## Seçim turunun sırası; her yeni turda artar.
var round_id: int = 0
## Turun açıldığı, temizlenen dalganın numarası (1'den başlar; başlık için).
var round_wave: int = 0
## Yuva başına seçim durumu (State).
var picking: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
## Seçimin süresinin dolduğu tick.
var deadline_tick: int = 0
## Yuva başına lütuflar, BoonRules.encode biçiminde.
var slot_boons: PackedStringArray = PackedStringArray(["", "", "", ""])

# --- Bu cihazın oyuncusunun kartları (istemci) ---
## {"round": int, "ids": Array[String], "rerolls": int}
var local_offer: Dictionary = {}

# --- Yalnızca sunucu ---
## Doğrulama testleri için sayaçlar.
var rounds_opened: int = 0
var picks_made: int = 0
var auto_picks: int = 0
var rerolls_used: int = 0
var evolutions_made: int = 0
var deals_offered: int = 0
var deals_taken: int = 0
## Yuva -> o yuvaya sunulan kartlar.
var _offers: Dictionary = {}
## RPC'ler tick dışında gelir; tick içinde işlenir (can yalnızca tick içinde değişmeli).
var _requests: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

# --- Test botu (`--hunt-bot`) ---
var _bot_wait: float = -1.0
var _bot_rerolled_round: int = -1

## Son kart seçildikten sonra sıradaki dalga en erken bu kadar tick sonra
## doğar: seçim animasyonu (kart çıkartma olur, aile afişi) bitmeden canavar
## gelmez. BoonPicker'daki en uzun animasyondan (~2.9 sn) biraz uzun.
const AFTER_PICK_TICKS: int = Balance.TICKRATE * 3
## Yalnızca sunucu: son turun kapandığı (herkesin seçtiği) tick.
var _closed_tick: int = -100000


func _ready() -> void:
	current = self
	NetworkEvents.on_server_start.connect(_on_server_start)
	roster.peer_rebound.connect(_on_peer_rebound)


func _on_server_start() -> void:
	_rng.randomize()
	round_id = 0
	round_wave = 0
	picking = PackedInt32Array([0, 0, 0, 0])
	slot_boons = PackedStringArray(["", "", "", ""])
	deadline_tick = 0
	_offers.clear()
	_requests.clear()
	rounds_opened = 0
	picks_made = 0
	auto_picks = 0
	rerolls_used = 0
	evolutions_made = 0
	deals_offered = 0
	deals_taken = 0
	_closed_tick = -100000


# --- Sorgular (her süreç) ---

## Seçim sürüyor mu (bir oyuncu hâlâ seçiyor)?
func is_open() -> bool:
	return picking.has(State.CHOOSING)


## Herkes seçti mi?
func all_picked() -> bool:
	return not is_open()


## Sunucu: sıradaki dalga başlayabilir mi? Herkes seçmiş olmalı ve son
## seçimin animasyonu bitmiş olmalı (AFTER_PICK_TICKS).
func wave_may_start(tick: int) -> bool:
	return all_picked() and tick >= _closed_tick + AFTER_PICK_TICKS


func state_of(slot: int) -> int:
	return picking[slot] if slot >= 0 and slot < picking.size() else State.IDLE


func levels_of(slot: int) -> Dictionary:
	if slot < 0 or slot >= slot_boons.size():
		return {}
	return BoonRules.decode(slot_boons[slot])


func seconds_left() -> int:
	return maxi(0, ceili(float(deadline_tick - NetworkTime.tick) / float(Balance.TICKRATE)))


## `slot`taki oyuncu şu anda kart mı seçiyor? Seçerken oyuncunun girdisi
## sıfırlanır (bkz. PlayerInput._gather): yürüyemez, kaçamaz, saldıramaz.
static func is_choosing(slot: int) -> bool:
	return current != null and is_instance_valid(current) and current.state_of(slot) == State.CHOOSING


## Bu cihazın oyuncusu şu anda kart seçmeli mi (kartlar elinde mi)?
func local_choosing() -> bool:
	var local := roster.local_avatar()
	return local != null and state_of(local.slot) == State.CHOOSING \
			and int(local_offer.get("round", -1)) == round_id and not local_offer.get("ids", []).is_empty()


# --- İstemci istekleri ---

## Kartlar hangi tur için geldiyse istek o tura gider (eşitlenen `round_id`
## RPC'den biraz geç gelebilir).
func request_pick(index: int) -> void:
	var for_round := int(local_offer.get("round", round_id))
	if multiplayer.is_server():
		_queue(multiplayer.get_unique_id(), "pick", for_round, index)
	else:
		_pick.rpc_id(1, for_round, index)


func request_reroll() -> void:
	var for_round := int(local_offer.get("round", round_id))
	if multiplayer.is_server():
		_queue(multiplayer.get_unique_id(), "reroll", for_round, 0)
	else:
		_reroll.rpc_id(1, for_round)


@rpc("any_peer", "call_remote", "reliable")
func _pick(for_round: int, index: int) -> void:
	if multiplayer.is_server():
		_queue(multiplayer.get_remote_sender_id(), "pick", for_round, index)


@rpc("any_peer", "call_remote", "reliable")
func _reroll(for_round: int) -> void:
	if multiplayer.is_server():
		_queue(multiplayer.get_remote_sender_id(), "reroll", for_round, 0)


func _queue(peer_id: int, kind: String, for_round: int, index: int) -> void:
	if _requests.size() < 32:
		_requests.append({"peer": peer_id, "kind": kind, "round": for_round, "index": index})


@rpc("authority", "call_remote", "reliable")
func _client_offer(for_round: int, ids: PackedStringArray, rerolls: int) -> void:
	_receive_offer(for_round, ids, rerolls)


func _receive_offer(for_round: int, ids: PackedStringArray, rerolls: int) -> void:
	var clean: Array[String] = []
	for id in ids:
		if BoonRules.exists(id) and clean.size() < 4:
			clean.append(id)
	local_offer = {"round": for_round, "ids": clean, "rerolls": maxi(rerolls, 0)}
	offer_changed.emit()
	# --boon-hold: bot kartları bekletir (ekran görüntüsü için; süre dolunca sunucu seçer).
	if LaunchOptions.hunt_bot and not OS.get_cmdline_user_args().has("--boon-hold"):
		_bot_wait = 0.6


## Test botu kartını kendisi seçer: ilk turda önce bir kez yeniler (Yenile
## akışının uçtan uca denemesi), sonra ilk kartı alır.
func _process(delta: float) -> void:
	if _bot_wait < 0.0:
		return
	_bot_wait -= delta
	if _bot_wait > 0.0:
		return
	_bot_wait = -1.0
	var for_round := int(local_offer.get("round", -1))
	if int(local_offer.get("rerolls", 0)) > 0 and _bot_rerolled_round < 0:
		_bot_rerolled_round = for_round
		print("[boon] bot: kartlar yenileniyor")
		request_reroll()
		return
	# Evrim kartı varsa bot onu seçer (evrim akışının uçtan uca denemesi).
	var ids: Array = local_offer.get("ids", [])
	var index := 0
	for i in ids.size():
		if BoonRules.is_evolution(str(ids[i])):
			index = i
	# --boon-deal: pazarlık kartı varsa bot onu seçer (pazarlığın uçtan uca denemesi).
	if OS.get_cmdline_user_args().has("--boon-deal"):
		for i in ids.size():
			if BoonRules.is_deal(str(ids[i])):
				index = i
	print("[boon] bot: kart seçiliyor (%s)" % [ids])
	request_pick(index)


# --- Sunucu ---

## Sunucu: dalga temizlendi; her oyuncuya kartlarını gönderir. Yapay zekâ
## takım arkadaşları hemen seçer.
func open_round(players: Array[Player], cleared_wave: int, tick: int) -> void:
	if not multiplayer.is_server():
		return
	round_id += 1
	round_wave = cleared_wave
	rounds_opened += 1
	deadline_tick = tick + BoonRules.pick_ticks()
	_offers.clear()
	var states := PackedInt32Array([0, 0, 0, 0])
	for avatar in players:
		if avatar.peer_id == 0:
			continue
		var hero_id := HeroCatalog.id_of(avatar.hero)
		var ids := BoonRules.offer(avatar.boons, _rng, -1, [] as Array[String], hero_id)
		if ids.is_empty():
			continue
		if _deal_now(avatar, cleared_wave):
			avatar.boon_deal_offered = true
			ids = BoonRules.with_deal(ids)
			deals_offered += 1
			print("[boon] oyuncu %d pazarlık kartı aldı" % avatar.peer_id)
		_offers[avatar.slot] = ids
		states[avatar.slot] = State.CHOOSING
	picking = states
	for avatar in players:
		if not _offers.has(avatar.slot):
			continue
		if CompanionRules.is_companion(avatar.peer_id):
			var ratio := float(avatar.health) / float(maxi(avatar.max_health(), 1))
			_apply_pick(avatar, BoonRules.companion_choice(_offers[avatar.slot], ratio), false)
		else:
			_send_offer(avatar)
	print("[boon] tur %d açıldı (dalga %d temizlendi, %d oyuncu seçiyor)" % [
		round_id, cleared_wave, _offers.size()])


## Sunucu: her tick, dalga kapısından önce çağrılır (HuntDirector). İstekleri
## işler; süre dolunca seçmeyenlere rastgele kart verir.
func server_tick(tick: int) -> void:
	if not multiplayer.is_server():
		return
	var requests := _requests
	_requests = []
	if not is_open():
		return
	for request in requests:
		var slot := roster.slot_of(int(request["peer"]))
		if slot < 0 or int(request["round"]) != round_id or state_of(slot) != State.CHOOSING:
			continue
		var avatar: Player = roster.slots[slot]
		if request["kind"] == "reroll":
			_apply_reroll(avatar)
		else:
			_apply_pick(avatar, int(request["index"]), false)
	if tick >= deadline_tick:
		for avatar: Player in roster.slots:
			if state_of(avatar.slot) == State.CHOOSING:
				# Süre doldu: pazarlık dışındaki kartlardan biri.
				var ids: Array[String] = _offers.get(avatar.slot, [] as Array[String])
				var choices: Array[int] = []
				for i in ids.size():
					if not BoonRules.is_deal(ids[i]):
						choices.append(i)
				var index := choices[_rng.randi_range(0, choices.size() - 1)] if not choices.is_empty() else 0
				_apply_pick(avatar, index, true)


## Sunucu: yeni av ya da av bitti: herkesin lütfu silinir, seçim kapanır.
func reset_hunt(players: Array[Player]) -> void:
	if not multiplayer.is_server():
		return
	for avatar in players:
		avatar.clear_boons()
	picking = PackedInt32Array([0, 0, 0, 0])
	slot_boons = PackedStringArray(["", "", "", ""])
	_offers.clear()
	_requests.clear()


## Sunucu: avın başında herkese aynı lütufları verir (Günün Avı; testte --boons).
func grant_all(players: Array[Player], levels: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var texts := slot_boons
	for avatar in players:
		if avatar.peer_id == 0:
			continue
		avatar.set_boons(levels)
		texts[avatar.slot] = BoonRules.encode(avatar.boons)
	slot_boons = texts
	print("[boon] başlangıç lütufları: %s" % BoonRules.encode(levels))


func _send_offer(avatar: Player) -> void:
	var ids := PackedStringArray(_offers.get(avatar.slot, []))
	if avatar.peer_id == multiplayer.get_unique_id():
		_receive_offer(round_id, ids, avatar.boon_rerolls)
	elif multiplayer.get_peers().has(avatar.peer_id):
		_client_offer.rpc_id(avatar.peer_id, round_id, ids, avatar.boon_rerolls)


func _apply_reroll(avatar: Player) -> void:
	if avatar.boon_rerolls <= 0:
		return
	avatar.boon_rerolls -= 1
	rerolls_used += 1
	var old: Array[String] = _offers.get(avatar.slot, [] as Array[String])
	_offers[avatar.slot] = BoonRules.offer(avatar.boons, _rng, -1, old, HeroCatalog.id_of(avatar.hero))
	# Pazarlık kartı (evrim kartı gibi) yenilemede de kalır.
	if old.has(BoonRules.DEAL):
		_offers[avatar.slot] = BoonRules.with_deal(_offers[avatar.slot])
	print("[boon] oyuncu %d kartları yeniledi: %s" % [avatar.peer_id, _offers[avatar.slot]])
	_send_offer(avatar)


func _apply_pick(avatar: Player, index: int, automatic: bool) -> void:
	var ids: Array[String] = _offers.get(avatar.slot, [] as Array[String])
	if ids.is_empty():
		return
	var id := ids[clampi(index, 0, ids.size() - 1)]
	if BoonRules.is_deal(id):
		var deal := BoonRules.take_deal(avatar.boons, HeroCatalog.id_of(avatar.hero), _rng)
		avatar.set_boons(deal["levels"])
		if str(deal["gained"]) != "":
			deals_taken += 1
			print("[boon] oyuncu %d pazarlık yaptı: %s (en yüksek can %d)" % [
				avatar.peer_id, deal["gained"], avatar.max_health()])
	else:
		avatar.set_boons(BoonRules.add(avatar.boons, id))
	picks_made += 1
	if BoonRules.is_evolution(id) and avatar.boons.has(id):
		evolutions_made += 1
		print("[boon] oyuncu %d evrim aldı: %s" % [avatar.peer_id, id])
	if automatic:
		auto_picks += 1
	var states := picking
	states[avatar.slot] = State.CHOSEN
	picking = states
	var texts := slot_boons
	texts[avatar.slot] = BoonRules.encode(avatar.boons)
	slot_boons = texts
	print("[boon] oyuncu %d seçti: %s (seviye %d)%s" % [
		avatar.peer_id, id, int(avatar.boons.get(id, 0)), " [süre doldu]" if automatic else ""])
	if not is_open():
		_closed_tick = NetworkTime.tick


## Bu turda bu oyuncuya pazarlık kartı çıkar mı? Kule ve Günün Avı'nda hiç.
## `--boon-deal` (doğrulama) ilk turda kesin çıkarır.
func _deal_now(avatar: Player, cleared_wave: int) -> bool:
	if avatar.boon_deal_offered:
		return false
	var hunt := HuntDirector.current
	if hunt != null and (hunt.tower or hunt.daily):
		return false
	if not BoonRules.deal_ready(avatar.boons, HeroCatalog.id_of(avatar.hero)):
		return false
	if OS.get_cmdline_user_args().has("--boon-deal"):
		return true
	return cleared_wave >= BoonRules.deal_from_wave() and _rng.randf() < BoonRules.deal_chance()


## Kopan oyuncu geri geldi: seçim sürüyorsa kartları yeni bağlantısına gider.
func _on_peer_rebound(_old_peer_id: int, new_peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	var slot := roster.slot_of(new_peer_id)
	if slot >= 0 and state_of(slot) == State.CHOOSING:
		_send_offer.call_deferred(roster.slots[slot])
