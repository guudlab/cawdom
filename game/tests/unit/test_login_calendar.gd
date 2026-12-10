extends GutTest
## Günlük giriş takvimi: günde bir ödül, 7. gün sandık, kaçırılan gün sıfırlamaz.

const SAVE_PATH := "user://test_login_calendar.json"


func after_each() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func test_seven_days_last_is_chest() -> void:
	assert_eq(LoginCalendarRules.day_count(), 7)
	assert_eq(str(LoginCalendarRules.reward(6).get("type", "")), "chest")


func test_once_per_day() -> void:
	var state := LoginCalendarRules.state_of({})
	var first := LoginCalendarRules.claim(state, "2026-12-10")
	assert_eq(int(first["day"]), 1)
	assert_true(LoginCalendarRules.claim(first["state"], "2026-12-10").is_empty())
	var second := LoginCalendarRules.claim(first["state"], "2026-12-11")
	assert_eq(int(second["day"]), 2)


func test_missed_day_continues() -> void:
	var state := {"claimed": 3, "last": "2026-12-01", "rounds": 0}
	assert_eq(int(LoginCalendarRules.claim(state, "2026-12-09")["day"]), 4)


func test_round_restarts_after_day_seven() -> void:
	var state := {"claimed": 7, "last": "2026-12-01", "rounds": 0}
	assert_eq(LoginCalendarRules.shown_claimed(state, "2026-12-01"), 7)
	assert_eq(LoginCalendarRules.shown_claimed(state, "2026-12-02"), 0)
	var next := LoginCalendarRules.claim(state, "2026-12-02")
	assert_eq(int(next["day"]), 1)
	assert_eq(int(next["state"]["rounds"]), 1)


func test_save_claim_adds_reward() -> void:
	var save := TestSave.new()
	save.path = SAVE_PATH
	save.load_file()
	var result := save.claim_login("hero_knight", "2026-12-10")
	assert_eq(str(result["error"]), "")
	assert_eq(save.gold(), int(LoginCalendarRules.reward(0)["amount"]))
	assert_ne(str(save.claim_login("hero_knight", "2026-12-10")["error"]), "")
	assert_eq(LoginCalendarRules.claimable_count(save.data, "2026-12-10"), 0)
	assert_eq(LoginCalendarRules.claimable_count(save.data, "2026-12-11"), 1)
