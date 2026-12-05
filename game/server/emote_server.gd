class_name EmoteServer
extends Node
## Hızlı ifadeler: oyuncu ifade tekerleğinden "Saldır", "Yardım", "İyi iş" ya da
## "Toplan" seçer; istek sunucuya gider, sunucu sıklık sınırını uygular,
## işaretin yerini seçer (Saldır: en yakın düşman) ve herkese bildirir. Her
## istemci kahramanın üstünde balon, yerde de işaret gösterir (EmoteLayer).
## Yapay zekâ takım arkadaşı yere düşünce kendiliğinden "Yardım" der.

## Her süreçte: `slot` yuvasının oyuncusu `emote` ifadesini `at` noktasına bıraktı.
signal shown(slot: int, emote: int, at: Vector3)

enum Emote { ATTACK, HELP, NICE, GATHER }

const TEXTS: Array[String] = ["Buraya saldır!", "Yardım edin!", "İyi iş!", "Toplanın!"]
const LABELS: Array[String] = ["Saldır", "Yardım", "İyi iş", "Toplan"]
const ICONS: Array[String] = ["sword", "heart_fill", "check", "party"]
const COLORS: Array[Color] = [Color("f5a524"), Color("f2679b"), Color("5fcf7a"), Color("4aa8f0")]
## Sıklık sınırı: iki ifade arası en az bu kadar, pencerede en çok bu kadar.
const MIN_GAP_MS: int = 1200
const WINDOW_MS: int = 8000
const WINDOW_MAX: int = 3
## "Saldır" bu uzaklıktaki en yakın düşmanı işaretler; yoksa önündeki noktayı.
const ATTACK_RANGE: float = 14.0
const ATTACK_AHEAD: float = 4.0

static var current: EmoteServer

@export var roster: PlayerRoster

## Doğrulama testleri için: sunucunun yaydığı ve bu süreçte gösterilen ifadeler.
var emotes_sent: int = 0
var emotes_seen: int = 0
var emotes_limited: int = 0

## Yalnızca sunucu: peer_id -> son ifadelerin zamanı (ms).
var _history: Dictionary = {}
## Yalnızca sunucu: yerde olduğu için "Yardım" diyen yapay zekâ arkadaşlar.
var _companion_called: Dictionary = {}
## Test botu (`--hunt-bot`): sıradaki ifadeye kalan süre.
var _bot_left: float = 6.0
var _bot_next: int = 0


func _ready() -> void:
	current = self
	NetworkEvents.on_server_start.connect(func() -> void:
		_history.clear()
		_companion_called.clear()
		emotes_sent = 0
		emotes_limited = 0)


## İstemci: ifade gönder.
func request(emote: int) -> void:
	if emote < 0 or emote >= TEXTS.size():
		return
	if multiplayer.is_server():
		_handle(multiplayer.get_unique_id(), emote)
	else:
		_request.rpc_id(1, emote)


@rpc("any_peer", "call_remote", "reliable")
func _request(emote: int) -> void:
	if multiplayer.is_server():
		_handle(multiplayer.get_remote_sender_id(), emote)


## Sıklık sınırı: son ifadeden MIN_GAP_MS geçmeli ve WINDOW_MS içinde en çok WINDOW_MAX.
static func allowed(history: Array, now_ms: int) -> bool:
	if not history.is_empty() and now_ms - int(history[history.size() - 1]) < MIN_GAP_MS:
		return false
	var recent := 0
	for at: Variant in history:
		if now_ms - int(at) < WINDOW_MS:
			recent += 1
	return recent < WINDOW_MAX


func _handle(peer_id: int, emote: int) -> void:
	if emote < 0 or emote >= TEXTS.size():
		return
	var slot := roster.slot_of(peer_id)
	if slot < 0:
		return
	var now := Time.get_ticks_msec()
	var history: Array = _history.get(peer_id, [])
	if not allowed(history, now):
		emotes_limited += 1
		return
	history.append(now)
	while history.size() > WINDOW_MAX:
		history.pop_front()
	_history[peer_id] = history
	_broadcast(slot, emote)


func _broadcast(slot: int, emote: int) -> void:
	var avatar: Player = roster.slots[slot]
	var at := avatar.position
	if emote == Emote.ATTACK:
		at = avatar.position + avatar.facing * ATTACK_AHEAD
		var best := ATTACK_RANGE
		for node in get_tree().get_nodes_in_group(&"enemies"):
			var enemy := node as AiEnemy
			if enemy != null and enemy.is_targetable():
				var distance := enemy.position.distance_to(avatar.position)
				if distance < best:
					best = distance
					at = enemy.position
	at.y = 0.0
	emotes_sent += 1
	_show.rpc(slot, emote, at)


@rpc("authority", "call_local", "reliable")
func _show(slot: int, emote: int, at: Vector3) -> void:
	if emote < 0 or emote >= TEXTS.size() or slot < 0 or slot >= Session.MAX_PLAYERS:
		return
	emotes_seen += 1
	shown.emit(slot, emote, at)


func _process(delta: float) -> void:
	if not Session.is_active():
		return
	if multiplayer.is_server():
		_companions_call_for_help()
	# Test botu arada bir ifade gönderir (uçtan uca deneme).
	if LaunchOptions.hunt_bot and roster.local_avatar() != null and not DuelDirector.is_on():
		_bot_left -= delta
		if _bot_left <= 0.0 and emotes_seen < 6:
			_bot_left = 7.0
			request(_bot_next % TEXTS.size())
			_bot_next += 1


## Yapay zekâ takım arkadaşı yere düşünce bir kez "Yardım edin!" der.
func _companions_call_for_help() -> void:
	for avatar: Player in roster.slots:
		if not CompanionRules.is_companion(avatar.peer_id):
			continue
		if avatar.is_downed():
			if not _companion_called.has(avatar.slot):
				_companion_called[avatar.slot] = true
				_broadcast(avatar.slot, Emote.HELP)
		else:
			_companion_called.erase(avatar.slot)
