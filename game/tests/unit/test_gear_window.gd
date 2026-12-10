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
	assert_eq(GearPage.bonus_text(_item("kilic_diken", "common")), "+%6 hasar")
	assert_string_contains(GearPage.bonus_text(_item("zirh_demir", "common")), "savunma")
	assert_string_contains(GearPage.bonus_text(_item("ok_ayaz", "common")), "element gücü")
	assert_true(GearPage.bonus_text(_item("tilsim_tuy", "common")).begins_with("-%"))


func test_compare_text() -> void:
	var worn := _item("kilic_diken", "common", 1, "w")
	assert_eq(GearPage.compare_text(worn, worn), "", "kendisiyle karşılaştırılmaz")
	assert_eq(GearPage.compare_text(_item("kilic_diken", "rare", 1, "n"), {}), "", "yuva boş")
	assert_true(GearPage.compare_text(_item("kilic_diken", "rare", 1, "n"), worn).begins_with("▲ %"))
	assert_true(GearPage.compare_text(worn, _item("kilic_diken", "epic", 1, "n")).begins_with("▼ %"))
	# Farklı özellik: güç puanıyla karşılaştırılır.
	assert_string_contains(GearPage.compare_text(_item("ok_ayaz", "legendary", 1, "n"),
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


func test_gear_page_builds_with_new_items() -> void:
	var holder: Control = add_child_autofree(Control.new())
	var page := GearPage.new()
	holder.add_child(page)
	var progress := {
		"inventory": [_item("balta_bataklik", "epic", 3, "a", ["buz_dokunusu"]),
			_item("kilic_diken", "rare", 2, "b"), _item("zirh_kara", "legendary", 1, "c", ["son_direnis", "dayaniklilik"]),
			_item("yay_altin", "rare", 1, "d")],
		"equipped": {"hero_knight": {"weapon": "b"}},
	}
	page.show_progress(progress, 0)
	var grid := page.find_child("Grid", true, false)
	# Okçu yayı şövalyeye uymaz, gösterilmez.
	assert_eq(grid.get_child_count(), 3)
	assert_not_null(page.find_child("Item_a", true, false))
	assert_null(page.find_child("Item_d", true, false))
	assert_not_null(page.find_child("Worn", true, false), "takılı eşyada tik var")
	page.set_filter("armor")
	assert_eq(grid.get_child_count(), 1)
	page.set_filter("all")
	page.select("a")
	var compare := page.find_child("Compare", true, false) as Label
	assert_not_null(compare)
	assert_true(compare.text.begins_with("▲"))
	var equip := page.find_child("EquipButton", true, false) as Button
	assert_eq(equip.text, "Tak")
	page.select("b")
	equip = page.find_child("EquipButton", true, false) as Button
	assert_eq(equip.text, "Çıkar")
	assert_true((page.find_child("SalvageButton", true, false) as Button).disabled, "takılı eşya eritilmez")
	await wait_process_frames(1)


func test_gear_page_has_one_primary_button() -> void:
	# Sayfada tek parlak düğme: takılı olmayan eşyada Tak, takılı eşyada Yükselt.
	var holder: Control = add_child_autofree(Control.new())
	var page := GearPage.new()
	holder.add_child(page)
	var progress := {
		"inventory": [_item("kilic_diken", "rare", 2, "b"), _item("balta_bataklik", "epic", 3, "a")],
		"equipped": {"hero_knight": {"weapon": "b"}},
	}
	page.show_progress(progress, 0)
	for uid: String in ["a", "b"]:
		page.select(uid)
		var primary := 0
		for name: String in ["UpgradeButton", "EquipButton", "SalvageButton"]:
			var button := page.find_child(name, true, false) as Button
			if (button.get_node(^"Face") as ButtonFace).role == ButtonSkin.Role.PRIMARY:
				primary += 1
		assert_eq(primary, 1, uid)
	await wait_process_frames(1)


func test_gear_page_tabs_switch_the_right_side() -> void:
	var holder: Control = add_child_autofree(Control.new())
	var page := GearPage.new()
	holder.add_child(page)
	page.show_progress({"inventory": [], "equipped": {}, "heroes": {"hero_knight": {"xp": 2400}}}, 0)
	var bag := page.find_child("Bag", true, false) as Control
	var skills := page.find_child("Skills", true, false) as Control
	var craft := page.find_child("Craft", true, false) as Control
	assert_true(bag.visible)
	assert_false(skills.visible)
	page.select_tab(GearPage.TAB_SKILLS)
	assert_false(bag.visible)
	assert_true(skills.visible)
	page.select_tab(GearPage.TAB_CRAFT)
	assert_true(craft.visible)
	assert_false(skills.visible)
	# Şövalyeye uyan her şablon için bir tarif satırı vardır.
	assert_not_null(page.find_child("Recipe_kilic_diken", true, false))
	assert_null(page.find_child("Recipe_yay_yosun", true, false))
	await wait_process_frames(1)


func test_button_shadow_follows_two_line_and_icon_buttons() -> void:
	# İki satırlı yazı tek satıra binmesin; simge payı Button'ın çizdiği kadar olsun.
	var button := Ui.button("Kilitli", ButtonSkin.Role.QUIET, 26)
	add_child_autofree(button)
	var inner := Vector2(200, 50)
	assert_eq(ButtonTextShadow.icon_room_of(button, inner, 80.0), 0.0, "simge yok")
	button.icon = Ui.icon("lock")
	button.expand_icon = false
	button.add_theme_constant_override("icon_max_width", 26)
	var gap := float(button.get_theme_constant(&"h_separation"))
	assert_eq(ButtonTextShadow.icon_room_of(button, inner, 80.0), 26.0 + gap, "simge genişliği sınırlanır")
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	assert_eq(ButtonTextShadow.icon_room_of(button, inner, 80.0), 0.0, "ortadaki simge yazıyı itmez")
