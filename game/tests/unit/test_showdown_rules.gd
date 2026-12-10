extends GutTest
## Kuzgun Kapışı: durum makinesi, alan, Güç Tüyü, sıra ve harita.

const P := DuelRules.Phase


func test_flow_countdown_fight_finish() -> void:
	var r := ShowdownRules.step(P.WAITING, 0, 10, 10, true)
	assert_eq(r["phase"], P.COUNTDOWN)
	assert_true(r["reset"], "yeni maç herkesi halkaya dizer")
	r = ShowdownRules.step(P.COUNTDOWN, ShowdownRules.countdown_ticks() - 1, 10, 10, true)
	assert_eq(r["phase"], P.FIGHT)
	assert_true(r["started"])
	r = ShowdownRules.step(P.FIGHT, 100, 10, 5, true)
	assert_eq(r["phase"], P.FIGHT, "oyuncu ayakta ve birden çok kişi var")
	r = ShowdownRules.step(P.FIGHT, 100, 10, 5, false)
	assert_eq(r["phase"], P.FINISHED, "oyuncu elenince maç onun için biter")
	assert_true(r["finished"])
	r = ShowdownRules.step(P.FIGHT, 100, 10, 1, true)
	assert_eq(r["phase"], P.FINISHED, "tek kişi kaldı")


func test_alone_waits() -> void:
	var r := ShowdownRules.step(P.FIGHT, 10, 1, 1, true)
	assert_eq(r["phase"], P.WAITING)


func test_results_restart_when_human_ready() -> void:
	var r := ShowdownRules.step(P.FINISHED, 1, 10, 4, false, 0, 1)
	assert_eq(r["phase"], P.FINISHED)
	r = ShowdownRules.step(P.FINISHED, ShowdownRules.results_min_ticks(), 10, 4, false, 1, 1)
	assert_eq(r["phase"], P.COUNTDOWN)
	assert_true(r["reset"])
	r = ShowdownRules.step(P.FINISHED, ShowdownRules.results_max_ticks(), 10, 4, false, 0, 1)
	assert_eq(r["phase"], P.COUNTDOWN, "beklenmezse süre dolunca yeni maç")


func test_zone_waits_then_shrinks_to_minimum() -> void:
	var start := ShowdownRules.zone_radius(0)
	assert_eq(ShowdownRules.zone_radius(5 * Balance.TICKRATE), start, "ilk saniyelerde daralmaz")
	assert_true(start > 30.0 * sqrt(2.0), "başta haritanın köşeleri de güvenli")
	var late := ShowdownRules.zone_radius(400 * Balance.TICKRATE)
	assert_true(late < 6.0 and late > 0.0)
	assert_true(ShowdownRules.zone_radius(60 * Balance.TICKRATE) < start)
	assert_true(ShowdownRules.outside_zone(Vector3(10, 0, 0), 5.0))
	assert_false(ShowdownRules.outside_zone(Vector3(3, 0, 3), 5.0))
	assert_true(ShowdownRules.zone_damage(400 * Balance.TICKRATE) > ShowdownRules.zone_damage(30 * Balance.TICKRATE),
		"alan kapanınca zehir sertleşir")
	assert_false(ShowdownRules.zone_hurts_on(0))
	assert_true(ShowdownRules.zone_hurts_on(Balance.TICKRATE))


func test_feathers_scale_and_cap() -> void:
	assert_eq(ShowdownRules.feather_damage_scale(0), 1.0)
	assert_almost_eq(ShowdownRules.feather_damage_scale(3), 1.24, 0.001)
	assert_almost_eq(ShowdownRules.feather_health_scale(3), 1.24, 0.001)
	var cap := ShowdownRules.feather_max()
	assert_eq(ShowdownRules.feather_damage_scale(cap + 5), ShowdownRules.feather_damage_scale(cap))
	assert_eq(ShowdownRules.death_drop(0), 1, "elenen en az bir tüy bırakır")
	assert_eq(ShowdownRules.death_drop(4), 4)
	var list := PackedVector4Array([Vector4(5, 1, 5, 1), Vector4(0, 2, 0, 2)])
	assert_eq(ShowdownRules.touched_feather(list, Vector3(0.3, 0, 0.2)), 1)
	assert_eq(ShowdownRules.touched_feather(list, Vector3(10, 0, 10)), -1)


func test_rank_and_rewards() -> void:
	assert_eq(ShowdownRules.rank_on_elimination(9), 10, "ilk elenen sonuncu")
	assert_eq(ShowdownRules.rank_on_elimination(1), 2)
	assert_true(ShowdownRules.trophies(1) > ShowdownRules.trophies(5))
	assert_true(ShowdownRules.trophies(10) <= 0)
	assert_true(ShowdownRules.pass_points(1) > 0)
	assert_eq(ShowdownRules.trophies(99), ShowdownRules.trophies(10), "tablonun sonu")


func test_spawns_are_distinct_and_walkable() -> void:
	var seen: Dictionary = {}
	var area := ArenaMap.bounds_of("showdown")
	for slot in ShowdownRules.player_count():
		var p := ShowdownRules.spawn_point(slot)
		assert_true(area.has_point(Vector2(p.x, p.z)), "harita içinde")
		assert_false(ArenaMap.is_blocked(p, Balance.PLAYER_RADIUS, ArenaMap.SHOWDOWN_OBSTACLES),
			"doğuş noktası engelin içinde değil: %s" % p)
		for other: Vector3 in seen.keys():
			assert_true(p.distance_to(other) > 8.0, "oyuncular birbirinin dibinde doğmaz")
		seen[p] = true
	assert_eq(ShowdownRules.player_count(), 10)
	assert_true(Session.SLOTS >= ShowdownRules.player_count())


func test_crates_and_camps_are_on_open_ground() -> void:
	var area := ArenaMap.bounds_of("showdown")
	var spots := ShowdownRules.crate_spots()
	assert_true(spots.size() >= 10)
	for p in spots:
		assert_true(area.has_point(Vector2(p.x, p.z)))
		assert_false(ArenaMap.is_blocked(p, 0.6, ArenaMap.SHOWDOWN_OBSTACLES), "sandık engelin içinde: %s" % p)
	for camp in ShowdownRules.camps():
		assert_false(ArenaMap.is_blocked(camp["at"], 0.6, ArenaMap.SHOWDOWN_OBSTACLES))
		assert_false((camp["kinds"] as Array).is_empty())


func test_showdown_layout_switches_area() -> void:
	ArenaMap.use_duel(true, true)
	assert_true(ArenaMap.is_showdown())
	assert_true(ArenaMap.is_duel())
	assert_eq(ArenaMap.bounds.size, Vector2(60, 60))
	ArenaMap.use_duel(false)
	assert_false(ArenaMap.is_showdown())


func test_full_feathers_still_pick_up_without_growing() -> void:
	var player: Player = preload("res://gameplay/player/player.tscn").instantiate()
	add_child_autofree(player)
	player.peer_id = 1
	player.power_feathers = ShowdownRules.feather_max()
	var show := ShowdownDirector.new()
	autofree(show)
	show.feathers = PackedVector4Array([Vector4(player.position.x, 2, player.position.z, 0)])
	var standing: Array[Player] = [player]
	show._tick_feathers(standing)
	assert_eq(show.feathers.size(), 0, "dolu oyuncu da tüyü yerden alır")
	assert_eq(player.power_feathers, ShowdownRules.feather_max(), "sayı artmaz")
	assert_eq(show.feathers_taken, 0)
