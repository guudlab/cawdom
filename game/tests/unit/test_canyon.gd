extends GutTest
## Bölüm 4 (Kor Kanyonu): büyük harita, lav, dalga kapıları ve yeni düşmanlar.

const CANYON := 3


func after_each() -> void:
	ArenaMap.use_hunt_layout("forest")


func test_chapter_four_is_the_canyon() -> void:
	assert_eq(HuntChapters.map_name(CANYON), "canyon")
	assert_eq(HuntChapters.boss_kind(CANYON), "ash_dragon")
	assert_true(ArenaMap.LAYOUTS.has("canyon"))


func test_canyon_is_long_and_others_keep_square_arena() -> void:
	var canyon := ArenaMap.bounds_of("canyon")
	assert_gt(canyon.size.y, ArenaMap.DEFAULT_BOUNDS.size.y * 2.0, "kanyon uzun bir yol")
	assert_eq(ArenaMap.bounds_of("forest"), ArenaMap.DEFAULT_BOUNDS)
	assert_eq(ArenaMap.bounds_of("marsh"), ArenaMap.DEFAULT_BOUNDS)
	assert_true(ArenaMap.blocks_of("forest").is_empty(), "ormanda lav yok")


func test_switching_layout_switches_bounds_and_lava() -> void:
	ArenaMap.use_hunt_layout("canyon")
	assert_eq(ArenaMap.bounds, ArenaMap.bounds_of("canyon"))
	assert_false(ArenaMap.blocks.is_empty())
	ArenaMap.use_hunt_layout("forest")
	assert_eq(ArenaMap.bounds, ArenaMap.DEFAULT_BOUNDS)
	assert_true(ArenaMap.blocks.is_empty())


func test_nobody_can_stand_in_lava() -> void:
	ArenaMap.use_hunt_layout("canyon")
	for rect: Rect2 in ArenaMap.blocks:
		var center := Vector3(rect.get_center().x, 0.0, rect.get_center().y)
		var p := ArenaMap.resolve(center, Balance.PLAYER_RADIUS)
		assert_false(rect.grow(Balance.PLAYER_RADIUS - 0.01).has_point(Vector2(p.x, p.z)),
			"lavdan dışarı itilir: %s -> %s" % [center, p])


func test_far_end_of_canyon_is_reachable_but_clamped() -> void:
	ArenaMap.use_hunt_layout("canyon")
	var deep := ArenaMap.resolve(Vector3(0.0, 0.0, -50.0), Balance.PLAYER_RADIUS)
	assert_almost_eq(deep.z, -50.0, 0.001, "boss platformu haritanın içinde")
	var beyond := ArenaMap.resolve(Vector3(30.0, 0.0, -100.0), Balance.PLAYER_RADIUS)
	var area := ArenaMap.bounds
	assert_true(area.has_point(Vector2(beyond.x, beyond.z)) or is_equal_approx(beyond.x, area.end.x))


func test_bridges_cross_every_lava_river() -> void:
	# Her nehrin üstünde, köprüden yürüyerek karşıya geçilebilen en az bir x vardır.
	ArenaMap.use_hunt_layout("canyon")
	for river_z: float in [-18.0, -40.0]:
		var crossings := 0
		for x10 in range(-100, 101, 5):
			var x := x10 / 10.0
			if not ArenaMap.is_blocked(Vector3(x, 0.0, river_z), Balance.PLAYER_RADIUS):
				crossings += 1
		assert_gt(crossings, 0, "z=%s nehrinde köprü var" % river_z)


func test_steer_leads_along_the_bank_to_a_bridge() -> void:
	ArenaMap.use_hunt_layout("canyon")
	# Birinci nehrin hemen önünde, köprülerin arasında, düz ileri (−z) yürüyen.
	var from := Vector3(0.5, 0.0, -14.8)
	var dir := ArenaMap.steer(from, Vector3(0.0, 0.0, -1.0), 0.5)
	assert_gt(absf(dir.x), 0.5, "lavın önünde yana döner")
	# Köprünün tam önündeyse yön bozulmaz.
	var on_bridge := ArenaMap.steer(Vector3(-5.0, 0.0, -14.8), Vector3(0.0, 0.0, -1.0), 0.5)
	assert_lt(on_bridge.z, -0.9, "köprüden düz geçer")


func test_gated_waves_wait_until_someone_walks_there() -> void:
	var gated := -1
	for wave in HuntChapters.wave_count(CANYON):
		if HuntChapters.wave_gate(CANYON, wave) > 0.0:
			gated = wave
			break
	assert_gt(gated, 0, "kanyonda kapılı dalga var")
	var anchor := HuntChapters.wave_anchor(CANYON, gated)
	var far: Array[Vector3] = [Vector3.ZERO]
	var near: Array[Vector3] = [Vector3.ZERO, anchor + Vector3(1.0, 0.0, 0.0)]
	assert_false(HuntChapters.gate_reached(CANYON, gated, far))
	assert_true(HuntChapters.gate_reached(CANYON, gated, near))
	assert_true(HuntChapters.gate_reached(0, 1, far), "kapısız dalga hep açık")


func test_hunt_rules_hold_the_wave_while_gate_is_closed() -> void:
	var due := Balance.HUNT_WAVE_DELAY_TICKS - 1
	var closed := HuntRules.step(HuntRules.Phase.INTERMISSION, 1, due, 2, 2, 0, 4, true, 0, false)
	assert_eq(closed["phase"], HuntRules.Phase.INTERMISSION)
	assert_false(closed["spawn_wave"])
	var open := HuntRules.step(HuntRules.Phase.INTERMISSION, 1, due + 200, 2, 2, 0, 4, true, 0, true)
	assert_eq(open["phase"], HuntRules.Phase.FIGHT)
	assert_true(open["spawn_wave"])


func test_imp_dashes_and_skull_lobs_fire() -> void:
	assert_eq(EnemyStats.imp().shape, EnemyStats.Shape.LINE)
	var skull := EnemyStats.flame_skull()
	assert_eq(skull.shape, EnemyStats.Shape.CIRCLE)
	assert_false(skull.centered)
	assert_gt(skull.attack_range, EnemyStats.imp().attack_range, "kafatası uzaktan atar")
	for kind in ["imp", "flame_skull"]:
		assert_true(HuntChapters.KINDS.has(kind))
		assert_true(HuntChapters.SPAWN_DISTANCE.has(kind))


func test_dragon_breathes_lobs_lava_and_calls_imps() -> void:
	assert_eq(EnemyStats.dragon_breath().shape, EnemyStats.Shape.ARC)
	assert_eq(EnemyStats.dragon_lava().shape, EnemyStats.Shape.CIRCLE)
	var summon := EnemyStats.dragon_summon()
	assert_eq(summon.shape, EnemyStats.Shape.SUMMON)
	assert_eq(summon.summon_kind, "imp")
	assert_eq(EnemyStats.enraged(summon).summon_kind, "imp")
