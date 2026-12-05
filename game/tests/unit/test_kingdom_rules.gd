extends GutTest
## Krallık: başlangıç, Kale sınırı, tek inşaatçı, süre, üretim ve depo,
## etkiler (Demirci, Kütüphane, Karga Yuvası) ve test kaydı.

const PATH: String = "user://test_save_kingdom.json"
const T0: int = 1_764_900_000


func before_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func after_all() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func _save() -> TestSave:
	var save := TestSave.new()
	save.path = PATH
	save.load_file()
	return save


func _rich() -> Dictionary:
	return {"diken_lifi": 999, "yosun_kabugu": 999, "bogurtlen_taci_parcasi": 99}


func test_start_state() -> void:
	var state := KingdomRules.state_of({}, T0)
	assert_eq(KingdomRules.level_of(state, "kale"), 1)
	assert_eq(KingdomRules.level_of(state, "altin_madeni"), 1)
	assert_eq(KingdomRules.level_of(state, "demirci"), 0)
	assert_false(KingdomRules.unlocked(state, "karga_yuvasi"))
	assert_true(KingdomRules.upgrading(state).is_empty())


func test_kale_caps_other_buildings() -> void:
	var state := KingdomRules.state_of({}, T0)
	assert_eq(KingdomRules.upgrade_error(state, "altin_madeni", 99999, _rich(), T0), "Önce Kale'yi yükselt")
	assert_eq(KingdomRules.upgrade_error(state, "demirci", 99999, _rich(), T0), "")
	assert_eq(KingdomRules.upgrade_error(state, "demirci", 0, _rich(), T0), "Altın yetersiz")
	assert_eq(KingdomRules.upgrade_error(state, "kale", 99999, {}, T0), "Malzeme yetersiz")
	assert_eq(KingdomRules.upgrade_error(state, "karga_yuvasi", 99999, _rich(), T0), "Kale 4'te açılır")


func test_one_builder_and_timing() -> void:
	var state := KingdomRules.state_of({}, T0)
	KingdomRules.start_upgrade(state, "kale", T0)
	var seconds := int(KingdomRules.next_cost("kale", 1)["seconds"])
	assert_eq(KingdomRules.seconds_left(state, T0 + 10), seconds - 10)
	assert_eq(KingdomRules.upgrade_error(state, "demirci", 99999, _rich(), T0 + 10), "İnşaatçı meşgul")
	var later := KingdomRules.state_of({"kingdom": state}, T0 + seconds)
	assert_eq(KingdomRules.level_of(later, "kale"), 2)
	assert_true(KingdomRules.upgrading(later).is_empty())


func test_production_caps_at_store_hours() -> void:
	var state := KingdomRules.state_of({}, T0)
	var rate := int(KingdomRules.value_at("altin_madeni", 1))
	assert_eq(KingdomRules.pending(state, "altin_madeni", T0 + 1800), rate / 2)
	assert_eq(KingdomRules.pending(state, "altin_madeni", T0 + 100 * 3600), KingdomRules.capacity(state, "altin_madeni"))
	var gained := KingdomRules.collect(state, "altin_madeni", T0 + 3600)
	assert_eq(int(gained["gold"]), rate)
	assert_eq(KingdomRules.pending(state, "altin_madeni", T0 + 3600), 0)


func test_camp_splits_materials() -> void:
	var state := KingdomRules.state_of({}, T0)
	(state["levels"] as Dictionary)["avci_kampi"] = 2
	(state["collected"] as Dictionary)["avci_kampi"] = T0
	var gained := KingdomRules.collect(state, "avci_kampi", T0 + 3 * 3600)
	var materials: Dictionary = gained["materials"]
	assert_eq(int(materials["diken_lifi"]) + int(materials["yosun_kabugu"]), 6)


func test_effects() -> void:
	var state := KingdomRules.state_of({}, T0)
	assert_eq(KingdomRules.effect(state, "upgrade_discount"), 0.0)
	(state["levels"] as Dictionary)["demirci"] = 3
	(state["levels"] as Dictionary)["kutuphane"] = 2
	assert_almost_eq(KingdomRules.effect(state, "upgrade_discount"), 0.15, 0.001)
	assert_eq(int(KingdomRules.discounted({"gold": 100, "materials": {"diken_lifi": 3}}, 0.15)["gold"]), 85)
	assert_eq(KingdomRules.hunt_xp(100, state), 110)
	assert_eq(KingdomRules.describe_value("demirci", 3), "%15")
	assert_eq(KingdomRules.describe_value("altin_madeni", 2), "+35/sa")


func test_test_save_upgrade_and_collect() -> void:
	var save := _save()
	save.data["gold"] = 5000
	save.data["materials"] = _rich()
	assert_ne(str(save.kingdom_collect("altin_madeni", T0)["error"]), "")
	var result := save.kingdom_upgrade("demirci", T0)
	assert_eq(str(result["error"]), "")
	assert_eq(save.gold(), 5000 - int(KingdomRules.next_cost("demirci", 0)["gold"]))
	assert_ne(str(save.kingdom_upgrade("kutuphane", T0)["error"]), "")
	var done := T0 + int(KingdomRules.next_cost("demirci", 0)["seconds"])
	assert_eq(KingdomRules.level_of(_save().kingdom_state(done), "demirci"), 1)
