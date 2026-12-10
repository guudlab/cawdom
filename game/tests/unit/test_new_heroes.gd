extends GutTest
## Toygar (Barbar) ve Saksağan (Gölge): veri, silah, güç hareketi ve pasifler.

const BARBARIAN: int = 3
const SHADOW: int = 4


func _points(points: Array) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for p: Vector3 in points:
		result.append(p)
	return result


func _radii(count: int, r: float = 0.5) -> Array[float]:
	var result: Array[float] = []
	for i in count:
		result.append(r)
	return result


func test_heroes_appended_with_prices() -> void:
	assert_eq(HeroCatalog.id_of(BARBARIAN), "hero_barbarian")
	assert_eq(HeroCatalog.id_of(SHADOW), "hero_shadow")
	assert_eq(HeroCatalog.given_name_of(BARBARIAN), "Toygar")
	assert_eq(HeroCatalog.given_name_of(SHADOW), "Saksağan")
	assert_eq(HeroUnlockRules.price(BARBARIAN), 150)
	assert_eq(HeroUnlockRules.price(SHADOW), 200)
	assert_false(HeroUnlockRules.is_unlocked({"heroes_unlocked": []}, SHADOW))
	assert_gt(HeroCatalog.max_health(BARBARIAN), HeroCatalog.max_health(SHADOW))
	assert_gt(HeroCatalog.speed(SHADOW), HeroCatalog.speed(BARBARIAN))


func test_weapons() -> void:
	var axe := WeaponStats.for_hero(BARBARIAN)
	var knives := WeaponStats.for_hero(SHADOW)
	var sword := WeaponStats.for_hero(0)
	assert_eq(axe.id, "axe")
	assert_eq(knives.id, "knives")
	assert_gt(axe.damage, sword.damage, "balta kılıçtan ağır")
	assert_gt(axe.cooldown_ticks, sword.cooldown_ticks, "balta kılıçtan yavaş")
	assert_gt(axe.half_angle_deg, sword.half_angle_deg, "balta yayı geniş")
	assert_lt(knives.cooldown_ticks, sword.cooldown_ticks, "bıçaklar hızlı")
	assert_lt(knives.damage, sword.damage, "bıçaklar hafif")


func test_skills_move_the_hero() -> void:
	assert_eq(SkillStats.for_hero(BARBARIAN).shape, SkillStats.Shape.LEAP)
	assert_eq(SkillStats.for_hero(SHADOW).shape, SkillStats.Shape.DASH)
	assert_true(SkillStats.for_hero(BARBARIAN).moves())
	assert_true(SkillStats.for_hero(SHADOW).moves())
	for hero in 3:
		assert_false(SkillStats.for_hero(hero).moves(), "eski güçler yerinde")


func test_leap_lands_on_manual_aim_within_range() -> void:
	var leap := SkillStats.for_hero(BARBARIAN)
	var move := SkillMotion.plan(leap, Vector3(1, 0, 1), Vector3.FORWARD, Vector2(0.0, 0.5),
		_points([]), _radii(0))
	assert_almost_eq(move.z, leap.attack_range * 0.5, 0.001)
	assert_almost_eq(move.x, 0.0, 0.001)


func test_leap_auto_aims_nearest_enemy_or_falls_ahead() -> void:
	var leap := SkillStats.for_hero(BARBARIAN)
	var move := SkillMotion.plan(leap, Vector3.ZERO, Vector3(0, 0, -1), Vector2.ZERO,
		_points([Vector3(3, 0, 0)]), _radii(1))
	assert_almost_eq(move.x, 3.0, 0.001, "en yakın düşmanın üstüne")
	var empty := SkillMotion.plan(leap, Vector3.ZERO, Vector3(0, 0, -1), Vector2.ZERO,
		_points([]), _radii(0))
	assert_almost_eq(empty.z, -leap.fallback_distance, 0.001, "düşman yoksa önüne")


func test_dash_is_full_length_through_target() -> void:
	var dash := SkillStats.for_hero(SHADOW)
	var move := SkillMotion.plan(dash, Vector3.ZERO, Vector3(0, 0, -1), Vector2.ZERO,
		_points([Vector3(2, 0, 0)]), _radii(1))
	assert_almost_eq(move.length(), dash.attack_range, 0.001)
	assert_gt(move.x, 0.0, "hedefe doğru atılır")


func test_motion_window_and_iframes() -> void:
	var dash := SkillStats.for_hero(SHADOW)
	var leap := SkillStats.for_hero(BARBARIAN)
	assert_false(SkillMotion.is_moving(dash, 100, 100), "hareket ertesi tick başlar")
	assert_true(SkillMotion.is_moving(dash, 100, 101))
	assert_true(SkillMotion.is_moving(dash, 100, 100 + dash.motion_ticks))
	assert_false(SkillMotion.is_moving(dash, 100, 101 + dash.motion_ticks))
	assert_true(SkillMotion.is_invulnerable(dash, 100, 100))
	assert_false(SkillMotion.is_invulnerable(dash, 100, 101 + dash.motion_ticks))
	assert_false(SkillMotion.is_invulnerable(leap, 100, 102), "sıçrayışta koruma yok")
	assert_false(SkillMotion.is_moving(SkillStats.for_hero(0), 100, 101))


func test_step_covers_whole_move() -> void:
	var dash := SkillStats.for_hero(SHADOW)
	var move := Vector3(0, 0, -dash.attack_range)
	var position := Vector3(0, 0, 3)
	for i in dash.motion_ticks:
		position = SkillMotion.step(position, move, dash, 1.0 / 30.0)
	# Haritanın ortası açık: tam uzunluk.
	assert_almost_eq(position.z, 3.0 - dash.attack_range, 0.05)


func test_leap_height_arc() -> void:
	assert_eq(SkillMotion.leap_height(100, 100.0, 12), 0.0)
	assert_gt(SkillMotion.leap_height(100, 106.5, 12), 0.9)
	assert_eq(SkillMotion.leap_height(100, 113.0, 12), 0.0)


func test_blood_rage_passive() -> void:
	assert_eq(CombatServer.blood_rage_scale(BARBARIAN, 100, 140), 1.0)
	assert_almost_eq(CombatServer.blood_rage_scale(BARBARIAN, 60, 140), 1.2, 0.001)
	assert_eq(CombatServer.blood_rage_scale(0, 10, 140), 1.0, "yalnızca Barbar")


func test_first_blood_passive() -> void:
	assert_almost_eq(CombatServer.first_blood_scale(SHADOW, 50, 50), 1.4, 0.001)
	assert_eq(CombatServer.first_blood_scale(SHADOW, 49, 50), 1.0)
	assert_eq(CombatServer.first_blood_scale(BARBARIAN, 50, 50), 1.0, "yalnızca Gölge")


func test_models_have_game_clips() -> void:
	for hero in [BARBARIAN, SHADOW]:
		var scene := load(HeroCatalog.model_path(hero)) as PackedScene
		assert_not_null(scene)
		var model := scene.instantiate()
		var players := model.find_children("*", "AnimationPlayer", true, false)
		assert_eq(players.size(), 1)
		var anim := players[0] as AnimationPlayer
		for clip in ["idle", "run", "attack", "skill", "dodge", "hit", "down", "revive"]:
			assert_true(anim.has_animation(clip), "%s: %s" % [HeroCatalog.id_of(hero), clip])
		model.free()


func test_auto_aim_becomes_manual_input() -> void:
	var dash := SkillStats.for_hero(SHADOW)
	var aim := SkillMotion.auto_aim(dash, Vector3.ZERO, Vector3(0, 0, -1), _points([Vector3(2, 0, 0)]), _radii(1))
	assert_true(CombatRules.is_manual_aim(aim))
	assert_almost_eq(aim.x, 1.0, 0.001)
	var manual := SkillMotion.plan(dash, Vector3.ZERO, Vector3(0, 0, -1), aim, _points([]), _radii(0))
	assert_almost_eq(manual.x, dash.attack_range, 0.001, "sunucu aynı yöne atılır")
	var leap := SkillStats.for_hero(BARBARIAN)
	var close := SkillMotion.auto_aim(leap, Vector3.ZERO, Vector3(0, 0, -1), _points([Vector3(0.1, 0, 0)]), _radii(1))
	assert_true(CombatRules.is_manual_aim(close), "çok yakın hedef de elle nişan sayılır")
