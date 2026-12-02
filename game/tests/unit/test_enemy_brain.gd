extends GutTest

const S := EnemyBrain.State
const DT := 1.0 / 30.0
const FWD := Vector3(0, 0, -1)

var stats: EnemyStats = EnemyStats.chaser()


func _step(state: int, ticks: int, pos: Vector3, has_target: bool, target: Vector3) -> Dictionary:
	return EnemyBrain.step(state, ticks, pos, FWD, has_target, target, DT, stats)


func test_idle_starts_chasing_when_target_appears() -> void:
	assert_eq(_step(S.IDLE, 0, Vector3.ZERO, false, Vector3.ZERO)["state"], S.IDLE)
	assert_eq(_step(S.IDLE, 0, Vector3.ZERO, true, Vector3(5, 0, 0))["state"], S.CHASE)


func test_chase_moves_toward_target_at_speed() -> void:
	var r := _step(S.CHASE, 0, Vector3.ZERO, true, Vector3(10, 0, 0))
	assert_eq(r["state"], S.CHASE)
	assert_almost_eq((r["position"] as Vector3).x, Balance.CHASER_SPEED * DT, 0.0001)
	assert_almost_eq(r["facing"], Vector3(1, 0, 0), Vector3.ONE * 0.001)
	assert_false(r["strike"])


func test_chase_enters_windup_in_range_and_faces_target() -> void:
	var r := _step(S.CHASE, 0, Vector3.ZERO, true, Vector3(Balance.CHASER_ATTACK_RANGE - 0.1, 0, 0))
	assert_eq(r["state"], S.WINDUP)
	assert_eq(r["state_ticks"], 0)
	assert_eq(r["position"], Vector3.ZERO, "hazırlanırken yürümez")
	assert_almost_eq(r["facing"], Vector3(1, 0, 0), Vector3.ONE * 0.001)


func test_windup_locks_facing_then_strikes_once() -> void:
	var state := S.WINDUP
	var ticks := 0
	var strikes := 0
	var facing := FWD
	for i in Balance.CHASER_WINDUP_TICKS + Balance.CHASER_RECOVER_TICKS - 1:
		# Hedef arkaya geçse bile yön değişmemeli.
		var r := EnemyBrain.step(state, ticks, Vector3.ZERO, facing, true, Vector3(0, 0, 3), DT, stats)
		state = r["state"]
		ticks = r["state_ticks"]
		facing = r["facing"]
		if r["strike"]:
			strikes += 1
			assert_eq(i, Balance.CHASER_WINDUP_TICKS - 1)
	assert_eq(strikes, 1)
	assert_eq(facing, FWD)
	assert_eq(state, S.RECOVER)


func test_recover_returns_to_chase_or_idle() -> void:
	var last := Balance.CHASER_RECOVER_TICKS - 1
	assert_eq(_step(S.RECOVER, last, Vector3.ZERO, true, Vector3(5, 0, 0))["state"], S.CHASE)
	assert_eq(_step(S.RECOVER, last, Vector3.ZERO, false, Vector3.ZERO)["state"], S.IDLE)
	assert_eq(_step(S.RECOVER, 0, Vector3.ZERO, true, Vector3(5, 0, 0))["state"], S.RECOVER)


func test_chase_stays_inside_arena() -> void:
	var edge := Vector3(Balance.ARENA_HALF_EXTENT, 0, 0)
	var r := _step(S.CHASE, 0, edge, true, edge + Vector3(50, 0, 0))
	assert_lte((r["position"] as Vector3).x, Balance.ARENA_HALF_EXTENT)


func test_pick_target_chooses_nearest() -> void:
	var candidates: Array[Vector3] = [Vector3(9, 0, 0), Vector3(2, 0, 0), Vector3(-5, 0, 0)]
	assert_eq(EnemyBrain.pick_target(Vector3.ZERO, candidates), 1)
	var none: Array[Vector3] = []
	assert_eq(EnemyBrain.pick_target(Vector3.ZERO, none), -1)


func test_windup_locks_aim_point_at_target() -> void:
	var spitter := EnemyStats.spitter()
	var target := Vector3(spitter.attack_range - 0.5, 0, 0)
	var r := EnemyBrain.step(S.CHASE, 0, Vector3.ZERO, FWD, true, target, DT, spitter)
	assert_eq(r["state"], S.WINDUP)
	assert_eq(r["aim"], target)
	# Hedef kaçsa bile nişan noktası değişmez.
	var later := EnemyBrain.step(S.WINDUP, 3, Vector3.ZERO, r["facing"], true, Vector3(0, 0, 9), DT,
			spitter, r["aim"])
	assert_eq(later["aim"], target)


func test_spitter_stops_farther_than_chaser() -> void:
	var target := Vector3(5, 0, 0)
	assert_eq(EnemyBrain.step(S.CHASE, 0, Vector3.ZERO, FWD, true, target, DT, EnemyStats.spitter())["state"], S.WINDUP)
	assert_eq(EnemyBrain.step(S.CHASE, 0, Vector3.ZERO, FWD, true, target, DT, EnemyStats.chaser())["state"], S.CHASE)


func test_chaser_walks_around_an_obstacle_to_reach_target() -> void:
	var rock: Dictionary = ArenaMap.OBSTACLES[0]
	var center := Vector3(rock["x"], 0, rock["z"])
	var stats := EnemyStats.chaser()
	var pos := center + Vector3(-4, 0, 0)
	var target := center + Vector3(4, 0, 0)
	var state: int = S.CHASE
	var ticks := 0
	var facing := FWD
	var reached := false
	for i in 300:
		var r := EnemyBrain.step(state, ticks, pos, facing, true, target, DT, stats)
		state = r["state"]
		ticks = r["state_ticks"]
		pos = r["position"]
		facing = r["facing"]
		assert_false(ArenaMap.is_blocked(pos, stats.radius - 0.01))
		if state == S.WINDUP:
			reached = true
			break
	assert_true(reached, "engelin öbür yanındaki hedefe ulaşıp saldırıya hazırlanmalı")


func test_separate_pushes_overlapping_enemies_apart() -> void:
	var others: Array[Vector3] = [Vector3(0.4, 0, 0)]
	var radii: Array[float] = [0.5]
	var p := EnemyBrain.separate(Vector3.ZERO, 0.5, others, radii)
	assert_lt(p.x, 0.0)
	assert_almost_eq(p.x, -0.3, 0.0001)


func test_separate_leaves_distant_enemies_alone() -> void:
	var others: Array[Vector3] = [Vector3(2, 0, 0)]
	var radii: Array[float] = [0.5]
	assert_eq(EnemyBrain.separate(Vector3.ZERO, 0.5, others, radii), Vector3.ZERO)


func test_separate_handles_exact_overlap() -> void:
	var others: Array[Vector3] = [Vector3.ZERO]
	var radii: Array[float] = [0.5]
	assert_ne(EnemyBrain.separate(Vector3.ZERO, 0.5, others, radii), Vector3.ZERO)


func test_boss_attacks_differ_in_shape() -> void:
	assert_eq(EnemyStats.boss_slam().shape, EnemyStats.Shape.ARC)
	assert_eq(EnemyStats.boss_burst().shape, EnemyStats.Shape.CIRCLE)
	assert_eq(EnemyStats.boss_slam().radius, EnemyStats.boss_burst().radius)
