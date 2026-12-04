extends GutTest


func test_there_are_two_chapters() -> void:
	assert_gte(HuntChapters.count(), 2)
	assert_eq(HuntChapters.display_name(0), "Dikenli Koru")
	assert_eq(HuntChapters.display_name(1), "Sisli Bataklık")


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
				assert_true(HuntChapters.KINDS.has(key) or key == "boss" or key == "elite", "bilinen tür: %s" % key)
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
