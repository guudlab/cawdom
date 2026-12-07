extends GutTest
## Günün Avı: günün bossu/kuralı/lütufları, hak, rekor, sandıklar ve kayıt.

const PATH: String = "user://test_daily_hunt.json"
const DAY: String = "2026-12-07"


func after_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_day_is_stable_and_valid() -> void:
	assert_eq(DailyRules.boss_chapter(DAY), DailyRules.boss_chapter(DAY))
	assert_true(HuntChapters.has_boss(DailyRules.boss_chapter(DAY)))
	assert_false(TowerRules.rule(DailyRules.rule_id(DAY)).is_empty(), "kural tower.json'da var")
	var levels := DailyRules.boons(DAY)
	assert_eq(levels.size(), 3)
	assert_eq(levels, DailyRules.boons(DAY), "herkes aynı lütufları alır")
	for id: String in levels:
		assert_false(BoonRules.is_evolution(id))
		assert_between(int(levels[id]), 1, BoonRules.max_level(id))
	var bosses: Dictionary = {}
	for day in 20:
		bosses[DailyRules.boss_chapter("2027-01-%02d" % (day + 1))] = true
	assert_gt(bosses.size(), 2, "günler arasında boss değişir")


func test_tries_and_record() -> void:
	var state := DailyRules.state_of({}, DAY)
	assert_eq(DailyRules.tries_left(state), 2)
	state = DailyRules.start(state)
	state = DailyRules.record(state, 5000)
	state = DailyRules.start(state)
	state = DailyRules.record(state, 3000)
	assert_eq(DailyRules.tries_left(state), 0)
	assert_true(DailyRules.start(state).is_empty(), "hak bitince giriş yok")
	assert_eq(int(state["best"]), 5000, "en iyi puan kalır")
	assert_eq(int(state["week_total"]), 5000, "haftalık toplam günün en iyisini sayar")
	# Ertesi gün hak ve rekor yenilenir, haftalık toplam sürer.
	var next := DailyRules.state_of({"daily_hunt": state}, "2026-12-08")
	assert_eq(DailyRules.tries_left(next), 2)
	assert_eq(int(next["best"]), 0)
	assert_eq(int(next["week_total"]), 5000)
	next = DailyRules.record(next, 7000)
	assert_eq(int(next["week_total"]), 12000)
	# Yeni hafta: toplam sıfırlanır.
	var monday := DailyRules.state_of({"daily_hunt": next}, "2026-12-14")
	assert_eq(int(monday["week_total"]), 0)


func test_chests_by_threshold() -> void:
	var list := DailyRules.chests()
	assert_eq(list.size(), 3)
	var state := DailyRules.record(DailyRules.state_of({}, DAY), int(list[1][0]))
	assert_eq(DailyRules.claimable(state), [int(list[0][0]), int(list[1][0])] as Array[int])
	assert_eq(DailyRules.claim(state, int(list[0][0])), str(list[0][1]))
	assert_eq(DailyRules.claim(state, int(list[0][0])), "", "bir kez")
	assert_eq(DailyRules.claim(state, int(list[2][0])), "", "eşiğe varılmadı")


func test_format_score() -> void:
	assert_eq(DailyRules.format_score(0), "0")
	assert_eq(DailyRules.format_score(950), "950")
	assert_eq(DailyRules.format_score(18400), "18.400")
	assert_eq(DailyRules.format_score(1234567), "1.234.567")


func test_test_save_flow() -> void:
	var save := TestSave.new()
	save.path = PATH
	save.load_file()
	assert_eq(str(save.start_daily(DAY)["error"]), "")
	assert_eq(str(save.start_daily(DAY)["error"]), "")
	assert_ne(str(save.start_daily(DAY)["error"]), "", "üçüncü giriş yok")
	save.record_daily(int(DailyRules.chests()[0][0]), DAY)
	var threshold := int(DailyRules.chests()[0][0])
	var result := save.claim_daily_hunt(threshold, "knight", DAY)
	assert_eq(str(result["error"]), "")
	assert_eq(str(result["chest"]), str(DailyRules.chests()[0][1]))
	assert_ne(str(save.claim_daily_hunt(threshold, "knight", DAY)["error"]), "")
