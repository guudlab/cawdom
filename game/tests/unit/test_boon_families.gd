extends GutTest
## Lütuf Aileleri, kahramana özel lütuflar ve Kuzgun Pazarlığı (2026-12-11).


func _rng(seed_value: int = 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_pool_size_and_families() -> void:
	assert_eq(BoonRules.family_ids(), ["kor", "ayaz", "firtina", "kan"] as Array[String])
	var total := BoonRules.ids().size()
	for hero in HeroCatalog.count():
		total += BoonRules.hero_ids(HeroCatalog.id_of(hero)).size()
	assert_between(total, 24, 30, "havuz yaklaşık 28")
	for family in BoonRules.family_ids():
		var members := 0
		for id in BoonRules.ids():
			if BoonRules.family_of(id) == family:
				members += 1
		assert_gte(members, BoonRules.family_size(), "aile gücü açılabilir: " + family)
		assert_false((BoonRules.family(family).get("effects", {}) as Dictionary).is_empty())


func test_no_speed_or_cooldown_boons() -> void:
	for id in BoonRules.all_ids():
		var entry := BoonRules.find(id)
		var stats: Array = [str(entry.get("stat", ""))]
		stats.append_array((entry.get("effects", {}) as Dictionary).keys())
		for stat: Variant in stats:
			assert_false(str(stat).contains("speed") or str(stat).contains("cooldown"),
					"istemci tahminini bozan etki yok: %s" % id)


func test_every_hero_has_own_boon_only_offered_to_them() -> void:
	for hero in HeroCatalog.count():
		var hero_id := HeroCatalog.id_of(hero)
		var own := BoonRules.hero_ids(hero_id)
		assert_gte(own.size(), 1, "kahramana özel lütuf: " + hero_id)
		for id in own:
			assert_false(BoonRules.ids().has(id), "herkese sunulmaz")
			assert_true(BoonRules.available({}, hero_id).has(id))
			for other in HeroCatalog.count():
				if other != hero:
					assert_false(BoonRules.available({}, HeroCatalog.id_of(other)).has(id))


func test_family_power_opens_at_three() -> void:
	var levels := {"kor_alevi": 1, "kor_izi": 1}
	assert_eq(int(BoonRules.family_counts(levels)["kor"]), 2)
	assert_eq(BoonRules.value(levels, "burn_power"), 0.0)
	levels["alev_dili"] = 1
	assert_eq(BoonRules.active_families(levels), ["kor"] as Array[String])
	assert_almost_eq(BoonRules.value(levels, "burn_power"), 1.0, 0.0001)
	assert_almost_eq(BoonRules.value({"kor_izi": 3}, "burn_bonus"), 0.45, 0.0001, "seviye aileyi büyütmez")
	assert_eq(BoonRules.value({"kor_izi": 3}, "burn_power"), 0.0, "aynı lütfun seviyesi tek sayılır")


func test_evolution_counts_for_parts_families() -> void:
	# Kale Duvarı = Demir Deri (kan) + Kalın Kabuk (ayaz).
	var counts := BoonRules.family_counts({"kale_duvari": 1, "kan_emici": 1, "taze_nefes": 1})
	assert_eq(int(counts["kan"]), 3)
	assert_eq(int(counts["ayaz"]), 1)


func test_deal_replaces_last_card_and_not_evolution() -> void:
	var offer := BoonRules.with_deal(["keskin_celik", "buzul_alevi", "kan_emici"] as Array[String])
	assert_eq(offer, ["keskin_celik", "buzul_alevi", BoonRules.DEAL] as Array[String])
	assert_eq(BoonRules.rarity(BoonRules.DEAL), "deal")
	assert_false(BoonRules.ids().has(BoonRules.DEAL), "sıradan havuzda değil")


func test_take_deal_costs_health_and_gives_epic() -> void:
	var hero_id := "hero_knight"
	assert_true(BoonRules.deal_ready({}, hero_id))
	var result := BoonRules.take_deal({}, hero_id, _rng())
	var levels: Dictionary = result["levels"]
	var gained := str(result["gained"])
	assert_eq(BoonRules.rarity(gained), "epic")
	assert_true(levels.has(BoonRules.DEAL))
	assert_almost_eq(BoonRules.value(levels, "health"), -0.2 + BoonRules.value({gained: 1}, "health"), 0.0001)
	assert_false(BoonRules.deal_ready(levels, hero_id), "avda bir kez")


func test_deal_not_ready_without_epic_left() -> void:
	var levels: Dictionary = {}
	for id in BoonRules.deal_pool({}, "hero_mage"):
		levels[id] = BoonRules.max_level(id)
	assert_false(BoonRules.deal_ready(levels, "hero_mage"))


func test_companion_skips_deal_when_hurt() -> void:
	var offer := ["keskin_celik", "kan_emici", BoonRules.DEAL] as Array[String]
	assert_eq(BoonRules.companion_choice(offer, 1.0), 2, "canı yerindeyken pazarlık")
	assert_eq(BoonRules.companion_choice(offer, 0.4), 1, "canı azken en nadir diğeri")


func test_deal_card_text_and_encoding() -> void:
	assert_eq(BoonRules.describe(BoonRules.DEAL, 1), "Canının %20'sini ver, destansı bir lütuf al.")
	var levels := {BoonRules.DEAL: 1, "demir_girdap": 1}
	assert_eq(BoonRules.decode(BoonRules.encode(levels)), levels)


func test_picker_card_chips() -> void:
	var picker: BoonPicker = add_child_autofree(BoonPicker.new())
	var hero_card := picker._make_card("demir_girdap", 0, 0)
	assert_not_null(hero_card.find_child("HeroChip", true, false))
	var family_card := picker._make_card("kor_izi", 0, 1)
	assert_not_null(family_card.find_child("FamilyChip", true, false))
	var deal_card := picker._make_card(BoonRules.DEAL, 0, 2)
	assert_not_null(deal_card.find_child("DealCost", true, false))
	assert_null(picker._make_card("anka_tuyu", 0, 0).find_child("FamilyChip", true, false), "ailesiz")
	picker.refresh_families({"kor_alevi": 1, "kor_izi": 1})
	assert_not_null(picker.find_child("Family_kor", true, false))
	for card in [hero_card, family_card, deal_card]:
		card.free()
	await wait_process_frames(1)


func test_every_boon_has_a_flat_glyph() -> void:
	for id in BoonRules.all_ids():
		var glyph := BoonRules.glyph(id)
		assert_true(ResourceLoader.exists(Ui.ICON_DIR + glyph + ".svg"), "%s: %s simgesi yok" % [id, glyph])
	assert_eq(BoonPicker.card_colors("kor_izi")[1], BoonPicker.family_color("kor").darkened(0.05), "aile rengi")


func test_choosing_player_is_frozen() -> void:
	var previous := BoonServer.current
	var boons := BoonServer.new()
	BoonServer.current = boons
	boons.picking = PackedInt32Array([BoonServer.State.CHOOSING, BoonServer.State.CHOSEN, 0, 0])
	assert_true(BoonServer.is_choosing(0), "kart seçen oyuncu oynayamaz")
	assert_false(BoonServer.is_choosing(1), "seçimini yapan oyuncu oynar")
	assert_false(BoonServer.is_choosing(2))
	BoonServer.current = previous
	boons.free()


func test_next_wave_waits_for_pick_animation() -> void:
	var boons := BoonServer.new()
	boons.picking = PackedInt32Array([BoonServer.State.CHOSEN, 0, 0, 0])
	boons._closed_tick = 1000
	assert_false(boons.wave_may_start(1000), "son seçimin animasyonu sürerken dalga doğmaz")
	assert_false(boons.wave_may_start(1000 + BoonServer.AFTER_PICK_TICKS - 1))
	assert_true(boons.wave_may_start(1000 + BoonServer.AFTER_PICK_TICKS))
	boons.picking = PackedInt32Array([BoonServer.State.CHOOSING, 0, 0, 0])
	assert_false(boons.wave_may_start(5000), "biri seçerken dalga doğmaz")
	boons.free()
