extends GutTest
## Eğitim Avı: ilk bölümün kısa dalgaları, yalnızca açıkken ve yalnızca Bölüm 1.


func after_each() -> void:
	HuntChapters.tutorial = false


func test_off_uses_normal_waves() -> void:
	HuntChapters.tutorial = false
	assert_eq(HuntChapters.wave_count(0), 4)
	assert_eq(HuntChapters.difficulty(0), 1.0)


func test_on_uses_short_waves_and_softer_boss() -> void:
	HuntChapters.tutorial = true
	assert_eq(HuntChapters.wave_count(0), 3)
	assert_true(HuntChapters.is_boss_wave(0, 2))
	assert_eq(HuntChapters.difficulty(0), 0.5)


func test_other_chapters_unchanged() -> void:
	HuntChapters.tutorial = false
	var normal := HuntChapters.wave_count(1)
	HuntChapters.tutorial = true
	assert_eq(HuntChapters.wave_count(1), normal)



func test_coach_order_run_attack_skill_then_dash() -> void:
	var ids: Array[String] = []
	for step in TutorialCoach.STEPS:
		ids.append(str(step["id"]))
	assert_eq(ids, ["move", "attack", "skill", "dash", "monsters"] as Array[String])
	assert_eq(str(TutorialCoach.STEPS[0]["allow"]), "stick")
	assert_eq(str(TutorialCoach.STEPS[3]["target"]), "dodge")
	assert_true(str(TutorialCoach.STEPS[3]["allow"]).split(",").has("dodge"))


func test_touch_lock_accepts_several_controls() -> void:
	var controls := TouchControls.new()
	controls.allowed = "stick,attack"
	assert_true(controls.can_use("stick"))
	assert_true(controls.can_use("attack"))
	assert_false(controls.can_use("dodge"))
	controls.allowed = "none"
	assert_false(controls.can_use("stick"))
	controls.allowed = ""
	assert_true(controls.can_use("skill"))
	controls.free()


func test_enemy_floor_health_keeps_it_alive() -> void:
	var enemy := Enemy.new()
	enemy.active = true
	enemy.health = 10
	enemy.min_health = 3
	add_child_autofree(enemy)
	enemy.take_damage(50)
	assert_eq(enemy.health, 3)
	assert_true(enemy.is_targetable())
