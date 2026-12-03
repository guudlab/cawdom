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
	var bosses: Array[int] = [3]
	trail.set_progress(4, 1, bosses)
	assert_eq(trail.custom_minimum_size.x, WaveTrail.width_for(4))
	assert_gt(WaveTrail.width_for(5), WaveTrail.width_for(4))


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
	assert_gte(banner.title.get_theme_font_size("font_size"), Ui.TEXT_MIN)
	assert_gte(banner.left_label.get_theme_font_size("font_size"), Ui.TEXT_MIN)
	assert_not_null(banner.trail)
