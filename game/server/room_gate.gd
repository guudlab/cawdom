class_name RoomGate
extends Node
## Bekleme odası kapısı. "Oda oluştur" ile açılan odada (Session.room_wait)
## oyun hemen başlamaz: kapı kapalıyken (`gathering`) av ve düello yöneticileri
## çalışmaz, bot gelmez; oda sahibi arkadaşlarını bekler. Oda sahibi "Başla"
## ya da "Botlarla başla" deyince kapı açılır ve oyun normal akışına girer.
##
## Yalnızca sunucu karar verir; `gathering` istemcilere eşitlenir, bekleme
## odası ekranı (RoomScreen) buna bakar. Bkz. RoomRules.

## Sahnedeki kapı (her süreçte tek).
static var current: RoomGate

@export var roster: PlayerRoster

# --- Eşitlenen durum ---
## Bu oda bekleme odası olarak mı açıldı (oyun bitince odaya dönülür).
var room_mode: bool = false
## Oda oyuncu topluyor mu (oyun başlamadı).
var gathering: bool = false:
	set(value):
		if value != gathering and is_inside_tree() and multiplayer.has_multiplayer_peer() \
				and not multiplayer.is_server():
			print("[room] istemci: %s" % ("oda oyuncu topluyor" if value else "oyun başladı"))
		gathering = value

# --- Yalnızca sunucu ---
## Başlatma isteği tick dışında gelir (arayüz); tick içinde uygulanır, çünkü
## eşitlenen durum tick dışında değişirse netfox bir sonraki tick'te geri alır.
## -1: istek yok, 0: botsuz, 1: botlarla.
var _pending_start: int = -1
## Oda sahibinin mod isteği (-1: yok, 0: av, 1-2: düello takım boyu).
var _pending_mode: int = -1
var _auto_start_at_ms: int = 0


## Oda oyuncu topluyor mu (bu süreçte bilinen eşitlenmiş duruma göre).
static func is_gathering() -> bool:
	return current != null and current.gathering


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	NetworkTime.on_tick.connect(_on_tick)
	NetworkEvents.on_server_start.connect(_on_server_start)
	NetworkEvents.on_server_stop.connect(_reset)
	NetworkEvents.on_client_stop.connect(_reset)


func _on_server_start() -> void:
	gathering = Session.room_wait
	room_mode = Session.room_wait
	_pending_start = -1
	_pending_mode = -1
	_auto_start_at_ms = 0
	if LaunchOptions.room_start > 0.0 and gathering:
		_auto_start_at_ms = Time.get_ticks_msec() + int(LaunchOptions.room_start * 1000.0)
	if gathering:
		print("[room] oda açıldı, oyuncular bekleniyor (%s)" % _mode_text())


func _reset() -> void:
	gathering = false
	room_mode = false
	_pending_start = -1
	_pending_mode = -1


## Bekleme odası modunda mı (bu süreçte bilinen eşitlenmiş duruma göre).
static func is_room() -> bool:
	return current != null and current.room_mode


## Odadaki gerçek oyuncu sayısı (yoldaşlar sayılmaz).
func human_count() -> int:
	var count := 0
	for peer_id: int in roster.avatars.keys():
		if peer_id > 0:
			count += 1
	return count


## Oda sahibi şimdi başlatabilir mi (yeterli oyuncu var mı)?
func can_start() -> bool:
	return gathering and RoomRules.can_start(DuelDirector.is_on(), human_count())


## "Botlarla başla" bot getirir mi (boş yer var mı)?
func bots_would_join() -> bool:
	return gathering and RoomRules.bots_would_join(DuelDirector.is_on(), _team_size(),
			human_count(), roster.slots.size() - roster.avatars.size())


## Oda sahibi: oyunu başlatır. `with_bots`: boş yerler botlarla dolar.
## Yalnızca sunucuda (oda sahibinin cihazı) çalışır.
func request_start(with_bots: bool) -> void:
	if not multiplayer.is_server() or not gathering:
		return
	if not with_bots and not can_start():
		return
	_pending_start = 1 if with_bots else 0


## Oda sahibi modu değiştirebilir mi (0: av, 1-2: düello)? Odadaki oyuncular
## yeni moda sığmalı.
func can_switch_mode(team_size: int) -> bool:
	if not gathering:
		return false
	if team_size <= 0:
		return true
	return human_count() <= DuelRules.seats(team_size)


## Oda sahibi: bekleme odasında modu değiştirir (0: av, 1-2: düello takım boyu).
func request_mode(team_size: int) -> void:
	if multiplayer.is_server() and can_switch_mode(team_size):
		_pending_mode = clampi(team_size, 0, 2)


## Sunucu, tick içinde: oyun bitti, herkes bekleme odasına döner. Botlar çıkar;
## oda sahibi yeniden başlatır (isterse modu değiştirip).
func regather() -> void:
	if not multiplayer.is_server() or not room_mode:
		return
	gathering = true
	Session.room_bots = false
	roster.sync_companions.call_deferred()
	print("[room] oyun bitti, odaya dönüldü (%s)" % _mode_text())


func _on_tick(_delta: float, _tick: int) -> void:
	if not multiplayer.is_server() or not gathering:
		return
	if _pending_mode >= 0:
		_apply_mode(_pending_mode)
		_pending_mode = -1
	# Yalnızca test (`--room-start`): oda sahibi bir süre sonra botlarla başlatır.
	if _auto_start_at_ms > 0 and Time.get_ticks_msec() >= _auto_start_at_ms:
		_auto_start_at_ms = 0
		_pending_start = 1
	if _pending_start < 0:
		return
	var with_bots := _pending_start == 1
	_pending_start = -1
	Session.room_bots = with_bots
	gathering = false
	# Kadro tick dışında değişir (netfox yeniden kaydı tick içinde yapılamaz).
	roster.sync_companions.call_deferred()
	print("[room] oyun başladı: %d oyuncu, %s" % [human_count(), "botlarla" if with_bots else "botsuz"])


func _apply_mode(team_size: int) -> void:
	var duel := team_size > 0
	Session.duel = duel
	Session.duel_size = clampi(team_size, 1, 2)
	if DuelDirector.current != null:
		DuelDirector.current.team_size = Session.duel_size
		DuelDirector.current.enabled = duel
	# Oyuncular yeni haritada kendi doğuş noktalarına geçer.
	var index_in_team: Array[int] = [0, 0]
	for slot in roster.slots.size():
		var avatar := roster.slots[slot]
		if avatar.peer_id == 0:
			continue
		if duel:
			var team := DuelRules.team_of_slot(slot)
			avatar.spawn_point = DuelRules.spawn_point(team, index_in_team[team])
			index_in_team[team] += 1
		else:
			avatar.spawn_point = PlayerRoster.spawn_position(slot)
		avatar.restore()
	print("[room] mod değişti: %s" % _mode_text())


func _team_size() -> int:
	return DuelDirector.current.team_size if DuelDirector.current != null else 1


func _mode_text() -> String:
	if Session.duel:
		return "düello %dv%d" % [Session.duel_size, Session.duel_size]
	return "av"
