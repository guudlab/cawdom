extends GutTest


func test_companion_only_for_lonely_host() -> void:
	assert_eq(CompanionRules.desired_count(true, true, 1, 3), Balance.SOLO_COMPANIONS)
	assert_eq(CompanionRules.desired_count(true, true, 2, 2), 0, "arkadaş katılınca yoldaş çıkar")
	assert_eq(CompanionRules.desired_count(false, true, 1, 3), 0, "adanmış sunucuda yoldaş yok")
	assert_eq(CompanionRules.desired_count(true, false, 1, 3), 0, "ayar kapalı")
	assert_eq(CompanionRules.desired_count(true, true, 1, 0), 0, "boş yuva yok")


func test_companion_ids_are_negative_and_unique() -> void:
	assert_true(CompanionRules.is_companion(-1))
	assert_false(CompanionRules.is_companion(0))
	assert_false(CompanionRules.is_companion(1))
	assert_eq(CompanionRules.next_id([1]), -1)
	assert_eq(CompanionRules.next_id([1, -1]), -2)


func test_pick_hero_avoids_taken_heroes() -> void:
	assert_eq(CompanionRules.pick_hero([0]), 1, "Şövalyenin yanına Okçu")
	assert_eq(CompanionRules.pick_hero([1]), 2, "Okçunun yanına Büyücü")
	assert_eq(CompanionRules.pick_hero([1, 2]), 0)
	assert_true(CompanionRules.pick_hero([0, 1, 2]) in [0, 1, 2])


func test_duel_fills_both_teams_with_bots() -> void:
	assert_eq(CompanionRules.duel_count(true, 1, 1, 3), 1, "1v1 tek başına: 1 rakip bot")
	assert_eq(CompanionRules.duel_count(true, 1, 2, 2), 0, "1v1 arkadaşla: bot yok")
	assert_eq(CompanionRules.duel_count(true, 2, 1, 3), 3, "2v2 tek başına: 3 bot")
	assert_eq(CompanionRules.duel_count(true, 2, 2, 2), 2, "2v2 iki kişi: 2 bot")
	assert_eq(CompanionRules.duel_count(true, 2, 4, 0), 0)
	assert_eq(CompanionRules.duel_count(false, 2, 1, 3), 0, "adanmış sunucuda bot yok")


func test_rival_names_never_say_bot() -> void:
	# Düello ve kapışmadaki yapay zekâ gerçek oyuncu adı taşır.
	for name in RivalNames.NAMES:
		assert_false(name.to_lower().contains("bot"), name)
		assert_eq(ProfileRules.clean_name(name), name, "takma ad kurallarına uyar: " + name)
	var picked := RivalNames.pick(9, 42)
	assert_eq(picked.size(), 9)
	var unique: Dictionary = {}
	for name in picked:
		unique[name] = true
	assert_eq(unique.size(), 9, "aynı maçta aynı ad iki kez çıkmaz")
	assert_eq(RivalNames.pick(9, 42), picked, "aynı tohum aynı adlar")
	assert_false(RivalNames.pick(3, 1, ["AyazKurt"] as Array[String]).has("AyazKurt"))
	assert_eq(DuelRules.seats(1), 2)
	assert_eq(DuelRules.seats(2), 4)
