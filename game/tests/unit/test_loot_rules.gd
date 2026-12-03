extends GutTest


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_materials_match_design() -> void:
	assert_eq(LootRules.material_ids(),
		["diken_lifi", "yosun_kabugu", "bogurtlen_taci_parcasi"] as Array[String])
	assert_eq(LootRules.material_name("yosun_kabugu"), "Yosun Kabuğu")
	assert_eq(LootRules.material_name("bilinmeyen"), "bilinmeyen")


func test_boss_victory_full_chest() -> void:
	for s in 50:
		var loot := LootRules.roll(true, true, 0, _rng(s))
		assert_eq(loot["gold"], 120)
		assert_true(loot["boss_chest"])
		assert_false(loot["reduced"])
		var materials: Dictionary = loot["materials"]
		assert_eq(materials["bogurtlen_taci_parcasi"], 1)
		assert_between(int(materials["diken_lifi"]), 2, 3)
		assert_between(int(materials["yosun_kabugu"]), 1, 2)
		for id: String in materials:
			assert_true(LootRules.material_ids().has(id), "bilinen malzeme: " + id)


func test_chest_reduced_after_daily_limit() -> void:
	var pieces := 0
	for s in 400:
		var loot := LootRules.roll(true, true, LootRules.daily_boss_chests(), _rng(s))
		assert_true(loot["reduced"])
		assert_eq(loot["gold"], 85)
		pieces += int((loot["materials"] as Dictionary).get("bogurtlen_taci_parcasi", 0))
	# Yarım parça ortalamada %50 şansla düşer.
	assert_between(pieces, 150, 250)


func test_victory_without_boss_has_no_chest() -> void:
	var loot := LootRules.roll(true, false, 0, _rng(1))
	assert_eq(loot["gold"], 50)
	assert_false(loot["boss_chest"])
	assert_false((loot["materials"] as Dictionary).has("bogurtlen_taci_parcasi"))


func test_defeat_small_reward() -> void:
	var loot := LootRules.roll(false, false, 0, _rng(1))
	assert_eq(loot["gold"], 15)
	assert_eq(loot["materials"], {"diken_lifi": 1})
	assert_false(loot["boss_chest"])


func test_boss_chests_today_resets_on_new_day() -> void:
	var progress := LootRules.empty_progress()
	progress["daily"] = {"day": "2026-12-03", "boss_chests": 2}
	assert_eq(LootRules.boss_chests_today(progress, "2026-12-03"), 2)
	assert_eq(LootRules.boss_chests_today(progress, "2026-12-04"), 0)
	assert_eq(LootRules.boss_chests_today({}, "2026-12-04"), 0)


func test_hero_xp_from_progress() -> void:
	var progress := {"heroes": {"hero_archer": {"xp": 420}}}
	assert_eq(LootRules.hero_xp(progress, "hero_archer"), 420)
	assert_eq(LootRules.hero_xp(progress, "hero_knight"), 0)
