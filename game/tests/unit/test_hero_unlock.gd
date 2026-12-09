extends GutTest
## Kahraman kilidi: Şövalye açık, diğerleri Mavi Tüy ile açılır.

const SAVE_PATH := "user://test_hero_unlock.json"


func _save() -> TestSave:
	var save := TestSave.new()
	save.path = SAVE_PATH
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	save.load_file()
	return save


func after_each() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func test_knight_open_others_locked() -> void:
	var progress := {"heroes_unlocked": []}
	assert_true(HeroUnlockRules.is_unlocked(progress, 0))
	assert_false(HeroUnlockRules.is_unlocked(progress, 1))
	assert_false(HeroUnlockRules.is_unlocked(progress, 2))
	assert_eq(HeroUnlockRules.usable(progress, 2), 0)


func test_prices_from_data() -> void:
	assert_eq(HeroUnlockRules.price(0), 0)
	assert_eq(HeroUnlockRules.price(1), 50)
	assert_eq(HeroUnlockRules.price(2), 120)


func test_played_hero_stays_open() -> void:
	var progress := {"heroes_unlocked": [], "heroes": {"hero_mage": {"xp": 40}}}
	assert_true(HeroUnlockRules.is_unlocked(progress, 2))


func test_progress_without_list_counts_all_open() -> void:
	assert_true(HeroUnlockRules.is_unlocked({}, 2))


func test_unlock_spends_feathers() -> void:
	var save := _save()
	assert_ne(save.unlock_hero(1), "", "tüy yokken açılmamalı")
	save.data["wallet"] = {"feathers": 70}
	assert_eq(save.unlock_hero(1), "")
	assert_eq(WalletRules.amount(save.data, "feathers"), 20)
	assert_true(HeroUnlockRules.is_unlocked(save.data, 1))
	assert_ne(save.unlock_hero(1), "", "ikinci kez açılmaz")
	assert_ne(save.unlock_hero(2), "", "120 tüy gerekir")
