extends GutTest
## Hikâye kartları (Paket 2): her bölümde üç kart, tüy sayısı = geçilen bölüm.


func test_one_story_entry_per_chapter_with_three_cards() -> void:
	assert_eq(StoryRules.count(), HuntChapters.count())
	for i in StoryRules.count():
		for moment in StoryRules.MOMENTS:
			var line := StoryRules.card(i, moment)
			assert_ne(str(line.get("text", "")), "", "bölüm %d %s" % [i + 1, moment])
			assert_ne(str(line.get("speaker", "")), "")
		assert_ne(StoryRules.feather_name(i), "")
		assert_ne(str(StoryRules.chapter(i).get("page", {}).get("text", "")), "")


func test_last_victory_is_spoken_by_the_old_king() -> void:
	assert_eq(str(StoryRules.card(StoryRules.count() - 1, StoryRules.VICTORY)["speaker"]), "Kuzgun")


func test_feathers_follow_chapters_cleared() -> void:
	assert_eq(StoryRules.feathers({}), 0)
	assert_eq(StoryRules.feathers({"chapters_cleared": 4}), 4)
	assert_eq(StoryRules.feathers({"chapters_cleared": 99}), StoryRules.count())
	assert_eq(StoryRules.feathers({"chapters_cleared": -3}), 0)


func test_pages_open_with_feathers() -> void:
	var pages := StoryRules.pages({"chapters_cleared": 2})
	assert_eq(pages.size(), StoryRules.count() + 1, "açılış + bölüm sayfaları")
	assert_true(pages[0]["open"], "açılış sayfası hep açık")
	assert_true(pages[1]["open"])
	assert_true(pages[2]["open"])
	assert_false(pages[3]["open"])


func test_card_keys_are_unique() -> void:
	var seen := {}
	for i in StoryRules.count():
		for moment in StoryRules.MOMENTS:
			var key := StoryRules.card_key(i, moment)
			assert_false(seen.has(key))
			seen[key] = true


func test_seen_card_does_not_show_twice() -> void:
	StorySeen.reset_for_tests()
	var card := StoryCard.new()
	add_child_autofree(card)
	assert_true(card.show_moment(0, StoryRules.INTRO))
	assert_eq(card.shown_text(), str(StoryRules.card(0, StoryRules.INTRO)["text"]))
	card.dismiss()
	assert_false(card.is_showing())
	assert_false(card.show_moment(0, StoryRules.INTRO), "görülen kart tekrar çıkmaz")
	assert_true(card.show_moment(0, StoryRules.BOSS))


func test_crown_meter_counts() -> void:
	var meter := CrownMeter.new(true)
	add_child_autofree(meter)
	meter.set_count(3)
	assert_eq(meter.count(), 3)
	assert_eq((meter.find_child("CrownLabel", true, false) as Label).text, "Taç 3/10")
	meter.set_count(50)
	assert_eq(meter.count(), StoryRules.count())
