class_name RewardService
extends Node
## Av ödüllerinin sahibi. Ödülü yalnızca sunucu hesaplar ve backend'e yalnızca
## sunucu yazar; istemci sonucu yalnızca görüntüler.
##
## Akış: av zaferle biter -> sunucu odadaki oyuncuların ödülünü hesaplar ->
## backend'deki `grant_hunt_reward` RPC'sini sunucu anahtarıyla çağırır ->
## oyunculara sonucu bildirir. Aynı av kimliği (hunt_id) ikinci kez ödül
## vermediği için ağ hatasında istek güvenle yinelenir.
##
## Kalıcı ödül için üç koşul gerekir: bilet doğrulaması açık (oyuncu kimliği
## backend'den geliyor), CROWZI_BACKEND_URL ve CROWZI_BACKEND_HTTP_KEY tanımlı.
## Aksi halde (geliştirme, tek başına deneme) ödül gösterilir ama kaydedilmez.

## İstemci: sunucu ödül sonucunu bildirdi.
signal reward_received(gold: int, persisted: bool)

const MAX_ATTEMPTS: int = 3
const RETRY_DELAY_SECONDS: float = 1.5
const REQUEST_TIMEOUT_SECONDS: float = 6.0

@export var hunt: HuntDirector
@export var admission: PlayerAdmission

## Doğrulama testleri için.
var grants_persisted: int = 0
var grants_failed: int = 0


func _ready() -> void:
	hunt.hunt_won.connect(_on_hunt_won)


func can_persist() -> bool:
	return admission.requires_ticket() and LaunchOptions.server_backend_url != "" \
			and LaunchOptions.server_backend_key != ""


func _on_hunt_won(hunt_id: String, players: Array[Player]) -> void:
	if not multiplayer.is_server():
		return
	# PLACEHOLDER: Herkese sabit altın. Katkıya, zorluğa ve ödül tablosuna göre
	# hesaplama ekonomi fazında gelecek.
	var gold := Balance.HUNT_REWARD_GOLD
	var peers: Array[int] = []
	var grants: Array[Dictionary] = []
	for player in players:
		if player.peer_id == 0:
			continue
		peers.append(player.peer_id)
		var user_id := admission.user_id_of(player.peer_id)
		if user_id != "":
			grants.append({"user_id": user_id, "gold": gold})

	var persisted := false
	if can_persist() and not grants.is_empty():
		persisted = await _persist(hunt_id, grants)
		if persisted:
			grants_persisted += grants.size()
		else:
			grants_failed += grants.size()
	print("[reward] av=%s oyuncu=%d altın=%d kaydedildi=%s" % [hunt_id, peers.size(), gold, persisted])

	for peer_id in peers:
		# Oda sahibi (tek başına deneme) kendi sürecindedir; RPC yerine doğrudan bildir.
		if peer_id == multiplayer.get_unique_id():
			reward_received.emit(gold, persisted)
		elif multiplayer.get_peers().has(peer_id):
			_client_reward.rpc_id(peer_id, gold, persisted)


func _persist(hunt_id: String, grants: Array[Dictionary]) -> bool:
	var url := "%s/v2/rpc/grant_hunt_reward?http_key=%s&unwrap" % [
		LaunchOptions.server_backend_url, LaunchOptions.server_backend_key.uri_encode()]
	var body := JSON.stringify({"hunt_id": hunt_id, "grants": grants})
	for attempt in MAX_ATTEMPTS:
		var http := HTTPRequest.new()
		http.timeout = REQUEST_TIMEOUT_SECONDS
		add_child(http)
		var err := http.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, body)
		if err == OK:
			var response: Array = await http.request_completed
			http.queue_free()
			if response[0] == HTTPRequest.RESULT_SUCCESS and response[1] == 200:
				return true
			push_warning("[reward] backend isteği başarısız (deneme %d, sonuç %d, HTTP %d)" % [
				attempt + 1, response[0], response[1]])
			# İstek geçersizse (4xx) yinelemek sonucu değiştirmez.
			if response[1] >= 400 and response[1] < 500:
				return false
		else:
			http.queue_free()
			push_warning("[reward] backend isteği başlatılamadı (hata %d)" % err)
		await get_tree().create_timer(RETRY_DELAY_SECONDS).timeout
	return false


@rpc("authority", "call_remote", "reliable")
func _client_reward(gold: int, persisted: bool) -> void:
	reward_received.emit(gold, persisted)
