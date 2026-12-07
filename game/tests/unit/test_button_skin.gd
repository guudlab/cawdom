extends GutTest


## WCAG karşıtlık oranı (1: aynı renk, 21: siyah-beyaz). Parlaklık doğrusal
## renk uzayında ölçülür.
func _contrast(a: Color, b: Color) -> float:
	var first := a.srgb_to_linear().get_luminance()
	var second := b.srgb_to_linear().get_luminance()
	return (maxf(first, second) + 0.05) / (minf(first, second) + 0.05)


func test_every_role_has_all_colors() -> void:
	for role: ButtonSkin.Role in ButtonSkin.Role.values():
		assert_true(ButtonSkin.COLORS.has(role), "rol %d tanımlı değil" % role)
		for key: String in ["top", "bottom", "lip", "text", "text_outline"]:
			assert_true((ButtonSkin.COLORS[role] as Dictionary).has(key), "rol %d: %s yok" % [role, key])


func test_text_is_readable_on_every_role() -> void:
	# Yazı açık renkli yüzün üstünde de okunsun diye koyu bir dış çizgi taşır.
	for role: ButtonSkin.Role in ButtonSkin.Role.values():
		var ratio := _contrast(ButtonSkin.text_color(role), ButtonSkin.text_outline_color(role))
		assert_gt(ratio, 4.5, "rol %d: yazı ile dış çizgisi arasındaki karşıtlık" % role)


func test_face_gets_darker_towards_the_lip() -> void:
	for role: ButtonSkin.Role in ButtonSkin.Role.values():
		var top := ButtonSkin.color(role, "top").get_luminance()
		var bottom := ButtonSkin.color(role, "bottom").get_luminance()
		var lip := ButtonSkin.color(role, "lip").get_luminance()
		assert_gt(top, bottom, "rol %d: yüzün üstü altından açık olmalı" % role)
		assert_gt(bottom, lip, "rol %d: alt kenar yüzden koyu olmalı" % role)


func test_small_buttons_have_rounded_plate_corners() -> void:
	var box := Vector2(206.0, 66.0)
	assert_almost_eq(ButtonSkin.radius(box), (66.0 - ButtonSkin.DROP) * ButtonSkin.CORNER_RATIO, 0.001)


func test_big_buttons_keep_a_capped_corner() -> void:
	assert_eq(ButtonSkin.radius(Vector2(362.0, 122.0)), ButtonSkin.MAX_RADIUS)


func test_every_role_has_a_darker_edge_than_its_face() -> void:
	for role: ButtonSkin.Role in ButtonSkin.COLORS:
		var edge := ButtonSkin.color(role, "edge")
		var face := ButtonSkin.color(role, "bottom")
		assert_lt(edge.get_luminance(), face.get_luminance(), "rol %d" % role)


func test_inner_radius_stays_inside_the_outline() -> void:
	assert_almost_eq(ButtonSkin.inner_radius(60.0), 60.0 - ButtonSkin.OUTLINE - ButtonSkin.INSET, 0.001)


func test_button_text_gets_a_flat_shadow_layer() -> void:
	var button := Ui.button("Kahramanlar")
	add_child_autofree(button)
	var shadow := button.get_node_or_null(^"TextShadow") as ButtonTextShadow
	assert_not_null(shadow)
	assert_true(shadow.show_behind_parent)
	assert_gt(shadow.get_index(), button.get_node(^"Face").get_index())


func test_round_buttons_are_full_circles() -> void:
	var side := 168.0
	assert_eq(ButtonSkin.radius(Vector2(side, side + ButtonSkin.DROP), true), side * 0.5)


func test_pressed_face_stays_above_the_base() -> void:
	assert_gt(ButtonSkin.SINK, 0.0)
	assert_lt(ButtonSkin.SINK, ButtonSkin.DROP)


func test_button_gets_a_face_with_its_role() -> void:
	var button := Ui.button("Dene", ButtonSkin.Role.POSITIVE)
	var face := button.get_node_or_null(^"Face") as ButtonFace
	assert_not_null(face)
	assert_eq(face.role, ButtonSkin.Role.POSITIVE)
	Ui.set_button_role(button, ButtonSkin.Role.QUIET)
	assert_eq(face.role, ButtonSkin.Role.QUIET)
	assert_eq(button.get_theme_color("font_color"), ButtonSkin.text_color(ButtonSkin.Role.QUIET))
	button.free()


func test_content_sits_above_the_lip() -> void:
	var button := Ui.button("Dene")
	var rest := button.get_theme_stylebox("normal")
	var down := button.get_theme_stylebox("pressed")
	assert_eq(rest.content_margin_bottom - rest.content_margin_top, ButtonSkin.DROP)
	# Basılınca içerik gövdeyle birlikte iner; toplam boşluk değişmez.
	assert_eq(down.content_margin_top - rest.content_margin_top, ButtonSkin.SINK)
	assert_eq(down.content_margin_top + down.content_margin_bottom,
		rest.content_margin_top + rest.content_margin_bottom)
	button.free()


func test_icon_button_is_a_full_touch_target() -> void:
	var button := Ui.icon_button("close", ButtonSkin.Role.DANGER)
	assert_gte(button.custom_minimum_size.x, Ui.TOUCH_MIN)
	assert_gte(button.custom_minimum_size.y, Ui.TOUCH_MIN)
	# İç boşluk ayarı rolü bozmaz.
	assert_eq((button.get_node(^"Face") as ButtonFace).role, ButtonSkin.Role.DANGER)
	button.free()
