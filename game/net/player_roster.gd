class_name PlayerRoster
extends Node
## Oda kadrosu: hangi oyuncunun hangi karakter yuvasını (slot) kullandığını
## sunucu belirler ve istemcilere bildirir.
##
## Karakterler çalışma anında oluşturulmaz. Sahnede en baştan Session.SLOTS adet
## yuva vardır ve her süreçte aynı düğüm yollarıyla bulunur. Böylece bir
## istemci, henüz "oluşturmadığı" bir karaktere ait ağ verisi alamaz (Faz 0'da
## görülen yarış durumu). Yuvanın sahibi her zaman sunucudur; yalnızca Input
## düğümünün sahibi atanan oyuncudur.

signal avatar_assigned(avatar: Player)
signal avatar_released(peer_id: int)
## Bir oyuncunun kahramanı ya da adı değişti (yalnızca görünüm).
signal profile_changed(avatar: Player)
## Sunucu: kopan oyuncu geri geldi; yuvası `old_peer_id`den `new_peer_id`ye geçti.
signal peer_rebound(old_peer_id: int, new_peer_id: int)
## Sunucu: oyuncu kabul edildi, yuvası bildirilmeden hemen önce. Dinleyen,
## oyuncuya güvenilir (reliable) bilgi gönderirse bu yuva bildiriminden önce varır.
signal peer_admitting(peer_id: int)

@export var slot_root: Node
@export var combat_server: CombatServer
@export var admission: PlayerAdmission

## Yerel oyuncunun girdi kaynağını üreten fonksiyon: func(avatar: Player) -> InputSource.
## Sahne (arena) tarafından verilir; kadro, klavye veya dokunmatik gibi
## ayrıntıları bilmez.
var input_source_factory: Callable

var slots: Array[Player] = []
## peer_id -> karakter (yalnızca atanmış yuvalar).
var avatars: Dictionary[int, Player] = {}
## Sunucu: bağlantısı kopan oyuncuların tutulan yuvaları.
## user_id -> {"slot": int, "until_ms": int}. Süre dolunca yuva boşalır.
var _held: Dictionary[String, Dictionary] = {}
## Yapay zekâ rakiplerin adlarını ve kahramanlarını karıştıran tohum (oda
## açılınca yenilenir; her maç başka adlar).
var _name_seed: int = 0


func _ready() -> void:
	for child in slot_root.get_children():
		var avatar := child as Player
		if avatar == null:
			continue
		avatar.slot = slots.size()
		avatar.spawn_point = spawn_position(slots.size())
		avatar.position = avatar.spawn_point
		avatar.profile_changed.connect(func() -> void: profile_changed.emit(avatar))
		avatar.assign(0)
		if combat_server != null:
			avatar.melee_swing.connect(combat_server.resolve_attack)
			avatar.skill_used.connect(combat_server.resolve_skill)
		slots.append(avatar)
	assert(slots.size() == Session.SLOTS, "Sahnede Session.SLOTS kadar yuva olmalı")

	NetworkEvents.on_server_start.connect(_on_server_start)
	# Yuva yalnızca sunucunun kabul ettiği (bileti doğrulanan) oyunculara verilir.
	admission.peer_admitted.connect(_on_peer_admitted)
	admission.peer_removed.connect(_on_peer_removed)
	NetworkEvents.on_client_stop.connect(_release_all)
	NetworkEvents.on_server_stop.connect(_release_all)


## Yuvanın doğuş noktası. Her süreç aynı noktayı hesaplar.
static func spawn_position(slot: int) -> Vector3:
	# MAX_PLAYERS üstündeki yuvalar yalnızca Kuzgun Kapışı içindir; onların
	# doğuş noktasını ShowdownRules verir.
	var seat := posmod(slot, Session.MAX_PLAYERS)
	return Vector3((seat - (Session.MAX_PLAYERS - 1) * 0.5) * 2.0, 0.0, 5.0)


func local_avatar() -> Player:
	return avatars.get(multiplayer.get_unique_id())


func slot_of(peer_id: int) -> int:
	for i in slots.size():
		if slots[i].peer_id == peer_id:
			return i
	return -1


func free_slot() -> int:
	return slot_of(0)


# --- Sunucu ---

func _on_server_start() -> void:
	_name_seed = randi() % 100000
	# Tek başına deneme veya yerel ağda oda kurma: sunucu olan cihaz da oynar.
	if Session.host_plays:
		var slot := free_slot()
		if slot >= 0:
			_apply(slot, 1)
		_sync_companions()


func _on_peer_admitted(peer_id: int, user_id: String) -> void:
	peer_admitting.emit(peer_id)
	if _held.has(user_id):
		_resume(peer_id, user_id)
		return
	# Düello odası takım boyutuna göre dolar (1v1'de 2 kişi).
	if Session.duel and _humans() >= DuelRules.seats(Session.duel_size):
		push_warning("[roster] düello odası dolu, peer %d reddedildi" % peer_id)
		multiplayer.multiplayer_peer.disconnect_peer(peer_id)
		return
	# Ek yuvalar (MAX_PLAYERS üstü) yapay zekâ rakipler içindir: gerçek oyuncu
	# sayısı ağ sınırını aşmaz. Kuzgun Kapışı'na kimse katılamaz.
	if Session.showdown or _humans() >= Session.MAX_PLAYERS:
		push_warning("[roster] oda dolu, peer %d reddedildi" % peer_id)
		multiplayer.multiplayer_peer.disconnect_peer(peer_id)
		return
	# Arkadaş geldi: yoldaşlar yerini ona bırakır.
	_sync_companions(1)
	var slot := free_slot()
	if slot < 0:
		# ENet zaten MAX_PLAYERS ile sınırlar; bu ikinci bir güvenliktir.
		push_warning("[roster] oda dolu, peer %d reddedildi" % peer_id)
		multiplayer.multiplayer_peer.disconnect_peer(peer_id)
		return

	# Yeni gelen oyuncuya mevcut kadroyu ve görünümleri bildir.
	for i in slots.size():
		if slots[i].peer_id != 0:
			_client_assign.rpc_id(peer_id, i, slots[i].peer_id)
			_client_profile.rpc_id(peer_id, i, slots[i].hero, slots[i].display_name)
			_client_costume.rpc_id(peer_id, i, slots[i].costume)

	_apply(slot, peer_id)
	_client_assign.rpc(slot, peer_id)


func _on_peer_removed(peer_id: int, user_id: String) -> void:
	var slot := slot_of(peer_id)
	if slot < 0:
		return
	# Bağlantı koptu: yuva bir süre tutulur, oyuncu dönerse kaldığı yerden
	# devam eder (can, konum, yerde olma durumu korunur). Karakter bu sürede
	# durur; düşmanlar ona da saldırabilir, takım arkadaşları kaldırabilir.
	_held[user_id] = {
		"slot": slot,
		"until_ms": Time.get_ticks_msec() + int(Session.RECONNECT_HOLD_SECONDS * 1000.0),
	}
	_set_held_input(slot)
	_client_hold.rpc(slot)
	print("[roster] yuva %d tutuluyor (%s, %d sn)" % [slot, user_id, int(Session.RECONNECT_HOLD_SECONDS)])


func _process(_delta: float) -> void:
	if _held.is_empty() or not multiplayer.is_server():
		return
	var now := Time.get_ticks_msec()
	for user_id: String in _held.keys():
		if now < int(_held[user_id]["until_ms"]):
			continue
		var slot: int = _held[user_id]["slot"]
		_held.erase(user_id)
		print("[roster] yuva %d bırakıldı: %s geri dönmedi" % [slot, user_id])
		_apply(slot, 0)
		_client_assign.rpc(slot, 0)
		_sync_companions()


## Kopan oyuncu geri geldi: tutulan yuvası yeni bağlantısına verilir, durumu
## sıfırlanmaz.
func _resume(peer_id: int, user_id: String) -> void:
	var slot: int = _held[user_id]["slot"]
	_held.erase(user_id)
	for i in slots.size():
		if slots[i].peer_id != 0:
			_client_assign.rpc_id(peer_id, i, slots[i].peer_id if i != slot else peer_id)
			_client_profile.rpc_id(peer_id, i, slots[i].hero, slots[i].display_name)
			_client_costume.rpc_id(peer_id, i, slots[i].costume)
	var old_peer := slots[slot].peer_id
	_rebind(slot, peer_id)
	peer_rebound.emit(old_peer, peer_id)
	for other in multiplayer.get_peers():
		if other != peer_id:
			_client_rebind.rpc_id(other, slot, peer_id)
	print("[roster] yeniden bağlandı: yuva %d -> peer %d (%s), can %d" % [
		slot, peer_id, user_id, slots[slot].health])


# --- Yapay zekâ takım arkadaşları (yalnızca sunucu) ---

## Yoldaş sayısını yeniden hesaplar (ör. bekleme odası başlayınca).
func sync_companions() -> void:
	_sync_companions()


## Bu cihazın oyuncusu kahramanını ya da adını değiştirdi (LocalProfile):
## sunucuya bildirir (bekleme odasında kahraman seçimi).
func refresh_local_profile() -> void:
	var slot := slot_of(multiplayer.get_unique_id())
	if slot < 0 or not _peer_is_usable():
		return
	print("[roster] kahraman seçildi: %s" % HeroCatalog.name_of(LocalProfile.hero))
	if multiplayer.is_server():
		_set_profile(slot, LocalProfile.hero, LocalProfile.player_name)
	else:
		_submit_profile.rpc_id(1, LocalProfile.hero, LocalProfile.player_name)


## Yoldaş sayısını CompanionRules'a göre ayarlar: fazlasını çıkarır, eksikse
## boş yuvalara ekler. `incoming_humans`: birazdan yuva alacak gerçek oyuncular.
func _sync_companions(incoming_humans: int = 0) -> void:
	if not multiplayer.is_server():
		return
	var humans := incoming_humans
	var companions: Array[int] = []
	var free := 0
	for avatar in slots:
		if avatar.peer_id > 0:
			humans += 1
		elif CompanionRules.is_companion(avatar.peer_id):
			companions.append(avatar.peer_id)
		else:
			free += 1
	var room := free + companions.size() - incoming_humans
	var want := CompanionRules.desired_count(Session.host_plays,
		LocalProfile.companion or LaunchOptions.companion, humans, room)
	if Session.duel:
		# Düelloda iki takım botlarla tamamlanır (ayar kapalı olsa da).
		want = CompanionRules.duel_count(Session.host_plays, Session.duel_size, humans, room)
	if Session.showdown:
		# Kuzgun Kapışı: 10 kişiye yapay zekâ rakiplerle tamamlanır.
		want = clampi(ShowdownRules.player_count() - humans, 0, maxi(room, 0)) if Session.host_plays else 0
	if Session.room_wait:
		# Bekleme odası: oyun başlamadan bot gelmez; sonra yalnızca oda sahibi
		# "Botlarla başla" dediyse gelir (bkz. RoomGate).
		want = 0
		if Session.host_plays and Session.room_bots and not RoomGate.is_gathering():
			want = RoomRules.bot_count(Session.duel, Session.duel_size, humans, room)
	while companions.size() > want:
		var slot := slot_of(companions.pop_back())
		_apply(slot, 0)
		_client_assign.rpc(slot, 0)
		print("[roster] yapay zekâ takım arkadaşı çıktı: yuva %d" % slot)
	while companions.size() < want:
		var slot := free_slot()
		if slot < 0:
			return
		var used: Array[int] = []
		used.assign(avatars.keys())
		var id := CompanionRules.next_id(used)
		_apply(slot, id)
		_client_assign.rpc(slot, id)
		var taken: Array[int] = []
		var names: Array[String] = []
		for avatar: Player in avatars.values():
			if avatar.peer_id != id:
				taken.append(avatar.hero)
				names.append(avatar.display_name)
		if Session.duel or Session.showdown:
			# Kapışma ve düelloda yapay zekâ gerçek oyuncu gibi görünür: kendi
			# adı ve kahramanı vardır, hiçbir yerde "bot" yazmaz (bkz. RivalNames).
			var picked := RivalNames.pick(1, _name_seed + companions.size(), names)
			var hero := posmod(_name_seed + companions.size() * 7, HeroCatalog.count())
			_set_profile(slot, hero, picked[0] if not picked.is_empty() else "Oyuncu")
		else:
			_set_profile(slot, CompanionRules.pick_hero(taken, companions.size()),
				CompanionRules.display_name(companions.size()))
		companions.append(id)
		print("[roster] yapay zekâ takım arkadaşı yuva %d -> %d" % [slot, id])


func _humans() -> int:
	var count := 0
	for avatar in slots:
		if avatar.peer_id > 0:
			count += 1
	return count


## İstemcinin görünüm isteği (kahraman ve ad). Yalnızca sunucuda işlenir;
## değerler temizlenir ve herkese bildirilir. Oyun kurallarını etkilemez.
@rpc("any_peer", "call_remote", "reliable")
func _submit_profile(hero: int, player_name: String) -> void:
	if not multiplayer.is_server():
		return
	var slot := slot_of(multiplayer.get_remote_sender_id())
	if slot < 0:
		return
	_set_profile(slot, hero, player_name)


func _set_profile(slot: int, hero: int, player_name: String) -> void:
	var clean_hero := ProfileRules.clean_hero(hero)
	var clean_name := ProfileRules.clean_name(player_name)
	slots[slot].set_profile(clean_hero, clean_name)
	_client_profile.rpc(slot, clean_hero, clean_name)


# --- İstemci ---

## Sunucu: yuvanın sahibi koptu, karakter girdisiz bekliyor.
@rpc("authority", "call_remote", "reliable")
func _client_hold(slot: int) -> void:
	if slot >= 0 and slot < slots.size():
		_set_held_input(slot)


## Sunucu: tutulan yuva geri dönen oyuncunun yeni bağlantısına geçti.
@rpc("authority", "call_remote", "reliable")
func _client_rebind(slot: int, peer_id: int) -> void:
	if slot >= 0 and slot < slots.size():
		_rebind(slot, peer_id)

## Yalnızca sunucu: yuvanın kostümünü ayarlar ve herkese bildirir. Kostümü
## sunucu oyuncunun kaydından seçer (bkz. ProgressService.apply_levels).
func set_costume(slot: int, costume_id: String) -> void:
	if not multiplayer.is_server() or slot < 0 or slot >= slots.size():
		return
	if slots[slot].costume == costume_id:
		return
	slots[slot].costume = costume_id
	_client_costume.rpc(slot, costume_id)


@rpc("authority", "call_remote", "reliable")
func _client_costume(slot: int, costume_id: String) -> void:
	if slot < 0 or slot >= slots.size():
		return
	var hero_id := HeroCatalog.id_of(slots[slot].hero)
	slots[slot].costume = costume_id if CostumeRules.hero_of(costume_id) == hero_id else ""


## Sunucudan gelen görünüm bilgisi.
@rpc("authority", "call_remote", "reliable")
func _client_profile(slot: int, hero: int, player_name: String) -> void:
	if slot < 0 or slot >= slots.size():
		return
	slots[slot].set_profile(ProfileRules.clean_hero(hero), ProfileRules.clean_name(player_name))


## Sunucudan gelen kadro değişikliği. Yalnızca sunucu (authority) çağırabilir.
@rpc("authority", "call_remote", "reliable")
func _client_assign(slot: int, peer_id: int) -> void:
	if slot < 0 or slot >= slots.size():
		return
	_apply(slot, peer_id)


# --- Ortak ---

func _apply(slot: int, peer_id: int) -> void:
	var avatar := slots[slot]
	var previous := avatar.peer_id
	if previous == peer_id:
		return
	if previous != 0:
		avatars.erase(previous)

	avatar.assign(peer_id)
	var input := avatar.input
	# Boş yuvanın girdisi sunucuya aittir ve her zaman sıfırdır.
	# Yoldaşların girdisi de sunucuda üretilir.
	input.set_multiplayer_authority(peer_id if peer_id > 0 else 1)
	input.source = null
	input.movement = Vector2.ZERO
	input.attack = false
	input.dodge = false
	input.skill = false
	if CompanionRules.is_companion(peer_id) and multiplayer.is_server():
		if Session.showdown:
			input.source = ShowdownBotInputSource.new(avatar, get_tree(), posmod(-peer_id * 37 + _name_seed, 1000))
		else:
			input.source = CompanionInputSource.new(avatar, get_tree())
	elif peer_id != 0 and _peer_is_usable() and peer_id == multiplayer.get_unique_id():
		input.source = _make_input_source(avatar)
		# Bu cihazın oyuncusu: seçtiği kahramanı ve adını sunucuya bildirir.
		LocalProfile.load_once(LaunchOptions.hero, LaunchOptions.player_name)
		if multiplayer.is_server():
			_set_profile(slot, LocalProfile.hero, LocalProfile.player_name)
		else:
			_submit_profile.rpc_id(1, LocalProfile.hero, LocalProfile.player_name)
	# Sunucu bağlantıyı kestiyse peer artık etkin değildir; netfox'a yeniden
	# kayıt yalnızca etkin (ya da çevrimdışı) oturumda yapılır.
	if _peer_is_usable():
		avatar.rollback_synchronizer.process_authority()

	if previous != 0:
		avatar_released.emit(previous)
	if peer_id != 0:
		avatars[peer_id] = avatar
		print("[roster] yuva %d -> peer %d" % [slot, peer_id])
		avatar_assigned.emit(avatar)


## Kopan oyuncunun karakteri: girdisi sunucuya geçer ve sıfırdır.
func _set_held_input(slot: int) -> void:
	var input := slots[slot].input
	input.set_multiplayer_authority(1)
	input.source = null
	input.movement = Vector2.ZERO
	input.attack = false
	input.dodge = false
	input.skill = false
	if _peer_is_usable():
		slots[slot].rollback_synchronizer.process_authority()


## Yuvayı durumunu sıfırlamadan yeni bir peer'a bağlar (yeniden bağlanma).
func _rebind(slot: int, peer_id: int) -> void:
	var avatar := slots[slot]
	avatars.erase(avatar.peer_id)
	avatar.peer_id = peer_id
	avatars[peer_id] = avatar
	avatar.input.set_multiplayer_authority(peer_id)
	if _peer_is_usable():
		avatar.rollback_synchronizer.process_authority()


func _peer_is_usable() -> bool:
	var peer := multiplayer.multiplayer_peer
	return peer != null \
			and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


func _release_all() -> void:
	_held.clear()
	for i in slots.size():
		_apply(i, 0)


func _make_input_source(avatar: Player) -> InputSource:
	if input_source_factory.is_valid():
		return input_source_factory.call(avatar)
	return InputSource.new()
