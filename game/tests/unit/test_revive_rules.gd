extends GutTest


func test_progress_grows_while_helper_is_near() -> void:
	assert_eq(ReviveRules.step(0, true, true), 1)
	assert_eq(ReviveRules.step(10, true, true), 11)


func test_progress_drains_when_helper_leaves() -> void:
	assert_eq(ReviveRules.step(10, true, false), 10 - Balance.PLAYER_REVIVE_DECAY)
	assert_eq(ReviveRules.step(1, true, false), 0)


func test_standing_player_has_no_progress() -> void:
	assert_eq(ReviveRules.step(30, false, true), 0)


func test_completes_after_hold_time() -> void:
	var progress := 0
	for i in Balance.PLAYER_REVIVE_TICKS - 1:
		progress = ReviveRules.step(progress, true, true)
	assert_false(ReviveRules.is_complete(progress))
	progress = ReviveRules.step(progress, true, true)
	assert_true(ReviveRules.is_complete(progress))


func test_range() -> void:
	assert_true(ReviveRules.in_range(Vector3.ZERO, Vector3(Balance.PLAYER_REVIVE_RANGE - 0.01, 0, 0)))
	assert_false(ReviveRules.in_range(Vector3.ZERO, Vector3(Balance.PLAYER_REVIVE_RANGE + 0.01, 0, 0)))
