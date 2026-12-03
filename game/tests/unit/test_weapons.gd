extends GutTest

const NONE: Array[Vector3] = []


func _targets(points: Array) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for p: Vector3 in points:
		result.append(p)
	return result


func _radii(count: int, r: float = 0.5) -> Array[float]:
	var result: Array[float] = []
	for i in count:
		result.append(r)
	return result


func test_each_hero_has_its_own_weapon_and_skill() -> void:
	assert_eq(WeaponStats.for_hero(0).shape, WeaponStats.Shape.ARC)
	assert_eq(WeaponStats.for_hero(1).shape, WeaponStats.Shape.LINE)
	assert_eq(WeaponStats.for_hero(2).shape, WeaponStats.Shape.BLAST)
	assert_eq(SkillStats.for_hero(0).shape, SkillStats.Shape.NOVA)
	assert_eq(SkillStats.for_hero(1).shape, SkillStats.Shape.FAN)
	assert_eq(SkillStats.for_hero(2).shape, SkillStats.Shape.METEOR)
	assert_eq(WeaponStats.for_hero(99).id, "sword", "bilinmeyen kahraman kılıç kullanır")


func test_ranged_weapons_reach_far() -> void:
	assert_gt(WeaponStats.for_hero(1).attack_range, 2.0 * Balance.MELEE_RANGE)
	assert_gt(WeaponStats.for_hero(2).attack_range, 2.0 * Balance.MELEE_RANGE)


func test_weapon_elements() -> void:
	assert_eq(WeaponStats.for_hero(0).element, Element.Kind.PHYSICAL)
	assert_eq(WeaponStats.for_hero(1).element, Element.Kind.FROST)
	assert_eq(WeaponStats.for_hero(2).element, Element.Kind.FIRE)


func test_auto_aim_picks_nearest_in_cone() -> void:
	var targets := _targets([Vector3(0, 0, -8), Vector3(0, 0, -4), Vector3(5, 0, 0)])
	assert_eq(CombatRules.auto_aim(Vector3.ZERO, Vector3(0, 0, -1), 9.0, 35.0, targets, _radii(3)), 1)


func test_auto_aim_ignores_targets_behind_or_out_of_range() -> void:
	var targets := _targets([Vector3(0, 0, 4), Vector3(0, 0, -20)])
	assert_eq(CombatRules.auto_aim(Vector3.ZERO, Vector3(0, 0, -1), 9.0, 35.0, targets, _radii(2)), -1)


func test_line_hits_first_target_only() -> void:
	var targets := _targets([Vector3(0, 0, -7), Vector3(0.2, 0, -3)])
	assert_eq(CombatRules.line_first_hit(Vector3.ZERO, Vector3(0, 0, -1), 9.0, 0.35, targets, _radii(2)), 1)


func test_line_misses_side_targets_and_beyond_range() -> void:
	var targets := _targets([Vector3(2, 0, -3), Vector3(0, 0, -12)])
	assert_eq(CombatRules.line_first_hit(Vector3.ZERO, Vector3(0, 0, -1), 9.0, 0.35, targets, _radii(2)), -1)


func test_blast_point_uses_target_or_falls_ahead() -> void:
	var targets := _targets([Vector3(1, 0, -6)])
	assert_eq(CombatRules.blast_point(Vector3.ZERO, Vector3(0, 0, -1), 0, targets, 4.5), Vector3(1, 0, -6))
	assert_eq(CombatRules.blast_point(Vector3.ZERO, Vector3(0, 0, -1), -1, targets, 4.5), Vector3(0, 0, -4.5))


func test_fan_directions_spread_symmetrically() -> void:
	var count := Balance.FAN_ARROWS
	var first := SkillStats.fan_direction(Vector3(0, 0, -1), 0, count, 28.0)
	var middle := SkillStats.fan_direction(Vector3(0, 0, -1), count / 2, count, 28.0)
	var last := SkillStats.fan_direction(Vector3(0, 0, -1), count - 1, count, 28.0)
	assert_almost_eq(middle.x, 0.0, 0.0001)
	assert_almost_eq(first.x, -last.x, 0.0001)
	assert_almost_eq(rad_to_deg(first.angle_to(last)), 56.0, 0.01)


func test_element_multiplier_changes_damage() -> void:
	assert_eq(CombatRules.damage(20, 0, 0, 1.5), 30)
	assert_eq(CombatRules.damage(20, 0, 0, 0.75), 15)
	assert_eq(CombatRules.damage(1, 0, 0, 0.1), 1, "en az 1 hasar")
	assert_eq(CombatRules.damage(20, 0, 0), 20)


func test_enemy_weaknesses() -> void:
	assert_gt(EnemyStats.chaser().element_multiplier(Element.Kind.FIRE), 1.0)
	assert_gt(EnemyStats.spitter().element_multiplier(Element.Kind.FROST), 1.0)
	assert_lt(EnemyStats.spitter().element_multiplier(Element.Kind.PHYSICAL), 1.0)
	assert_gt(EnemyStats.boss_slam().element_multiplier(Element.Kind.FIRE), 1.0)
	assert_lt(EnemyStats.boss_slam().element_multiplier(Element.Kind.FROST), 1.0)
	assert_eq(EnemyStats.chaser().element_multiplier(Element.Kind.PHYSICAL), 1.0)


func test_burn_ticks_at_intervals_until_it_ends() -> void:
	var start := 100
	var until := start + Balance.BURN_TICKS
	var count := 0
	for tick in range(start, until + 60):
		if StatusRules.burn_ticks_now(start, until, tick):
			count += 1
	assert_eq(count, Balance.BURN_TICKS / Balance.BURN_INTERVAL_TICKS)
	assert_false(StatusRules.burn_ticks_now(start, until, start), "ilk vuruş bir aralık sonra")


func test_chill_slows_only_while_active() -> void:
	assert_eq(StatusRules.speed_scale(160, 100, 0.55), 0.55)
	assert_eq(StatusRules.speed_scale(160, 160, 0.55), 1.0)


func test_chilled_enemy_walks_slower() -> void:
	var stats := EnemyStats.chaser()
	var normal := EnemyBrain.step(EnemyBrain.State.CHASE, 0, Vector3.ZERO, Vector3(0, 0, -1), true,
		Vector3(0, 0, 8), 1.0 / 30.0, stats)
	var slow := EnemyBrain.step(EnemyBrain.State.CHASE, 0, Vector3.ZERO, Vector3(0, 0, -1), true,
		Vector3(0, 0, 8), 1.0 / 30.0, stats, Vector3.ZERO, Balance.CHILL_SPEED_FACTOR)
	assert_almost_eq((slow["position"] as Vector3).z / (normal["position"] as Vector3).z,
		Balance.CHILL_SPEED_FACTOR, 0.001)


func test_status_flags() -> void:
	assert_eq(StatusRules.flags(10, 10, 5), Element.FLAG_BURNING | Element.FLAG_CHILLED)
	assert_eq(StatusRules.flags(10, 0, 5), Element.FLAG_BURNING)
	assert_eq(StatusRules.flags(0, 0, 5), 0)


func test_nearest_in_range_ignores_facing() -> void:
	var targets: Array[Vector3] = [Vector3(0, 0, -3), Vector3(5, 0, 0), Vector3(0, 0, 1.5)]
	var radii: Array[float] = [0.5, 0.5, 0.5]
	# En yakın düşman arkada (z+) olsa da seçilir.
	assert_eq(CombatRules.nearest_in_range(Vector3.ZERO, 4.0, targets, radii), 2)
	# Menzil dışındakiler seçilmez.
	assert_eq(CombatRules.nearest_in_range(Vector3.ZERO, 0.8, targets, radii), -1)
	# Yarıçap menzile eklenir.
	assert_eq(CombatRules.nearest_in_range(Vector3.ZERO, 1.0, [Vector3(0, 0, 1.4)] as Array[Vector3], [0.5] as Array[float]), 0)
