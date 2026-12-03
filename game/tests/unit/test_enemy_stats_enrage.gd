extends GutTest
## Boss öfkesi (ikinci aşama).


func test_enrage_threshold() -> void:
	assert_false(EnemyStats.is_enraged(450, 450))
	assert_false(EnemyStats.is_enraged(226, 450))
	assert_true(EnemyStats.is_enraged(225, 450), "yarısında öfkelenir")
	assert_true(EnemyStats.is_enraged(1, 450))
	assert_false(EnemyStats.is_enraged(0, 450), "ölü boss öfkeli sayılmaz")


func test_enraged_attack_is_faster_and_harder() -> void:
	for base in [EnemyStats.boss_slam(), EnemyStats.boss_burst()]:
		var angry := EnemyStats.enraged(base)
		assert_lt(angry.windup_ticks, base.windup_ticks)
		assert_lt(angry.recover_ticks, base.recover_ticks)
		assert_gt(angry.speed, base.speed)
		assert_gt(angry.damage, base.damage)
		assert_eq(angry.shape, base.shape)
		assert_eq(angry.strike_range, base.strike_range, "uyarı alanı aynı boyda kalır")
		assert_eq(angry.max_health, base.max_health)


func test_enraged_copy_leaves_source_untouched() -> void:
	var base := EnemyStats.boss_slam()
	var windup := base.windup_ticks
	EnemyStats.enraged(base).element_multipliers[Element.Kind.FIRE] = 9.0
	assert_eq(base.windup_ticks, windup)
	assert_eq(base.element_multipliers[Element.Kind.FIRE], 1.5)


func test_elite_is_bigger_and_harder() -> void:
	var base := EnemyStats.chaser()
	var elite := EnemyStats.elite(base)
	assert_gt(elite.radius, base.radius)
	assert_gt(elite.damage, base.damage)
	assert_gt(elite.speed, base.speed)
	assert_eq(elite.windup_ticks, base.windup_ticks, "elit hazırlık süresi aynı: okunabilir kalır")
	assert_eq(elite.strike_range, base.strike_range)


func test_late_waves_have_elites() -> void:
	var total := 0
	for wave: Array in Balance.HUNT_WAVES:
		assert_eq(wave.size(), 4, "dalga: kovalayan, tüküren, boss, elit")
		assert_true((wave[3] as int) <= (wave[0] as int) + (wave[1] as int), "elit sayısı sıradan düşmanı aşmaz")
		total += wave[3] as int
	assert_gt(total, 0)
	assert_eq(Balance.HUNT_WAVES[0][3], 0, "ilk dalga elitsiz")
