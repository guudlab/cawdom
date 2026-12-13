class_name TestSave
extends RefCounted
## PLACEHOLDER (TEST MODU): Backend (Nakama) yokken ilerlemeyi cihazda saklar.
##
## Sunucu barındırma (hosting) gelene kadar telefonda XP, seviye, altın,
## malzeme ve eşyaların kalıcı olması için vardır. Kayıt `user://test_save.json`
## dosyasındadır ve oyuncu tarafından değiştirilebilir; bu yüzden HİLEYE AÇIKTIR
## ve yalnızca test içindir. Gerçek kayıt her zaman Nakama'dır.
##
## Ne zaman çalışır: istemcide backend adresi yoksa (tek başına deneme ya da
## yerel ağ odasının sahibi). Yalnızca odayı açan bu cihazdaki oyuncu için
## geçerlidir; ağdan bağlanan başkalarına yazmaz. Backend'e bağlanınca hiç
## kullanılmaz. Başsız (headless) süreçlerde, yani testlerde ve sunucuda kapalıdır.
##
## Kaldırmak için: bu dosyayı ve `TestSave` geçen satırları silmek yeterli
## (backend.gd, progress_service.gd, reward_service.gd, results_screen.gd).
##
## İşlemler crowzi.lua ile aynı kuralları izler (bkz. grant_hunt_reward,
## equip_item, upgrade_item, salvage_item, craft_item).

const PATH: String = "user://test_save.json"

## Testler için: -1 otomatik, 0 kapalı, 1 açık.
static var force: int = -1

static var _shared: TestSave

## Kaydın dosyası (testlerde değiştirilir).
var path: String = PATH
## LootRules.empty_progress biçiminde kayıt + "gold" (altın).
var data: Dictionary = {}


static func enabled() -> bool:
	if force >= 0:
		return force == 1
	# Yerel doğrulama için başsız süreçte de açılabilir: CROWZI_TEST_SAVE=1
	if OS.get_environment("CROWZI_TEST_SAVE") == "1":
		return true
	if DisplayServer.get_name() == "headless" or LaunchOptions.server_backend_url != "":
		return false
	var backend: Node = Engine.get_main_loop().root.get_node_or_null("/root/Backend")
	return backend == null or str(backend.client.base_url) == ""


## Bu süreçteki tek kayıt (ilk çağrıda dosyadan okunur).
static func shared() -> TestSave:
	if _shared == null:
		_shared = TestSave.new()
		_shared.load_file()
	return _shared


## Kaydın bu oyuncuya uygulanıp uygulanmayacağı: test modu açık ve oyuncu bu
## cihazda odayı açan kişi.
static func applies_to(peer_id: int, local_peer_id: int) -> bool:
	return enabled() and peer_id != 0 and peer_id == local_peer_id


func load_file() -> void:
	data = {}
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			data = parsed
	_normalize()


## `notify`: GUUDLAB ID hesabı bağlıysa kayıt kısa süre sonra buluta da yazılır
## (bkz. Account.progress_saved). Buluttan gelen kayıt yazılırken kapalıdır.
func save_file(notify: bool = true) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("[test-kayıt] yazılamadı: %s" % path)
		return
	file.store_string(JSON.stringify(data))
	if notify and path == PATH:
		var account: Node = Engine.get_main_loop().root.get_node_or_null("/root/Account")
		if account != null:
			account.progress_saved()


func gold() -> int:
	return int(data.get("gold", 0))


## Kaydın kopyası (Nakama get_progress yanıtıyla aynı biçim, altın hariç).
func progress() -> Dictionary:
	var copy := data.duplicate(true)
	copy.erase("gold")
	return copy


## Av ödülünü yazar. `grant`: RewardService'teki biçim
## {gold, hero, xp, materials, boss_chest, item?}. Eklenen eşyayı döner.
func grant(reward: Dictionary) -> Dictionary:
	data["gold"] = gold() + int(reward.get("gold", 0))
	var hero := str(reward.get("hero", ""))
	if int(reward.get("xp", 0)) > 0 and hero != "":
		var heroes: Dictionary = data["heroes"]
		var entry: Dictionary = heroes.get(hero, {}) if heroes.get(hero) is Dictionary else {}
		entry["xp"] = LootRules.hero_xp(data, hero) + int(reward["xp"])
		heroes[hero] = entry
	var gained: Dictionary = reward.get("materials", {})
	for id: String in gained:
		_add_material(id, int(gained[id]))
	var added := {}
	var item: Dictionary = reward.get("item", {})
	if not item.is_empty():
		var candidate := item.duplicate(true)
		candidate["uid"] = _new_uid()
		candidate["level"] = 1
		if GearRules.is_valid_item(candidate) \
				and (data["inventory"] as Array).size() < GearRules.max_inventory():
			added = candidate
			(data["inventory"] as Array).append(added)
	var won_chapter := int(reward.get("chapter_cleared", -1))
	if won_chapter >= 0:
		data["chapters_cleared"] = HuntChapters.cleared_after(HuntChapters.cleared_of(data), won_chapter)
		# Zor / Kâbus bitti: bölümün kademe kaydı (yıldız) (bkz. DifficultyRules).
		var won_tier := int(reward.get("tier_cleared", -1))
		if won_tier > DifficultyRules.NORMAL:
			data["tier_clears"] = DifficultyRules.clears_after(data, won_chapter, won_tier)
	var pass_points := int(reward.get("pass_points", 0))
	if pass_points > 0:
		var season := season_state()
		season["points"] = int(season["points"]) + pass_points
		data["season"] = season
	if reward.get("boss_chest", false):
		var pity: Dictionary = data["pity"]
		if GearRules.is_epic_or_better(str(item.get("rarity", ""))):
			pity["since_epic"] = 0
		else:
			pity["since_epic"] = int(pity.get("since_epic", 0)) + 1
		var today := LootRules.today_utc()
		var daily: Dictionary = data["daily"]
		if str(daily.get("day", "")) != today:
			daily["day"] = today
			daily["boss_chests"] = 0
		daily["boss_chests"] = int(daily.get("boss_chests", 0)) + 1
	save_file()
	return added


## Eşyayı takar (`uid` boşsa yuvayı boşaltır). Başarıda "", aksi halde hata metni.
func equip(hero_id: String, slot: String, uid: String) -> String:
	var equipped: Dictionary = data["equipped"]
	var mine: Dictionary = equipped.get(hero_id, {})
	if uid == "":
		mine.erase(slot)
	else:
		var item := _find(uid)
		if item.is_empty() or not GearRules.fits(item, slot, hero_id):
			return "Eşya bu yuvaya takılamaz"
		mine[slot] = uid
	equipped[hero_id] = mine
	save_file()
	return ""


## Yetenek dalı puanlarını kaydeder (geri alma ücretsizdir). Bkz. SkillRules.
func set_skills(hero_id: String, skills: Dictionary) -> String:
	if SkillRules.branches(hero_id).is_empty():
		return "Geçersiz kahraman"
	var level := ProgressionRules.level_for_xp(LootRules.hero_xp(data, hero_id))
	var clean := {}
	for id: Variant in skills:
		if int(skills[id]) > 0:
			clean[str(id)] = int(skills[id])
	if not SkillRules.is_valid(clean, hero_id, level):
		return "Geçersiz yetenek dağılımı"
	var heroes: Dictionary = data["heroes"]
	var entry: Dictionary = heroes.get(hero_id, {}) if heroes.get(hero_id) is Dictionary else {}
	entry["xp"] = LootRules.hero_xp(data, hero_id)
	entry["skills"] = clean
	heroes[hero_id] = entry
	save_file()
	return ""


func upgrade(uid: String) -> String:
	var item := _find(uid)
	if item.is_empty():
		return "Eşya bulunamadı"
	# Krallık: Demirci yükseltmenin altınını düşürür.
	var cost := KingdomRules.discounted(EconomyRules.upgrade_cost(item),
			KingdomRules.effect(kingdom_state(), "upgrade_discount"))
	if cost.is_empty():
		return "Eşya en yüksek seviyede"
	var error := _pay(cost)
	if error != "":
		return error
	item["level"] = int(item.get("level", 1)) + 1
	save_file()
	return ""


func salvage(uid: String) -> String:
	var item := _find(uid)
	if item.is_empty():
		return "Eşya bulunamadı"
	if _is_equipped(uid):
		return "Takılı eşya eritilemez"
	var value := EconomyRules.salvage_value(item)
	if value.is_empty():
		return "Eşya eritilemez"
	(data["inventory"] as Array).erase(item)
	data["gold"] = gold() + int(value["gold"])
	var materials: Dictionary = value["materials"]
	for id: String in materials:
		_add_material(id, int(materials[id]))
	save_file()
	return ""


func craft(template_id: String, rarity_id: String) -> String:
	var cost := EconomyRules.craft_cost(template_id, rarity_id)
	if cost.is_empty():
		return "Bu eşya üretilemez"
	if (data["inventory"] as Array).size() >= GearRules.max_inventory():
		return "Çanta dolu"
	var error := _pay(cost)
	if error != "":
		return error
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var slot := str(GearRules.template(template_id).get("slot", ""))
	(data["inventory"] as Array).append({"uid": _new_uid(), "template": template_id,
		"rarity": rarity_id, "level": 1, "perks": GearRules.roll_perks(slot, rarity_id, rng)})
	save_file()
	return ""


# --- Sezon Yolu, sandık, kostüm ---

## Bugünün sezonuna göre sezon kaydı (sezon değiştiyse boş kayıt).
func season_state() -> Dictionary:
	return SeasonRules.state_of(data, LootRules.today_utc())


## PLACEHOLDER (TEST MODU): gerçek satın alma yok; Kraliyet Yolu düğmeyle açılır.
func unlock_royal() -> String:
	var season := season_state()
	season["royal"] = true
	data["season"] = season
	save_file()
	return ""


## Kahramanın kilidini Mavi Tüy ile açar (bkz. HeroUnlockRules).
func unlock_hero(hero: int) -> String:
	var error := HeroUnlockRules.problem(data, hero)
	if error != "":
		return error
	var wallet: Dictionary = data["wallet"]
	wallet["feathers"] = WalletRules.amount(data, "feathers") - HeroUnlockRules.price(hero)
	(data["heroes_unlocked"] as Array).append(HeroCatalog.id_of(hero))
	save_file()
	return ""


## Basamak ödülünü alır. `hero_id`: eşya ödülü bu kahramana göre seçilir.
## Döner: {error, reward, cards, chest} (chest: sandık ödülüyse türü, yoksa "").
func claim_tier(track: String, tier: int, hero_id: String) -> Dictionary:
	var season := season_state()
	if not SeasonRules.can_claim(season, tier, track):
		return {"error": "Bu ödül şimdi alınamaz"}
	var reward := SeasonRules.reward(tier, track)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var cards := reward_cards(reward, hero_id, rng)
	(season["claimed_" + track] as Array).append(tier)
	data["season"] = season
	cards = _apply_cards(cards)
	save_file()
	var chest := str(reward.get("chest", "")) if str(reward.get("type", "")) == "chest" else ""
	return {"error": "", "reward": reward, "cards": cards, "chest": chest}


## Ödülü karta çevirir (sandıksa açar).
func reward_cards(reward: Dictionary, hero_id: String, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	match str(reward.get("type", "")):
		"gold":
			cards.append({"type": "gold", "amount": int(reward.get("amount", 0))})
		"materials":
			cards.append({"type": "materials",
				"materials": ChestRules.split_materials(int(reward.get("amount", 0)), rng)})
		"item":
			var item := ChestRules.roll_item(hero_id, str(reward.get("rarity", "common")), rng)
			if not item.is_empty():
				cards.append({"type": "item", "item": item})
		"costume":
			cards.append({"type": "costume", "id": str(reward.get("id", ""))})
		"currency":
			cards.append({"type": "currency", "id": str(reward.get("id", "")), "amount": int(reward.get("amount", 0))})
		"chest":
			cards = ChestRules.open(str(reward.get("chest", "")), hero_id, rng)
	return cards


## Kartları kayda işler. Çanta doluysa eşya eritilmiş sayılır, sahip olunan
## kostüm Mavi Elmasa döner; kart buna göre güncellenmiş olarak döner.
func _apply_cards(cards: Array[Dictionary]) -> Array[Dictionary]:
	var costumes := CostumeRules.state_of(data)
	for card in cards:
		match str(card.get("type", "")):
			"gold":
				data["gold"] = gold() + int(card.get("amount", 0))
			"materials":
				var gained: Dictionary = card.get("materials", {})
				for id: String in gained:
					_add_material(id, int(gained[id]))
			"item":
				var item: Dictionary = (card["item"] as Dictionary).duplicate(true)
				item["uid"] = _new_uid()
				if (data["inventory"] as Array).size() < GearRules.max_inventory():
					(data["inventory"] as Array).append(item)
					card["item"] = item
				else:
					var value := EconomyRules.salvage_value(item)
					data["gold"] = gold() + int(value.get("gold", 0))
					var mats: Dictionary = value.get("materials", {})
					for id: String in mats:
						_add_material(id, int(mats[id]))
					card["salvaged"] = true
			"costume":
				var id := str(card.get("id", ""))
				if not CostumeRules.is_valid(id) or (costumes["owned"] as Array).has(id):
					card["type"] = "currency"
					card["id"] = "gems"
					card["amount"] = CostumeRules.duplicate_gems()
					card["duplicate"] = id
					var gem_wallet: Dictionary = data["wallet"]
					gem_wallet["gems"] = WalletRules.amount(data, "gems") + int(card["amount"])
				else:
					(costumes["owned"] as Array).append(id)
			"currency":
				var id := str(card.get("id", ""))
				if WalletRules.is_currency(id):
					var wallet: Dictionary = data["wallet"]
					wallet[id] = WalletRules.amount(data, id) + maxi(0, int(card.get("amount", 0)))
	data["costumes"] = costumes
	return cards


## Düello sonucu (test modu): kupa değişir (0'ın altına inmez) ve YP eklenir.
func add_duel_result(trophy_delta: int, pass_points: int) -> void:
	data["trophies"] = maxi(0, int(data.get("trophies", 0)) + trophy_delta)
	if pass_points > 0:
		var season := season_state()
		season["points"] = int(season["points"]) + pass_points
		data["season"] = season
	save_file()


## Karga Yoldaş görünüşünü seçer (açık olmalı). Giyilen görünüş kayıtta kalır.
func equip_pet(id: String, today: String = "") -> String:
	if today == "":
		today = LootRules.today_utc()
	if not PetRules.owned(data, today).has(id):
		return "Bu görünüş henüz açılmadı"
	var pet: Dictionary = data["pet"]
	var owned: Array = pet.get("owned", []) if pet.get("owned") is Array else []
	if not owned.has(id):
		owned.append(id)
	pet["owned"] = owned
	pet["equipped"] = id
	data["pet"] = pet
	save_file()
	return ""


# --- Görevler ---

## Bugüne göre görev kaydı (bkz. QuestRules.state_of).
func quest_state(today: String = "") -> Dictionary:
	return QuestRules.state_of(data, today if today != "" else LootRules.today_utc())


## Av ya da düello sonunda sayılan olayları görevlere ekler (bkz. QuestRules.STATS).
func add_quest_events(events: Dictionary, today: String = "") -> void:
	var state := quest_state(today)
	data["quests"] = QuestRules.add_events(state, events)
	save_file()


# --- Krallık ---

static func now_unix() -> int:
	return int(Time.get_unix_time_from_system())


## Krallığın durumu (bitmiş yükseltme tamamlanır ve kaydedilir).
func kingdom_state(now: int = -1) -> Dictionary:
	if now < 0:
		now = now_unix()
	var state := KingdomRules.state_of(data, now)
	if data.get("kingdom", {}) != state:
		data["kingdom"] = state
		save_file()
	return state


## Binayı yükseltir (tek inşaatçı). Üreten binanın birikmişi önce toplanır.
## Döner: {error, collected}.
func kingdom_upgrade(id: String, now: int = -1) -> Dictionary:
	if now < 0:
		now = now_unix()
	var state := kingdom_state(now)
	var error := KingdomRules.upgrade_error(state, id, gold(), data["materials"], now)
	if error != "":
		return {"error": error}
	var gained := KingdomRules.collect(state, id, now)
	_add_gain(gained)
	var cost := KingdomRules.next_cost(id, KingdomRules.level_of(state, id))
	_pay(cost)
	KingdomRules.start_upgrade(state, id, now)
	data["kingdom"] = state
	save_file()
	return {"error": "", "collected": gained}


## Üreten binanın deposunu toplar. Döner: {error, gold?, materials?}.
func kingdom_collect(id: String, now: int = -1) -> Dictionary:
	if now < 0:
		now = now_unix()
	var state := kingdom_state(now)
	var gained := KingdomRules.collect(state, id, now)
	if gained.is_empty():
		return {"error": "Depo henüz boş"}
	_add_gain(gained)
	data["kingdom"] = state
	save_file()
	var result := gained.duplicate()
	result["error"] = ""
	return result


func _add_gain(gained: Dictionary) -> void:
	data["gold"] = gold() + int(gained.get("gold", 0))
	var materials: Dictionary = gained.get("materials", {})
	for id: String in materials.keys():
		_add_material(id, int(materials[id]))


# --- Karga Kulesi ---

## Bu haftanın kule kaydı (bkz. TowerRules.state_of).
func tower_state(today: String = "") -> Dictionary:
	return TowerRules.state_of(data, today if today != "" else LootRules.today_utc())


## Kule koşusu bitti: `reached` geçilen en yüksek kat.
func record_tower(reached: int, today: String = "") -> Dictionary:
	var state := TowerRules.record(tower_state(today), reached)
	data["tower"] = state
	save_file()
	return state


## Kule katının sandığını açar. Döner: {error, reward, cards, chest}.
func claim_tower(floor_number: int, hero_id: String, today: String = "") -> Dictionary:
	var state := tower_state(today)
	var chest := TowerRules.claim(state, floor_number)
	if chest == "":
		return {"error": "Bu kat sandığı şimdi alınamaz"}
	data["tower"] = state
	var result := _quest_reward({"chest": chest}, hero_id)
	save_file()
	return result


## Görevin ödülünü alır. Döner: {error, reward, cards, chest}.
func claim_quest(kind: String, id: String, hero_id: String, today: String = "") -> Dictionary:
	if today == "":
		today = LootRules.today_utc()
	var state := quest_state(today)
	var reward := QuestRules.claim(state, kind, id, today)
	if reward.is_empty():
		return {"error": "Bu görev şimdi alınamaz"}
	data["quests"] = state
	var result := _quest_reward(reward, hero_id)
	save_file()
	return result


## Günün sandığını açar (dört günlük görev bitince). Döner: {error, reward, cards, chest, streak}.
func claim_daily_chest(hero_id: String, today: String = "") -> Dictionary:
	if today == "":
		today = LootRules.today_utc()
	var state := quest_state(today)
	var opened := QuestRules.claim_chest(state, today)
	if opened.is_empty():
		return {"error": "Günün sandığı için dört görevi de bitir"}
	data["quests"] = state
	var result := _quest_reward({"chest": opened["chest"]}, hero_id)
	var bonus := int(opened.get("gold", 0))
	if bonus > 0:
		data["gold"] = gold() + bonus
		(result["cards"] as Array).append({"type": "gold", "amount": bonus})
	result["streak"] = int(state["streak"])
	save_file()
	return result


## Görev ödülünü kayda işler: YP, altın ya da sandık.
func _quest_reward(reward: Dictionary, hero_id: String) -> Dictionary:
	var cards: Array[Dictionary] = []
	var pass_points := int(reward.get("pass_points", 0))
	if pass_points > 0:
		var season := season_state()
		season["points"] = int(season["points"]) + pass_points
		data["season"] = season
	var gold_amount := int(reward.get("gold", 0))
	if gold_amount > 0:
		data["gold"] = gold() + gold_amount
		cards.append({"type": "gold", "amount": gold_amount})
	var chest := str(reward.get("chest", ""))
	if chest != "":
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		cards.append_array(_apply_cards(reward_cards({"type": "chest", "chest": chest}, hero_id, rng)))
	return {"error": "", "reward": reward, "cards": cards, "chest": chest}


## Lig ödülünü alır. Döner: {error, cards, chest}.
func claim_league(id: String, hero_id: String) -> Dictionary:
	if not TrophyRules.can_claim(data, id):
		return {"error": "Bu lig ödülü şimdi alınamaz"}
	var reward: Dictionary = TrophyRules.league(id).get("reward", {})
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var cards := _apply_cards(reward_cards(reward, hero_id, rng))
	(data["league_claimed"] as Array).append(id)
	save_file()
	var chest := str(reward.get("chest", "")) if str(reward.get("type", "")) == "chest" else ""
	return {"error": "", "cards": cards, "chest": chest}


## Kahramana kostüm giydirir ("" klasik).
func equip_costume(hero_id: String, id: String) -> String:
	var costumes := CostumeRules.state_of(data)
	if id != "":
		if not (costumes["owned"] as Array).has(id) or CostumeRules.hero_of(id) != hero_id:
			return "Bu kostüm sende yok"
		(costumes["equipped"] as Dictionary)[hero_id] = id
	else:
		(costumes["equipped"] as Dictionary).erase(hero_id)
	data["costumes"] = costumes
	save_file()
	return ""


## Kostümü Mavi Elmas ile alır (yalnızca satılan kostümler, bkz.
## CostumeRules.price). Döner: {error, cards}.
func buy_costume(id: String) -> Dictionary:
	var costumes := CostumeRules.state_of(data)
	var price := CostumeRules.price(id)
	if price <= 0:
		return {"error": "Bu kostüm satılmıyor"}
	if (costumes["owned"] as Array).has(id):
		return {"error": "Bu kostüm zaten sende"}
	if WalletRules.amount(data, "gems") < price:
		return {"error": "Mavi Elmas yetersiz"}
	var wallet: Dictionary = data["wallet"]
	wallet["gems"] = WalletRules.amount(data, "gems") - price
	(costumes["owned"] as Array).append(id)
	data["costumes"] = costumes
	save_file()
	return {"error": "", "cards": [{"type": "costume", "id": id}]}


func _pay(cost: Dictionary) -> String:
	var materials: Dictionary = data["materials"]
	if gold() < int(cost.get("gold", 0)):
		return "Altın yetersiz"
	if not EconomyRules.can_afford(cost, gold(), materials):
		return "Malzeme yetersiz"
	data["gold"] = gold() - int(cost["gold"])
	var needed: Dictionary = cost.get("materials", {})
	for id: String in needed:
		materials[id] = int(materials.get(id, 0)) - int(needed[id])
	return ""


func _find(uid: String) -> Dictionary:
	for item: Variant in data["inventory"]:
		if item is Dictionary and str((item as Dictionary).get("uid", "")) == uid:
			return item
	return {}


func _is_equipped(uid: String) -> bool:
	for slots: Variant in (data["equipped"] as Dictionary).values():
		if slots is Dictionary and (slots as Dictionary).values().has(uid):
			return true
	return false


func _add_material(id: String, count: int) -> void:
	var materials: Dictionary = data["materials"]
	materials[id] = int(materials.get(id, 0)) + count


func _new_uid() -> String:
	return Crypto.new().generate_random_bytes(8).hex_encode()


## Günün Avı kaydı (bkz. DailyRules).
func daily_state(today: String = "") -> Dictionary:
	return DailyRules.state_of(data, today if today != "" else LootRules.today_utc())


## Günün Avı: bir hak kullanır. Döner: {error, state}.
func start_daily(today: String = "") -> Dictionary:
	var state := DailyRules.start(daily_state(today))
	if state.is_empty():
		return {"error": "Bugünkü hakların bitti; yarın yenilenir"}
	data["daily_hunt"] = state
	save_file()
	return {"error": "", "state": state}


## Günün Avı bitti: puanı günün rekoruna ve haftalık toplama yazar.
func record_daily(score: int, today: String = "") -> Dictionary:
	var state := DailyRules.record(daily_state(today), score)
	data["daily_hunt"] = state
	save_file()
	return state


## Günün Avı puan sandığını açar. Döner: {error, cards, chest}.
func claim_daily_hunt(threshold: int, hero_id: String, today: String = "") -> Dictionary:
	var state := daily_state(today)
	var chest := DailyRules.claim(state, threshold)
	if chest == "":
		return {"error": "Bu sandık şimdi alınamaz"}
	data["daily_hunt"] = state
	var result := _quest_reward({"chest": chest}, hero_id)
	save_file()
	return result


## Günlük giriş takvimi: bugünün ödülünü alır (bkz. LoginCalendarRules).
## Döner: {error, cards, chest, day}.
func claim_login(hero_id: String, today: String = "") -> Dictionary:
	if today == "":
		today = LootRules.today_utc()
	var opened := LoginCalendarRules.claim(LoginCalendarRules.state_of(data), today)
	if opened.is_empty():
		return {"error": "Bugünün ödülünü aldın, yarın yeni ödül var"}
	data["login_calendar"] = opened["state"]
	var reward: Dictionary = opened["reward"]
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var cards := _apply_cards(reward_cards(reward, hero_id, rng))
	save_file()
	var chest := str(reward.get("chest", "")) if str(reward.get("type", "")) == "chest" else ""
	return {"error": "", "cards": cards, "chest": chest, "day": int(opened["day"])}


## Canavar Defteri: avda yenilenleri deftere ekler ({tür: sayı}).
func add_bestiary_kills(kills: Dictionary) -> void:
	if kills.is_empty():
		return
	data["bestiary"] = BestiaryRules.add_kills(BestiaryRules.state_of(data), kills)
	save_file()


## Canavar Defteri: eşik ödülünü alır. Döner: {error, cards, chest}.
func claim_bestiary(kind: String, tier: int, hero_id: String) -> Dictionary:
	var opened := BestiaryRules.claim(BestiaryRules.state_of(data), kind, tier)
	if opened.is_empty():
		return {"error": "Bu defter ödülü şimdi alınamaz"}
	data["bestiary"] = opened["state"]
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var cards := _apply_cards(reward_cards(opened["reward"], hero_id, rng))
	save_file()
	return {"error": "", "cards": cards, "chest": ""}


# --- Altın Dükkânı ---

## Bugünün dükkân kaydı (bkz. ShopRules.state_of).
func shop_state(today: String = "") -> Dictionary:
	return ShopRules.state_of(data, today if today != "" else LootRules.today_utc())


## Günün teklifini (ya da Günün Yıldızı'nı) altınla alır. Her teklif günde bir
## kez alınır. Sandık teklifinde sandık açılır (eşya `hero_id`'ye göre).
## Döner: {error, cards, chest} (chest: sandık teklifiyse türü, yoksa "").
func shop_buy(id: String, today: String = "", hero_id: String = "") -> Dictionary:
	if today == "":
		today = LootRules.today_utc()
	var entry := ShopRules.offer(id, today)
	if entry.is_empty():
		return {"error": "Bu teklif bugün yok"}
	var state := shop_state(today)
	if ShopRules.is_bought(state, id):
		return {"error": "Bunu bugün aldın"}
	if str(entry.get("type", "")) == "item" \
			and (data["inventory"] as Array).size() >= GearRules.max_inventory():
		return {"error": "Çanta dolu"}
	var error := _pay({"gold": int(entry.get("price", 0))})
	if error != "":
		return {"error": error}
	(state["bought"] as Array).append(id)
	data["shop"] = state
	var chest := str(entry.get("chest", "")) if str(entry.get("type", "")) == "chest" else ""
	var cards: Array[Dictionary]
	if chest != "":
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		cards = ChestRules.open(chest, hero_id, rng)
	else:
		cards = ShopRules.cards_of(entry)
	cards = _apply_cards(cards)
	save_file()
	return {"error": "", "cards": cards, "chest": chest}


## Günün Sandığı (ücretsiz, rastgele içerikli), günde bir kez. Döner:
## {error, cards, chest}.
func shop_gift(today: String = "", hero_id: String = "") -> Dictionary:
	if today == "":
		today = LootRules.today_utc()
	var state := shop_state(today)
	if ShopRules.gift_taken(state, today):
		return {"error": "Günün sandığını aldın, yarın yenisi var"}
	var chest := ShopRules.gift_chest()
	if chest == "":
		return {"error": "Bugün hediye yok"}
	state["gift_day"] = today
	data["shop"] = state
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var cards := _apply_cards(ChestRules.open(chest, hero_id, rng))
	save_file()
	return {"error": "", "cards": cards, "chest": chest}


## Haftanın vitrinindeki kostümü Mavi Elmas ile alır.
## Döner: {error, cards}.
func shop_costume(id: String, today: String = "") -> Dictionary:
	if today == "":
		today = LootRules.today_utc()
	var entry := ShopRules.costume_offer(id, today)
	if entry.is_empty():
		return {"error": "Bu kostüm bu hafta vitrinde değil"}
	var costumes := CostumeRules.state_of(data)
	if (costumes["owned"] as Array).has(id):
		return {"error": "Bu kostüm zaten sende"}
	var currency := str(entry["currency"])
	var price := int(entry["price"])
	if not WalletRules.is_currency(currency) or WalletRules.amount(data, currency) < price:
		return {"error": "%s yetersiz" % WalletRules.display_name(currency)}
	var wallet: Dictionary = data["wallet"]
	wallet[currency] = WalletRules.amount(data, currency) - price
	(costumes["owned"] as Array).append(id)
	data["costumes"] = costumes
	save_file()
	return {"error": "", "cards": [{"type": "costume", "id": id}]}


## Lütuf Defteri: evrimi deftere yazar. Döner: yeni bulundu mu (bkz. BoonBook).
func record_evolution(id: String) -> bool:
	var book: Array = data["boon_book"]
	if book.has(id) or not BoonRules.is_evolution(id):
		return false
	book.append(id)
	save_file()
	return true


## Eksik ya da bozuk alanları boş değerle doldurur.
func _normalize() -> void:
	var base := LootRules.empty_progress()
	base["inventory"] = []
	base["equipped"] = {}
	base["pity"] = {"since_epic": 0}
	base["gold"] = 0
	base["chapters_cleared"] = 0
	base["season"] = {}
	base["costumes"] = {}
	base["trophies"] = 0
	base["league_claimed"] = []
	base["quests"] = {}
	base["pet"] = {}
	base["tower"] = {}
	base["kingdom"] = {}
	base["boon_book"] = []
	base["daily_hunt"] = {}
	base["wallet"] = {}
	base["heroes_unlocked"] = []
	base["login_calendar"] = {}
	base["bestiary"] = {}
	base["shop"] = {}
	for key: String in base:
		var value: Variant = data.get(key)
		if (key == "gold" or key == "chapters_cleared" or key == "trophies") and (value is int or value is float):
			data[key] = int(value)
		elif typeof(value) != typeof(base[key]):
			data[key] = base[key]
