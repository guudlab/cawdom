extends GutTest


func test_name_is_trimmed_and_limited() -> void:
	assert_eq(ProfileRules.clean_name("  Kaan  "), "Kaan")
	var long := ProfileRules.clean_name("abcdefghijklmnopqrstuvwxyz")
	assert_eq(long.length(), ProfileRules.NAME_MAX_LENGTH)
	assert_eq(long, "abcdefghijkl")


func test_name_keeps_turkish_letters() -> void:
	assert_eq(ProfileRules.clean_name("Çağrı Öz"), "Çağrı Öz")


func test_name_drops_control_and_invisible_characters() -> void:
	assert_eq(ProfileRules.clean_name("Ka\nan\t"), "Kaan")
	# Yön değiştiren görünmez işaretler (ad taklidi için kullanılabilir).
	assert_eq(ProfileRules.clean_name("Ka" + char(0x202E) + "an" + char(0x200B)), "Kaan")


func test_empty_name_stays_empty() -> void:
	assert_eq(ProfileRules.clean_name("   "), "")
	assert_eq(ProfileRules.clean_name(""), "")


func test_cut_name_has_no_trailing_space() -> void:
	# 12. karakter boşluğa denk gelirse sonda boşluk kalmamalı.
	assert_eq(ProfileRules.clean_name("abcdefghijk lmn"), "abcdefghijk")


func test_invalid_hero_falls_back_to_first() -> void:
	assert_eq(ProfileRules.clean_hero(-1), 0)
	assert_eq(ProfileRules.clean_hero(HeroCatalog.count()), 0)
	assert_eq(ProfileRules.clean_hero(1), 1)
