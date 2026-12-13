extends GutTest
## Bölüm kuralları (ChapterRules): pilot bölümlerin hedefleri ve sayıları.

const GROVE := 5


func after_each() -> void:
	ArenaMap.use_hunt_layout("forest")


func test_chapters_without_rule_play_as_before() -> void:
	assert_eq(ChapterRules.type_of(0), ChapterRules.NONE, "Bölüm 1'de kural yok")
	assert_eq(ChapterRules.nest_count(0), 0)
	for wave in HuntChapters.wave_count(0):
		assert_eq(ChapterRules.wave_nest(0, wave), -1)


func test_grove_breaks_three_nests_then_boss() -> void:
	assert_eq(ChapterRules.type_of(GROVE), ChapterRules.NESTS)
	assert_eq(ChapterRules.nest_count(GROVE), 3, "üç yuva")
	var seen: Array[int] = []
	for wave in HuntChapters.wave_count(GROVE):
		var nest := ChapterRules.wave_nest(GROVE, wave)
		if HuntChapters.is_boss_wave(GROVE, wave):
			assert_eq(nest, -1, "boss dalgasında yuva yok")
		else:
			assert_gt(nest, -1, "dalga %d bir yuvanın" % wave)
			seen.append(nest)
	seen.sort()
	assert_eq(seen, [0, 1, 2], "her yuva bir dalgada uyanır")


func test_nest_waves_have_no_plain_enemies() -> void:
	# Yuva dalgasının canavarlarını yuva doğurur.
	for wave in HuntChapters.wave_count(GROVE):
		if ChapterRules.wave_nest(GROVE, wave) < 0:
			continue
		for kind: String in HuntChapters.KINDS:
			assert_eq(HuntChapters.wave_amount(GROVE, wave, kind), 0, "%d. dalgada %s" % [wave, kind])


func test_nests_stand_on_open_ground_inside_their_room() -> void:
	ArenaMap.use_hunt_layout("grove")
	var area := ArenaMap.bounds_of("grove")
	var points := ChapterRules.nest_points(GROVE)
	for i in points.size():
		var p := points[i]
		assert_false(ArenaMap.is_blocked(p, 1.1), "yuva %d engelde değil" % i)
		assert_true(area.has_point(Vector2(p.x, p.z)), "yuva %d haritada" % i)
		# Dalganın kapısından görülecek kadar yakın.
		var wave := -1
		for w in HuntChapters.wave_count(GROVE):
			if ChapterRules.wave_nest(GROVE, w) == i:
				wave = w
		var anchor := HuntChapters.wave_anchor(GROVE, wave)
		assert_lt(Vector2(p.x - anchor.x, p.z - anchor.z).length(), HuntChapters.wave_gate(GROVE, wave) + 2.0)


func test_nest_spawns_respect_the_living_cap() -> void:
	var cap := ChapterRules.max_alive(GROVE, 1)
	assert_eq(ChapterRules.spawn_now(GROVE, 1, 0), ChapterRules.spawn_count(GROVE, 1))
	assert_eq(ChapterRules.spawn_now(GROVE, 1, cap - 1), 1, "sınıra kadar")
	assert_eq(ChapterRules.spawn_now(GROVE, 1, cap), 0, "sınırda doğurmaz")
	assert_gt(ChapterRules.max_alive(GROVE, 3), cap, "ek oyuncuyla sınır artar")
	assert_gt(ChapterRules.spawn_count(GROVE, 3), ChapterRules.spawn_count(GROVE, 1))


func test_nest_kinds_have_pools() -> void:
	var kinds := ChapterRules.spawn_kinds(GROVE)
	assert_false(kinds.is_empty())
	for kind in kinds:
		assert_has(HuntChapters.KINDS, kind)


func test_nest_health_grows_with_players() -> void:
	var base := ChapterRules.nest_health(GROVE)
	assert_eq(ChapterRules.scaled_health(base, 1), roundi(base))
	assert_gt(ChapterRules.scaled_health(base, 3), ChapterRules.scaled_health(base, 2))


func test_spawn_ring_points_sit_at_the_given_distance() -> void:
	var center := Vector3(3.0, 0.0, -2.0)
	for i in 4:
		var p := ChapterRules.nest_spawn_point(center, i, 4, 2.5)
		assert_almost_eq(p.distance_to(center), 2.5, 0.001)
