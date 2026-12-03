class_name RewardService
extends Node
## Av ödüllerinin sahibi. Ödülü yalnızca sunucu hesaplar ve backend'e yalnızca
## sunucu yazar; istemci sonucu yalnızca görüntüler.
##
## Akış: av biter (zafer ya da yenilgi) -> sunucu oyuncuların ilerlemesini
## backend'den okur (bugünkü boss sandığı sayısı, kahraman XP'si) -> her
## oyuncu için ayrı XP ve düşüş atar (LootRules, ProgressionRules) ->
## `grant_hunt_reward` RPC'sini sunucu anahtarıyla çağırır -> oyunculara
## sonucu bildirir. Aynı av kimliği (hunt_id) ikinci kez ödül vermediği için
## ağ hatasında istek güvenle yinelenir.
##
## Kalıcı ödül için üç koşul gerekir: bilet doğrulaması açık (oyuncu kimliği
## backend'den geliyor), CROWZI_BACKEND_URL ve CROWZI_BACKEND_HTTP_KEY tanımlı.
## Aksi halde (geliştirme, tek başına deneme) ödül gösterilir ama kaydedilmez.

## İstemci: sunucu ödül sonucunu bildirdi. Anahtarlar için bkz. `_reward_for`.
signal reward_received(reward: Dictionary)

const MAX_ATTEMPTS: int = 3
const RETRY_DELAY_SECONDS: float = 1.5
const REQUEST_TIMEOUT_SECONDS: float = 6.0

@export var hunt: HuntDirector
@export var admission: PlayerAdmission

## Doğrulama testleri için.
var grants_persisted: int = 0
var grants_failed: int = 0

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	hunt.hunt_ended.connect(_on_hunt_ended)


func can_persist() -> bool:
	return admission.requires_ticket() and LaunchOptions.server_backend_url != "" \
			and LaunchOptions.server_backend_key != ""


func _on_hunt_ended(hunt_id: String, players: Array[Player], victory: bool,
		waves_cleared: int, boss_defeated: bool) -> void:
	if not multiplayer.is_server():
		return
	# Oyuncu, kahraman ve kimlik avın bittiği anda alınır; istekler beklerken
	# yeni av başlasa ya da oyuncu çıksa da ödül doğru kişiye gider.
	var entries: Array[Dictionary] = []
	for player in players:
		if player.peer_id == 0 or CompanionRules.is_companion(player.peer_id):
			continue
		entries.append({"peer_id": player.peer_id, "user_id": admission.user_id_of(player.peer_id),
			"hero": HeroCatalog.id_of(player.hero)})
	if entries.is_empty():
		return

	var persist := can_persist()
	var progress: Dictionary = {}
	var today := LootRules.today_utc()
	var user_ids: Array[String] = []
	for entry in entries:
		if entry["user_id"] != "":
			user_ids.append(entry["user_id"])
	if persist and not user_ids.is_empty():
		var response: Dictionary = await _call("server_get_progress", {"user_ids": user_ids})
		if response.is_empty():
			push_warning("[reward] ilerleme okunamadı; boss sandığı azaltılmış sayılacak")
		else:
			today = str(response.get("today", today))
			var read: Variant = response.get("progress", {})
			progress = read if read is Dictionary else {}

	var xp := ProgressionRules.hunt_xp(victory, waves_cleared, boss_defeated)
	var grants: Array[Dictionary] = []
	for entry in entries:
		var user_id: String = entry["user_id"]
		var known: bool = progress.has(user_id)
		var own: Dictionary = progress.get(user_id, {}) if known else {}
		var chests := LootRules.boss_chests_today(own, today)
		# İlerleme okunamadıysa sınırı aşmamak için sandık azaltılmış sayılır.
		if persist and user_id != "" and not known:
			chests = LootRules.daily_boss_chests()
		var loot := LootRules.roll(victory, boss_defeated, chests, _rng)
		entry["reward"] = _reward_for(loot, xp, entry["hero"], LootRules.hero_xp(own, entry["hero"]),
				chests, known)
		if user_id != "":
			grants.append({"user_id": user_id, "gold": loot["gold"], "hero": entry["hero"],
				"xp": xp, "materials": loot["materials"], "boss_chest": loot["boss_chest"]})

	var persisted := false
	if persist and not grants.is_empty():
		persisted = not (await _call("grant_hunt_reward", {"hunt_id": hunt_id, "grants": grants})).is_empty()
		if persisted:
			grants_persisted += grants.size()
		else:
			grants_failed += grants.size()

	for entry in entries:
		var reward: Dictionary = entry["reward"]
		reward["persisted"] = persisted and entry["user_id"] != ""
		print("[reward] av=%s oyuncu=%d zafer=%s altın=%d xp=%d malzeme=%s sandık=%s kaydedildi=%s" % [
			hunt_id, entry["peer_id"], victory, reward["gold"], reward["xp"],
			JSON.stringify(reward["materials"]), reward["boss_chest"], reward["persisted"]])
		var peer_id: int = entry["peer_id"]
		# Oda sahibi (tek başına deneme) kendi sürecindedir; RPC yerine doğrudan bildir.
		if peer_id == multiplayer.get_unique_id():
			reward_received.emit(reward)
		elif multiplayer.get_peers().has(peer_id):
			_client_reward.rpc_id(peer_id, reward)
	print("[reward] av=%s oyuncu=%d kayıt=%d kaydedildi=%s" % [hunt_id, entries.size(), grants.size(), persisted])


## İstemciye gönderilen ödül özeti.
## `xp_known`: kahramanın önceki XP'si backend'den okundu mu (seviye gösterilsin mi).
static func _reward_for(loot: Dictionary, xp: int, hero: String, xp_before: int,
		chests_before: int, xp_known: bool) -> Dictionary:
	var xp_after := xp_before + xp
	var progress := ProgressionRules.level_progress(xp_after)
	var chests := chests_before + (1 if loot["boss_chest"] else 0)
	return {
		"gold": loot["gold"], "materials": loot["materials"], "xp": xp, "hero": hero,
		"level_known": xp_known,
		"level_before": ProgressionRules.level_for_xp(xp_before),
		"level": ProgressionRules.level_for_xp(xp_after),
		"level_xp": progress[0], "level_xp_needed": progress[1],
		"boss_chest": loot["boss_chest"], "reduced": loot["reduced"],
		"boss_chests_today": chests, "boss_chests_limit": LootRules.daily_boss_chests(),
		"persisted": false,
	}


## Backend RPC'sini sunucu anahtarıyla çağırır. Başarıda yanıt gövdesi, başarısızlıkta
## boş sözlük döner. Ağ hatası birkaç kez yinelenir; 4xx yinelenmez.
func _call(rpc_name: String, body: Dictionary) -> Dictionary:
	var url := "%s/v2/rpc/%s?http_key=%s&unwrap" % [
		LaunchOptions.server_backend_url, rpc_name, LaunchOptions.server_backend_key.uri_encode()]
	var text := JSON.stringify(body)
	for attempt in MAX_ATTEMPTS:
		var http := HTTPRequest.new()
		http.timeout = REQUEST_TIMEOUT_SECONDS
		add_child(http)
		var err := http.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, text)
		if err == OK:
			var response: Array = await http.request_completed
			http.queue_free()
			if response[0] == HTTPRequest.RESULT_SUCCESS and response[1] == 200:
				var parsed: Variant = JSON.parse_string((response[3] as PackedByteArray).get_string_from_utf8())
				return parsed if parsed is Dictionary and not (parsed as Dictionary).is_empty() else {"ok": true}
			push_warning("[reward] %s başarısız (deneme %d, sonuç %d, HTTP %d)" % [
				rpc_name, attempt + 1, response[0], response[1]])
			# İstek geçersizse (4xx) yinelemek sonucu değiştirmez.
			if response[1] >= 400 and response[1] < 500:
				return {}
		else:
			http.queue_free()
			push_warning("[reward] %s başlatılamadı (hata %d)" % [rpc_name, err])
		await get_tree().create_timer(RETRY_DELAY_SECONDS).timeout
	return {}


@rpc("authority", "call_remote", "reliable")
func _client_reward(reward: Dictionary) -> void:
	reward_received.emit(reward)
