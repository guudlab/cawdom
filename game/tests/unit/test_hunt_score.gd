extends GutTest


func test_defeat_has_no_stars() -> void:
	assert_eq(HuntScore.stars(false, 0, 3), 0)
	assert_eq(HuntScore.stars(false, 9, 1), 0)


func test_flawless_victory_is_three_stars() -> void:
	assert_eq(HuntScore.stars(true, 0, 1), HuntScore.MAX_STARS)
	assert_eq(HuntScore.stars(true, 0, 4), HuntScore.MAX_STARS)


func test_few_downs_is_two_stars() -> void:
	assert_eq(HuntScore.stars(true, 1, 1), 2)
	assert_eq(HuntScore.stars(true, 3, 3), 2)


func test_many_downs_is_one_star() -> void:
	assert_eq(HuntScore.stars(true, 2, 1), 1)
	assert_eq(HuntScore.stars(true, 5, 4), 1)


func test_mvp_is_top_damage() -> void:
	assert_eq(HuntScore.mvp_index([800, 1010, 920] as Array[int]), 1)


func test_mvp_tie_goes_to_first() -> void:
	assert_eq(HuntScore.mvp_index([500, 500] as Array[int]), 0)


func test_no_mvp_without_damage() -> void:
	assert_eq(HuntScore.mvp_index([0, 0] as Array[int]), -1)
	assert_eq(HuntScore.mvp_index([] as Array[int]), -1)
