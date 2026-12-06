extends GutTest
## Yeni eşyalar, yeni özellikler (savunma, element gücü), yeni yan etkiler ve
## ekipman penceresinin yazı/karşılaştırma yardımcıları.


func _item(tpl: String, rarity: String, level: int = 1, uid: String = "a", perks: Array = []) -> Dictionary:
	return {"uid": uid, "template": tpl, "rarity": rarity, "level": level, "perks": perks}


func test_every_template_is_complete() -> void:
	var templates: Array = GameData.table("items").get("templates", [])
	assert_gte(templates.size(), 17)
	for tpl: Dictionary in templates:
		var id := str(tpl["id"])
		assert_true(GearRules.SLOTS.has(str(tpl.get("slot", ""))), id + " yuvası")
		assert_true(GearRules.STATS.has(str(tpl.get("stat", ""))), id + " özelliği")
		assert_true(LootRules.material_ids().has(str(tpl.get("material", ""))), id + " malzemesi")
		assert_true(ItemIcons.TEMPLATES.has(id), id + " ikonu eşlenmiş")
		assert_not_null(ItemIcons.for_template(id), id + " ikonu yükleniyor")
		assert_false(EconomyRules.craft_cost(id, "rare").is_empty(), id + " üretilebilir")


func test_every_hero_has_three_weapons() -> void:
	for hero_id: String in ["hero_knight", "hero_archer", "hero_mage"]:
		var count := 0
		for tpl: Dictionary in GameData.table("items").get("templates", []):
			if tpl.get("slot", "") == "weapon" and tpl.get("hero", "") == hero_id:
				count += 1
		assert_eq(count, 3, hero_id)


func test_new_perks_exist_for_their_slots() -> void:
	assert_true(GearRules.perk_pool("weapon").has("buz_dokunusu"))
	assert_true(GearRules.perk_pool("armor").has("son_direnis"))
	assert_true(GearRules.perk_pool("charm").has("avci_sezgisi"))


func test_stat_icons_load() -> void:
	for stat in GearRules.STATS:
		assert_not_null(ItemIcons.for_stat(stat), stat)


func test_totals_include_new_stats_and_cap_defense() -> void:
	var totals := GearRules.totals([_item("zirh_demir", "rare"), _item("yuzuk_ay", "rare", 1, "b")])
	assert_almost_eq(float(totals["defense"]), GearRules.bonus(_item("zirh_demir", "rare")), 0.0001)
	assert_gt(float(totals["elemental"]), 0.0)
	assert_eq(float(totals["damage"]), 0.0)
	var heavy: Array[Dictionary] = []
	for i in 6:
		heavy.append(_item("zirh_kara", "legendary", 30, "k%d" % i))
	assert_almost_eq(float(GearRules.totals(heavy)["defense"]), GearRules.MAX_DEFENSE, 0.0001)


func test_slot_and_stat_of() -> void:
	assert_eq(GearRules.slot_of(_item("tilsim_kar", "rare")), "charm")
	assert_eq(GearRules.stat_of(_item("tilsim_kar", "rare")), "defense")
	assert_eq(GearRules.slot_of(_item("yok", "rare")), "")


func test_bonus_text_words() -> void:
	assert_eq(GearModal.bonus_text(_item("kilic_diken", "common")), "+%6 hasar")
	assert_string_contains(GearModal.bonus_text(_item("zirh_demir", "common")), "savunma")
	assert_string_contains(GearModal.bonus_text(_item("ok_ayaz", "common")), "element gücü")
	assert_true(GearModal.bonus_text(_item("tilsim_tuy", "common")).begins_with("-%"))


func test_compare_text() -> void:
	var worn := _item("kilic_diken", "common", 1, "w")
	assert_eq(GearModal.compare_text(worn, worn), "", "kendisiyle karşılaştırılmaz")
	assert_eq(GearModal.compare_text(_item("kilic_diken", "rare", 1, "n"), {}), "", "yuva boş")
	assert_true(GearModal.compare_text(_item("kilic_diken", "rare", 1, "n"), worn).begins_with("▲ %"))
	assert_true(GearModal.compare_text(worn, _item("kilic_diken", "epic", 1, "n")).begins_with("▼ %"))
	# Farklı özellik: güç puanıyla karşılaştırılır.
	assert_string_contains(GearModal.compare_text(_item("ok_ayaz", "legendary", 1, "n"),
			_item("yay_yosun", "common", 1, "w")), "güç")


func test_defense_and_last_stand_reduce_damage() -> void:
	var player: Player = preload("res://gameplay/player/player.tscn").instantiate()
	add_child_autofree(player)
	var combat: CombatServer = autofree(CombatServer.new())
	assert_eq(combat.defended_damage(player, 100), 100)
	player.gear_defense = 0.2
	assert_eq(combat.defended_damage(player, 100), 80)
	player.gear_defense = 0.9
	assert_eq(combat.defended_damage(player, 100), int(round(100 * (1.0 - GearRules.MAX_DEFENSE))))
	player.gear_defense = 0.0
	player.perks.assign(["son_direnis"])
	player.health = player.max_health()
	assert_eq(combat.defended_damage(player, 100), 100, "canı yüksekken etkisiz")
	# Okçu: yalnızca Son Direniş (Şövalye'nin Sarsılmaz pasifi karışmasın).
	player.hero = 1
	player.health = 1
	assert_eq(combat.defended_damage(player, 100), 70)
	assert_eq(combat.defended_damage(player, 1), 1, "en az 1 hasar")
	# Şövalye: Sarsılmaz da canı azken hasarı %20 azaltır (0.7 x 0.8).
	player.hero = 0
	assert_eq(combat.defended_damage(player, 100), 56)


func test_gear_window_builds_with_new_items() -> void:
	# Alt pencereler (üretim, yetenek) kardeş olarak eklenir; hepsi tutucuyla silinir.
	var holder: Control = add_child_autofree(Control.new())
	var modal := GearModal.new()
	holder.add_child(modal)
	# Kardeşler bir sonraki karede eklenir; beklenmezse sahipsiz kalıp sızarlar.
	await wait_process_frames(1)
	var progress := {
		"inventory": [_item("balta_bataklik", "epic", 3, "a", ["buz_dokunusu"]),
			_item("kilic_diken", "rare", 2, "b"), _item("zirh_kara", "legendary", 1, "c", ["son_direnis", "dayaniklilik"]),
			_item("yay_altin", "rare", 1, "d")],
		"equipped": {"hero_knight": {"weapon": "b"}},
	}
	modal.show_progress(progress, 0)
	var grid := modal.find_child("Grid", true, false)
	# Okçu yayı şövalyeye uymaz, gösterilmez.
	assert_eq(grid.get_child_count(), 3)
	assert_not_null(modal.find_child("Item_a", true, false))
	assert_null(modal.find_child("Item_d", true, false))
	assert_not_null(modal.find_child("Worn", true, false), "takılı eşyada tik var")
	modal.set_filter("armor")
	assert_eq(grid.get_child_count(), 1)
	modal.set_filter("all")
	modal.select("a")
	var compare := modal.find_child("Compare", true, false) as Label
	assert_not_null(compare)
	assert_true(compare.text.begins_with("▲"))
	var equip := modal.find_child("EquipButton", true, false) as Button
	assert_eq(equip.text, "Tak")
	modal.select("b")
	equip = modal.find_child("EquipButton", true, false) as Button
	assert_eq(equip.text, "Çıkar")
	assert_true((modal.find_child("SalvageButton", true, false) as Button).disabled, "takılı eşya eritilmez")
	await wait_process_frames(1)
