class_name PlayerAdmission
extends Node
## Odaya kabul: bağlanan bir peer'ın oyuncu olup olamayacağına sunucu karar verir.
##
## Sunucuda bilet anahtarı (CROWZI_TICKET_SECRET) tanımlıysa, bağlanan her
## istemci backend'den aldığı imzalı bileti göndermek zorundadır. Geçerli bilet
## gelene kadar peer'a karakter yuvası verilmez; süre dolarsa bağlantı kesilir.
## Anahtar tanımlı değilse (geliştirme, yerel ağ, tek başına deneme) herkes
## misafir olarak kabul edilir ve bu durum loga açıkça yazılır.
##
## Bilinen sınır: kabul edilmemiş bir peer, bağlantısı kesilene kadar (en fazla
## TICKET_TIMEOUT_SECONDS) odanın durum yayınını alabilir; hiçbir şeyi etkileyemez.

## Sunucu: peer oyuncu olarak kabul edildi. user_id backend'deki oyuncu kimliğidir.
signal peer_admitted(peer_id: int, user_id: String)
## Sunucu: kabul edilmiş bir peer ayrıldı.
signal peer_removed(peer_id: int, user_id: String)
## İstemci: sunucu bizi reddetti.
signal rejected(reason: String)

const TICKET_TIMEOUT_SECONDS: float = 5.0

const REASON_NO_TICKET: String = "Giriş bileti gönderilmedi"
const REASON_REPLAYED: String = "Bu bilet daha önce kullanılmış"
## Biletsiz odada istemcinin kimlik göndermesi için beklenen en uzun süre;
## gelmezse peer kimliğiyle misafir olarak alınır.
const GUEST_TIMEOUT_SECONDS: float = 2.0

## Bilet bekleyen peer -> son kabul zamanı (ms, Time.get_ticks_msec).
var _pending: Dictionary[int, int] = {}
## Kabul edilmiş peer -> oyuncu kimliği.
var _users: Dictionary[int, String] = {}
## Kullanılmış bilet nonce'u -> biletin bitiş zamanı (unix saniye).
var _used_nonces: Dictionary[String, int] = {}


func _ready() -> void:
	NetworkEvents.on_server_start.connect(_on_server_start)
	NetworkEvents.on_server_stop.connect(_clear)
	NetworkEvents.on_peer_join.connect(_on_peer_join)
	NetworkEvents.on_peer_leave.connect(_on_peer_leave)
	NetworkEvents.on_client_start.connect(_on_client_start)


func requires_ticket() -> bool:
	return LaunchOptions.ticket_secret != ""


func user_id_of(peer_id: int) -> String:
	return _users.get(peer_id, "")


# --- Sunucu ---

func _on_server_start() -> void:
	_clear()
	if requires_ticket():
		print("[admission] bilet doğrulaması AÇIK")
	else:
		print("[admission] bilet doğrulaması KAPALI (geliştirme modu): bağlanan herkes kabul edilir")


func _on_peer_join(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	var timeout := TICKET_TIMEOUT_SECONDS if requires_ticket() else GUEST_TIMEOUT_SECONDS
	_pending[peer_id] = Time.get_ticks_msec() + int(timeout * 1000.0)


func _on_peer_leave(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	_pending.erase(peer_id)
	if _users.has(peer_id):
		var user_id: String = _users[peer_id]
		_users.erase(peer_id)
		peer_removed.emit(peer_id, user_id)


func _process(_delta: float) -> void:
	if _pending.is_empty():
		return
	var now := Time.get_ticks_msec()
	for peer_id: int in _pending.keys():
		if now >= _pending[peer_id]:
			if requires_ticket():
				_reject(peer_id, REASON_NO_TICKET)
			else:
				_pending.erase(peer_id)
				_admit(peer_id, "misafir-%d" % peer_id)


## İstemcinin bilet göndermesi. Yalnızca sunucuda işlenir; istemciden gelen her
## şey gibi güvenilmez girdidir.
@rpc("any_peer", "call_remote", "reliable")
func _submit_ticket(ticket: String) -> void:
	if not multiplayer.is_server():
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not _pending.has(peer_id):
		return

	var now := int(Time.get_unix_time_from_system())
	var result := MatchTicket.verify(ticket, LaunchOptions.ticket_secret, now)
	if not result["ok"]:
		_reject(peer_id, result["error"])
		return
	_forget_expired_nonces(now)
	if _used_nonces.has(result["nonce"]):
		_reject(peer_id, REASON_REPLAYED)
		return
	_take_over(result["user_id"])

	_used_nonces[result["nonce"]] = result["expires_at"]
	_pending.erase(peer_id)
	_admit(peer_id, result["user_id"])


## Biletsiz odada istemcinin uygulama kimliği (Session.guest_token). Kopup geri
## gelen oyuncu aynı kimlikle tanınır. Güvenilmez girdidir; yalnızca biletsiz
## (geliştirme, yerel ağ) odalarda ve yalnızca yuva eşlemesi için kullanılır.
@rpc("any_peer", "call_remote", "reliable")
func _submit_guest(token: String) -> void:
	if not multiplayer.is_server() or requires_ticket():
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not _pending.has(peer_id):
		return
	_pending.erase(peer_id)
	var clean := token.left(32)
	var valid := clean.length() >= 16 and clean.is_valid_hex_number()
	var user_id := "misafir-" + clean if valid else "misafir-%d" % peer_id
	_take_over(user_id)
	_admit(peer_id, user_id)


## Aynı oyuncu yeniden bağlandıysa eski bağlantı (sunucu kopukluğu henüz
## fark etmemiş olabilir) bırakılır; yeni bağlantı onun yerini alır.
func _take_over(user_id: String) -> void:
	for old_peer: int in _users.keys():
		if _users[old_peer] != user_id:
			continue
		print("[admission] %s yeniden bağlandı, eski bağlantı %d bırakılıyor" % [user_id, old_peer])
		_users.erase(old_peer)
		peer_removed.emit(old_peer, user_id)
		if multiplayer.get_peers().has(old_peer):
			multiplayer.multiplayer_peer.disconnect_peer(old_peer)


func _admit(peer_id: int, user_id: String) -> void:
	_users[peer_id] = user_id
	print("[admission] peer %d kabul edildi, oyuncu=%s" % [peer_id, user_id])
	peer_admitted.emit(peer_id, user_id)


func _reject(peer_id: int, reason: String) -> void:
	_pending.erase(peer_id)
	print("[admission] peer %d reddedildi: %s" % [peer_id, reason])
	_client_rejected.rpc_id(peer_id, reason)
	# Ret mesajının iletilebilmesi için bağlantıyı kısa bir süre sonra kes.
	get_tree().create_timer(0.25).timeout.connect(func() -> void:
		var peer := multiplayer.multiplayer_peer
		if multiplayer.is_server() and multiplayer.get_peers().has(peer_id):
			peer.disconnect_peer(peer_id)
	)


func _forget_expired_nonces(now: int) -> void:
	for nonce: String in _used_nonces.keys():
		if _used_nonces[nonce] <= now:
			_used_nonces.erase(nonce)


func _clear() -> void:
	_pending.clear()
	_users.clear()
	_used_nonces.clear()


# --- İstemci ---

func _on_client_start(_peer_id: int) -> void:
	if Session.ticket != "":
		_submit_ticket.rpc_id(1, Session.ticket)
	else:
		_submit_guest.rpc_id(1, Session.guest_token)


@rpc("authority", "call_remote", "reliable")
func _client_rejected(reason: String) -> void:
	push_warning("[admission] sunucu reddetti: " + reason)
	Session.allow_reconnect = false
	rejected.emit(reason)
