extends GutTest


func _item(tpl: String, rarity: String, level: int = 1) -> Dictionary:
	return {"uid": "x", "template": tpl, "rarity": rarity, "level": level}


func test_upgrade_cost_uses_template_material() -> void:
	var cost := EconomyRules.upgrade_cost(_item("kilic_diken", "common", 1))
	assert_eq(cost["gold"], 35)
	assert_eq(cost["materials"], {"diken_lifi": 1})
	var armor := EconomyRules.upgrade_cost(_item("zirh_kabuk", "common", 1))
	assert_eq(armor["materials"], {"yosun_kabugu": 1})


func test_upgrade_cost_grows_and_stops_at_max() -> void:
	var low := EconomyRules.upgrade_cost(_item("kilic_diken", "rare", 2))
	var high := EconomyRules.upgrade_cost(_item("kilic_diken", "rare", 10))
	assert_gt(int(high["gold"]), int(low["gold"]))
	assert_eq(EconomyRules.upgrade_cost(_item("kilic_diken", "common", 10)), {})
	assert_eq(EconomyRules.upgrade_cost(_item("kilic_diken", "legendary", 30)), {})


func test_every_level_has_a_cost_row() -> void:
	for rarity in GearRules.rarity_ids():
		var top := int(GearRules.rarity(rarity)["max_level"])
		for level in range(1, top):
			assert_false(EconomyRules.upgrade_cost(_item("asa_kor", rarity, level)).is_empty(),
				"%s %d" % [rarity, level])


func test_epic_needs_crown_piece_every_five_levels() -> void:
	var cost := EconomyRules.upgrade_cost(_item("asa_kor", "epic", 4))
	assert_eq((cost["materials"] as Dictionary).get("bogurtlen_taci_parcasi", 0), 1)
	var plain := EconomyRules.upgrade_cost(_item("asa_kor", "epic", 3))
	assert_false((plain["materials"] as Dictionary).has("bogurtlen_taci_parcasi"))


func test_salvage_returns_level_bonus() -> void:
	var value := EconomyRules.salvage_value(_item("zirh_kabuk", "rare", 4))
	assert_eq(value["gold"], 25)
	assert_eq(value["materials"], {"yosun_kabugu": 4 + 3})
	var epic := EconomyRules.salvage_value(_item("zirh_kabuk", "epic", 1))
	assert_eq((epic["materials"] as Dictionary)["bogurtlen_taci_parcasi"], 1)


func test_salvage_is_cheaper_than_craft() -> void:
	# Eritip yeniden üretmek kâr getirmemeli (ekonomi şişmesin).
	for rarity in EconomyRules.craft_rarities():
		var craft := EconomyRules.craft_cost("kilic_diken", rarity)
		var back := EconomyRules.salvage_value(_item("kilic_diken", rarity))
		assert_lt(int(back["gold"]), int(craft["gold"]))
		assert_lt(int((back["materials"] as Dictionary)["diken_lifi"]),
			int((craft["materials"] as Dictionary)["diken_lifi"]))


func test_craft() -> void:
	assert_eq(EconomyRules.craft_rarities(), ["rare", "epic", "legendary"] as Array[String])
	assert_eq(EconomyRules.craft_cost("kilic_diken", "common"), {})
	assert_eq(EconomyRules.craft_cost("yok", "rare"), {})
	var epic := EconomyRules.craft_cost("tilsim_tuy", "epic")
	assert_eq(epic, {"gold": 400, "materials": {"yosun_kabugu": 25, "bogurtlen_taci_parcasi": 3}})


func test_can_afford_and_describe() -> void:
	var cost := {"gold": 35, "materials": {"diken_lifi": 1}}
	assert_true(EconomyRules.can_afford(cost, 35, {"diken_lifi": 1}))
	assert_false(EconomyRules.can_afford(cost, 34, {"diken_lifi": 1}))
	assert_false(EconomyRules.can_afford(cost, 99, {}))
	assert_false(EconomyRules.can_afford({}, 99, {}))
	assert_eq(EconomyRules.describe(cost), "35 altın · Diken Lifi 1")
