extends GutTest
## Av Yolu kuralları (HuntPath): noktalar, durumlar, kilit ve sıra.


func _first_of(kind: int, chapter: int) -> int:
	var range_ := HuntPath.chapter_range(chapter)
	for i in range(range_.x, range_.y):
		if HuntPath.kind(i) == kind:
			return i
	return -1


func test_every_chapter_has_hunts_a_chest_and_ends_with_its_boss() -> void:
	assert_gt(HuntPath.count(), HuntChapters.count(), "bölüm başına birden çok nokta")
	for chapter in HuntChapters.count():
		var range_ := HuntPath.chapter_range(chapter)
		assert_gt(range_.y - range_.x, 2, "bölümde en az 3 nokta")
		assert_eq(HuntPath.kind(range_.y - 1), HuntPath.Kind.BOSS, "bölüm bossla biter")
		assert_eq(HuntPath.boss_node_of(chapter), range_.y - 1)
		assert_eq(HuntPath.kind(range_.x), HuntPath.Kind.HUNT, "bölüm bir avla başlar")
		assert_gt(_first_of(HuntPath.Kind.CHEST, chapter), -1, "bölümde sandık var")
		for i in range(range_.x, range_.y):
			assert_eq(HuntPath.chapter_of(i), chapter)
			assert_ne(HuntPath.title(i), "", "her noktanın adı var")


func test_hunt_nodes_play_a_prefix_without_the_boss() -> void:
	for chapter in HuntChapters.count():
		var range_ := HuntPath.chapter_range(chapter)
		var last := 0
		for i in range(range_.x, range_.y):
			match HuntPath.kind(i):
				HuntPath.Kind.HUNT:
					assert_false(HuntPath.has_boss(i), "av noktasında boss yok")
					assert_gt(HuntPath.wave_limit(i), last, "her av öncekinden uzun")
					last = HuntPath.wave_limit(i)
					assert_gt(HuntPath.enemy_kinds(i).size(), 0)
				HuntPath.Kind.BOSS:
					assert_true(HuntPath.has_boss(i))
					assert_eq(HuntPath.wave_limit(i), HuntChapters.wave_count(chapter))
					assert_eq(HuntPath.title(i), HuntChapters.text(chapter, "boss_name"))
				HuntPath.Kind.CHEST:
					assert_eq(HuntPath.wave_limit(i), 0)
					assert_false(HuntPath.is_playable(i))
					assert_ne(ChestRules.chest(str(HuntPath.node(i)["chest"])), {}, "bilinen sandık")


func test_new_player_starts_at_the_first_hunt() -> void:
	var progress := {}
	assert_eq(HuntPath.cleared_of(progress), 0)
	assert_eq(HuntPath.current(progress), 0)
	assert_eq(HuntPath.state(progress, 0), HuntPath.State.CURRENT)
	assert_true(HuntPath.can_start(progress, 0))
	for i in range(1, HuntPath.count()):
		assert_eq(HuntPath.state(progress, i), HuntPath.State.LOCKED)
		assert_false(HuntPath.can_start(progress, i))
		assert_ne(HuntPath.lock_reason(progress, i), "", "kilitli nokta nedenini söyler")


func test_path_cannot_be_skipped() -> void:
	var boss := HuntPath.boss_node_of(0)
	assert_eq(HuntPath.cleared_after(0, boss), 0, "sıradaki avdan ilerisi sayılmaz")
	assert_eq(HuntPath.cleared_after(0, HuntPath.boss_node_of(3)), 0)
	assert_eq(HuntPath.cleared_after(0, -1), 0)
	assert_eq(HuntPath.cleared_after(0, 999), 0)
	assert_eq(HuntPath.cleared_after(0, 0), 1)
	assert_eq(HuntPath.cleared_after(1, 0), 1, "tekrar oynamak geri götürmez")


func test_clearing_the_hunt_before_a_chest_opens_the_chest() -> void:
	var chest := _first_of(HuntPath.Kind.CHEST, 0)
	var before := chest - 1
	assert_true(HuntPath.is_playable(before))
	var progress := {"path_cleared": before}
	assert_eq(HuntPath.state(progress, chest), HuntPath.State.LOCKED)
	assert_false(HuntPath.can_claim(progress, chest))
	progress["path_cleared"] = HuntPath.cleared_after(before, before)
	assert_eq(HuntPath.state(progress, before), HuntPath.State.COMPLETED)
	assert_eq(HuntPath.state(progress, chest), HuntPath.State.REWARD, "sandık açılmayı bekler")
	assert_true(HuntPath.can_claim(progress, chest))
	assert_eq(HuntPath.claimable_count(progress), 1)
	# Sandık yolu kesmez: sıradaki av onun ardındaki noktadır.
	assert_eq(HuntPath.current(progress), HuntPath.next_playable(chest))
	progress["path_chests"] = [HuntPath.node(chest)["id"]]
	assert_eq(HuntPath.state(progress, chest), HuntPath.State.CLAIMED)
	assert_false(HuntPath.can_claim(progress, chest))
	assert_eq(HuntPath.claimable_count(progress), 0)


func test_old_saves_keep_their_cleared_chapters() -> void:
	var progress := {"chapters_cleared": 2}
	var first := HuntPath.first_node_of(2)
	assert_eq(HuntPath.cleared_of(progress), first)
	assert_eq(HuntPath.current(progress), first)
	assert_eq(HuntPath.state(progress, HuntPath.boss_node_of(1)), HuntPath.State.COMPLETED)
	assert_true(HuntPath.is_replay(progress, 0))
	assert_false(HuntPath.is_replay(progress, first))
	# Eski bölümlerin sandıkları alınmamış görünür.
	assert_eq(HuntPath.claimable_count(progress), 2)


func test_beating_a_boss_moves_into_the_next_chapter() -> void:
	var boss := HuntPath.boss_node_of(0)
	var cleared := HuntPath.cleared_after(boss, boss)
	assert_eq(cleared, HuntPath.first_node_of(1))
	assert_eq(HuntPath.chapter_of(HuntPath.current_from(cleared)), 1)
	assert_ne(HuntPath.lock_reason({"path_cleared": boss}, HuntPath.first_node_of(1)), "")


func test_end_of_the_path() -> void:
	var progress := {"path_cleared": HuntPath.count()}
	assert_eq(HuntPath.current(progress), -1)
	assert_eq(HuntPath.focus(progress), HuntPath.boss_node_of(HuntChapters.count() - 1))
	assert_eq(HuntPath.next_playable(HuntPath.count() - 1), -1)
	var huge := {"path_cleared": 9999}
	assert_eq(HuntPath.cleared_of(huge), HuntPath.count())


func test_ids_are_unique_and_found() -> void:
	var seen := {}
	for entry in HuntPath.nodes():
		assert_false(seen.has(entry["id"]), "tekrarlanan kimlik %s" % entry["id"])
		seen[entry["id"]] = true
		assert_eq(HuntPath.index_of(entry["id"]), entry["index"])
	assert_eq(HuntPath.index_of("yok/yok"), -1)


func test_difficulty_and_rewards_grow() -> void:
	assert_eq(HuntPath.difficulty_level(0), 1)
	assert_eq(HuntPath.difficulty_level(HuntPath.boss_node_of(HuntChapters.count() - 1)), 5)
	var boss := HuntPath.boss_node_of(0)
	assert_gt(HuntPath.victory_xp(boss), HuntPath.victory_xp(0), "boss daha çok XP verir")


func test_enemy_names_cover_every_kind() -> void:
	for kind: String in HuntChapters.KINDS:
		assert_ne(HuntPath.enemy_name(kind), kind.capitalize(), "adı veride: %s" % kind)


func test_test_save_writes_path_in_order_and_opens_chests_once() -> void:
	var save := TestSave.new()
	save.path = "user://test_hunt_path_save.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save.path))
	save.load_file()
	save.grant({"path_node": HuntPath.boss_node_of(0)})
	assert_eq(int(save.data["path_cleared"]), 0, "sıra atlanamaz")
	save.grant({"path_node": 0})
	save.grant({"path_node": 1})
	var chest := _first_of(HuntPath.Kind.CHEST, 0)
	assert_eq(HuntPath.state(save.data, chest), HuntPath.State.REWARD)
	var id: String = HuntPath.node(chest)["id"]
	var opened := save.claim_path_chest(id, "knight")
	assert_eq(str(opened.get("error", "?")), "")
	assert_ne(str(opened.get("chest", "")), "")
	var again := save.claim_path_chest(id, "knight")
	assert_ne(str(again.get("error", "")), "", "ikinci kez açılmaz")
	assert_ne(str(save.claim_path_chest("yok/yok", "knight").get("error", "")), "")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save.path))
