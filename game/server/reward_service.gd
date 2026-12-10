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

@export var hunt: HuntDirector
@export var admission: PlayerAdmission
## Ödül kaydedilince kahramanın yeni XP'si buraya bildirilir (seviye hemen işler).
@export var progress_service: ProgressService

## Doğrulama testleri için.
var grants_persisted: int = 0
var grants_failed: int = 0

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	hunt.hunt_ended.connect(_on_hunt_ended)


func can_persist() -> bool:
	return ServerBackend.enabled(admission)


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
			"hero": HeroCatalog.id_of(player.hero),
			"test": TestSave.applies_to(player.peer_id, multiplayer.get_unique_id()),
			# Karga Yoldaş'ın avda topladığı altın (bkz. CoinDrops).
			"coin_gold": CoinDrops.current.gold_of(player.peer_id) if CoinDrops.current != null else 0,
			# Hazine Kargası yakalandıysa bonus altın (bkz. TreasureCrowServer).
			"treasure_gold": TreasureCrowServer.current.gold_of(player.peer_id) \
					if TreasureCrowServer.current != null else 0})
	if entries.is_empty():
		return
	# Bossu yenilen bölüm, sıradakinin kilidini açar (bkz. HuntChapters.cleared_after).
	var chapter := hunt.chapter
	# Eğitim Avı bölümü bitmiş saymaz (Bölüm 1 asıl haliyle oynanmalı); altın,
	# XP ve Sezon Yolu puanı yine verilir.
	var chapter_won := victory and boss_defeated and not HuntChapters.tutorial
	# Zorluk kademesi altını ve XP'yi artırır (kulede hep Normal).
	var tier := DifficultyRules.NORMAL if hunt.tower else hunt.tier

	var persist := can_persist()
	var progress: Dictionary = {}
	var today := LootRules.today_utc()
	var user_ids: Array[String] = []
	for entry in entries:
		if entry["user_id"] != "":
			user_ids.append(entry["user_id"])
	if persist and not user_ids.is_empty():
		var response: Dictionary = await ServerBackend.call_rpc(self, "server_get_progress", {"user_ids": user_ids})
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
		if entry["test"]:
			known = true
			own = TestSave.shared().progress()
		var chests := LootRules.boss_chests_today(own, today)
		# İlerleme okunamadıysa sınırı aşmamak için sandık azaltılmış sayılır.
		if persist and user_id != "" and not known:
			chests = LootRules.daily_boss_chests()
		var cleared := HuntChapters.cleared_of(own)
		# Daha önce bossu yenilmiş bölümü tekrar oynayan az ödül alır (bkz. LootRules.replay).
		# Kulede bölüm yalnızca haritadır; tekrar indirimi uygulanmaz.
		# Zor ve Kâbus tekrar indirimi almaz: kademenin kendisi zorluk ister.
		var replay := known and not hunt.tower and not hunt.daily and tier == DifficultyRules.NORMAL \
				and LootRules.is_replay(chapter, cleared)
		var loot := LootRules.roll(victory, boss_defeated, chests, _rng)
		var hero_xp := xp
		var coin_gold := int(entry["coin_gold"])
		if entry["test"]:
			# Krallık (yalnızca av): Kütüphane XP'yi, Karga Yuvası Yoldaş'ın
			# topladığı her parayı artırır.
			var kingdom := TestSave.shared().kingdom_state()
			hero_xp = KingdomRules.hunt_xp(xp, kingdom)
			var coins := coin_gold / maxi(PetRules.coin_gold(), 1)
			coin_gold += coins * int(KingdomRules.effect(kingdom, "pet_gold"))
		loot["gold"] = int(loot["gold"]) + coin_gold
		var item := GearRules.roll_item(_chest_kind(victory, loot), entry["hero"],
				GearRules.since_epic(own), _rng)
		if replay:
			loot = LootRules.replay(loot)
			hero_xp = LootRules.replay_xp(hero_xp)
			item = {}
		loot["gold"] = DifficultyRules.scaled(int(loot["gold"]), tier)
		# Hazine Kargası'nın altını tekrar indiriminden ve kademeden etkilenmez.
		loot["gold"] = int(loot["gold"]) + int(entry["treasure_gold"])
		hero_xp = DifficultyRules.scaled(hero_xp, tier)
		entry["xp"] = hero_xp
		entry["reward"] = _reward_for(loot, hero_xp, entry["hero"], LootRules.hero_xp(own, entry["hero"]),
				chests, known)
		entry["reward"]["item"] = item
		entry["reward"]["replay"] = replay
		entry["reward"]["tier"] = tier
		# Kademe ilk kez bitti: bölüme yeni yıldız, varsa sıradaki kademe açılır.
		if chapter_won and known and tier > DifficultyRules.NORMAL \
				and DifficultyRules.best_cleared(own, chapter) == tier - 1:
			entry["reward"]["tier_cleared"] = DifficultyRules.display_name(tier)
		var first_clear := chapter_won and known and not hunt.tower \
				and HuntChapters.cleared_after(cleared, chapter) > cleared
		if first_clear and chapter + 1 < HuntChapters.count():
			entry["reward"]["chapter_unlocked"] = HuntChapters.display_name(chapter + 1)
		# Hikâye: bossu ilk kez yenilen bölümün Taç Tüyü (tüy sayısı = chapters_cleared).
		if first_clear:
			entry["reward"]["feather"] = chapter
		if entry["test"]:
			# PLACEHOLDER (TEST MODU): backend yok; ödül cihazdaki test kaydına yazılır.
			# Sezon Yolu puanı şimdilik yalnızca test kaydında tutulur (Nakama'da henüz yok).
			var royal := bool(SeasonRules.state_of(own, today).get("royal", false))
			var pass_points := 0 if replay else SeasonRules.hunt_points(victory, boss_defeated, royal)
			entry["reward"]["pass_points"] = pass_points
			TestSave.shared().grant({"gold": loot["gold"], "hero": entry["hero"], "xp": hero_xp,
				"materials": loot["materials"], "boss_chest": loot["boss_chest"], "item": item,
				"chapter_cleared": chapter if chapter_won else -1, "pass_points": pass_points,
				"tier_cleared": tier if chapter_won else -1})
			entry["reward"]["test_save"] = true
		elif user_id != "":
			var grant := {"user_id": user_id, "gold": loot["gold"], "hero": entry["hero"],
				"xp": hero_xp, "materials": loot["materials"], "boss_chest": loot["boss_chest"]}
			if chapter_won:
				grant["chapter_cleared"] = chapter
				# PLACEHOLDER: kademe kaydı (tier_clears) şimdilik yalnızca test
				# kaydında; Nakama modülü hosting ile eklenecek.
			if not item.is_empty():
				grant["item"] = {"template": item["template"], "rarity": item["rarity"], "level": 1,
					"perks": item.get("perks", [])}
			grants.append(grant)

	var persisted := false
	if persist and not grants.is_empty():
		persisted = not (await ServerBackend.call_rpc(self, "grant_hunt_reward", {"hunt_id": hunt_id, "grants": grants})).is_empty()
		if persisted:
			grants_persisted += grants.size()
			if progress_service != null:
				for grant in grants:
					progress_service.note_xp(grant["user_id"], grant["hero"], grant["xp"])
		else:
			grants_failed += grants.size()

	for entry in entries:
		var reward: Dictionary = entry["reward"]
		reward["persisted"] = (persisted and entry["user_id"] != "") or reward.get("test_save", false)
		print("[reward] av=%s oyuncu=%d zafer=%s altın=%d xp=%d malzeme=%s sandık=%s eşya=%s kaydedildi=%s" % [
			hunt_id, entry["peer_id"], victory, reward["gold"], reward["xp"],
			JSON.stringify(reward["materials"]), reward["boss_chest"],
			(reward["item"] as Dictionary).get("rarity", "-") + ":" + str((reward["item"] as Dictionary).get("template", "-")),
			reward["persisted"]])
		var peer_id: int = entry["peer_id"]
		# Oda sahibi (tek başına deneme) kendi sürecindedir; RPC yerine doğrudan bildir.
		if peer_id == multiplayer.get_unique_id():
			reward_received.emit(reward)
		elif multiplayer.get_peers().has(peer_id):
			_client_reward.rpc_id(peer_id, reward)
	print("[reward] av=%s oyuncu=%d kayıt=%d kaydedildi=%s" % [hunt_id, entries.size(), grants.size(), persisted])
	if progress_service != null:
		progress_service.apply_levels()


## Düşüş tablosu türü: boss sandığı, azaltılmış sandık, bosssuz zafer ya da yenilgi ("").
static func _chest_kind(victory: bool, loot: Dictionary) -> String:
	if loot["boss_chest"]:
		return "reduced_chest" if loot["reduced"] else "boss_chest"
	return "victory" if victory else ""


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


@rpc("authority", "call_remote", "reliable")
func _client_reward(reward: Dictionary) -> void:
	reward_received.emit(reward)
