extends GutTest


func test_hunt_starts_alone() -> void:
	assert_true(RoomRules.can_start(false, 1))
	assert_false(RoomRules.can_start(false, 0))


func test_duel_needs_two_humans() -> void:
	assert_false(RoomRules.can_start(true, 1))
	assert_true(RoomRules.can_start(true, 2))


func test_duel_bots_fill_both_teams() -> void:
	assert_eq(RoomRules.bot_count(true, 1, 1, 3), 1)
	assert_eq(RoomRules.bot_count(true, 2, 1, 3), 3)
	assert_eq(RoomRules.bot_count(true, 2, 3, 1), 1)
	assert_eq(RoomRules.bot_count(true, 1, 2, 2), 0)


func test_hunt_bots_only_when_alone() -> void:
	assert_eq(RoomRules.bot_count(false, 1, 1, 3), Balance.SOLO_COMPANIONS)
	assert_eq(RoomRules.bot_count(false, 1, 2, 2), 0)


func test_bots_never_exceed_free_slots() -> void:
	assert_eq(RoomRules.bot_count(true, 2, 1, 1), 1)
	assert_eq(RoomRules.bot_count(true, 2, 1, -2), 0)


func test_seat_count() -> void:
	assert_eq(RoomRules.seat_count(true, 1), 2)
	assert_eq(RoomRules.seat_count(true, 2), 4)
	assert_eq(RoomRules.seat_count(false, 1), Session.MAX_PLAYERS)
