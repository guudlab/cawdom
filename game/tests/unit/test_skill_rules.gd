extends GutTest
## Yetenek dalları ve Güç Puanı kuralları.


func _progress(xp: int, skills: Dictionary = {}) -> Dictionary:
	return {"heroes": {"hero_knight": {"xp": xp, "skills": skills}}, "inventory": [], "equipped": {}}


func test_every_hero_has_three_branches() -> void:
	for hero in HeroCatalog.count():
		assert_eq(SkillRules.branches(HeroCatalog.id_of(hero)).size(), 3, HeroCatalog.id_of(hero))


func test_points_limited_by_level() -> void:
	# 3. seviye: 1 puan.
	assert_true(SkillRules.is_valid({"koruma": 1}, "hero_knight", 3))
	assert_false(SkillRules.is_valid({"koruma": 1, "kan": 1}, "hero_knight", 3))
	assert_false(SkillRules.is_valid({"koruma": 1}, "hero_knight", 1))
	assert_false(SkillRules.is_valid({"sahte": 1}, "hero_knight", 30))
	assert_false(SkillRules.is_valid({"koruma": 6}, "hero_knight", 30), "dal başına en çok 5")
	assert_false(SkillRules.is_valid({"keskinlik": 1}, "hero_knight", 30), "başka kahramanın dalı")


func test_bonuses_follow_points() -> void:
	var bonus := SkillRules.bonuses({"genislik": 2, "kan": 1}, "hero_knight", 10)
	assert_almost_eq(float(bonus["area"]), 0.16, 0.0001)
	assert_almost_eq(float(bonus["leech"]), 0.06, 0.0001)
	assert_eq(float(bonus["power"]), 0.0)
	var none := SkillRules.bonuses({"genislik": 5}, "hero_knight", 3)
	assert_eq(float(none["area"]), 0.0, "geçersiz dağılım yok sayılır")


func test_allocation_drops_unknown_branches() -> void:
	assert_eq(SkillRules.allocation(_progress(0, {"koruma": 1, "sahte": 2}), "hero_knight"), {"koruma": 1})
	assert_eq(SkillRules.allocation({}, "hero_knight"), {})


func test_power_grows_with_level_gear_and_skills() -> void:
	var base := PowerRules.hero_power(_progress(0), "hero_knight")
	assert_eq(base, 10)
	var levelled := _progress(300, {"koruma": 1})
	assert_eq(PowerRules.hero_power(levelled, "hero_knight"), 3 * 10 + 5)
	levelled["inventory"] = [{"uid": "a", "template": "zirh_kabuk", "rarity": "epic", "level": 2,
		"perks": ["dayaniklilik"]}]
	levelled["equipped"] = {"hero_knight": {"armor": "a"}}
	# Destansı (2.8) x (10 + 2) = 34, + 15 yan etki.
	assert_eq(PowerRules.hero_power(levelled, "hero_knight"), 35 + 34 + 15)


func test_player_cooldown_and_area_use_skills() -> void:
	var player: Player = preload("res://gameplay/player/player.tscn").instantiate()
	add_child_autofree(player)
	var before := player.skill_cooldown_ticks()
	player.skill_haste = 0.1
	assert_lt(player.skill_cooldown_ticks(), before)
	player.skill_area = 0.16
	assert_almost_eq(player.skill_area_scale(), 1.16, 0.0001)
