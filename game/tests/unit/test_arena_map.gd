extends GutTest

const ROCK: Array[Dictionary] = [{"kind": ArenaMap.Kind.ROCK, "x": 0.0, "z": 0.0, "radius": 1.0, "turn": 0.0}]


func test_point_outside_obstacles_is_unchanged() -> void:
	assert_eq(ArenaMap.resolve(Vector3(3, 0, 0), 0.4, ROCK), Vector3(3, 0, 0))


func test_point_inside_obstacle_is_pushed_to_its_edge() -> void:
	var p := ArenaMap.resolve(Vector3(0.5, 0, 0), 0.4, ROCK)
	assert_almost_eq(p.x, 1.4, 0.0001)
	assert_almost_eq(p.z, 0.0, 0.0001)


func test_center_is_pushed_out_deterministically() -> void:
	var a := ArenaMap.resolve(Vector3.ZERO, 0.4, ROCK)
	var b := ArenaMap.resolve(Vector3.ZERO, 0.4, ROCK)
	assert_eq(a, b)
	assert_false(ArenaMap.is_blocked(a, 0.4, ROCK))


func test_result_stays_inside_arena() -> void:
	var p := ArenaMap.resolve(Vector3(99, 3, -99), 0.4, ROCK)
	assert_eq(p, Vector3(Balance.ARENA_HALF_EXTENT, 0, -Balance.ARENA_HALF_EXTENT))


func test_player_cannot_walk_through_an_obstacle() -> void:
	var rock: Dictionary = ArenaMap.OBSTACLES[0]
	var center := Vector3(rock["x"], 0, rock["z"])
	var p := center + Vector3(-4, 0, 0.05)
	for i in 120:
		p = MovementRules.step(p, Vector2(1, 0), Balance.PLAYER_SPEED, 1.0 / 30.0, Balance.ARENA_HALF_EXTENT)
		assert_false(ArenaMap.is_blocked(p, Balance.PLAYER_RADIUS - 0.01), "engelin içine girmemeli")
	# Kayarak çevresinden dolanır ve öbür tarafa geçer.
	assert_gt(p.x, center.x + (rock["radius"] as float))


func test_steer_keeps_direction_when_path_is_clear() -> void:
	var d := ArenaMap.steer(Vector3(-5, 0, 3), Vector3(1, 0, 0), 0.5, ROCK)
	assert_almost_eq(d.x, 1.0, 0.0001)


func test_steer_bends_around_obstacle_ahead() -> void:
	var d := ArenaMap.steer(Vector3(-2, 0, 0.3), Vector3(1, 0, 0), 0.5, ROCK)
	assert_gt(d.z, 0.1, "merkez sağdaysa soldan (kendi tarafından) dolanır")
	var head_on := ArenaMap.steer(Vector3(-2, 0, 0), Vector3(1, 0, 0), 0.5, ROCK)
	assert_gt(absf(head_on.z), 0.1, "tam karşıdan gelirken de bir yan seçer")


func test_obstacles_do_not_overlap_spawn_points() -> void:
	for slot in Session.MAX_PLAYERS:
		assert_false(ArenaMap.is_blocked(PlayerRoster.spawn_position(slot), Balance.PLAYER_RADIUS + 0.5))
	for count in range(1, 7):
		for i in count:
			assert_false(ArenaMap.is_blocked(HuntDirector.spawn_point(i, count, 8.0), Balance.CHASER_RADIUS))
			assert_false(ArenaMap.is_blocked(HuntDirector.spawn_point(i, count, 11.0), Balance.SPITTER_RADIUS))
	assert_false(ArenaMap.is_blocked(HuntDirector.spawn_point(0, 1, 10.0), Balance.BOSS_RADIUS))


func test_obstacles_are_inside_arena() -> void:
	for obstacle in ArenaMap.OBSTACLES:
		assert_lt(absf(obstacle["x"]) + (obstacle["radius"] as float), Balance.ARENA_HALF_EXTENT + 0.01)
		assert_lt(absf(obstacle["z"]) + (obstacle["radius"] as float), Balance.ARENA_HALF_EXTENT + 0.01)


func test_duel_layout_is_point_symmetric() -> void:
	for obstacle in ArenaMap.DUEL_OBSTACLES:
		var x: float = obstacle["x"]
		var z: float = obstacle["z"]
		var twin := ArenaMap.DUEL_OBSTACLES.filter(func(o: Dictionary) -> bool:
			return is_equal_approx(o["x"], -x) and is_equal_approx(o["z"], -z) \
				and is_equal_approx(o["radius"], obstacle["radius"]))
		assert_eq(twin.size(), 1, "(%s, %s) için karşı tarafta aynı siper olmalı" % [x, z])


func test_duel_spawns_are_clear_and_switch_restores_hunt_map() -> void:
	ArenaMap.use_duel(true)
	assert_true(ArenaMap.is_duel())
	for team in 2:
		for index in 2:
			var point := DuelRules.spawn_point(team, index)
			assert_false(ArenaMap.is_blocked(point, Balance.PLAYER_RADIUS + 0.5), "doğuş noktası açık")
	var revision := ArenaMap.revision
	assert_false(ArenaMap.use_duel(true), "aynı yerleşim yeniden kurulmaz")
	assert_true(ArenaMap.use_duel(false))
	assert_gt(ArenaMap.revision, revision)
	assert_false(ArenaMap.is_duel())
	assert_eq(ArenaMap.current, ArenaMap.OBSTACLES)


func test_each_chapter_has_its_own_map() -> void:
	ArenaMap.use_duel(false)
	ArenaMap.use_hunt_layout("marsh")
	assert_eq(ArenaMap.current, ArenaMap.MARSH_OBSTACLES)
	assert_eq(ArenaMap.LAYOUTS[HuntChapters.map_name(1)], ArenaMap.MARSH_OBSTACLES, "bölüm 2 bataklıkta")
	assert_eq(ArenaMap.LAYOUTS[HuntChapters.map_name(0)], ArenaMap.OBSTACLES, "bölüm 1 ormanda")
	assert_eq(ArenaMap.LAYOUTS[HuntChapters.map_name(2)], ArenaMap.FROST_OBSTACLES, "bölüm 3 karda")
	# Düello kendi yerleşimini kullanır; bitince bölümün haritasına döner.
	ArenaMap.use_duel(true)
	assert_false(ArenaMap.use_hunt_layout("forest"), "düelloda harita değişmez")
	ArenaMap.use_hunt_layout("marsh")
	ArenaMap.use_duel(false)
	assert_eq(ArenaMap.current, ArenaMap.MARSH_OBSTACLES)
	assert_true(ArenaMap.use_hunt_layout("bilinmeyen"))
	assert_eq(ArenaMap.current, ArenaMap.OBSTACLES, "bilinmeyen ad ormana döner")


func test_every_map_keeps_spawn_areas_clear() -> void:
	for layout_name: String in ArenaMap.LAYOUTS:
		var layout: Array[Dictionary] = ArenaMap.LAYOUTS[layout_name]
		var rects := ArenaMap.blocks_of(layout_name)
		for slot in Session.MAX_PLAYERS:
			var point := PlayerRoster.spawn_position(slot)
			assert_false(ArenaMap.is_blocked(point, Balance.PLAYER_RADIUS + 0.3, layout, rects),
				"%s: oyuncu doğuşu açık: %s" % [layout_name, point])


## Her bölümün her dalgası, kendi yerinin (at) çevresinde açık noktalarda doğar:
## ne engele ne lava denk gelir ve haritanın içinde kalır.
func test_every_wave_spawns_clear_of_obstacles_and_lava() -> void:
	for chapter in HuntChapters.count():
		var map := HuntChapters.map_name(chapter)
		var layout: Array[Dictionary] = ArenaMap.LAYOUTS[map]
		var rects := ArenaMap.blocks_of(map)
		var area := ArenaMap.bounds_of(map)
		for wave in HuntChapters.waves(chapter).size():
			for kind: String in HuntChapters.SPAWN_DISTANCE:
				if HuntChapters.wave_amount(chapter, wave, kind) <= 0:
					continue
				var distance: float = HuntChapters.SPAWN_DISTANCE[kind]
				var radius := 1.3 if kind == "boss" else 0.5
				# Boss tektir ve yayın ortasında doğar; diğerleri yayın boyunca.
				var n := 1 if kind == "boss" else 3
				for i in n:
					var point := HuntChapters.wave_point(chapter, wave, i, n, distance)
					assert_false(ArenaMap.is_blocked(point, radius, layout, rects),
						"%s dalga %d: %s doğuşu açık: %s" % [map, wave + 1, kind, point])
					assert_true(area.grow(-radius).has_point(Vector2(point.x, point.z)),
						"%s dalga %d: %s doğuşu harita içinde: %s" % [map, wave + 1, kind, point])


## Krater çukurunun batı yüzüne dayanmış bot, doğudaki dalga noktasına ileri
## geri salınmadan köşeden dolanarak varır (CI'da bölüm 7'yi kilitliyordu).
func test_bot_walks_around_the_crater_pit() -> void:
	ArenaMap.use_hunt_layout("crater")
	var target := Vector3(8.0, 0.0, -12.0)
	var p := Vector3(-5.75, 0.0, -12.19)
	var ticks := 0
	while ticks < 300 and p.distance_to(target) > 1.0:
		var d := ArenaMap.steer(p, target - p, Balance.PLAYER_RADIUS)
		p = ArenaMap.resolve(p + d * Balance.PLAYER_SPEED / 30.0, Balance.PLAYER_RADIUS)
		ticks += 1
	ArenaMap.use_hunt_layout("forest")
	assert_lt(p.distance_to(target), 1.0, "çukurun öbür yanına vardı (%s)" % p)
