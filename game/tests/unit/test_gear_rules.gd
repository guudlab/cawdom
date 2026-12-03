extends GutTest


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _item(tpl: String, rarity: String, level: int = 1, uid: String = "a") -> Dictionary:
	return {"uid": uid, "template": tpl, "rarity": rarity, "level": level}


func test_bonus_scales_with_rarity_and_level() -> void:
	assert_almost_eq(GearRules.bonus(_item("kilic_diken", "common")), 0.06, 0.0001)
	assert_almost_eq(GearRules.bonus(_item("kilic_diken", "rare")), 0.108, 0.0001)
	assert_almost_eq(GearRules.bonus(_item("kilic_diken", "rare", 3)), 0.108 * 1.2, 0.0001)
	assert_eq(GearRules.bonus(_item("yok", "rare")), 0.0)


func test_validity_and_fit() -> void:
	assert_true(GearRules.is_valid_item(_item("zirh_kabuk", "epic", 20)))
	assert_false(GearRules.is_valid_item(_item("zirh_kabuk", "epic", 21)))
	assert_false(GearRules.is_valid_item(_item("zirh_kabuk", "mitik")))
	assert_true(GearRules.fits(_item("kilic_diken", "rare"), "weapon", "hero_knight"))
	assert_false(GearRules.fits(_item("kilic_diken", "rare"), "weapon", "hero_archer"))
	assert_false(GearRules.fits(_item("kilic_diken", "rare"), "armor", "hero_knight"))
	assert_true(GearRules.fits(_item("tilsim_tuy", "rare"), "charm", "hero_mage"))


func test_equipped_items_ignore_bad_entries() -> void:
	var progress := {
		"inventory": [_item("kilic_diken", "rare", 1, "s1"), _item("zirh_kabuk", "common", 1, "z1"),
			_item("yay_yosun", "epic", 1, "y1")],
		"equipped": {"hero_knight": {"weapon": "s1", "armor": "z1", "charm": "yok"},
			"hero_archer": {"weapon": "s1"}},
	}
	var knight := GearRules.equipped_items(progress, "hero_knight")
	assert_eq(knight.size(), 2)
	# Okçuya takılı görünen kılıç ona uymaz, sayılmaz.
	assert_eq(GearRules.equipped_items(progress, "hero_archer").size(), 0)
	var totals := GearRules.totals(knight)
	assert_almost_eq(float(totals["damage"]), 0.108, 0.0001)
	assert_almost_eq(float(totals["health"]), 0.08, 0.0001)
	assert_eq(float(totals["skill_cooldown"]), 0.0)
	assert_eq(GearRules.equipped_items({"equipped": []}, "hero_knight").size(), 0)


func test_cooldown_cut_is_capped() -> void:
	var many: Array[Dictionary] = []
	for i in 20:
		many.append(_item("tilsim_tuy", "legendary", 30))
	assert_eq(float(GearRules.totals(many)["skill_cooldown"]), GearRules.MAX_COOLDOWN_CUT)


func test_boss_chest_always_drops_fitting_item() -> void:
	for s in 200:
		var item := GearRules.roll_item("boss_chest", "hero_archer", 0, _rng(s))
		assert_false(item.is_empty())
		assert_true(GearRules.is_valid_item(item))
		var tpl := GearRules.template(item["template"])
		assert_true(tpl["hero"] == "" or tpl["hero"] == "hero_archer")


func test_defeat_drops_nothing() -> void:
	for s in 50:
		assert_true(GearRules.roll_item("", "hero_knight", 0, _rng(s)).is_empty())


func test_pity_guarantees_epic() -> void:
	for s in 100:
		var item := GearRules.roll_item("boss_chest", "hero_knight", 9, _rng(s))
		assert_true(GearRules.is_epic_or_better(item["rarity"]))


func test_rarity_weights_roughly_hold() -> void:
	var counts := {}
	var rng := _rng(7)
	for i in 4000:
		var item := GearRules.roll_item("boss_chest", "hero_knight", 0, rng)
		counts[item["rarity"]] = int(counts.get(item["rarity"], 0)) + 1
	assert_between(int(counts.get("common", 0)), 2200, 2600)
	assert_between(int(counts.get("rare", 0)), 1000, 1400)
	assert_between(int(counts.get("epic", 0)), 250, 470)


func test_display_name() -> void:
	assert_eq(GearRules.display_name(_item("kilic_diken", "rare")), "Nadir Diken Kılıcı")


func test_perk_count_follows_rarity() -> void:
	var rng := _rng(3)
	assert_eq(GearRules.roll_perks("weapon", "common", rng).size(), 0)
	assert_eq(GearRules.roll_perks("weapon", "rare", rng).size(), 1)
	var two := GearRules.roll_perks("armor", "legendary", rng)
	assert_eq(two.size(), 2)
	assert_ne(two[0], two[1])
	for id in two:
		assert_eq(GearRules.perk(id)["slot"], "armor")


func test_dropped_item_carries_perks() -> void:
	for s in 50:
		var item := GearRules.roll_item("boss_chest", "hero_mage", 0, _rng(s))
		var expected := int(GearRules.rarity(item["rarity"])["perks"])
		assert_eq((item["perks"] as Array).size(), expected)


func test_bad_perks_are_ignored() -> void:
	var item := {"template": "kilic_diken", "rarity": "legendary", "level": 1,
		"perks": ["kor_vurus", "kacis_kalkani", "kor_vurus", "yok"]}
	assert_eq(GearRules.item_perks(item), ["kor_vurus"] as Array[String])
	var gear: Array[Dictionary] = [item, {"template": "tilsim_tuy", "rarity": "rare", "level": 1, "perks": ["hizli_el"]}]
	assert_eq(GearRules.perks_of(gear), ["kor_vurus", "hizli_el"] as Array[String])
