extends GutTest
## Yapılandırma ile kod sabitlerinin birbirinden kopmadığını doğrular.


func test_tickrate_matches_balance() -> void:
	assert_eq(ProjectSettings.get_setting("netfox/time/tickrate"), Balance.TICKRATE)


func test_inputs_are_not_broadcast_to_other_players() -> void:
	# Girdiler yalnızca sunucuya gider; hile yüzeyini ve trafiği küçültür.
	assert_false(ProjectSettings.get_setting("netfox/rollback/enable_input_broadcast"))


func test_spawn_points_are_inside_arena_and_distinct() -> void:
	var seen: Dictionary = {}
	for slot in Session.MAX_PLAYERS:
		var p := PlayerSpawner.spawn_position(slot)
		assert_true(absf(p.x) <= Balance.ARENA_HALF_EXTENT and absf(p.z) <= Balance.ARENA_HALF_EXTENT)
		seen[p] = true
	assert_eq(seen.size(), Session.MAX_PLAYERS)
