extends GutTest


func test_every_track_has_a_file() -> void:
	for track in MusicCatalog.names():
		assert_true(ResourceLoader.exists(MusicCatalog.path(track)), "%s dosyası yok" % track)


func test_every_file_is_in_the_catalog() -> void:
	var dir := DirAccess.open(MusicCatalog.DIR)
	assert_not_null(dir)
	for file in dir.get_files():
		if file.get_extension() == "ogg":
			assert_true(MusicCatalog.has(StringName(file.get_basename())), "%s katalogda yok" % file)


func test_tracks_loop() -> void:
	for track in MusicCatalog.names():
		var stream := load(MusicCatalog.path(track)) as AudioStreamOggVorbis
		assert_not_null(stream, "%s yüklenmedi" % track)
		if stream != null:
			assert_true(stream.loop, "%s döngü değil" % track)


func test_music_sits_below_effects() -> void:
	for track in MusicCatalog.names():
		assert_between(MusicCatalog.volume_db(track), -24.0, -4.0, "%s ses düzeyi" % track)


func test_lobby_plays_outside_a_hunt() -> void:
	assert_eq(MusicCatalog.track_for(false, HuntRules.Phase.FIGHT, true, false), MusicCatalog.LOBBY)


func test_hunt_music_during_normal_waves() -> void:
	assert_eq(MusicCatalog.track_for(true, HuntRules.Phase.WAITING, false, false), MusicCatalog.HUNT)
	assert_eq(MusicCatalog.track_for(true, HuntRules.Phase.INTERMISSION, false, false), MusicCatalog.HUNT)
	assert_eq(MusicCatalog.track_for(true, HuntRules.Phase.FIGHT, false, false), MusicCatalog.HUNT)


func test_boss_music_from_the_warning_on() -> void:
	assert_eq(MusicCatalog.track_for(true, HuntRules.Phase.INTERMISSION, true, false), MusicCatalog.BOSS)
	assert_eq(MusicCatalog.track_for(true, HuntRules.Phase.FIGHT, true, false), MusicCatalog.BOSS)


func test_results_music_when_the_hunt_ends() -> void:
	assert_eq(MusicCatalog.track_for(true, HuntRules.Phase.VICTORY, true, false), MusicCatalog.RESULTS)
	assert_eq(MusicCatalog.track_for(true, HuntRules.Phase.DEFEAT, false, false), MusicCatalog.RESULTS)
	# Sonuç ekranı açık kaldıkça yeni av başlasa da sonuç müziği sürer.
	assert_eq(MusicCatalog.track_for(true, HuntRules.Phase.FIGHT, false, true), MusicCatalog.RESULTS)


func test_music_toggle_text() -> void:
	var before := LocalProfile.music
	LocalProfile.music = true
	assert_eq(SettingToggle.text(SettingToggle.MUSIC), "Müzik: Açık")
	LocalProfile.music = false
	assert_eq(SettingToggle.text(SettingToggle.MUSIC), "Müzik: Kapalı")
	LocalProfile.music = before
