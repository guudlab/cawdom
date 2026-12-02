extends GutTest


func test_cooldown_blocks_second_dodge() -> void:
	assert_true(DodgeRules.can_start(-100000, 0))
	assert_false(DodgeRules.can_start(100, 100 + Balance.DODGE_COOLDOWN_TICKS - 1))
	assert_true(DodgeRules.can_start(100, 100 + Balance.DODGE_COOLDOWN_TICKS))


func test_dodging_window() -> void:
	assert_false(DodgeRules.is_dodging(100, 99))
	assert_true(DodgeRules.is_dodging(100, 100))
	assert_true(DodgeRules.is_dodging(100, 100 + Balance.DODGE_TICKS - 1))
	assert_false(DodgeRules.is_dodging(100, 100 + Balance.DODGE_TICKS))


func test_invulnerability_window() -> void:
	assert_true(DodgeRules.is_invulnerable(100, 100))
	assert_true(DodgeRules.is_invulnerable(100, 100 + Balance.DODGE_IFRAME_TICKS - 1))
	assert_false(DodgeRules.is_invulnerable(100, 100 + Balance.DODGE_IFRAME_TICKS))
	assert_false(DodgeRules.is_invulnerable(100, 99))


func test_invulnerability_never_outlasts_cooldown() -> void:
	# Kaçınma art arda basılarak kalıcı hasarsızlık elde edilememeli.
	assert_lt(Balance.DODGE_IFRAME_TICKS, Balance.DODGE_COOLDOWN_TICKS)
	assert_lte(Balance.DODGE_IFRAME_TICKS, Balance.DODGE_TICKS)


func test_direction_uses_input_or_facing() -> void:
	var facing := Vector3(0, 0, -1)
	assert_eq(DodgeRules.direction(Vector2.ZERO, facing), facing)
	assert_almost_eq(DodgeRules.direction(Vector2(5, 0), facing), Vector3(1, 0, 0), Vector3.ONE * 0.001)
	assert_eq(DodgeRules.direction(Vector2(NAN, 0), facing), facing)
