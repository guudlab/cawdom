extends GutTest
## Günün Avı ve Karga Kulesi sayfaları (tam sayfa) ile ortak sandık yolu.

const DAY: String = "2026-12-10"


func _page(page: UiPage) -> UiPage:
	var holder: Control = add_child_autofree(Control.new())
	holder.add_child(page)
	return page


func _primary_count(page: Control) -> int:
	var count := 0
	for node in page.find_children("*", "Button", true, false):
		var face := node.get_node_or_null(^"Face") as ButtonFace
		if face != null and face.role == ButtonSkin.Role.PRIMARY:
			count += 1
	return count


func test_chest_track_fill_moves_between_equal_steps() -> void:
	var entries: Array = [{"at": 3000.0}, {"at": 8000.0}, {"at": 16000.0}]
	assert_almost_eq(ChestTrack.fill_ratio(entries, 0.0), 0.0, 0.001)
	assert_almost_eq(ChestTrack.fill_ratio(entries, 1500.0), 1.0 / 6.0, 0.001, "ilk eşiğin yarısı")
	assert_almost_eq(ChestTrack.fill_ratio(entries, 3000.0), 1.0 / 3.0, 0.001)
	assert_almost_eq(ChestTrack.fill_ratio(entries, 5500.0), 0.5, 0.001, "iki eşiğin ortası")
	assert_almost_eq(ChestTrack.fill_ratio(entries, 99999.0), 1.0, 0.001)
	assert_almost_eq(ChestTrack.fill_ratio([{"at": 15.0}, {"at": 20.0}], 12.0, 10.0), 0.2, 0.001, "taban 10")
	assert_eq(ChestTrack.fill_ratio([], 5.0), 0.0)


func test_chest_track_shows_take_only_for_reached_unclaimed() -> void:
	var track: ChestTrack = add_child_autofree(ChestTrack.new())
	var taken: Array = []
	track.claim_pressed.connect(func(id: int) -> void: taken.append(id))
	track.show_track([
		{"id": 1, "at": 10.0, "label": "10", "chest": "wood", "claimed": true},
		{"id": 2, "at": 20.0, "label": "20", "chest": "gold", "claimed": false, "name": "Al_2"},
		{"id": 3, "at": 30.0, "label": "30", "chest": "platinum", "claimed": false},
	], 25.0)
	assert_not_null(track.get_node_or_null(^"Taken_1"), "alınan sandıkta tik")
	assert_null(track.get_node_or_null(^"Take_3"), "ulaşılmayan sandıkta düğme yok")
	var take := track.get_node_or_null(^"Al_2") as Button
	assert_not_null(take)
	assert_eq((take.get_node(^"Face") as ButtonFace).role, ButtonSkin.Role.POSITIVE, "Al yeşildir")
	take.pressed.emit()
	assert_eq(taken, [2])
	await wait_process_frames(1)


func test_daily_page_shows_score_chests_and_tries() -> void:
	var page := _page(DailyPage.new()) as DailyPage
	var progress := {"daily_hunt": {"day": DAY, "used": 1, "best": 9420, "claimed": [3000],
		"week": QuestRules.week_of(DAY), "week_total": 12300}}
	page.show_progress(progress, DAY)
	assert_eq((page.find_child("Score", true, false) as Label).text, "9.420")
	assert_eq((page.find_child("WeekTotal", true, false) as Label).text, "12.300")
	assert_eq((page.find_child("BossName", true, false) as Label).text, DailyRules.boss_name(DAY))
	assert_null(page.find_child("DailyChest_3000", true, false), "alınan sandıkta düğme yok")
	assert_not_null(page.find_child("DailyChest_8000", true, false), "ulaşılan sandık alınır")
	assert_null(page.find_child("DailyChest_16000", true, false), "ulaşılmayan sandık alınmaz")
	assert_eq(page.find_child("Tries", true, false).get_child_count(), DailyRules.tries())
	assert_eq(page.find_child("DailyBoons", true, false).get_child_count(), DailyRules.boons(DAY).size())
	assert_eq(_primary_count(page), 1, "tek parlak düğme")
	assert_false((page.find_child("Solo", true, false) as Button).disabled)
	await wait_process_frames(1)


func test_daily_page_locks_entry_when_tries_run_out() -> void:
	var page := _page(DailyPage.new()) as DailyPage
	page.show_progress({"daily_hunt": {"day": DAY, "used": DailyRules.tries(), "best": 0, "claimed": []}}, DAY)
	assert_true((page.find_child("Solo", true, false) as Button).disabled)
	assert_true((page.find_child("Team", true, false) as Button).disabled)
	assert_eq(_primary_count(page), 0, "hak yokken parlak düğme yok")
	assert_eq((page.find_child("Line", true, false) as Label).text, DailyPage.hint_text(0))
	assert_ne(DailyPage.hint_text(0), DailyPage.hint_text(1))
	await wait_process_frames(1)


func test_daily_page_boon_tap_explains_it() -> void:
	var page := _page(DailyPage.new()) as DailyPage
	page.show_progress({}, DAY)
	var line := page.find_child("Line", true, false) as Label
	var id := str(DailyRules.boons(DAY).keys()[0])
	(page.find_child("Boon_" + id, true, false) as Button).pressed.emit()
	assert_string_contains(line.text, BoonRules.display_name(id))
	(page.find_child("Boon_" + id, true, false) as Button).pressed.emit()
	assert_eq(line.text, DailyPage.hint_text(DailyRules.tries()), "ikinci dokunuş kapatır")
	await wait_process_frames(1)


func test_tower_track_lists_waiting_chests_then_next_floors() -> void:
	var every := TowerRules.boss_every()
	var fresh := TowerPage.track_entries(TowerRules.empty_state("2026-12-07"))
	assert_eq(fresh.size(), TowerPage.TRACK_SLOTS)
	assert_eq(int(fresh[0]["id"]), every, "yeni oyuncuda ilk boss katı")
	var state := {"week": "2026-12-07", "best": every * 2 + 2, "best_ever": 30, "claimed": [every]}
	var entries := TowerPage.track_entries(state)
	assert_eq(int(entries[0]["id"]), every * 2, "önce alınmayı bekleyen sandık")
	assert_eq(int(entries[1]["id"]), every * 3, "sonra sıradaki boss katı")
	for entry: Dictionary in entries:
		assert_ne(str(entry["chest"]), "", "her boss katının sandığı var")


func test_tower_page_shows_record_rules_and_one_primary() -> void:
	var page := _page(TowerPage.new()) as TowerPage
	var every := TowerRules.boss_every()
	var week := QuestRules.week_of(DAY)
	page.show_progress({"tower": {"week": week, "best": every + 2, "best_ever": 23, "claimed": []}}, DAY)
	assert_eq((page.find_child("Best", true, false) as Label).text, "Kat %d" % (every + 2))
	assert_eq((page.find_child("BestEver", true, false) as Label).text, "Kat 23")
	assert_eq(page.find_child("Rules", true, false).get_child_count(), TowerRules.weekly_rule_ids(week).size())
	assert_not_null(page.find_child("TowerChest_%d" % every, true, false), "geçilen boss katının sandığı alınır")
	assert_null(page.find_child("TowerChest_%d" % (every * 2), true, false))
	assert_eq(Session.tower_start, TowerRules.start_floor(every + 2))
	assert_eq(_primary_count(page), 1, "tek parlak düğme")
	await wait_process_frames(1)


func test_page_note_shows_and_hides() -> void:
	var page := _page(UiPage.new("Deneme", [Color.WHITE, Color.GRAY, Color.BLACK]))
	var note := page.find_child("Note", true, false) as Control
	assert_false(note.visible)
	page.set_note("clock", "3 sa 2 dk")
	assert_true(note.visible)
	assert_eq((note.find_child("Value", true, false) as Label).text, "3 sa 2 dk")
	page.set_note("clock", "")
	assert_false(note.visible)
