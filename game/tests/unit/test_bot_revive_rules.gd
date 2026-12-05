extends GutTest
## Bot yerdeki arkadaşını tehlike altında kaldırırken döngüye girmemeli.

const A := BotReviveRules.Action
const FRIEND := Vector3.ZERO
const STEP := Balance.PLAYER_SPEED / Balance.TICKRATE


func before_each() -> void:
	ArenaMap.use_hunt_layout("")


func _circle(at: Vector3, radius: float, ticks_left: int = 20, damage: int = 10) -> Dictionary:
	var stats := EnemyStats.spitter()
	stats.strike_range = radius
	return {"origin": at + Vector3(8, 0, 0), "facing": Vector3(-1, 0, 0), "aim": at,
		"stats": stats, "ticks_left": ticks_left, "damage": damage}


func _arc(origin: Vector3, facing: Vector3, ticks_left: int = 15, damage: int = 10) -> Dictionary:
	return {"origin": origin, "facing": facing, "aim": origin,
		"stats": EnemyStats.chaser(), "ticks_left": ticks_left, "damage": damage}


func _plan(from: Vector3, strikes: Array[Dictionary], health: int = 100, progress: int = 0) -> Dictionary:
	return BotReviveRules.plan(FRIEND, from, health, 100, progress, strikes)


func test_no_danger_walks_to_friend_and_stays() -> void:
	var far := _plan(Vector3(4, 0, 0), [])
	assert_eq(far["action"], A.REVIVE)
	assert_true(ReviveRules.in_range(FRIEND, far["point"]))
	var near := _plan(Vector3(1, 0, 0), [])
	assert_eq(near["action"], A.REVIVE)
	assert_almost_eq(near["point"], Vector3(1, 0, 0), Vector3.ONE * 0.001)


func test_sidesteps_out_of_strike_but_stays_in_revive_range() -> void:
	# Küçük daire botun durduğu yere düşecek; arkadaşın öbür yanı güvenli.
	var strikes: Array[Dictionary] = [_circle(Vector3(1.2, 0, 0), 1.0)]
	var plan := _plan(Vector3(1.0, 0, 0), strikes)
	assert_eq(plan["action"], A.SIDESTEP)
	assert_true(ReviveRules.in_range(FRIEND, plan["point"]))
	assert_true(BotReviveRules.is_safe(plan["point"], strikes))


func test_does_not_walk_into_strike_on_approach() -> void:
	var strikes: Array[Dictionary] = [_circle(Vector3(1.4, 0, 0), 1.0)]
	var plan := _plan(Vector3(4, 0, 0), strikes)
	assert_eq(plan["action"], A.SIDESTEP)
	assert_true(BotReviveRules.is_safe(plan["point"], strikes))


func test_finishes_revive_when_it_completes_before_the_strike() -> void:
	# Büyük daire her yeri kaplıyor; kaldırmaya 10 tick, vuruşa 20 tick var.
	var strikes: Array[Dictionary] = [_circle(FRIEND, 5.0, 20, 90)]
	var plan := _plan(Vector3(1, 0, 0), strikes, 30, Balance.PLAYER_REVIVE_TICKS - 10)
	assert_eq(plan["action"], A.REVIVE)


func test_tanks_the_hit_when_health_allows() -> void:
	var strikes: Array[Dictionary] = [_circle(FRIEND, 5.0, 10, 20)]
	assert_eq(_plan(Vector3(1, 0, 0), strikes, 100)["action"], A.REVIVE)


func test_retreats_when_the_hit_would_be_too_much() -> void:
	var strikes: Array[Dictionary] = [_circle(FRIEND, 5.0, 10, 20)]
	assert_eq(_plan(Vector3(1, 0, 0), strikes, 30)["action"], A.RETREAT)


func test_summon_is_not_a_danger() -> void:
	var strike := _circle(FRIEND, 5.0)
	(strike["stats"] as EnemyStats).shape = EnemyStats.Shape.SUMMON
	var strikes: Array[Dictionary] = [strike]
	assert_eq(_plan(Vector3(1, 0, 0), strikes, 5)["action"], A.REVIVE)


## Hatanın kendisi: düşman arkadaşın başında durup art arda vuruyor. Bot her
## hazırlıkta menzilden çıkarsa ilerleme geri akar ve kaldırma hiç bitmez.
func test_revive_completes_under_repeated_melee_attacks() -> void:
	var stats := EnemyStats.chaser()
	var enemy := Vector3(1.0 + stats.attack_range * 0.9, 0, 0)
	var bot := Vector3(1.0, 0, 0)
	var health := 100
	var progress := 0
	var cycle := stats.windup_ticks + stats.recover_ticks
	var facing := Vector3(-1, 0, 0)
	var done_at := -1
	for tick in 600:
		var phase := tick % cycle
		var strikes: Array[Dictionary] = []
		if phase == 0:
			# Hazırlık başında yön bota kilitlenir.
			facing = (bot - enemy).normalized()
		if phase < stats.windup_ticks:
			strikes.append({"origin": enemy, "facing": facing, "aim": bot, "stats": stats,
				"ticks_left": stats.windup_ticks - phase, "damage": stats.damage})
		var plan := _plan(bot, strikes, health, progress)
		assert_ne(plan["action"], A.RETREAT, "tick %d" % tick)
		var to: Vector3 = plan["point"] - bot
		if to.length() > 0.05:
			bot += to.normalized() * minf(STEP, to.length())
		if phase == stats.windup_ticks - 1 and CombatRules.melee_hits(enemy, facing, bot,
				stats.strike_range, stats.strike_half_angle_deg, Balance.PLAYER_RADIUS):
			health -= stats.damage
		progress = ReviveRules.step(progress, true, ReviveRules.in_range(FRIEND, bot))
		if ReviveRules.is_complete(progress):
			done_at = tick
			break
	assert_between(done_at, 0, Balance.PLAYER_REVIVE_TICKS * 2, "kaldırma zamanında bitmeli")
	assert_gt(health, 0)
