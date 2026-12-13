extends GutTest


func test_there_are_three_chapters() -> void:
	assert_gte(HuntChapters.count(), 3)
	assert_eq(HuntChapters.display_name(0), "Dikenli Koru")
	assert_eq(HuntChapters.display_name(1), "Sisli Bataklık")
	assert_eq(HuntChapters.display_name(2), "Donmuş Geçit")


func test_bad_index_falls_back() -> void:
	assert_eq(HuntChapters.clamp_index(-3), 0)
	assert_eq(HuntChapters.clamp_index(99), HuntChapters.count() - 1)


func test_every_chapter_ends_with_its_boss() -> void:
	for chapter in HuntChapters.count():
		var waves := HuntChapters.wave_count(chapter)
		assert_gt(waves, 1)
		assert_true(HuntChapters.is_boss_wave(chapter, waves - 1), "son dalga boss")
		for wave in waves - 1:
			assert_false(HuntChapters.is_boss_wave(chapter, wave), "boss yalnızca sonda")
		assert_eq(HuntChapters.boss_waves(chapter), [waves - 1] as Array[int])


func test_kinds_and_elites_are_known() -> void:
	for chapter in HuntChapters.count():
		assert_eq(HuntChapters.wave_amount(chapter, 0, "elite"), 0, "ilk dalga elitsiz")
		for wave: Dictionary in HuntChapters.waves(chapter):
			var regular := 0
			for key: String in wave.keys():
				assert_true(HuntChapters.KINDS.has(key) or key == "boss" or key == "elite" \
					or key == "at" or key == "gate" or key == "nest", "bilinen tür: %s" % key)
				if HuntChapters.KINDS.has(key):
					regular += int(wave[key])
			assert_lte(int(wave.get("elite", 0)), regular, "elit sayısı sıradan düşmanı aşmaz")


func test_marsh_brings_new_enemies() -> void:
	var bats := 0
	var slimes := 0
	for wave in HuntChapters.wave_count(1):
		bats += HuntChapters.wave_amount(1, wave, "bat")
		slimes += HuntChapters.wave_amount(1, wave, "slime")
	assert_gt(bats, 0)
	assert_gt(slimes, 0)
	assert_eq(HuntChapters.boss_kind(1), "fog_beast")


func test_frost_pass_brings_new_enemies() -> void:
	var skeletons := 0
	var ghosts := 0
	for wave in HuntChapters.wave_count(2):
		skeletons += HuntChapters.wave_amount(2, wave, "skeleton")
		ghosts += HuntChapters.wave_amount(2, wave, "ghost")
	assert_gt(skeletons, 0)
	assert_gt(ghosts, 0)
	assert_eq(HuntChapters.boss_kind(2), "frost_giant")
	assert_eq(HuntChapters.map_name(2), "frost")


func test_first_chapter_is_open_for_new_players() -> void:
	assert_eq(HuntChapters.last_unlocked({}), 0)
	assert_true(HuntChapters.is_unlocked({}, 0))
	assert_false(HuntChapters.is_unlocked({}, 1), "ikinci bölüm kilitli")


func test_beating_a_boss_opens_the_next_chapter() -> void:
	assert_eq(HuntChapters.cleared_after(0, 0), 1)
	assert_eq(HuntChapters.last_unlocked({"chapters_cleared": 1}), 1)
	assert_eq(HuntChapters.cleared_after(1, 0), 1, "eski bölümü tekrar yenmek geri götürmez")


func test_chapters_cannot_be_skipped() -> void:
	assert_eq(HuntChapters.cleared_after(0, 1), 0, "açılmamış bölümü yenmek sayılmaz")
	assert_eq(HuntChapters.cleared_after(0, 99), 0)


func test_last_chapter_stays_selected_after_everything_is_cleared() -> void:
	var all := HuntChapters.count()
	assert_eq(HuntChapters.last_unlocked({"chapters_cleared": all}), all - 1)
	assert_eq(HuntChapters.cleared_after(all - 1, all - 1), all)
