extends GutTest


func test_every_sound_has_a_file() -> void:
	for sound in SfxCatalog.names():
		assert_true(ResourceLoader.exists(SfxCatalog.path(sound)), "%s dosyası yok" % sound)


func test_every_file_is_in_the_catalog() -> void:
	var dir := DirAccess.open(SfxCatalog.DIR)
	assert_not_null(dir)
	for file in dir.get_files():
		if file.ends_with(".wav"):
			assert_true(SfxCatalog.has(StringName(file.get_basename())), "%s katalogda yok" % file)


func test_settings_are_sensible() -> void:
	for sound in SfxCatalog.names():
		assert_between(SfxCatalog.volume_db(sound), -24.0, 0.0, "%s ses düzeyi" % sound)
		assert_between(SfxCatalog.pitch_jitter(sound), 0.0, 0.15, "%s perde oynaması" % sound)
		assert_gt(SfxCatalog.min_gap_ms(sound), 0, "%s en kısa aralık" % sound)


func test_unknown_sound_has_neutral_settings() -> void:
	assert_false(SfxCatalog.has(&"yok"))
	assert_eq(SfxCatalog.volume_db(&"yok"), 0.0)
	assert_eq(SfxCatalog.min_gap_ms(&"yok"), 0)


func test_limiter_allows_first_play() -> void:
	var limiter := SfxLimiter.new()
	assert_true(limiter.allow(&"hit", 0, 45))


func test_limiter_blocks_repeats_inside_the_gap() -> void:
	var limiter := SfxLimiter.new()
	assert_true(limiter.allow(&"hit", 1000, 45))
	assert_false(limiter.allow(&"hit", 1010, 45))
	assert_false(limiter.allow(&"hit", 1044, 45))
	assert_true(limiter.allow(&"hit", 1045, 45))


func test_limiter_blocked_play_does_not_extend_the_gap() -> void:
	var limiter := SfxLimiter.new()
	assert_true(limiter.allow(&"hit", 1000, 45))
	assert_false(limiter.allow(&"hit", 1040, 45))
	# Reddedilen deneme sayacı sıfırlamaz; ilk çalıştan 45 ms sonra yine çalar.
	assert_true(limiter.allow(&"hit", 1046, 45))


func test_limiter_tracks_sounds_separately() -> void:
	var limiter := SfxLimiter.new()
	assert_true(limiter.allow(&"hit", 1000, 45))
	assert_true(limiter.allow(&"swing", 1001, 90))
	assert_false(limiter.allow(&"swing", 1050, 90))
	assert_true(limiter.allow(&"hit", 1050, 45))


func test_setting_toggle_text() -> void:
	var before := LocalProfile.sound
	LocalProfile.sound = true
	assert_eq(SettingToggle.text(SettingToggle.SOUND), "Ses: Açık")
	LocalProfile.sound = false
	assert_eq(SettingToggle.text(SettingToggle.SOUND), "Ses: Kapalı")
	LocalProfile.sound = before


func test_every_weapon_and_skill_has_a_sound() -> void:
	for hero in HeroCatalog.count():
		var attack := SfxCatalog.attack_sound(WeaponStats.for_hero(hero).id)
		var skill := SfxCatalog.skill_sound(SkillStats.for_hero(hero).id)
		assert_true(SfxCatalog.has(attack), "kahraman %d saldırı sesi" % hero)
		assert_true(SfxCatalog.has(skill), "kahraman %d özel güç sesi" % hero)


func test_weapon_sounds_differ() -> void:
	assert_eq(SfxCatalog.attack_sound("sword"), &"swing")
	assert_eq(SfxCatalog.attack_sound("bow"), &"bow_shot")
	assert_eq(SfxCatalog.attack_sound("staff"), &"staff_cast")
	assert_eq(SfxCatalog.skill_sound("spin"), &"skill")
	assert_eq(SfxCatalog.skill_sound("frost_fan"), &"frost_fan")
	assert_eq(SfxCatalog.skill_sound("meteor"), &"meteor")
