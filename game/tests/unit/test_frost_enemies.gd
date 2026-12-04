extends GutTest
## Bölüm 3 (Donmuş Geçit) düşmanlarının kuralları.


func test_frost_giant_quake_is_around_itself() -> void:
	var stats := EnemyStats.yeti_quake()
	var me := Vector3(-1.0, 0.0, 3.0)
	var result := EnemyBrain.step(EnemyBrain.State.CHASE, 0, me, Vector3(0.0, 0.0, 1.0), true,
		me + Vector3(0.0, 0.0, 2.0), 1.0 / 30.0, stats, Vector3.ZERO)
	assert_eq(result["state"], EnemyBrain.State.WINDUP)
	assert_almost_eq((result["aim"] as Vector3).distance_to(me), 0.0, 0.001, "sarsıntı kendi çevresinde")
	assert_false(stats.self_destruct, "boss sarsıntıdan sonra yaşar")
	assert_gt(stats.strike_range, stats.attack_range, "yakındaki oyuncu dairenin dışına kaçmalı")


func test_frost_giant_rock_aims_at_the_player() -> void:
	var stats := EnemyStats.yeti_rock()
	assert_eq(stats.shape, EnemyStats.Shape.CIRCLE)
	assert_false(stats.centered)
	assert_gt(stats.attack_range, EnemyStats.yeti_quake().attack_range)


func test_frost_giant_summons_skeletons_even_when_enraged() -> void:
	var summon := EnemyStats.yeti_summon()
	assert_eq(summon.shape, EnemyStats.Shape.SUMMON)
	assert_eq(summon.damage, 0)
	assert_eq(summon.summon_kind, "skeleton")
	assert_eq(EnemyStats.enraged(summon).summon_kind, "skeleton", "öfkede de kemik çağırır")
	assert_true(HuntChapters.KINDS.has(summon.summon_kind), "çağırılan tür havuzda var")


func test_frost_enemies_resist_frost_and_melt_in_fire() -> void:
	for stats in [EnemyStats.ghost(), EnemyStats.yeti_quake()]:
		assert_lt(stats.element_multiplier(Element.Kind.FROST), 1.0)
		assert_gt(stats.element_multiplier(Element.Kind.FIRE), 1.0)
	assert_gt(EnemyStats.skeleton().element_multiplier(Element.Kind.PHYSICAL), 1.0, "kemik kılıçla kırılır")
