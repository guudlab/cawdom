extends GutTest
## Sezon Yolu sayfası ("Sahne Vitrini") ve ödül yolu (SeasonTrack).

const DAY: String = "2026-12-13"


func _progress(points: int, claimed_free: Array, royal: bool = false) -> Dictionary:
	return {"season": {"index": SeasonRules.season_index(DAY), "points": points, "royal": royal,
		"claimed_free": claimed_free, "claimed_royal": []},
		"wallet": {"feathers": 60, "gems": 25}}


func _page() -> SeasonPage:
	var holder: Control = add_child_autofree(Control.new())
	holder.size = Vector2(1280, 720)
	var page := SeasonPage.new()
	holder.add_child(page)
	return page


func _take(page: SeasonPage, track: String, tier: int) -> Button:
	var name := ("Free%d" if track == "free" else "Royal%d") % tier
	var holder := page.find_child(name, true, false) as Control
	assert_not_null(holder, name)
	return holder.get_node(^"Take") as Button


func test_take_shows_only_on_reached_unclaimed_tiers() -> void:
	var page := _page()
	page.show_progress(_progress(630, [1, 2, 3, 4, 5]), DAY)
	assert_false(_take(page, "free", 5).visible, "alınmış basamakta Al yok")
	var take := _take(page, "free", 6)
	assert_true(take.visible, "ulaşılan basamakta Al var")
	assert_eq((take.get_node(^"Face") as ButtonFace).role, ButtonSkin.Role.POSITIVE, "Al yeşildir")
	assert_false(_take(page, "free", 7).visible, "ulaşılmayan basamakta Al yok")
	assert_false(_take(page, "royal", 1).visible, "Kraliyet kapalıyken Kraliyet ödülü alınmaz")
	assert_eq((page.find_child("Tier", true, false) as Label).text, "Basamak 6")
	assert_eq((page.find_child("PointsText", true, false) as Label).text, "30 / 100 YP")
	await wait_process_frames(1)


func test_royal_tiers_open_with_royal_pass() -> void:
	var page := _page()
	page.show_progress(_progress(330, [], true), DAY)
	assert_true(_take(page, "royal", 1).visible)
	assert_true(_take(page, "royal", 3).visible)
	assert_false(_take(page, "royal", 4).visible)
	var button := page.find_child("UnlockRoyal", true, false) as Button
	assert_true(button.disabled, "açık Kraliyet Yolu yeniden açılmaz")
	await wait_process_frames(1)


func test_tier_tap_emits_track_and_tier() -> void:
	var track: SeasonTrack = add_child_autofree(SeasonTrack.new())
	track.size = Vector2(900, 460)
	var state := SeasonRules.state_of(_progress(230, []), DAY)
	track.show_state(state, 2)
	var pressed: Array = []
	track.tier_pressed.connect(func(kind: String, tier: int) -> void: pressed.append([kind, tier]))
	((track.find_child("Free2", true, false) as Control).get_node(^"Take") as Button).pressed.emit()
	assert_eq(pressed, [["free", 2]])
	await wait_process_frames(1)


func test_one_primary_button_and_costume_star() -> void:
	var page := _page()
	page.show_progress(_progress(0, []), DAY)
	page.visible = true
	var count := 0
	for node in page.find_children("*", "Button", true, false):
		var face := node.get_node_or_null(^"Face") as ButtonFace
		if face != null and face.role == ButtonSkin.Role.PRIMARY and (node as Control).is_visible_in_tree():
			count += 1
	assert_eq(count, 1, "tek parlak düğme: Kraliyet Yolu")
	var costume := ""
	for tier in range(1, SeasonRules.tier_count() + 1):
		var reward := SeasonRules.reward(tier, "royal")
		if str(reward.get("type", "")) == "costume":
			costume = str(reward["id"])
			break
	if costume != "":
		assert_eq((page.find_child("CostumeName", true, false) as Label).text, CostumeRules.display_name(costume))
	assert_almost_eq(SeasonRules.royal_bonus(), 1.1, 0.001)
	await wait_process_frames(1)
