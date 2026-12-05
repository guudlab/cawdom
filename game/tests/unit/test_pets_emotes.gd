extends GutTest
## Karga Yoldaş görünüşleri ve hızlı ifadelerin sıklık sınırı.

const DAY: String = "2026-12-05"
const PATH: String = "user://test_save_pets.json"


func before_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func after_all() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_skins_are_valid() -> void:
	var ids := PetRules.ids()
	assert_gte(ids.size(), 3)
	assert_eq(PetRules.unlock_tier(PetRules.default_id()), 0, "ilk görünüş baştan açık")
	for id in ids:
		assert_true(ResourceLoader.exists("res://assets/ui/pets/crow_%s.png" % id), "görsel var: " + id)
	assert_eq(PetRules.id_at(PetRules.index_of("kor")), "kor")
	assert_eq(PetRules.id_at(-1), PetRules.default_id())
	assert_eq(PetRules.id_at(99), PetRules.default_id())


func test_unlock_by_season_tier_and_keep_after_equip() -> void:
	assert_eq(PetRules.owned({}, DAY), [PetRules.default_id()] as Array[String])
	assert_eq(PetRules.equipped({"pet": {"equipped": "kor"}}, DAY), PetRules.default_id(), "kilitli seçilemez")
	var progress := {"season": {"index": SeasonRules.season_index(DAY), "points": 1300}}
	var owned := PetRules.owned(progress, DAY)
	assert_true(owned.has("kar") and owned.has("kor"))
	assert_false(owned.has("altin"))
	var save := TestSave.new()
	save.path = PATH
	save.load_file()
	assert_ne(save.equip_pet("kor", DAY), "", "basamağa ulaşmadan seçilemez")
	save.data["season"] = progress["season"]
	assert_eq(save.equip_pet("kor", DAY), "")
	assert_eq(PetRules.equipped(save.data, DAY), "kor")
	# Yeni sezon: basamak sıfırlansa da giyilen görünüş kalır.
	save.data["season"] = {}
	assert_eq(PetRules.equipped(save.data, DAY), "kor")


func test_emote_rate_limit() -> void:
	assert_true(EmoteServer.allowed([], 1000))
	assert_false(EmoteServer.allowed([1000], 1000 + EmoteServer.MIN_GAP_MS - 1), "çok sık")
	assert_true(EmoteServer.allowed([1000], 1000 + EmoteServer.MIN_GAP_MS))
	var burst := [0, 1500, 3000]
	assert_false(EmoteServer.allowed(burst, 4500), "pencerede en çok üç")
	assert_true(EmoteServer.allowed(burst, EmoteServer.WINDOW_MS + 100), "pencere geçince açılır")


func test_emote_tables_match() -> void:
	var count := EmoteServer.TEXTS.size()
	assert_eq(EmoteServer.LABELS.size(), count)
	assert_eq(EmoteServer.ICONS.size(), count)
	assert_eq(EmoteServer.COLORS.size(), count)
	assert_eq(EmoteWheel.DIRECTIONS.size(), count)
	for icon_name in EmoteServer.ICONS:
		assert_not_null(Ui.icon(icon_name))
