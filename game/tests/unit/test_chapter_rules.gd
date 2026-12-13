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


# --- Savun (Bölüm 5) ---

const DESERT := 4


func test_desert_defends_the_oasis_totem() -> void:
	assert_eq(ChapterRules.type_of(DESERT), ChapterRules.DEFEND)
	var totem := ChapterRules.totem_point(DESERT)
	var zones := ArenaMap.heal_zones("desert")
	assert_true(ArenaMap.in_zone(totem, zones), "totem vahada")
	ArenaMap.use_hunt_layout("desert")
	assert_false(ArenaMap.is_blocked(totem, ChapterRules.totem_radius(DESERT)), "totemin yeri açık")


func test_half_of_the_wave_walks_to_the_totem() -> void:
	var walkers := 0
	for i in 6:
		if ChapterRules.walks_to_totem(DESERT, i, 6):
			walkers += 1
	assert_eq(walkers, 3, "altı düşmanın yarısı")
	assert_false(ChapterRules.walks_to_totem(0, 1, 6), "kuralsız bölümde kimse")


func test_walkers_stop_at_the_totem_edge() -> void:
	var center := Vector3(11.0, 0.0, 11.0)
	var edge := ChapterRules.totem_edge(center, 0.9, Vector3(20.0, 0.0, 11.0))
	assert_almost_eq(edge.distance_to(center), 0.9, 0.001)
	assert_gt(edge.x, center.x, "düşmana bakan yanda")


func test_strike_reaches_the_totem_only_when_close() -> void:
	var center := Vector3(11.0, 0.0, 11.0)
	assert_true(ChapterRules.strike_reaches_totem(center, 0.9, Vector3(13.0, 0.0, 11.0), 1.8))
	assert_false(ChapterRules.strike_reaches_totem(center, 0.9, Vector3(18.0, 0.0, 11.0), 1.8))


func test_totem_damage_scales_with_chapter_and_tier() -> void:
	var normal := ChapterRules.totem_damage(DESERT, 16, 1.0)
	var expected := roundi(16.0 * HuntChapters.damage_difficulty(DESERT) * ChapterRules.number(DESERT, "damage_scale", 1.0))
	assert_eq(normal, expected, "vuruş x bölüm zorluğu x totem çarpanı")
	assert_gt(ChapterRules.totem_damage(DESERT, 16, 1.5), normal, "kademe artırır")


# --- Fener yak (Bölüm 2) ---

const MARSH := 1


func test_marsh_has_four_lanterns_on_open_ground() -> void:
	assert_eq(ChapterRules.type_of(MARSH), ChapterRules.LANTERNS)
	var points := ChapterRules.lantern_points(MARSH)
	assert_eq(points.size(), 4)
	ArenaMap.use_hunt_layout("marsh")
	for p in points:
		assert_false(ArenaMap.is_blocked(p, ChapterRules.light_radius(MARSH) * 0.5), "fener %s açıkta" % p)
		assert_eq(ArenaMap.resolve(p, Balance.PLAYER_RADIUS), p, "fenerin yanına yürünür")


func test_standing_by_a_lantern_lights_it_and_it_stays_lit() -> void:
	var value := 0.0
	var ticks := 0
	while value < 1.0 and ticks < 1000:
		value = ChapterRules.lantern_step(MARSH, value, true)
		ticks += 1
	assert_eq(ticks, ChapterRules.light_ticks(MARSH), "yakma süresi")
	assert_eq(ChapterRules.lantern_step(MARSH, 1.0, false), 1.0, "yanan fener sönmez")
	assert_eq(ChapterRules.lantern_step(MARSH, 0.4, false), 0.4, "uzaklaşınca ilerleme kalır")


func test_only_close_players_light_a_lantern() -> void:
	var lantern := Vector3(-8.0, 0.0, -8.0)
	assert_true(ChapterRules.near_lantern(MARSH, lantern, [Vector3(-7.0, 0.0, -8.0)] as Array[Vector3]))
	assert_false(ChapterRules.near_lantern(MARSH, lantern, [Vector3(-3.0, 0.0, -8.0)] as Array[Vector3]))


func test_boss_waits_for_every_lantern() -> void:
	var boss := HuntChapters.boss_waves(MARSH)[0]
	var some := PackedFloat32Array([1.0, 1.0, 0.5, 0.0])
	var all := PackedFloat32Array([1.0, 1.0, 1.0, 1.0])
	assert_true(ChapterRules.lantern_gate_open(MARSH, 0, some), "sıradan dalga beklemez")
	assert_false(ChapterRules.lantern_gate_open(MARSH, boss, some), "boss fenerleri bekler")
	assert_true(ChapterRules.lantern_gate_open(MARSH, boss, all))
	assert_eq(ChapterRules.lit_count(some), 2)
