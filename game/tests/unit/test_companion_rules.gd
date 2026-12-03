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
