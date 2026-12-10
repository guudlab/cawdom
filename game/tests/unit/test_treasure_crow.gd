extends GutTest
## Hazine Kargası: hangi dalgada gelir, nereye kaçar.


func test_never_first_or_boss_wave() -> void:
	for pick in [0.0, 0.3, 0.6, 0.99]:
		var wave := TreasureCrowRules.pick_wave([3], 4, 0.0, pick)
		assert_true(wave == 1 or wave == 2, "dalga %d" % wave)


func test_roll_above_chance_means_no_crow() -> void:
	assert_eq(TreasureCrowRules.pick_wave([3], 4, 0.99, 0.5), -1)


func test_no_room_no_crow() -> void:
	assert_eq(TreasureCrowRules.pick_wave([1], 2, 0.0, 0.5), -1)


func test_flees_from_nearest_player() -> void:
	var direction := TreasureCrowRules.flee_direction(Vector3(2, 0, 0), [Vector3(0, 0, 0), Vector3(9, 0, 9)], 0.0)
	assert_almost_eq(direction.x, 1.0, 0.001)
	assert_almost_eq(direction.z, 0.0, 0.001)
