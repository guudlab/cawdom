extends GutTest
## Canavar Defteri: 30 canavar, sayaçlar ve eşik ödülleri.

const SAVE_PATH := "user://test_bestiary.json"


func after_each() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func test_thirty_monsters_match_game() -> void:
	assert_eq(BestiaryRules.count(), 30)
	for kind: String in HuntChapters.KINDS:
		assert_true(BestiaryRules.has_kind(kind), kind)
	for index in HuntChapters.count():
		var boss := HuntChapters.boss_kind(index)
		assert_true(BestiaryRules.is_boss(boss), boss)
	for monster: Variant in BestiaryRules.monsters():
		var portrait := "res://assets/ui/portraits/%s.png" % str((monster as Dictionary)["portrait"])
		assert_true(ResourceLoader.exists(portrait), portrait)


func test_thresholds_and_claims() -> void:
	var state := BestiaryRules.state_of({})
	state = BestiaryRules.add_kills(state, {"chaser": 12, "treasure_crow": 1, "bramble_king": 1})
	assert_eq(BestiaryRules.kills_of(state, "chaser"), 12)
	assert_false((state["kills"] as Dictionary).has("treasure_crow"), "defterde olmayan tür sayılmaz")
	assert_eq(BestiaryRules.reached(state, "chaser"), 1)
	assert_eq(BestiaryRules.first_claimable(state, "chaser"), 0)
	assert_false(BestiaryRules.can_claim(state, "chaser", 1))
	var claimed := BestiaryRules.claim(state, "chaser", 0)
	assert_false(claimed.is_empty())
	assert_true(BestiaryRules.claim(claimed["state"], "chaser", 0).is_empty(), "iki kez alınmaz")
	assert_eq(BestiaryRules.claimable_count({"bestiary": claimed["state"]}), 1, "boss eşiği kaldı")
	assert_eq(BestiaryRules.next_threshold(claimed["state"], "chaser"), 50)


func test_save_claim_gives_reward() -> void:
	var save := TestSave.new()
	save.path = SAVE_PATH
	save.load_file()
	save.add_bestiary_kills({"spitter": 60})
	assert_eq(str(save.claim_bestiary("spitter", 1, "hero_knight")["error"]), "")
	assert_eq(WalletRules.amount(save.data, "feathers"), 3)
	assert_ne(str(save.claim_bestiary("spitter", 2, "hero_knight")["error"]), "")
