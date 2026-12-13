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



func test_coach_teaches_dash_between_attack_and_skill() -> void:
	var ids: Array[String] = []
	for step in TutorialCoach.STEPS:
		ids.append(str(step["id"]))
	assert_eq(ids, ["move", "attack", "dash", "skill", "monsters"] as Array[String])
	assert_eq(str(TutorialCoach.STEPS[2]["target"]), "dodge")
