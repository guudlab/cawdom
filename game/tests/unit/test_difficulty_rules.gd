extends GutTest
## Zorluk kademeleri: kilit sırası, yıldızlar, kayıt (test kaydı), ödül
## çarpanı ve elit özellikleri.

const PATH: String = "user://test_save_difficulty.json"


func before_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func after_all() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_three_tiers_get_harder() -> void:
	assert_eq(DifficultyRules.count(), 3)
	for i in range(1, DifficultyRules.count()):
		assert_gt(DifficultyRules.health(i), DifficultyRules.health(i - 1))
		assert_gt(DifficultyRules.reward(i), DifficultyRules.reward(i - 1))
	assert_eq(DifficultyRules.health(0), 1.0, "Normal bugünkü dengeyi değiştirmez")
	assert_eq(DifficultyRules.reward(0), 1.0)
	assert_eq(DifficultyRules.clamp_tier(9), 2)
	assert_eq(DifficultyRules.clamp_tier(-1), 0)


func test_unlock_order_and_stars() -> void:
	var fresh := {}
	assert_true(DifficultyRules.is_unlocked(fresh, 0, 0))
	assert_false(DifficultyRules.is_unlocked(fresh, 0, 1), "Zor, Normal bitmeden kapalı")
	assert_eq(DifficultyRules.stars(fresh, 0), 0)
	var normal := {"chapters_cleared": 1}
	assert_true(DifficultyRules.is_unlocked(normal, 0, 1))
	assert_false(DifficultyRules.is_unlocked(normal, 0, 2), "Kâbus, Zor bitmeden kapalı")
	assert_false(DifficultyRules.is_unlocked(normal, 2, 0), "açılmamış bölüm")
	assert_eq(DifficultyRules.stars(normal, 0), 1)
	assert_eq(DifficultyRules.highest_unlocked(normal, 0), 1)
	var hard := {"chapters_cleared": 1, "tier_clears": {"dikenli_koru": 1}}
	assert_eq(DifficultyRules.stars(hard, 0), 2)
	assert_true(DifficultyRules.is_unlocked(hard, 0, 2))
	assert_eq(DifficultyRules.stars(hard, 1), 0, "başka bölüm etkilenmez")


func test_clears_cannot_skip() -> void:
	var normal := {"chapters_cleared": 1}
	assert_eq(DifficultyRules.clears_after(normal, 0, 2), {}, "Kâbus, Zor'u atlayamaz")
	var after_hard := DifficultyRules.clears_after(normal, 0, 1)
	assert_eq(after_hard, {"dikenli_koru": 1})
	var after_nightmare := DifficultyRules.clears_after({"chapters_cleared": 1, "tier_clears": after_hard}, 0, 2)
	assert_eq(after_nightmare, {"dikenli_koru": 2})
	assert_eq(DifficultyRules.clears_after({"chapters_cleared": 1, "tier_clears": after_nightmare}, 0, 1),
			{"dikenli_koru": 2}, "düşük kademe kaydı geri almaz")


func test_test_save_records_tier() -> void:
	var save := TestSave.new()
	save.path = PATH
	save.load_file()
	save.grant({"gold": 10, "chapter_cleared": 0})
	save.grant({"gold": 10, "chapter_cleared": 0, "tier_cleared": 1})
	var progress := save.progress()
	assert_eq(DifficultyRules.stars(progress, 0), 2)
	assert_true(DifficultyRules.is_unlocked(progress, 0, 2))


func test_reward_and_affixes() -> void:
	assert_eq(DifficultyRules.scaled(100, 0), 100)
	assert_eq(DifficultyRules.scaled(100, 1), 150)
	assert_eq(DifficultyRules.affix_for(0, 2, 0), DifficultyRules.NO_AFFIX, "Normal'de özellik yok")
	var seen := {}
	for i in 3:
		seen[DifficultyRules.affix_for(1, 0, i)] = true
	assert_eq(seen.size(), 3, "aynı dalgadaki elitler farklı özellik alır")
	assert_lt(DifficultyRules.damage_taken(1), 1.0, "Kalkanlı daha az hasar alır")
	assert_gt(DifficultyRules.speed(2), 1.0, "Hızlı daha hızlı")
	assert_true(DifficultyRules.death_cloud(3), "Zehirli bulut bırakır")
	assert_eq(DifficultyRules.speed(0), 1.0)
