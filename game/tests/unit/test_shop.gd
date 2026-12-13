extends GutTest
## Altın Dükkânı: günün teklifleri tarihten (herkese aynı), her teklif günde
## bir kez, ücretsiz Günün Sandığı günde bir kez, sandıklar olasılıklı ve
## elmas çıkaran sandık satılmaz, kostümler yalnızca Mavi Elmas ile.

const SAVE_PATH := "user://test_shop.json"
const DAY: String = "2026-12-11"


func after_each() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func _save(gold: int = 5000) -> TestSave:
	var save := TestSave.new()
	save.path = SAVE_PATH
	save.load_file()
	save.data["gold"] = gold
	return save


func test_offers_are_same_for_the_day_and_change_next_day() -> void:
	assert_eq(ShopRules.offers(DAY), ShopRules.offers(DAY), "aynı gün aynı teklifler")
	assert_eq(ShopRules.featured(DAY), ShopRules.featured(DAY), "aynı gün aynı yıldız (yan etkisi dahil)")
	var changed := false
	for offset in range(1, 6):
		var other := "2026-12-%02d" % (11 + offset)
		if ShopRules.offers(other) != ShopRules.offers(DAY):
			changed = true
	assert_true(changed, "günler arasında teklifler değişir")


func test_offer_layout() -> void:
	var offers := ShopRules.offers(DAY)
	assert_eq(offers.size(), 5, "hediye ile birlikte 6 kart")
	assert_eq(str(offers[0]["id"]), "tuy_5", "Mavi Tüy teklifi her gün var")
	assert_eq(str(offers[1]["type"]), "chest", "Altın Sandık her gün var")
	var ids: Array = []
	for entry in offers:
		assert_false(ids.has(entry["id"]), "tekrar yok")
		ids.append(entry["id"])
		assert_gt(int(entry["price"]), 0)
		if str(entry["type"]) == "chest":
			assert_false(ChestRules.gives_gems(str(entry["chest"])), "elmas çıkaran sandık satılmaz")
		assert_false(str(entry.get("currency", "")) == "gems", "Mavi Elmas satılmaz")
		assert_false(str(entry.get("currency", "")) == "level_points", "Seviye Puanı şimdilik yok")
		if str(entry["type"]) == "item":
			assert_eq(str(entry["item"]["rarity"]), "common")
	var featured := ShopRules.featured(DAY)
	assert_eq(str(featured["item"]["rarity"]), "rare")
	assert_eq((featured["item"]["perks"] as Array).size(), 1, "nadirin yan etkisi baştan belli")
	assert_true(WeaponLook.MODELS.has(str(featured["item"]["template"])), "yıldızın 3B modeli var")


func test_buy_takes_gold_gives_exact_item_once_per_day() -> void:
	var save := _save()
	var featured := ShopRules.featured(DAY)
	var result := save.shop_buy(ShopRules.FEATURED_ID, DAY)
	assert_eq(str(result["error"]), "")
	assert_eq(save.gold(), 5000 - int(featured["price"]))
	var inventory: Array = save.data["inventory"]
	assert_eq(inventory.size(), 1)
	assert_eq(str(inventory[0]["template"]), str(featured["item"]["template"]))
	assert_eq(inventory[0]["perks"], featured["item"]["perks"], "kartta yazan yan etki gelir")
	assert_ne(str(save.shop_buy(ShopRules.FEATURED_ID, DAY)["error"]), "", "günde bir kez")
	assert_eq(save.gold(), 5000 - int(featured["price"]))
	assert_true(ShopRules.is_bought(ShopRules.state_of(save.data, DAY), ShopRules.FEATURED_ID))
	assert_false(ShopRules.is_bought(ShopRules.state_of(save.data, "2026-12-12"), ShopRules.FEATURED_ID),
			"ertesi gün yenilenir")


func test_buy_feathers_and_materials() -> void:
	var save := _save()
	assert_eq(str(save.shop_buy("tuy_5", DAY)["error"]), "")
	assert_eq(WalletRules.amount(save.data, "feathers"), 5)
	for entry in ShopRules.offers(DAY):
		if str(entry["type"]) == "materials":
			var before := int((save.data["materials"] as Dictionary).get(str(entry["material"]), 0))
			assert_eq(str(save.shop_buy(str(entry["id"]), DAY)["error"]), "")
			assert_eq(int(save.data["materials"][str(entry["material"])]), before + int(entry["amount"]))


func test_buy_refused_without_gold_or_offer() -> void:
	var save := _save(10)
	assert_eq(str(save.shop_buy("tuy_5", DAY)["error"]), "Altın yetersiz")
	assert_eq(save.gold(), 10)
	assert_false(ShopRules.is_bought(ShopRules.state_of(save.data, DAY), "tuy_5"))
	assert_ne(str(_save().shop_buy("yok_boyle", DAY)["error"]), "")


func test_buy_chest_opens_it() -> void:
	var save := _save()
	var result := save.shop_buy("sandik_altin", DAY, "hero_knight")
	assert_eq(str(result["error"]), "")
	assert_eq(str(result["chest"]), "gold")
	assert_eq(str((result["cards"] as Array)[0]["type"]), "gold", "sandıktan her zaman altın çıkar")
	var gained := int((result["cards"] as Array)[0]["amount"])
	assert_eq(save.gold(), 5000 - 600 + gained)
	assert_ne(str(save.shop_buy("sandik_altin", DAY)["error"]), "", "günde bir kez")


func test_gift_chest_once_per_day_and_badge() -> void:
	var save := _save(0)
	assert_eq(ShopRules.claimable_count(save.data, DAY), 1)
	var result := save.shop_gift(DAY, "hero_knight")
	assert_eq(str(result["error"]), "")
	assert_eq(str(result["chest"]), ShopRules.gift_chest())
	assert_eq(str(result["chest"]), "wood")
	var gold := save.gold()
	assert_gt(gold, 0, "tahta sandık altın verdi")
	assert_ne(str(save.shop_gift(DAY)["error"]), "")
	assert_eq(save.gold(), gold)
	assert_eq(ShopRules.claimable_count(save.data, DAY), 0)
	assert_eq(ShopRules.claimable_count(save.data, "2026-12-12"), 1)


func test_costume_showcase_is_weekly_with_prices() -> void:
	var showcase := ShopRules.costumes(DAY)
	assert_eq(showcase.size(), 6)
	assert_eq(showcase, ShopRules.costumes("2026-12-13"), "aynı hafta aynı vitrin")
	var epic := 0
	for entry in showcase:
		var rarity_id := CostumeRules.rarity_of(str(entry["id"]))
		assert_ne(rarity_id, "legendary", "efsanevi satılmaz")
		assert_eq(str(entry["currency"]), "gems", "kostüm yalnızca Mavi Elmas ile")
		assert_eq(CostumeRules.costume(str(entry["id"]))["source"], "shop", "sezon kostümü satılmaz")
		if rarity_id == "epic":
			epic += 1
			assert_eq(int(entry["price"]), 350)
		else:
			assert_eq(int(entry["price"]), 150)
	assert_eq(epic, 1)


func test_buy_costume_with_gems() -> void:
	var save := _save()
	var entry: Dictionary = ShopRules.costumes(DAY)[0]
	var id := str(entry["id"])
	var currency := str(entry["currency"])
	assert_ne(str(save.shop_costume(id, DAY)["error"]), "", "para yokken alınmaz")
	(save.data["wallet"] as Dictionary)[currency] = int(entry["price"]) + 3
	assert_eq(str(save.shop_costume(id, DAY)["error"]), "")
	assert_eq(WalletRules.amount(save.data, currency), 3)
	assert_true((CostumeRules.state_of(save.data)["owned"] as Array).has(id))
	assert_eq(str(save.shop_costume(id, DAY)["error"]), "Bu kostüm zaten sende")
	assert_eq(WalletRules.amount(save.data, currency), 3)


func test_page_shows_offers_and_marks_bought() -> void:
	var holder: Control = add_child_autofree(Control.new())
	var page := ShopPage.new()
	holder.add_child(page)
	page.show_progress({"shop": {"day": DAY, "bought": ["tuy_5"], "gift_day": DAY}}, DAY)
	var grid := page.find_child("Offers", true, false)
	assert_not_null(grid)
	assert_eq(grid.get_child_count(), 6, "hediye + 5 teklif")
	assert_false(page.find_child("Buy_tuy_5", true, false) is Button, "alınan teklifte düğme yok")
	assert_false(page.find_child("Gift", true, false) is Button, "alınan hediyede düğme yok")
	assert_true(page.find_child("GiftCard", true, false).find_child("Odds", true, false) is Button,
			"hediye sandığında olasılık düğmesi")
	assert_true(page.find_child("Offer_sandik_altin", true, false).find_child("Odds", true, false) is Button,
			"Altın Sandık kartında olasılık düğmesi")
	page.open_odds("gold")
	var odds := page.find_child("ChestOddsModal", true, false) as ChestOddsModal
	assert_true(odds.is_open())
	assert_gt(odds.find_child("Rows", true, false).get_child_count(), 2)
	var featured := page.find_child("BuyFeatured", true, false) as Button
	assert_not_null(featured)
	assert_eq((page.find_child("FeaturedName", true, false) as Label).text, ShopRules.title_of(ShopRules.featured(DAY)))
	page.select_tab(1)
	assert_not_null(page.find_child("Costumes", true, false))
	assert_eq(page.find_child("Costumes", true, false).get_child_count(), 6)
	await wait_process_frames(1)
