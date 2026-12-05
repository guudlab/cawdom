extends GutTest
## Görevler: günlük seçim, dönem sıfırlama, sayaçlar, ödül alma, günün sandığı
## ve seri; test kaydındaki işlemler.

const PATH: String = "user://test_save_quests.json"
const DAY: String = "2026-12-05"  # cumartesi


func before_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func after_all() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func _save() -> TestSave:
	var save := TestSave.new()
	save.path = PATH
	save.load_file()
	return save


func _finish_daily(state: Dictionary, day: String) -> void:
	var events: Dictionary = {}
	for quest in QuestRules.quests("daily", day):
		var stat := str(quest["stat"])
		events[stat] = maxi(int(events.get(stat, 0)), int(quest["goal"]))
	QuestRules.add_events(state, events)


func test_data_is_valid() -> void:
	for kind in QuestRules.KINDS:
		var seen: Dictionary = {}
		for quest: Dictionary in QuestRules.pool(kind):
			var id := str(quest["id"])
			assert_false(seen.has(id), "kimlik tekrar etmiyor: " + id)
			seen[id] = true
			assert_true(QuestRules.STATS.has(str(quest["stat"])), "bilinen sayaç: " + id)
			assert_gt(int(quest["goal"]), 0)
			assert_not_null(Ui.icon(str(quest["icon"])), "ikon var: " + id)
			var reward: Dictionary = quest["reward"]
			assert_true(int(reward.get("pass_points", 0)) > 0 or int(reward.get("gold", 0)) > 0
				or ChestRules.ids().has(str(reward.get("chest", ""))), "ödül geçerli: " + id)
			assert_false(QuestRules.describe(quest).contains("{n}"))
	assert_true(ChestRules.ids().has(QuestRules.daily_chest()))


func test_daily_quests_are_stable_per_day() -> void:
	var today := QuestRules.daily_ids(DAY)
	assert_eq(today.size(), QuestRules.daily_count())
	assert_eq(QuestRules.daily_ids(DAY), today, "aynı gün aynı görevler")
	var unique: Dictionary = {}
	for id in today:
		unique[id] = true
	assert_eq(unique.size(), today.size(), "görevler birbirinden farklı")
	var changed := false
	for offset in range(1, 6):
		var other := QuestRules.daily_ids(QuestRules._date(QuestRules._unix(DAY) + offset * 86400))
		changed = changed or other != today
	assert_true(changed, "günler arasında görevler değişir")


func test_calendar() -> void:
	assert_eq(QuestRules.week_of("2026-12-05"), "2026-11-30", "cumartesinin haftası pazartesi başlar")
	assert_eq(QuestRules.week_of("2026-11-30"), "2026-11-30")
	assert_eq(QuestRules.week_of("2026-12-07"), "2026-12-07")
	assert_eq(QuestRules.yesterday("2026-12-01"), "2026-11-30")
	var noon := QuestRules._unix(DAY) + 12 * 3600
	assert_eq(QuestRules.seconds_to_daily_reset(noon), 12 * 3600)
	assert_eq(QuestRules.seconds_to_weekly_reset(noon), 36 * 3600)
	assert_eq(QuestRules.countdown(5 * 3600 + 12 * 60), "5 sa 12 dk")
	assert_eq(QuestRules.countdown(2 * 86400 + 4 * 3600), "2 gün 4 sa")


func test_events_count_and_periods_reset() -> void:
	var state := QuestRules.state_of({}, DAY)
	QuestRules.add_events(state, {"kills": 12, "revives": 1, "bilinmeyen": 5, "best_streak": 9, "waves": -3})
	assert_eq(int(state["day_stats"]["kills"]), 12)
	assert_eq(int(state["week_stats"]["kills"]), 12)
	assert_eq(int(state["stats"]["kills"]), 12)
	assert_false(state["day_stats"].has("bilinmeyen"))
	assert_false(state["stats"].has("best_streak"), "seri olayla artmaz")
	assert_false(state["day_stats"].has("waves"), "eksi sayı yok sayılır")
	# Ertesi gün günlük sıfırlanır, haftalık ve ömür boyu kalır.
	var next := QuestRules.state_of({"quests": state}, "2026-12-06")
	assert_eq(next["day_stats"], {})
	assert_eq(int(next["week_stats"]["kills"]), 12)
	# Yeni hafta: haftalık da sıfırlanır.
	var week := QuestRules.state_of({"quests": state}, "2026-12-07")
	assert_eq(week["week_stats"], {})
	assert_eq(int(week["stats"]["kills"]), 12)


func test_claim_only_when_done_and_once() -> void:
	var state := QuestRules.state_of({}, DAY)
	var quest: Dictionary = QuestRules.quests("weekly", DAY)[0]
	var id := str(quest["id"])
	assert_true(QuestRules.claim(state, "weekly", id, DAY).is_empty(), "bitmeden alınmaz")
	QuestRules.add_events(state, {str(quest["stat"]): int(quest["goal"]) + 50})
	assert_eq(QuestRules.progress_of(state, "weekly", quest), int(quest["goal"]), "hedefte durur")
	assert_eq(QuestRules.claimable_count({"quests": state}, DAY) >= 1, true)
	assert_eq(QuestRules.claim(state, "weekly", id, DAY), quest["reward"])
	assert_true(QuestRules.claim(state, "weekly", id, DAY).is_empty(), "ikinci kez alınmaz")
	# Günün görevi olmayan günlük görev alınmaz.
	var today := QuestRules.daily_ids(DAY)
	for other: Dictionary in QuestRules.pool("daily"):
		if not today.has(str(other["id"])):
			QuestRules.add_events(state, {str(other["stat"]): int(other["goal"])})
			assert_false(QuestRules.can_claim(state, "daily", str(other["id"]), DAY))
			break


func test_daily_chest_and_streak() -> void:
	var state := QuestRules.state_of({}, "2026-12-04")
	assert_true(QuestRules.claim_chest(state, "2026-12-04").is_empty(), "görevler bitmeden açılmaz")
	_finish_daily(state, "2026-12-04")
	assert_eq(QuestRules.daily_done_count(state, "2026-12-04"), QuestRules.daily_count())
	var first := QuestRules.claim_chest(state, "2026-12-04")
	assert_eq(first["chest"], QuestRules.daily_chest())
	assert_eq(int(state["streak"]), 1)
	assert_true(QuestRules.claim_chest(state, "2026-12-04").is_empty(), "günde bir kez")
	# Ertesi gün seri sürer.
	state = QuestRules.state_of({"quests": state}, DAY)
	assert_eq(QuestRules.streak_of(state, DAY), 1, "dün açıldıysa seri görünür")
	_finish_daily(state, DAY)
	QuestRules.claim_chest(state, DAY)
	assert_eq(QuestRules.streak_of(state, DAY), 2)
	assert_eq(int(state["stats"]["best_streak"]), 2)
	# Bir gün atlanırsa seri kopar.
	var later := QuestRules.state_of({"quests": state}, "2026-12-07")
	assert_eq(QuestRules.streak_of(later, "2026-12-07"), 0)
	_finish_daily(later, "2026-12-07")
	QuestRules.claim_chest(later, "2026-12-07")
	assert_eq(int(later["streak"]), 1)
	assert_eq(int(later["stats"]["best_streak"]), 2, "en iyi seri kalır")


func test_test_save_events_and_claims() -> void:
	var save := _save()
	var quest: Dictionary = QuestRules.quests("daily", DAY)[0]
	save.add_quest_events({str(quest["stat"]): int(quest["goal"])}, DAY)
	var reloaded := _save()
	assert_true(QuestRules.is_done(reloaded.quest_state(DAY), "daily", quest), "kayıt dosyada kalır")
	var gold_before := reloaded.gold()
	var points_before := int(reloaded.season_state()["points"])
	var result := reloaded.claim_quest("daily", str(quest["id"]), "sovalye", DAY)
	assert_eq(result["error"], "")
	var reward: Dictionary = quest["reward"]
	assert_eq(int(reloaded.season_state()["points"]), points_before + int(reward.get("pass_points", 0)))
	if reward.has("gold"):
		assert_eq(reloaded.gold(), gold_before + int(reward["gold"]))
	if reward.has("chest"):
		assert_false((result["cards"] as Array).is_empty(), "sandık açıldı")
	assert_ne(reloaded.claim_quest("daily", str(quest["id"]), "sovalye", DAY)["error"], "", "ikinci kez alınmaz")


func test_test_save_daily_chest() -> void:
	var save := _save()
	assert_ne(save.claim_daily_chest("sovalye", DAY)["error"], "")
	var events: Dictionary = {}
	for quest in QuestRules.quests("daily", DAY):
		events[str(quest["stat"])] = maxi(int(events.get(str(quest["stat"]), 0)), int(quest["goal"]))
	save.add_quest_events(events, DAY)
	var result := save.claim_daily_chest("sovalye", DAY)
	assert_eq(result["error"], "")
	assert_eq(result["chest"], QuestRules.daily_chest())
	assert_eq(int(result["streak"]), 1)
	assert_false((result["cards"] as Array).is_empty())


func test_hunt_and_duel_events() -> void:
	var events := QuestService.hunt_events({"kills": 14, "boss_kills": 1, "revives": 2, "downs": 0},
		true, 4, true, 2, 3)
	assert_eq(events, {"hunts": 1, "hunt_wins": 1, "waves": 4, "kills": 14, "boss_kills": 1,
		"revives": 2, "friend_hunts": 1, "clean_wins": 1, "chapters": 1, "boons": 3})
	var lost := QuestService.hunt_events({"kills": 3, "downs": 2}, false, 1, false, 1, 0)
	assert_eq(lost["hunt_wins"], 0)
	assert_eq(lost["friend_hunts"], 0, "yalnız ya da yalnızca Yoldaşla arkadaş sayılmaz")
	assert_eq(lost["clean_wins"], 0)
	assert_eq(QuestService.duel_events(true, 5), {"duels": 1, "duel_wins": 1, "knockdowns": 5})
