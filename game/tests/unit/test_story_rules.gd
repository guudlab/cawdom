extends GutTest
## Hikâye kartları: her bölümde iki kart (av başı, boss).


func test_one_story_entry_per_chapter_with_two_cards() -> void:
	assert_eq(StoryRules.count(), HuntChapters.count())
	for i in StoryRules.count():
		for moment in StoryRules.MOMENTS:
			var line := StoryRules.card(i, moment)
			assert_ne(str(line.get("text", "")), "", "bölüm %d %s" % [i + 1, moment])
			assert_ne(str(line.get("speaker", "")), "")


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

