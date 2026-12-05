extends GutTest


func test_health_color_follows_the_health() -> void:
	var full := HudBar.health_fill(1.0)
	var half := HudBar.health_fill(0.4)
	var low := HudBar.health_fill(0.1)
	assert_eq(full[0], ButtonSkin.color(ButtonSkin.Role.POSITIVE, "top"))
	assert_eq(half[0], ButtonSkin.color(ButtonSkin.Role.PRIMARY, "top"))
	assert_eq(low[0], ButtonSkin.color(ButtonSkin.Role.DANGER, "top"))


func test_damage_leaves_a_trail_that_melts() -> void:
	var bar := HudBar.new(200.0, 24.0)
	add_child_autofree(bar)
	bar.ratio = 0.4
	assert_eq(bar.trail, 1.0, "iz önce kaybedilen canın ucunda kalır")
	bar._process(HudBar.TRAIL_HOLD * 0.5)
	assert_eq(bar.trail, 1.0, "bekleme süresinde erimez")
	for i in 60:
		bar._process(0.05)
	assert_almost_eq(bar.trail, 0.4, 0.0001, "sonunda cana iner")


func test_healing_moves_the_trail_with_the_bar() -> void:
	var bar := HudBar.new(200.0, 24.0)
	add_child_autofree(bar)
	bar.ratio = 0.3
	for i in 60:
		bar._process(0.05)
	bar.ratio = 0.8
	assert_eq(bar.trail, 0.8)


func test_bar_text_is_readable() -> void:
	var bar := HudBar.new(214.0, 30.0, 4, 20)
	add_child_autofree(bar)
	bar.set_text("40 / 100")
	assert_eq(bar.label.text, "40 / 100")
	assert_gte(bar.label.get_theme_font_size("font_size"), Ui.TEXT_MIN)


func test_wave_trail_fits_every_wave() -> void:
	var trail := WaveTrail.new()
	add_child_autofree(trail)
	var bosses: Array[int] = [4]
	trail.set_progress(5, 1, bosses, 0.4)
	assert_eq(trail.fill, 0.4)
	# Bütün dilimler çubuğun içinde kalır ve birbirine binmez.
	for i in 5:
		var rect := trail.segment_rect(i)
		assert_gte(rect.position.x, WaveTrail.EDGE)
		assert_lte(rect.end.x, WaveTrail.WIDTH - WaveTrail.EDGE + 0.01)
		if i > 0:
			assert_gt(rect.position.x, trail.segment_rect(i - 1).end.x)


func test_medal_card_shows_name_and_ring() -> void:
	var card := MedalCard.new()
	add_child_autofree(card)
	card.set_player_name("Kaan")
	card.ring_color = Ui.CYAN
	assert_eq(card.ring_color, Ui.CYAN)
	assert_not_null(card.bar)
	assert_not_null(card.heart)
	# Portre kartın içinde kalır.
	assert_lte(card.portrait.position.x + card.portrait.size.x, card.custom_minimum_size.x)


func test_wave_banner_parts_are_readable() -> void:
	var banner := WaveBanner.new()
	add_child_autofree(banner)
	banner.set_number(2, "DALGA")
	assert_eq(banner.title.text, "2")
	assert_eq(banner.unit.text, "DALGA")
	assert_gte(banner.left_label.get_theme_font_size("font_size"), Ui.TEXT_MIN)
	assert_not_null(banner.trail)
	# Çubuk ve yazı rozet ile boss portresinin arasında kalır.
	assert_gte(banner.trail.position.x, WaveBanner.BADGE - WaveBanner.BADGE_OUT)
	assert_lte(banner.trail.position.x + WaveTrail.WIDTH, banner.portrait.position.x)
	# Oda kodu çipine girmesin: kart bundan geniş olmamalı.
	assert_lte(banner.custom_minimum_size.x, 390.0)


func test_wave_banner_shrinks_long_floor_numbers() -> void:
	var banner := WaveBanner.new()
	add_child_autofree(banner)
	banner.set_number(7, "KAT")
	var one := banner.title.get_theme_font_size("font_size")
	banner.set_number(125, "KAT")
	assert_lt(banner.title.get_theme_font_size("font_size"), one)


func test_wave_banner_turns_hot_before_the_boss() -> void:
	var banner := WaveBanner.new()
	add_child_autofree(banner)
	assert_false(banner.hot)
	banner.set_hot(true)
	assert_true(banner.hot)
	assert_eq(banner.left_label.get_theme_color("font_color"), WaveBanner.HOT_TEXT)
	banner.set_hot(false)
	assert_eq(banner.left_label.get_theme_color("font_color"), Ui.INK)
	assert_eq(banner.portrait.rotation, 0.0)


func test_wave_fill_follows_the_kills() -> void:
	var banner := WaveBanner.new()
	add_child_autofree(banner)
	assert_eq(banner.wave_fill(0, 0, false), 0.0, "arada dolgu yok")
	assert_eq(banner.wave_fill(0, 4, true), 0.0)
	assert_almost_eq(banner.wave_fill(0, 3, true), 0.25, 0.0001)
	assert_almost_eq(banner.wave_fill(0, 1, true), 0.75, 0.0001)
	# Sonradan düşman eklenirse dolgu geri gitmez.
	assert_almost_eq(banner.wave_fill(0, 2, true), 0.75, 0.0001)
	assert_eq(banner.wave_fill(0, 0, true), 1.0)
	# Yeni dalgada sayım baştan başlar.
	assert_eq(banner.wave_fill(1, 0, false), 0.0)
	assert_eq(banner.wave_fill(1, 5, true), 0.0)


func test_boss_callout_shows_intro_and_defeat() -> void:
	var callout := BossCallout.new()
	add_child_autofree(callout)
	callout.show_intro("Sis Canavarı", "Bataklığın dibinden bir şey yükseliyor", "boss_fog_beast")
	assert_true(callout.visible)
	assert_eq(callout.shown_style, BossCallout.Style.INTRO)
	assert_eq(callout.shown_texts()[0], "BOSS GELİYOR")
	assert_eq(callout.shown_texts()[1], "Sis Canavarı")
	callout.show_defeat("Sis Canavarı", "Sisli Bataklık temizlendi", "boss_fog_beast")
	assert_eq(callout.shown_style, BossCallout.Style.DEFEAT)
	assert_eq(callout.shown_texts()[0], "BOSS YENİLDİ")
	assert_eq(callout.shown_count, 2)
	assert_eq(callout.mouse_filter, Control.MOUSE_FILTER_IGNORE)
