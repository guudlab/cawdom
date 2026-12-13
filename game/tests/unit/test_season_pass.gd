extends GutTest
## Sezon Yolu, sandık ve kostüm kuralları ile test kaydındaki işlemleri.

const PATH: String = "user://test_save_season.json"
const DAY: String = "2026-12-04"


func before_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func after_all() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func _save() -> TestSave:
	var save := TestSave.new()
	save.path = PATH
	save.load_file()
	return save


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_every_tier_has_both_rewards() -> void:
	assert_eq(SeasonRules.tier_count(), 40)
	var costumes := 0
	for tier in range(1, SeasonRules.tier_count() + 1):
		for track in SeasonRules.TRACKS:
			var reward := SeasonRules.reward(tier, track)
			assert_false(reward.is_empty(), "basamak %d %s" % [tier, track])
			match str(reward["type"]):
				"chest":
					assert_true(ChestRules.ids().has(str(reward["chest"])), str(reward))
				"costume":
					assert_true(CostumeRules.is_valid(str(reward["id"])), str(reward))
					costumes += 1
				"item":
					# Kaan (2026-12-04): ücretli şeritte ekipman yok.
					assert_eq(track, "free", "ücretli şeritte ekipman olmamalı")


func test_season_dates() -> void:
	assert_eq(SeasonRules.season_index("2026-12-01"), 1)
	assert_eq(SeasonRules.season_index("2026-12-28"), 1)
	assert_eq(SeasonRules.season_index("2026-12-29"), 2)
	assert_eq(SeasonRules.days_left("2026-12-01"), 28)
	assert_eq(SeasonRules.days_left("2026-12-28"), 1)


func test_points_to_tiers() -> void:
	assert_eq(SeasonRules.tier_for_points(0), 0)
	assert_eq(SeasonRules.tier_for_points(99), 0)
	assert_eq(SeasonRules.tier_for_points(100), 1)
	assert_eq(SeasonRules.tier_for_points(999999), 40)
	assert_eq(SeasonRules.tier_progress(250), [50, 100])
	assert_gt(SeasonRules.hunt_points(true, true, true), SeasonRules.hunt_points(true, true, false))
	assert_gt(SeasonRules.hunt_points(true, false, false), SeasonRules.hunt_points(false, false, false))


func test_new_season_resets_state() -> void:
	var old := {"season": {"index": 1, "points": 900, "royal": true, "claimed_free": [1, 2]}}
	var state := SeasonRules.state_of(old, "2026-12-29")
	assert_eq(int(state["index"]), 2)
	assert_eq(int(state["points"]), 0)
	assert_false(bool(state["royal"]))
	var same := SeasonRules.state_of(old, DAY)
	assert_eq(int(same["points"]), 900)
	assert_eq(same["claimed_free"], [1, 2])


func test_royal_claims_past_tiers_after_unlock() -> void:
	var state := SeasonRules.fresh_state(1)
	state["points"] = 350
	assert_true(SeasonRules.can_claim(state, 3, "free"))
	assert_false(SeasonRules.can_claim(state, 4, "free"), "ulaşılmamış basamak")
	assert_false(SeasonRules.can_claim(state, 1, "royal"), "Kraliyet Yolu kapalı")
	assert_eq(SeasonRules.claimable_count(state), 3)
	state["royal"] = true
	assert_true(SeasonRules.can_claim(state, 1, "royal"), "geçilmiş basamağın ücretli ödülü")
	assert_eq(SeasonRules.claimable_count(state), 6)


func test_chests_give_more_as_they_get_rarer() -> void:
	var averages := {}
	for id in ["wood", "gold", "platinum", "diamond"]:
		var gold_total := 0
		for i in 50:
			for card in ChestRules.open(id, "hero_knight", _rng(i)):
				if card["type"] == "gold":
					gold_total += int(card["amount"])
		averages[id] = gold_total / 50.0
	assert_lt(averages["wood"], averages["gold"])
	assert_lt(averages["gold"], averages["platinum"])
	assert_lt(averages["platinum"], averages["diamond"])


func test_paid_track_chests_do_not_raise_gear() -> void:
	# Ücretli şerit sandıkları (platin, elmas) altın sandıktan fazla ekipman vermez.
	var gold_info := ChestRules.chest("gold")
	for id in ["platinum", "diamond"]:
		var info := ChestRules.chest(id)
		assert_true(float(info["item_chance"]) <= float(gold_info["item_chance"]), id)
		for rarity: String in (info["item_rarity"] as Dictionary):
			assert_false(GearRules.is_epic_or_better(rarity), "%s %s" % [id, rarity])


func test_chests_never_give_costumes_and_gems_only_from_high_chests() -> void:
	# Kaan 2026-12-13: kostüm yalnızca Mavi Elmas ile; elmas yüksek seviyeli sandıktan.
	for id in ["wood", "gold", "platinum", "diamond"]:
		var gems := 0
		for i in 200:
			for card in ChestRules.open(id, "hero_mage", _rng(i)):
				assert_ne(card["type"], "costume", id)
				assert_ne(card["type"], "shards", id)
				if card["type"] == "currency" and card["id"] == "gems":
					gems += 1
		if id in ["wood", "gold"]:
			assert_eq(gems, 0, "%s elmas vermez" % id)
		else:
			assert_gt(gems, 0, "%s bazen elmas verir" % id)
			assert_lt(gems, 200, "%s her seferinde elmas vermez" % id)


func test_chest_odds_match_data() -> void:
	var wood := ChestRules.odds("wood")
	assert_eq(str(wood[0]["kind"]), "gold")
	assert_eq(float(wood[0]["chance"]), 1.0)
	assert_eq(str(wood[0]["amount"]), "40-80")
	var kinds: Array = []
	for row in wood:
		kinds.append(row["kind"])
	assert_false(kinds.has("gems"), "tahta sandıkta elmas yok")
	assert_true(kinds.has("item"))
	var diamond := ChestRules.odds("diamond")
	var gem_row: Dictionary = diamond[diamond.size() - 1]
	assert_eq(str(gem_row["kind"]), "gems")
	assert_almost_eq(float(gem_row["chance"]), float(ChestRules.chest("diamond")["gems_chance"]), 0.0001)
	for row in diamond:
		if row["kind"] == "item":
			var total := 0.0
			for rarity: Dictionary in row["rarities"]:
				total += float(rarity["chance"])
			assert_almost_eq(total, float(row["chance"]), 0.0001, "nadirlik payları toplamı")
	assert_eq(ChestRules.chance_text(1.0), "Kesin")
	assert_eq(ChestRules.chance_text(0.08), "%8")
	assert_eq(ChestRules.chance_text(0.027), "%2,7")


func test_free_track_has_no_costume_and_some_gems() -> void:
	var gems := 0
	for tier in range(1, SeasonRules.tier_count() + 1):
		var free := SeasonRules.reward(tier, "free")
		assert_ne(str(free["type"]), "costume", "ücretsiz şeritte kostüm yok (%d)" % tier)
		if str(free["type"]) == "currency" and str(free["id"]) == "gems":
			gems += 1
		for track in SeasonRules.TRACKS:
			assert_ne(str(SeasonRules.reward(tier, track)["type"]), "shards", "kostüm parçası kalktı")
	assert_gt(gems, 0, "ücretsiz şeritte de elmas çıkar")


func test_claim_tier_writes_save() -> void:
	var save := _save()
	save.grant({"gold": 0, "pass_points": 250})
	assert_eq(int(save.season_state()["points"]), 250)
	var result := save.claim_tier("free", 1, "hero_knight")
	assert_eq(result["error"], "")
	assert_eq(result["chest"], "wood")
	assert_false((result["cards"] as Array).is_empty())
	assert_ne(save.claim_tier("free", 1, "hero_knight")["error"], "", "ikinci kez alınamaz")
	assert_ne(save.claim_tier("free", 3, "hero_knight")["error"], "", "ulaşılmadı")
	assert_ne(save.claim_tier("royal", 1, "hero_knight")["error"], "", "Kraliyet kapalı")
	save.unlock_royal()
	var royal := save.claim_tier("royal", 1, "hero_knight")
	assert_eq(royal["error"], "")
	var again := _save()
	var costumes := CostumeRules.state_of(again.data)
	assert_true((costumes["owned"] as Array).has("sovalye_gece"), "kostüm kaydedildi")
	assert_true(again.gold() > 0, "sandık altını yazıldı")


func test_costume_equip_and_duplicate() -> void:
	var save := _save()
	assert_ne(save.equip_costume("hero_knight", "sovalye_gece"), "", "sahip değil")
	save._apply_cards([{"type": "costume", "id": "sovalye_gece"}])
	assert_eq(save.equip_costume("hero_archer", "sovalye_gece"), "Bu kostüm sende yok", "başka kahramana olmaz")
	assert_eq(save.equip_costume("hero_knight", "sovalye_gece"), "")
	assert_eq(CostumeRules.equipped_of(_save().data, "hero_knight"), "sovalye_gece")
	var cards := save._apply_cards([{"type": "costume", "id": "sovalye_gece"}])
	assert_eq(cards[0]["type"], "currency", "tekrar kostüm Mavi Elmasa döner")
	assert_eq(cards[0]["id"], "gems")
	assert_eq(WalletRules.amount(save.data, "gems"), CostumeRules.duplicate_gems())


func test_buy_costume_only_with_gems() -> void:
	var save := _save()
	var id := CostumeRules.shop_pool()[0]
	var price := CostumeRules.price(id)
	assert_gt(price, 0)
	assert_eq(str(save.buy_costume(id)["error"]), "Mavi Elmas yetersiz")
	(save.data["wallet"] as Dictionary)["feathers"] = 9999
	assert_eq(str(save.buy_costume(id)["error"]), "Mavi Elmas yetersiz", "Mavi Tüy ile alınmaz")
	(save.data["wallet"] as Dictionary)["gems"] = price + 5
	assert_eq(str(save.buy_costume(id)["error"]), "")
	assert_true((CostumeRules.state_of(save.data)["owned"] as Array).has(id))
	assert_eq(WalletRules.amount(save.data, "gems"), 5)
	assert_ne(str(save.buy_costume(id)["error"]), "", "ikinci kez alınmaz")
	assert_eq(CostumeRules.price("sovalye_gece"), 0, "sezon kostümü satılmaz")
	assert_ne(str(save.buy_costume("sovalye_gece")["error"]), "")


func test_trophy_delta_and_leagues() -> void:
	assert_eq(TrophyRules.duel_delta(1, false), 30)
	assert_eq(TrophyRules.duel_delta(-1, false), -15)
	assert_eq(TrophyRules.duel_delta(1, true), 15, "bota karşı yarısı")
	assert_eq(TrophyRules.league_index(0), 0)
	assert_eq(TrophyRules.league_index(820), 2)
	assert_false(TrophyRules.can_claim({"trophies": 0}, "tuy"), "başlangıç liginin ödülü yok")


func test_duel_result_and_league_claim() -> void:
	var save := _save()
	save.add_duel_result(-15, 25)
	assert_eq(TrophyRules.trophies_of(save.data), 0, "kupa 0'ın altına inmez")
	assert_eq(int(save.season_state()["points"]), 25)
	save.add_duel_result(320, 0)
	assert_ne(save.claim_league("gaga", "hero_knight")["error"], "", "ulaşılmadı")
	var result := save.claim_league("pence", "hero_knight")
	assert_eq(result["error"], "")
	assert_eq(result["chest"], "gold")
	assert_ne(_save().claim_league("pence", "hero_knight")["error"], "", "bir kez alınır")
