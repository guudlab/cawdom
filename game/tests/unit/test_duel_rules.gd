extends GutTest
## Dost Düellosu durum makinesi ve takım kuralları.

const P := DuelRules.Phase


func _sizes(a: int, b: int) -> Array[int]:
	return [a, b] as Array[int]


func _scores(a: int, b: int) -> Array[int]:
	return [a, b] as Array[int]


func test_waits_until_both_teams_have_players() -> void:
	var r := DuelRules.step(P.WAITING, 0, _sizes(1, 0), _scores(0, 0))
	assert_eq(r["phase"], P.WAITING)
	r = DuelRules.step(P.WAITING, 5, _sizes(1, 1), _scores(0, 0))
	assert_eq(r["phase"], P.COUNTDOWN)
	assert_true(r["reset"])


func test_countdown_then_fight() -> void:
	var r := DuelRules.step(P.COUNTDOWN, DuelRules.countdown_ticks() - 2, _sizes(1, 1), _scores(0, 0))
	assert_eq(r["phase"], P.COUNTDOWN)
	r = DuelRules.step(P.COUNTDOWN, DuelRules.countdown_ticks() - 1, _sizes(1, 1), _scores(0, 0))
	assert_eq(r["phase"], P.FIGHT)
	assert_true(r["started"])


func test_time_up_picks_winner_or_draw() -> void:
	var last := DuelRules.match_ticks() - 1
	var r := DuelRules.step(P.FIGHT, last, _sizes(1, 1), _scores(2, 5))
	assert_eq(r["phase"], P.FINISHED)
	assert_true(r["finished"])
	assert_eq(r["winner"], 1)
	r = DuelRules.step(P.FIGHT, last, _sizes(1, 1), _scores(3, 3))
	assert_eq(r["winner"], DuelRules.DRAW)
	r = DuelRules.step(P.FIGHT, last - 10, _sizes(1, 1), _scores(3, 3))
	assert_eq(r["phase"], P.FIGHT, "süre dolmadan bitmez")


func test_opponent_leaving_returns_to_waiting() -> void:
	var r := DuelRules.step(P.FIGHT, 100, _sizes(2, 0), _scores(1, 0))
	assert_eq(r["phase"], P.WAITING)
	assert_true(r["reset"])


func test_results_restart_when_all_ready_or_timeout() -> void:
	var r := DuelRules.step(P.FINISHED, 1, _sizes(1, 1), _scores(0, 0), 2)
	assert_eq(r["phase"], P.FINISHED, "en kısa gösterim süresi beklenir")
	r = DuelRules.step(P.FINISHED, DuelRules.results_min_ticks(), _sizes(1, 1), _scores(0, 0), 2)
	assert_eq(r["phase"], P.COUNTDOWN)
	assert_true(r["reset"])
	r = DuelRules.step(P.FINISHED, DuelRules.results_max_ticks(), _sizes(1, 1), _scores(0, 0), 0)
	assert_eq(r["phase"], P.COUNTDOWN)


func test_teams_and_friendly_fire() -> void:
	assert_eq(DuelRules.team_of_slot(0), 0)
	assert_eq(DuelRules.team_of_slot(1), 1)
	assert_eq(DuelRules.team_of_slot(2), 0)
	assert_eq(DuelRules.team_of_slot(3), 1)
	assert_false(DuelRules.can_damage(0, 0), "takım içi hasar yok")
	assert_true(DuelRules.can_damage(0, 1))


func test_seconds_left_counts_down() -> void:
	assert_eq(DuelRules.seconds_left(P.COUNTDOWN, 0), 180)
	assert_eq(DuelRules.seconds_left(P.FIGHT, Balance.TICKRATE * 60), 120)
	assert_eq(DuelRules.seconds_left(P.FIGHT, DuelRules.match_ticks() + 5), 0)
	assert_eq(DuelRules.seconds_left(P.FINISHED, 3), 0)


func test_spawn_points_are_clear_and_face_each_other() -> void:
	for team in 2:
		for index in 2:
			var point := DuelRules.spawn_point(team, index)
			assert_eq(ArenaMap.resolve(point, Balance.PLAYER_RADIUS), point, "engel içinde doğulmaz")
	assert_gt(DuelRules.spawn_point(0, 0).z, 0.0)
	assert_lt(DuelRules.spawn_point(1, 0).z, 0.0)


func test_damage_scale_is_bounded() -> void:
	assert_between(DuelRules.damage_scale(), 0.05, 2.0)
