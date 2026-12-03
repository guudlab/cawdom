extends GutTest


func test_level_one_at_zero_xp() -> void:
	assert_eq(ProgressionRules.level_for_xp(0), 1)
	assert_eq(ProgressionRules.level_for_xp(-50), 1)


func test_level_boundaries_follow_curve() -> void:
	for level in range(1, ProgressionRules.max_level()):
		var start := ProgressionRules.total_xp_for_level(level)
		assert_eq(ProgressionRules.level_for_xp(start), level, "seviye %d başlangıcı" % level)
		var next := ProgressionRules.total_xp_for_level(level + 1)
		assert_eq(ProgressionRules.level_for_xp(next - 1), level, "seviye %d sonu" % level)
		assert_eq(ProgressionRules.level_for_xp(next), level + 1)


func test_level_caps_at_max() -> void:
	var top := ProgressionRules.max_level()
	assert_eq(top, 30)
	assert_eq(ProgressionRules.level_for_xp(ProgressionRules.total_xp_for_level(top) + 999999), top)
	assert_eq(ProgressionRules.level_progress(99999999), [0, 0] as Array[int])


func test_curve_grows() -> void:
	assert_eq(ProgressionRules.xp_to_next(1), 100)
	assert_gt(ProgressionRules.xp_to_next(10), ProgressionRules.xp_to_next(9))


func test_level_progress_inside_level() -> void:
	var start := ProgressionRules.total_xp_for_level(3)
	var progress := ProgressionRules.level_progress(start + 7)
	assert_eq(progress[0], 7)
	assert_eq(progress[1], ProgressionRules.xp_to_next(3))


func test_stat_multiplier() -> void:
	assert_almost_eq(ProgressionRules.stat_multiplier(1), 1.0, 0.0001)
	assert_almost_eq(ProgressionRules.stat_multiplier(11), 1.3, 0.0001)
	assert_almost_eq(ProgressionRules.stat_multiplier(999), ProgressionRules.stat_multiplier(30), 0.0001)


func test_skill_points_total_fifteen() -> void:
	assert_eq(ProgressionRules.skill_points(1), 0)
	assert_eq(ProgressionRules.skill_points(2), 1)
	assert_eq(ProgressionRules.skill_points(30), 15)


func test_hunt_xp() -> void:
	# 4 dalga + zafer + boss = 15*4 + 70 + 120
	assert_eq(ProgressionRules.hunt_xp(true, 4, true), 250)
	assert_eq(ProgressionRules.hunt_xp(true, 3, false), 115)
	# Yenilen av en az 40 verir, çok dalga temizlediyse daha fazla.
	assert_eq(ProgressionRules.hunt_xp(false, 0, false), 40)
	assert_eq(ProgressionRules.hunt_xp(false, 3, false), 45)


func test_scaled_stats() -> void:
	assert_eq(ProgressionRules.scaled(100, 1), 100)
	assert_eq(ProgressionRules.scaled(100, 3), 106)
	assert_eq(ProgressionRules.scaled(18, 30), 34)
