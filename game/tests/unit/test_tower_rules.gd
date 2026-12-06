extends GutTest
## Karga Kulesi: kat dalgaları, boss katları, haftalık kurallar, sandıklar,
## başlangıç katı ve test kaydı.

const PATH: String = "user://test_save_tower.json"
const DAY: String = "2026-12-05"  # cumartesi; hafta 2026-11-30


func before_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func after_all() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func _save() -> TestSave:
	var save := TestSave.new()
	save.path = PATH
	save.load_file()
	return save


func test_boss_floors_every_five() -> void:
	assert_false(TowerRules.is_boss_floor(4))
	assert_true(TowerRules.is_boss_floor(5))
	assert_true(TowerRules.is_boss_floor(10))
	assert_false(TowerRules.is_boss_floor(0))


func test_blocks_are_skeletons_then_demons_then_repeat() -> void:
	# Kule yalnızca iskelet (Donmuş Geçit) ve iblis (Kor Kanyonu) bölümlerini kullanır.
	assert_eq(TowerRules.blocks(), [2, 3] as Array[int])
	assert_eq(TowerRules.block_chapter(1), 2)
	assert_eq(TowerRules.block_chapter(5), 2)
	assert_eq(TowerRules.block_chapter(6), 3)
	var full := TowerRules.boss_every() * TowerRules.blocks().size()
	assert_eq(TowerRules.block_chapter(full + 1), 2)
	assert_eq(TowerRules.cycle(full), 0)
	assert_eq(TowerRules.cycle(full + 1), 1)
	assert_eq(TowerRules.boss_kind(5), "frost_giant")
	assert_eq(TowerRules.boss_kind(10), "ash_dragon")


func test_only_skeleton_and_demon_enemies() -> void:
	var allowed := ["skeleton", "ghost", "imp", "flame_skull"]
	for floor_number in range(1, 41):
		var wave := TowerRules.floor_wave(floor_number)
		for kind: String in HuntChapters.KINDS:
			if int(wave.get(kind, 0)) > 0:
				assert_true(allowed.has(kind), "kat %d: %s" % [floor_number, kind])


func test_tower_map_is_abyss() -> void:
	assert_eq(TowerRules.map_name(), "abyss")
	assert_true(ArenaMap.LAYOUTS.has("abyss"))
	assert_true(MapScenery.THEMES.has("abyss"))


func test_floor_wave_has_enemies_and_boss_on_boss_floor() -> void:
	for floor_number in range(1, 40):
		var wave := TowerRules.floor_wave(floor_number)
		var total := 0
		for kind: String in HuntChapters.KINDS:
			total += int(wave.get(kind, 0))
		assert_true(total > 0 or int(wave["boss"]) > 0, "kat %d boş olmamalı" % floor_number)
		assert_eq(int(wave["boss"]), 1 if TowerRules.is_boss_floor(floor_number) else 0)
		assert_true(int(wave["elite"]) <= total)


func test_rules_change_enemies() -> void:
	var plain := TowerRules.floor_wave(3)
	var crowded := TowerRules.floor_wave(3, {"enemy_count": 1.0, "elites": 2})
	var plain_total := 0
	var crowded_total := 0
	for kind: String in HuntChapters.KINDS:
		plain_total += int(plain.get(kind, 0))
		crowded_total += int(crowded.get(kind, 0))
	assert_true(crowded_total > plain_total)
	assert_true(int(crowded["elite"]) > int(plain["elite"]))
	assert_almost_eq(TowerRules.health_scale(1), 1.0, 0.001)
	assert_true(TowerRules.health_scale(11) > TowerRules.health_scale(1))
	assert_almost_eq(TowerRules.health_scale(1, {"enemy_health": 0.4}), 1.4, 0.001)


func test_weekly_rules_are_stable_and_distinct() -> void:
	var a := TowerRules.weekly_rule_ids("2026-11-30")
	assert_eq(a.size(), 2)
	assert_ne(a[0], a[1])
	assert_eq(TowerRules.weekly_rule_ids("2026-11-30"), a)
	for id in a:
		assert_false(TowerRules.rule(id).is_empty())


func test_effects_combine() -> void:
	var total := TowerRules.effects(["buz_cagi", "kor_yagmuru", "cam_top"])
	assert_eq(float(total["frost_every"]), 1.0)
	assert_eq(float(total["fire_every"]), 2.0)
	assert_almost_eq(float(total["damage"]), 0.4, 0.001)
	# Lütufla birleşme: "*_every" en sık olanı, diğerleri toplanır.
	assert_eq(TowerRules.combine("frost_every", 4.0, 1.0), 1.0)
	assert_almost_eq(TowerRules.combine("damage", 0.12, 0.4), 0.52, 0.001)
	assert_eq(TowerRules.combine("leech", 0.0, 0.06), 0.06)


func test_chests_and_start_floor() -> void:
	assert_eq(TowerRules.chest_for(4), "")
	assert_eq(TowerRules.chest_for(5), "wood")
	assert_eq(TowerRules.chest_for(15), "gold")
	assert_eq(TowerRules.chest_for(25), "platinum")
	assert_eq(TowerRules.chest_for(50), "diamond")
	assert_eq(TowerRules.start_floor(0), 1)
	assert_eq(TowerRules.start_floor(4), 1)
	assert_eq(TowerRules.start_floor(5), 6)
	assert_eq(TowerRules.start_floor(12), 11)


func test_state_resets_each_week_but_keeps_best_ever() -> void:
	var state := TowerRules.record(TowerRules.empty_state("2026-11-30"), 12)
	assert_eq(TowerRules.claimable(state), [5, 10] as Array[int])
	assert_eq(TowerRules.claim(state, 5), "wood")
	assert_eq(TowerRules.claim(state, 5), "")
	assert_eq(TowerRules.claimable(state), [10] as Array[int])
	var same := TowerRules.state_of({"tower": state}, DAY)
	assert_eq(int(same["best"]), 12)
	var next := TowerRules.state_of({"tower": state}, "2026-12-07")
	assert_eq(int(next["best"]), 0)
	assert_eq(int(next["best_ever"]), 12)
	assert_eq((next["claimed"] as Array).size(), 0)


func test_test_save_records_and_claims() -> void:
	var save := _save()
	save.record_tower(7, DAY)
	save.record_tower(3, DAY)
	assert_eq(int(save.tower_state(DAY)["best"]), 7)
	var result := save.claim_tower(5, "knight", DAY)
	assert_eq(str(result["error"]), "")
	assert_eq(str(result["chest"]), "wood")
	assert_ne(str(save.claim_tower(5, "knight", DAY)["error"]), "")
	var reloaded := _save()
	assert_eq(int(reloaded.tower_state(DAY)["best"]), 7)
	assert_eq(reloaded.tower_state(DAY)["claimed"], [5])


func test_turkish_suffixes() -> void:
	assert_eq(TowerRules.to_floor(12), "Kat 12'ye")
	assert_eq(TowerRules.to_floor(6), "Kat 6'ya")
	assert_eq(TowerRules.to_floor(4), "Kat 4'e")
	assert_eq(TowerRules.to_floor(10), "Kat 10'a")
	assert_eq(TowerRules.to_floor(9), "Kat 9'a")
	assert_eq(TowerRules.from_floor(11), "Kat 11'den")
	assert_eq(TowerRules.from_floor(6), "Kat 6'dan")
	assert_eq(TowerRules.from_floor(4), "Kat 4'ten")
	assert_eq(TowerRules.from_floor(3), "Kat 3'ten")
	assert_eq(TowerRules.from_floor(40), "Kat 40'tan")
	assert_eq(TowerRules.from_floor(1), "Kat 1'den")
