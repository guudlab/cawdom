extends GutTest
## Bölüm 5 (Kum Harabeleri) ve 6 (Çürük Koru): haritalar, vaha, zehir bulutu,
## yeni düşmanlar, bölüm müzikleri ve düşman sesleri.

const DESERT := 4
const GROVE := 5


func after_each() -> void:
	ArenaMap.use_hunt_layout("forest")


func test_chapters_five_and_six_use_their_maps() -> void:
	assert_eq(HuntChapters.map_name(DESERT), "desert")
	assert_eq(HuntChapters.boss_kind(DESERT), "cyclops")
	assert_eq(HuntChapters.map_name(GROVE), "grove")
	assert_eq(HuntChapters.boss_kind(GROVE), "old_root")


func test_desert_is_a_big_open_square() -> void:
	var area := ArenaMap.bounds_of("desert")
	assert_gt(area.size.x, ArenaMap.DEFAULT_BOUNDS.size.x * 1.5, "çöl üç kat büyük")
	assert_true(ArenaMap.blocks_of("desert").is_empty(), "çölde duvar yok")


func test_desert_waves_come_from_different_sides() -> void:
	var xs: Array[float] = []
	for wave in HuntChapters.wave_count(DESERT):
		xs.append(HuntChapters.wave_anchor(DESERT, wave).x)
	assert_gt(xs.max(), 5.0, "doğudan gelen dalga var")
	assert_lt(xs.min(), -5.0, "batıdan gelen dalga var")


func test_side_waves_spawn_away_from_the_middle() -> void:
	# Yan dalgaların yayı haritanın ortasına değil dışına bakar.
	for wave in HuntChapters.wave_count(DESERT):
		var anchor := HuntChapters.wave_anchor(DESERT, wave)
		if absf(anchor.x) <= 1.0:
			continue
		var point := HuntChapters.wave_point(DESERT, wave, 0, 1, 8.0)
		assert_gt(absf(point.x), absf(anchor.x), "dalga %d dışarıdan gelir" % wave)


func test_oasis_heals_only_inside() -> void:
	var zones := ArenaMap.heal_zones("desert")
	assert_eq(zones.size(), 1)
	assert_true(ArenaMap.in_zone(Vector3(11.0, 0.0, 11.0), zones))
	assert_false(ArenaMap.in_zone(Vector3(0.0, 0.0, 0.0), zones))
	assert_true(ArenaMap.heal_zones("forest").is_empty(), "başka haritada vaha yok")


func test_oasis_center_is_walkable() -> void:
	ArenaMap.use_hunt_layout("desert")
	assert_false(ArenaMap.is_blocked(Vector3(11.0, 0.0, 11.0), Balance.PLAYER_RADIUS))


func test_grove_rooms_connect_through_doors() -> void:
	ArenaMap.use_hunt_layout("grove")
	# Kapılar açık, duvarlar kapalı.
	assert_false(ArenaMap.is_blocked(Vector3(-9.0, 0.0, -2.0), Balance.PLAYER_RADIUS), "batı kapısı")
	assert_false(ArenaMap.is_blocked(Vector3(9.0, 0.0, -2.0), Balance.PLAYER_RADIUS), "doğu kapısı")
	assert_false(ArenaMap.is_blocked(Vector3(0.0, 0.0, -13.0), Balance.PLAYER_RADIUS), "kuzey kapısı")
	assert_true(ArenaMap.is_blocked(Vector3(-9.0, 0.0, 6.0), Balance.PLAYER_RADIUS), "batı duvarı")
	assert_true(ArenaMap.is_blocked(Vector3(-5.0, 0.0, -13.0), Balance.PLAYER_RADIUS), "kuzey duvarı")


func test_grove_steer_finds_the_west_door() -> void:
	ArenaMap.use_hunt_layout("grove")
	# Duvarın önünde batıya yürüyen, kapıya doğru (kuzeye, -z) kayar.
	var dir := ArenaMap.steer(Vector3(-7.2, 0.0, 3.0), Vector3(-1.0, 0.0, 0.0), Balance.PLAYER_RADIUS)
	assert_lt(dir.z, -0.3, "kapıya doğru döner")


func test_grove_waves_are_gated() -> void:
	for wave in HuntChapters.wave_count(GROVE):
		assert_gt(HuntChapters.wave_gate(GROVE, wave), 0.0, "dalga %d kapılı" % wave)


func test_poison_cloud_hurts_only_while_it_lasts() -> void:
	var clouds := PackedVector3Array([Vector3(2.0, 100.0, 3.0)])
	assert_true(HuntDirector.in_cloud(Vector3(2.0, 0.0, 3.0), clouds, 50))
	assert_false(HuntDirector.in_cloud(Vector3(2.0, 0.0, 3.0), clouds, 100), "süresi doldu")
	assert_false(HuntDirector.in_cloud(Vector3(9.0, 0.0, 3.0), clouds, 50), "uzakta")


func test_new_enemies() -> void:
	assert_eq(EnemyStats.cactus().shape, EnemyStats.Shape.CIRCLE)
	assert_true(EnemyStats.cactus().centered, "kaktüs çevresine diken saçar")
	assert_eq(EnemyStats.crab().shape, EnemyStats.Shape.LINE)
	var mushroom := EnemyStats.mushroom()
	assert_true(mushroom.leaves_cloud, "mantar bulut bırakır")
	assert_true(EnemyStats.enraged(mushroom).leaves_cloud)
	assert_false(EnemyStats.cactus().leaves_cloud)
	assert_eq(EnemyStats.bee().shape, EnemyStats.Shape.LINE)
	for kind in ["cactus", "crab", "mushroom", "bee"]:
		assert_true(HuntChapters.KINDS.has(kind))
		assert_true(HuntChapters.SPAWN_DISTANCE.has(kind))


func test_new_bosses_summon_their_minions() -> void:
	assert_eq(EnemyStats.cyclops_beam().shape, EnemyStats.Shape.LINE)
	assert_eq(EnemyStats.cyclops_summon().summon_kind, "crab")
	assert_eq(EnemyStats.old_root_sweep().shape, EnemyStats.Shape.ARC)
	assert_eq(EnemyStats.old_root_summon().summon_kind, "mushroom")


func test_every_map_has_its_own_music() -> void:
	for map_name in ["marsh", "frost", "canyon", "desert", "grove"]:
		assert_eq(MusicCatalog.for_map(MusicCatalog.HUNT, map_name), StringName("hunt_%s" % map_name))
		assert_eq(MusicCatalog.for_map(MusicCatalog.BOSS, map_name), StringName("boss_%s" % map_name))
	assert_eq(MusicCatalog.for_map(MusicCatalog.HUNT, "forest"), MusicCatalog.HUNT, "orman eski parça")
	assert_eq(MusicCatalog.for_map(MusicCatalog.HUNT, "bilinmeyen"), MusicCatalog.HUNT)


func test_every_enemy_has_its_own_sounds() -> void:
	var kinds: Array[String] = ["chaser", "spitter", "bat", "slime", "skeleton", "ghost", "imp", "flame_skull",
		"cactus", "crab", "mushroom", "bee", "bramble_king", "fog_beast", "frost_giant", "ash_dragon",
		"cyclops", "old_root"]
	for kind in kinds:
		for event in ["attack", "hit", "die"]:
			assert_eq(SfxCatalog.enemy_sound(kind, event), StringName("enemy_%s_%s" % [kind, event]))


func test_unknown_enemy_falls_back_to_shared_sounds() -> void:
	assert_eq(SfxCatalog.enemy_sound("yok", "hit"), &"hit")
	assert_eq(SfxCatalog.enemy_sound("yok", "die"), &"enemy_die")
	assert_eq(SfxCatalog.enemy_sound("yok", "attack"), &"")
