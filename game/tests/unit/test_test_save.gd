extends GutTest
## TestSave (PLACEHOLDER test modu kaydı): cihazdaki kayıt Nakama kurallarını izler.

const PATH: String = "user://test_save_unit.json"


func before_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func after_all() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	TestSave.force = -1


func _save() -> TestSave:
	var save := TestSave.new()
	save.path = PATH
	save.load_file()
	return save


func test_disabled_in_headless_runs() -> void:
	TestSave.force = -1
	assert_false(TestSave.enabled(), "testler ve sunucu cihaz kaydına yazmamalı")
	TestSave.force = 1
	assert_true(TestSave.applies_to(1, 1))
	assert_false(TestSave.applies_to(2, 1), "ağdan bağlanan oyuncuya yazılmaz")
	TestSave.force = -1


func test_chapters_open_in_order() -> void:
	var save := _save()
	save.grant({"gold": 0, "chapter_cleared": 1})
	assert_eq(HuntChapters.cleared_of(save.data), 0, "kilitli bölüm sayılmaz")
	save.grant({"gold": 0, "chapter_cleared": 0})
	assert_eq(HuntChapters.cleared_of(_save().data), 1, "ikinci bölüm açıldı ve kaydedildi")
	save.grant({"gold": 0, "chapter_cleared": -1})
	assert_eq(HuntChapters.cleared_of(save.data), 1, "bosssuz av değiştirmez")


func test_grant_persists_across_loads() -> void:
	var save := _save()
	var added := save.grant({"gold": 50, "hero": "hero_knight", "xp": 120,
		"materials": {"diken_lifi": 2}, "boss_chest": true,
		"item": {"template": "zirh_kabuk", "rarity": "rare"}})
	assert_false(added.is_empty())
	var again := _save()
	assert_eq(again.gold(), 50)
	assert_eq(LootRules.hero_xp(again.data, "hero_knight"), 120)
	assert_eq(int(again.data["materials"]["diken_lifi"]), 2)
	assert_eq((again.data["inventory"] as Array).size(), 1)
	assert_eq(int(again.data["daily"]["boss_chests"]), 1)
	assert_eq(int(again.data["pity"]["since_epic"]), 1)
	assert_false(again.progress().has("gold"))


func test_equip_checks_slot_and_hero() -> void:
	var save := _save()
	var item := save.grant({"item": {"template": "zirh_kabuk", "rarity": "common"}})
	assert_ne(save.equip("hero_knight", "weapon", item["uid"]), "")
	assert_eq(save.equip("hero_knight", "armor", item["uid"]), "")
	assert_eq(GearRules.equipped_items(_save().data, "hero_knight").size(), 1)
	assert_eq(save.equip("hero_knight", "armor", ""), "")
	assert_eq(GearRules.equipped_items(save.data, "hero_knight").size(), 0)


func test_upgrade_pays_cost() -> void:
	var save := _save()
	var item := save.grant({"item": {"template": "kilic_diken", "rarity": "common"}})
	assert_eq(save.upgrade(item["uid"]), "Altın yetersiz")
	save.grant({"gold": 100, "materials": {"diken_lifi": 5}})
	assert_eq(save.upgrade(item["uid"]), "")
	assert_eq(int(item["level"]), 2)
	assert_eq(save.gold(), 65)
	assert_eq(int(save.data["materials"]["diken_lifi"]), 4)


func test_salvage_refuses_equipped_and_refunds() -> void:
	var save := _save()
	var item := save.grant({"item": {"template": "zirh_kabuk", "rarity": "common"}})
	save.equip("hero_knight", "armor", item["uid"])
	assert_eq(save.salvage(item["uid"]), "Takılı eşya eritilemez")
	save.equip("hero_knight", "armor", "")
	assert_eq(save.salvage(item["uid"]), "")
	assert_eq((save.data["inventory"] as Array).size(), 0)
	assert_eq(save.gold(), 10)
	assert_eq(int(save.data["materials"]["yosun_kabugu"]), 2)


func test_craft_needs_materials() -> void:
	var save := _save()
	save.grant({"gold": 1000})
	assert_eq(save.craft("zirh_kabuk", "rare"), "Malzeme yetersiz")
	save.grant({"materials": {"yosun_kabugu": 12}})
	assert_eq(save.craft("zirh_kabuk", "rare"), "")
	assert_eq(save.gold(), 850)
	assert_eq(str((save.data["inventory"] as Array)[0]["rarity"]), "rare")
	assert_eq(((save.data["inventory"] as Array)[0]["perks"] as Array).size(), 1, "nadir eşya 1 yan etkiyle üretilir")
	assert_eq(save.craft("yok", "rare"), "Bu eşya üretilemez")


func test_skills_saved_and_kept_after_reward() -> void:
	var save := _save()
	assert_eq(save.set_skills("hero_knight", {"koruma": 1}), "Geçersiz yetenek dağılımı", "1. seviyede puan yok")
	save.grant({"hero": "hero_knight", "xp": 300})
	assert_eq(save.set_skills("hero_knight", {"koruma": 1}), "")
	save.grant({"hero": "hero_knight", "xp": 10})
	var again := _save()
	assert_eq(SkillRules.allocation(again.data, "hero_knight"), {"koruma": 1}, "ödül yetenekleri silmez")
	assert_eq(LootRules.hero_xp(again.data, "hero_knight"), 310)
	assert_eq(save.set_skills("hero_knight", {}), "", "sıfırlama ücretsiz")
