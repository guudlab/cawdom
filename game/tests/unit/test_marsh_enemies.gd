extends GutTest
## Bölüm 2 düşmanlarının kuralları: yarasanın dalış şeridi, balçığın kendi
## çevresinde patlaması ve bossun çağırma saldırısının hasar vermemesi.


func test_strip_covers_only_the_lane() -> void:
	var origin := Vector3.ZERO
	var facing := Vector3(0.0, 0.0, -1.0)
	assert_true(CombatRules.in_strip(origin, facing, 6.0, 0.65, Vector3(0.0, 0.0, -3.0), 0.4))
	assert_true(CombatRules.in_strip(origin, facing, 6.0, 0.65, Vector3(0.9, 0.0, -3.0), 0.4), "yarıçap eklenir")
	assert_false(CombatRules.in_strip(origin, facing, 6.0, 0.65, Vector3(1.5, 0.0, -3.0), 0.4), "yana kaçan kurtulur")
	assert_false(CombatRules.in_strip(origin, facing, 6.0, 0.65, Vector3(0.0, 0.0, 2.0), 0.4), "arkası güvenli")
	assert_false(CombatRules.in_strip(origin, facing, 6.0, 0.65, Vector3(0.0, 0.0, -7.0), 0.4), "uçtan ötesi güvenli")


func test_bat_dashes_to_the_end_of_its_lane() -> void:
	var stats := EnemyStats.bat()
	var end := EnemyBrain.dash_end(Vector3.ZERO, Vector3(1.0, 0.0, 0.0), stats)
	assert_almost_eq(end.x, stats.strike_range, 0.01)
	assert_eq(stats.shape, EnemyStats.Shape.LINE)
	assert_true(stats.dash)


func test_bat_strike_reports_dash_point() -> void:
	var stats := EnemyStats.bat()
	var result := EnemyBrain.step(EnemyBrain.State.WINDUP, stats.windup_ticks - 1, Vector3.ZERO,
		Vector3(1.0, 0.0, 0.0), true, Vector3(3.0, 0.0, 0.0), 1.0 / 30.0, stats, Vector3.ZERO)
	assert_true(result["strike"])
	assert_almost_eq((result["dash_to"] as Vector3).x, stats.strike_range, 0.01)


func test_slime_aims_at_itself_and_blows_up() -> void:
	var stats := EnemyStats.slime()
	var me := Vector3(2.0, 0.0, 2.0)
	var result := EnemyBrain.step(EnemyBrain.State.CHASE, 0, me, Vector3(0.0, 0.0, 1.0), true,
		me + Vector3(0.0, 0.0, 1.0), 1.0 / 30.0, stats, Vector3.ZERO)
	assert_eq(result["state"], EnemyBrain.State.WINDUP)
	assert_almost_eq((result["aim"] as Vector3).distance_to(me), 0.0, 0.001, "patlama kendi çevresinde")
	assert_true(stats.self_destruct)


func test_fog_boss_summon_deals_no_damage() -> void:
	var summon := EnemyStats.fog_summon()
	assert_eq(summon.shape, EnemyStats.Shape.SUMMON)
	assert_eq(summon.damage, 0)
	assert_gt(summon.summon_count, 0)
	assert_eq(EnemyStats.enraged(summon).summon_count, summon.summon_count, "öfkede de çağırır")


func test_fog_boss_summons_slimes() -> void:
	assert_eq(EnemyStats.fog_summon().summon_kind, "slime")
