extends GutTest


func _loot(chest: bool, reduced: bool = false) -> Dictionary:
	return {"gold": 120, "materials": {"diken_lifi": 2}, "boss_chest": chest, "reduced": reduced}


func test_level_up_is_reported() -> void:
	var reward := RewardService._reward_for(_loot(true), 250, "hero_knight", 20, 0, true)
	assert_eq(reward["level_before"], 1)
	assert_eq(reward["level"], 3)
	assert_eq(reward["xp"], 250)
	assert_eq(reward["boss_chests_today"], 1)
	assert_eq(reward["boss_chests_limit"], 3)
	assert_false(reward["persisted"], "kayıt bilgisini RewardService sonradan yazar")


func test_no_chest_keeps_daily_count() -> void:
	var reward := RewardService._reward_for(_loot(false), 40, "hero_mage", 0, 2, true)
	assert_eq(reward["boss_chests_today"], 2)
	assert_eq(reward["level"], 1)
