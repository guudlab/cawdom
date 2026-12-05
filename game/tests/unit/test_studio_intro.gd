extends GutTest
## Açılıştaki stüdyo logosu: ne zaman gösterilir, boot splash ile hizası.


func after_each() -> void:
	StudioIntro.skip = false


func test_shown_only_on_normal_menu_launch() -> void:
	assert_true(StudioIntro.wanted(LaunchArgs.MODE_MENU, false))
	assert_false(StudioIntro.wanted(LaunchArgs.MODE_MENU, true), "ekransız süreç")
	assert_false(StudioIntro.wanted(LaunchArgs.MODE_SERVER, false))
	assert_false(StudioIntro.wanted(LaunchArgs.MODE_SOLO, false))
	assert_false(StudioIntro.wanted(LaunchArgs.MODE_CLIENT, false))
	StudioIntro.skip = true
	assert_false(StudioIntro.wanted(LaunchArgs.MODE_MENU, false), "araçlar kapatabilir")


func test_logo_matches_boot_splash_placement() -> void:
	# Boot splash tuvali ekrana tam oturduğunda logo 880 piksel ve ortada.
	var rect := StudioIntro.logo_rect(StudioIntro.SPLASH_SIZE)
	assert_almost_eq(rect.size.x, 880.0, 0.01)
	assert_almost_eq(rect.get_center().x, 800.0, 0.01)
	assert_almost_eq(rect.get_center().y, 450.0, 0.01)
	# Geniş telefonda yükseklik sınırlar, logo yine ortada kalır.
	var wide := StudioIntro.logo_rect(Vector2(1560, 720))
	assert_almost_eq(wide.size.x, 880.0 * 720.0 / 900.0, 0.01)
	assert_almost_eq(wide.get_center().x, 780.0, 0.01)


func test_boot_splash_uses_studio_logo_and_paper_color() -> void:
	assert_eq(ProjectSettings.get_setting("application/boot_splash/image"),
			"res://assets/brand/guudlab/guudlab_splash.png")
	var bg: Color = ProjectSettings.get_setting("application/boot_splash/bg_color")
	assert_almost_eq(bg.r, StudioIntro.PAPER.r, 0.005)
	assert_almost_eq(bg.g, StudioIntro.PAPER.g, 0.005)
	assert_almost_eq(bg.b, StudioIntro.PAPER.b, 0.005)


func test_layers_exist_and_stay_inside_logo() -> void:
	for file: String in ["guudlab_badge", "guudlab_monster", "guudlab_wordmark", "guudlab_splash"]:
		assert_true(ResourceLoader.exists(StudioIntro.DIR + file + ".png"), file)
	var whole := Rect2(Vector2.ZERO, StudioIntro.LOGO_SIZE)
	for rect: Rect2 in [StudioIntro.BADGE_RECT, StudioIntro.MONSTER_RECT, StudioIntro.WORDMARK_RECT]:
		assert_true(whole.encloses(rect))


func test_intro_is_short() -> void:
	assert_lt(StudioIntro.total_seconds(), 4.0)


func test_ios_launch_screen_scales_logo_like_boot_splash() -> void:
	# iOS açılış ekranı (storyboard) "Same as Logo" ayarında logoyu ölçeklemeden
	# ortalar; telefonda logo önce küçük görünüp sonra büyür. "Scale to Fit" (2)
	# motorun boot splash'i ve StudioIntro ile aynı boyutu verir.
	var presets := ConfigFile.new()
	assert_eq(presets.load("res://export_presets.cfg"), OK)
	assert_eq(presets.get_value("preset.0", "platform"), "iOS")
	assert_eq(presets.get_value("preset.0.options", "storyboard/image_scale_mode"), 2)
	# Boot splash oranı koruyarak sığdırır (Keep).
	assert_eq(ProjectSettings.get_setting("application/boot_splash/stretch_mode"), 1)
