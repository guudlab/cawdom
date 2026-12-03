extends GutTest

const FORWARD: Vector3 = Vector3(0, 0, -1)


func test_cooldown_blocks_early_attack() -> void:
	assert_false(CombatRules.cooldown_ready(100, 105, 12))


func test_cooldown_allows_after_wait() -> void:
	assert_true(CombatRules.cooldown_ready(100, 112, 12))


func test_hit_in_front_within_range() -> void:
	assert_true(CombatRules.melee_hits(Vector3.ZERO, FORWARD, Vector3(0, 0, -2), 2.2, 60.0, 0.6))


func test_miss_out_of_range() -> void:
	assert_false(CombatRules.melee_hits(Vector3.ZERO, FORWARD, Vector3(0, 0, -3), 2.2, 60.0, 0.6))


func test_target_radius_extends_range() -> void:
	assert_true(CombatRules.melee_hits(Vector3.ZERO, FORWARD, Vector3(0, 0, -2.7), 2.2, 60.0, 0.6))


func test_miss_behind() -> void:
	assert_false(CombatRules.melee_hits(Vector3.ZERO, FORWARD, Vector3(0, 0, 2), 2.2, 60.0, 0.6))


func test_miss_outside_arc() -> void:
	# 90 derece yanda, yay 60 derece.
	assert_false(CombatRules.melee_hits(Vector3.ZERO, FORWARD, Vector3(2, 0, 0), 2.2, 60.0, 0.6))


func test_hit_inside_arc_edge() -> void:
	var target := Vector3(sin(deg_to_rad(50.0)), 0, -cos(deg_to_rad(50.0))) * 2.0
	assert_true(CombatRules.melee_hits(Vector3.ZERO, FORWARD, target, 2.2, 60.0, 0.6))


func test_overlapping_target_always_hits() -> void:
	assert_true(CombatRules.melee_hits(Vector3.ZERO, FORWARD, Vector3(0.1, 0, 0.1), 2.2, 60.0, 0.6))


func test_height_difference_ignored() -> void:
	assert_true(CombatRules.melee_hits(Vector3.ZERO, FORWARD, Vector3(0, 9, -2), 2.2, 60.0, 0.6))


func test_damage_formula() -> void:
	assert_eq(CombatRules.damage(20, 5, 3), 22)


func test_damage_is_at_least_one() -> void:
	assert_eq(CombatRules.damage(5, 0, 100), 1)


func test_in_circle_includes_target_radius() -> void:
	var center := Vector3(2, 0, 2)
	assert_true(CombatRules.in_circle(center, 1.5, Vector3(3.4, 0, 2), 0.0))
	assert_false(CombatRules.in_circle(center, 1.5, Vector3(3.6, 0, 2), 0.0))
	assert_true(CombatRules.in_circle(center, 1.5, Vector3(3.6, 0, 2), 0.4))
	assert_true(CombatRules.in_circle(center, 1.5, Vector3(2, 9, 2), 0.0), "yükseklik yok sayılır")


func test_cooldown_ready_when_clock_restarts() -> void:
	# Yeni odada tick sıfırdan başlar; eski odadan kalan büyük değer tuşu kilitlememeli.
	assert_true(CombatRules.cooldown_ready(50000, 10, 12))
	assert_true(DodgeRules.can_start(50000, 10))


func test_manual_aim_point_stays_in_range() -> void:
	var origin := Vector3(1.0, 0.0, 2.0)
	assert_eq(CombatRules.aimed_point(origin, Vector2(0.5, 0.0), 8.0), Vector3(5.0, 0.0, 2.0))
	# Uzunluğu 1'den büyük nişan menzili aşamaz (sunucu girdiye güvenmez).
	assert_eq(CombatRules.aimed_point(origin, Vector2(0.0, -3.0), 8.0), Vector3(1.0, 0.0, -6.0))
	assert_false(CombatRules.is_manual_aim(Vector2.ZERO))
	assert_true(CombatRules.is_manual_aim(Vector2(0.2, 0.0)))
	assert_eq(CombatRules.aim_direction(Vector2(0.0, 0.3)), Vector3(0.0, 0.0, 1.0))
