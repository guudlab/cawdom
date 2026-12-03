extends GutTest
## Pencere stili (WindowSkin) ve eşya ikonları (ItemIcons).


func _contrast(a: Color, b: Color) -> float:
	var first := a.srgb_to_linear().get_luminance()
	var second := b.srgb_to_linear().get_luminance()
	return (maxf(first, second) + 0.05) / (minf(first, second) + 0.05)


func test_every_style_has_every_color() -> void:
	var keys: Array = (WindowSkin.PALETTES[WindowSkin.Style.PARCHMENT] as Dictionary).keys()
	for style: WindowSkin.Style in WindowSkin.Style.values():
		assert_true(WindowSkin.NAMES.has(style), "stil %d adsız" % style)
		for key in keys:
			assert_true((WindowSkin.PALETTES[style] as Dictionary).has(key), "stil %d: %s yok" % [style, key])


func test_text_is_readable_in_every_style() -> void:
	# Pencere yazısı hem iç yüzeyde hem kart kutusunda okunmalı (WCAG AA: 4,5).
	for style: WindowSkin.Style in WindowSkin.Style.values():
		var palette: Dictionary = WindowSkin.PALETTES[style]
		for ground: String in ["face", "face_shade", "card"]:
			assert_gt(_contrast(palette["ink"], palette[ground]), 4.5, "stil %d: ink / %s" % [style, ground])
			assert_gt(_contrast(palette["heading"], palette[ground]), 3.0, "stil %d: heading / %s" % [style, ground])


func test_ink_keeps_alpha_and_leaves_other_colors() -> void:
	var faded := WindowSkin.ink_for(Color(Ui.CREAM, 0.5))
	assert_almost_eq(faded.a, 0.5, 0.001)
	assert_eq(WindowSkin.ink_for(Color("c050ff")), Color("c050ff"))


func test_every_item_template_and_material_has_an_icon() -> void:
	for entry: Dictionary in GameData.table("items").get("templates", []):
		var id := str(entry.get("id", ""))
		assert_true(ItemIcons.TEMPLATES.has(id), "eşya ikonsuz: " + id)
		assert_not_null(ItemIcons.for_template(id), "ikon dosyası yok: " + id)
	for slot in GearRules.SLOTS:
		assert_not_null(ItemIcons.for_slot(slot), "yuva ikonsuz: " + slot)
	for id: String in LootRules.material_ids():
		assert_true(ItemIcons.MATERIALS.has(id), "malzeme ikonsuz: " + id)
		assert_not_null(ItemIcons.for_material(id), "ikon dosyası yok: " + id)


func test_octagon_has_eight_corners_inside_the_rect() -> void:
	var rect := Rect2(10, 20, 300, 200)
	var points := WindowFrame.octagon(rect, 26.0)
	assert_eq(points.size(), 8)
	for point in points:
		assert_true(rect.grow(0.01).has_point(point), "köşe dışarıda: %s" % point)
