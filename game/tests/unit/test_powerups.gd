extends GutTest
## Geçici güçlendirmeler ve bölüm zorluğu.


func test_no_buff_changes_nothing() -> void:
	var buffs := PowerupRules.empty()
	assert_eq(PowerupRules.damage_scale(buffs, 10), 1.0)
	assert_eq(PowerupRules.taken_scale(buffs, 10), 1.0)
	assert_eq(PowerupRules.speed_scale(buffs, 10), 1.0)
	assert_eq(PowerupRules.body_scale(buffs, 10), 1.0)


func test_rage_raises_damage_until_it_ends() -> void:
	var buffs := PowerupRules.granted(PowerupRules.empty(), PowerupRules.Kind.RAGE, 100)
	assert_almost_eq(PowerupRules.damage_scale(buffs, 101), 1.5, 0.001)
	var end := 100 + PowerupRules.DURATION_TICKS[PowerupRules.Kind.RAGE]
	assert_eq(PowerupRules.damage_scale(buffs, end), 1.0, "süre doldu")


func test_shield_and_giant_stack_on_defense() -> void:
	var buffs := PowerupRules.granted(PowerupRules.empty(), PowerupRules.Kind.SHIELD, 0)
	buffs = PowerupRules.granted(buffs, PowerupRules.Kind.GIANT, 0)
	assert_almost_eq(PowerupRules.taken_scale(buffs, 1), 0.6 * 0.75, 0.001)
	assert_almost_eq(PowerupRules.damage_scale(buffs, 1), 1.25, 0.001, "dev hasarı da artırır")
	assert_eq(PowerupRules.body_scale(buffs, 1), PowerupRules.GIANT_SCALE)


func test_taking_same_buff_again_restarts_timer() -> void:
	var buffs := PowerupRules.granted(PowerupRules.empty(), PowerupRules.Kind.WIND, 0)
	buffs = PowerupRules.granted(buffs, PowerupRules.Kind.WIND, 200)
	assert_eq(PowerupRules.remaining(buffs, PowerupRules.Kind.WIND, 200),
		PowerupRules.DURATION_TICKS[PowerupRules.Kind.WIND], "üst üste eklenmez, yenilenir")
	assert_gt(PowerupRules.speed_scale(buffs, 201), 1.0)


func test_touching_a_pickup() -> void:
	var list := PackedVector4Array([Vector4(5.0, 1.0, 5.0, 300.0), Vector4(0.0, 2.0, 0.0, 300.0)])
	assert_eq(PowerupRules.touched(list, Vector3(0.5, 0.0, 0.3), 10), 1)
	assert_eq(PowerupRules.touched(list, Vector3(9.0, 0.0, 9.0), 10), -1)
	assert_eq(PowerupRules.touched(list, Vector3(5.0, 0.0, 5.0), 300), -1, "süresi dolan alınmaz")


func test_wave_and_drop_kinds_cycle_through_all() -> void:
	var seen := {}
	for wave in 4:
		seen[PowerupRules.wave_kind(0, wave)] = true
	assert_eq(seen.size(), PowerupRules.count())
	seen.clear()
	for serial in 4:
		seen[PowerupRules.drop_kind(serial)] = true
	assert_eq(seen.size(), PowerupRules.count())


func test_chapters_get_harder() -> void:
	var last := 0.0
	for i in HuntChapters.count():
		var d := HuntChapters.difficulty(i)
		assert_gt(d, last, "bölüm %d öncekinden zor" % (i + 1))
		last = d
	assert_eq(HuntChapters.difficulty(0), 1.0, "ilk bölüm temel değerler")


func test_replay_gives_reduced_rewards() -> void:
	assert_true(LootRules.is_replay(0, 1), "temizlenmiş bölüm tekrar sayılır")
	assert_false(LootRules.is_replay(1, 1), "sıradaki yeni bölüm tekrar değil")
	var loot := LootRules.replay({"gold": 100, "materials": {"diken_lifi": 2}, "boss_chest": true, "reduced": false})
	assert_eq(loot["gold"], roundi(100.0 * LootRules.REPLAY_SCALE))
	assert_true((loot["materials"] as Dictionary).is_empty(), "tekrarda malzeme yok")
	assert_false(loot["boss_chest"], "tekrarda boss sandığı yok")
	assert_eq(LootRules.replay_xp(40), roundi(40.0 * LootRules.REPLAY_SCALE))


func test_buff_is_not_active_before_it_was_granted() -> void:
	var buffs := PowerupRules.granted(PowerupRules.empty(), PowerupRules.Kind.WIND, 1000)
	assert_false(PowerupRules.is_active(buffs, PowerupRules.Kind.WIND, 999), "alınmadan önceki tick'te yok")
	assert_false(PowerupRules.is_active(buffs, PowerupRules.Kind.WIND, 1000), "alındığı tick'te henüz yok")
	assert_true(PowerupRules.is_active(buffs, PowerupRules.Kind.WIND, 1001))
	assert_eq(PowerupRules.speed_scale(buffs, 990), 1.0, "geçmiş tick yeniden hesaplanınca hız eklenmez")


func test_regrant_keeps_the_buff_active_in_between() -> void:
	var buffs := PowerupRules.granted(PowerupRules.empty(), PowerupRules.Kind.WIND, 1000)
	buffs = PowerupRules.granted(buffs, PowerupRules.Kind.WIND, 1100)
	assert_true(PowerupRules.is_active(buffs, PowerupRules.Kind.WIND, 1050), "yeniden alınınca aradaki tick'ler de etkin")
	assert_eq(PowerupRules.remaining(buffs, PowerupRules.Kind.WIND, 1100), PowerupRules.DURATION_TICKS[PowerupRules.Kind.WIND])
