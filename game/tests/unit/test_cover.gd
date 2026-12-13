extends GutTest
## Kapışma ve Düello siperi: görüş hattı, duvar parçası (kapsül) çarpışması,
## çalılıkta gizlenme ve haritanın adilliği.

## x = 0'da, z boyunca uzanan 2 m'lik bir duvar parçası (turn 90: eksen z).
const WALL: Array[Dictionary] = [
	{"kind": ArenaMap.Kind.COVER_WALL, "x": 0.0, "z": 0.0, "radius": 0.3, "half": 0.72, "turn": 90.0},
]
const PALM: Array[Dictionary] = [{"kind": ArenaMap.Kind.PALM, "x": 0.0, "z": 0.0, "radius": 0.4, "turn": 0.0}]
const ROCK: Array[Dictionary] = [{"kind": ArenaMap.Kind.ROCK, "x": 0.0, "z": 0.0, "radius": 1.0, "turn": 0.0}]


func after_each() -> void:
	ArenaMap.use_duel(false)


func test_wall_axis_follows_turn() -> void:
	var axis := ArenaMap.wall_axis(WALL[0])
	assert_almost_eq(axis.x, 0.0, 0.0001)
	assert_almost_eq(absf(axis.y), 1.0, 0.0001)


func test_shot_stops_at_wall_face() -> void:
	var d := ArenaMap.cover_distance(Vector3(-5, 0, 0), Vector3(1, 0, 0), 10.0, WALL)
	assert_almost_eq(d, 4.7, 0.001, "duvarın yüzünde (0.3 m kalınlık) kesilir")


func test_shot_past_wall_end_is_clear() -> void:
	var d := ArenaMap.cover_distance(Vector3(-5, 0, 1.5), Vector3(1, 0, 0), 10.0, WALL)
	assert_eq(d, 10.0, "duvarın ucunun ötesinden geçen atış kesilmez")


func test_shot_at_wall_end_cap_is_blocked() -> void:
	# Ucun yuvarlak kısmına (eksen 0.72'de biter, yarıçap 0.3) değen atış.
	var d := ArenaMap.cover_distance(Vector3(-5, 0, 0.9), Vector3(1, 0, 0), 10.0, WALL)
	assert_lt(d, 5.0)


func test_short_shot_before_wall_is_clear() -> void:
	assert_eq(ArenaMap.cover_distance(Vector3(-5, 0, 0), Vector3(1, 0, 0), 3.0, WALL), 3.0)


func test_shot_blocked_between_two_points() -> void:
	assert_true(ArenaMap.shot_blocked(Vector3(-4, 0, 0), Vector3(4, 0, 0), WALL))
	assert_false(ArenaMap.shot_blocked(Vector3(-4, 0, 3), Vector3(4, 0, 3), WALL))
	assert_false(ArenaMap.shot_blocked(Vector3(-4, 0, 0), Vector3(-1, 0, 0), WALL), "duvarın önündeki hedef açık")


func test_round_obstacle_blocks_and_palm_does_not() -> void:
	assert_true(ArenaMap.shot_blocked(Vector3(-4, 0, 0), Vector3(4, 0, 0), ROCK))
	assert_almost_eq(ArenaMap.cover_distance(Vector3(-4, 0, 0), Vector3(1, 0, 0), 9.0, ROCK), 3.0, 0.001)
	assert_false(ArenaMap.shot_blocked(Vector3(-4, 0, 0), Vector3(4, 0, 0), PALM), "palmiye gövdesi atışı kesmez")


func test_cover_is_off_in_hunt() -> void:
	ArenaMap.use_duel(false)
	assert_false(ArenaMap.cover_active())
	# Av haritasında listeyle sorulmazsa siper kuralı uygulanmaz.
	assert_eq(ArenaMap.cover_distance(Vector3(-30, 0, 0), Vector3(1, 0, 0), 60.0), 60.0)


func test_cover_is_on_in_showdown_and_duel() -> void:
	ArenaMap.use_duel(true, true)
	assert_true(ArenaMap.cover_active())
	# Merkezdeki heykel ortadan geçen atışı keser.
	assert_true(ArenaMap.shot_blocked(Vector3(-4, 0, 0), Vector3(4, 0, 0)))
	ArenaMap.use_duel(true)
	assert_true(ArenaMap.cover_active())
	assert_true(ArenaMap.shot_blocked(Vector3(-4, 0, 0), Vector3(4, 0, 0)), "düellodaki orta kaya")


func test_player_cannot_walk_through_wall_segment() -> void:
	var p := Vector3(-3, 0, 0.2)
	for i in 90:
		p = ArenaMap.resolve(p + Vector3(Balance.PLAYER_SPEED / 30.0, 0, 0), Balance.PLAYER_RADIUS, WALL)
		assert_false(ArenaMap.is_blocked(p, Balance.PLAYER_RADIUS - 0.01, WALL))
	assert_lt(p.x, 0.0, "duvarın içinden geçmez")
	assert_almost_eq(p.x, -0.3 - Balance.PLAYER_RADIUS, 0.01, "duvarın yüzünde durur, aradaki boşluk yok")


func test_walker_slides_around_wall_end() -> void:
	var p := Vector3(-3, 0, 0.6)
	var goal := Vector3(3, 0, 0.6)
	for i in 240:
		var dir := ArenaMap.steer(p, goal - p, Balance.PLAYER_RADIUS, WALL)
		p = ArenaMap.resolve(p + dir * Balance.PLAYER_SPEED / 30.0, Balance.PLAYER_RADIUS, WALL)
		if p.distance_to(goal) < 0.3:
			break
	assert_gt(p.x, 1.0, "duvarın ucundan dolanıp öbür tarafa geçer")


func test_bush_hides_until_close_or_attacking() -> void:
	var bushes: Array[Vector3] = [Vector3(0, 0, 2)]
	var inside := Vector3(0.5, 0, 0)
	assert_true(ArenaMap.hidden_in_bush(inside, Vector3(8, 0, 0), -1000, 100, bushes))
	assert_false(ArenaMap.hidden_in_bush(inside, Vector3(2.5, 0, 0), -1000, 100, bushes), "3 m içinde görünür")
	assert_false(ArenaMap.hidden_in_bush(inside, Vector3(8, 0, 0), 90, 100, bushes), "saldırınca 1 sn görünür")
	assert_true(ArenaMap.hidden_in_bush(inside, Vector3(8, 0, 0), 60, 100, bushes))
	assert_false(ArenaMap.hidden_in_bush(Vector3(5, 0, 0), Vector3(8, 0, 0), -1000, 100, bushes), "çalı dışında")


func test_bushes_only_in_showdown() -> void:
	ArenaMap.use_duel(true)
	assert_true(ArenaMap.bushes().is_empty())
	ArenaMap.use_duel(true, true)
	assert_eq(ArenaMap.bushes().size(), ArenaMap.SHOWDOWN_BUSHES.size())


func test_showdown_cover_is_fair() -> void:
	# Kapışma siperleri merkeze göre nokta simetrik: her siperin karşısında eşi var.
	var cover_kinds: Array[int] = [ArenaMap.Kind.COVER_WALL, ArenaMap.Kind.COVER_WALL_BROKEN,
		ArenaMap.Kind.COVER_WALL_CRACKED, ArenaMap.Kind.COVER_PILLAR, ArenaMap.Kind.COVER_BARRIER,
		ArenaMap.Kind.COVER_CRATES]
	for obstacle in ArenaMap.SHOWDOWN_OBSTACLES:
		if not cover_kinds.has(obstacle["kind"]):
			continue
		var x: float = obstacle["x"]
		var z: float = obstacle["z"]
		var twin := ArenaMap.SHOWDOWN_OBSTACLES.filter(func(o: Dictionary) -> bool:
			return absf(o["x"] + x) < 0.02 and absf(o["z"] + z) < 0.02 and o["kind"] == obstacle["kind"])
		assert_eq(twin.size(), 1, "(%s, %s) için karşıda aynı siper olmalı" % [x, z])
	for bush in ArenaMap.SHOWDOWN_BUSHES:
		assert_true(ArenaMap.SHOWDOWN_BUSHES.has(Vector3(-bush.x, -bush.y, bush.z)))


func test_showdown_walls_leave_passages() -> void:
	# Ayrı duvar parçaları arasında ya hiç boşluk yok (birleşik sıra) ya da en
	# az bir oyuncunun geçebileceği kadar (2.4 m önerisi; en az 1 m) boşluk var.
	var walls := ArenaMap.SHOWDOWN_OBSTACLES.filter(func(o: Dictionary) -> bool:
		return (o.get("half", 0.0) as float) > 0.0)
	assert_eq(walls.size(), 28)
	for a: Dictionary in walls:
		for b: Dictionary in walls:
			if a == b:
				continue
			var gap := _gap(a, b)
			assert_true(gap < 0.05 or gap > 1.0, "dar geçit: %s - %s (%.2f m)" % [a, b, gap])


func test_bushes_are_walkable_and_clear_of_walls() -> void:
	for bush in ArenaMap.SHOWDOWN_BUSHES:
		assert_false(ArenaMap.is_blocked(Vector3(bush.x, 0, bush.y), 0.6, ArenaMap.SHOWDOWN_OBSTACLES))


## İki duvar parçası arasındaki en kısa boşluk (eksenler arası uzaklıktan
## yarıçaplar düşülür; örnekleme yeterli).
func _gap(a: Dictionary, b: Dictionary) -> float:
	var best := INF
	var axis := ArenaMap.wall_axis(a)
	var center := Vector2(a["x"], a["z"])
	for i in 41:
		var p := center + axis * lerpf(-(a["half"] as float), a["half"] as float, i / 40.0)
		best = minf(best, p.distance_to(ArenaMap.core_point(b, p)))
	return best - (a["radius"] as float) - (b["radius"] as float)
