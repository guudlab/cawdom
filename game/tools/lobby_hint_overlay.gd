extends Control
## TASLAK: Sezon Yolu karosunun etrafını karartıp altın ışıkla çevreler, el ve
## balon ekler. Gerçek sürümde el aşağı yukarı sallanır.


func setup(target: Rect2, hand_svg: String) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := get_viewport().get_visible_rect().size
	var pad := 6.0
	var hole := target.grow(pad)
	# Karartma: deliğin dört yanı.
	for r: Rect2 in [Rect2(0, 0, view.x, hole.position.y), Rect2(0, hole.end.y, view.x, view.y - hole.end.y),
			Rect2(0, hole.position.y, hole.position.x, hole.size.y), Rect2(hole.end.x, hole.position.y, view.x - hole.end.x, hole.size.y)]:
		var shade := ColorRect.new()
		shade.color = Color(0.08, 0.05, 0.18, 0.55)
		shade.position = r.position
		shade.size = r.size
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(shade)
	# Altın parıltı çerçeve.
	var ring := Panel.new()
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.set_border_width_all(5)
	style.border_color = Color("ffe27a")
	style.set_corner_radius_all(26)
	style.shadow_color = Color(1.0, 0.85, 0.35, 0.8)
	style.shadow_size = 18
	ring.add_theme_stylebox_override("panel", style)
	ring.position = hole.position
	ring.size = hole.size
	add_child(ring)
	# Balon (tile'ın sağında, kuyruğu sola).
	var bubble := Ui.panel(Ui.padded(Ui.cream_card(18.0), 22, 10, 22, 12))
	var label := Ui.text("Ödüllerin seni bekliyor!\nSezon Yolu'na dokun", 22, Ui.INK, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.add_child(label)
	add_child(bubble)
	bubble.reset_size()
	bubble.position = Vector2(hole.end.x + 200, hole.position.y + hole.size.y * 0.5 - bubble.size.y * 0.5 - 70)
	var tail := Polygon2D.new()
	tail.color = Ui.CREAM
	var edge := bubble.position + Vector2(4, bubble.size.y * 0.5)
	tail.polygon = PackedVector2Array([edge + Vector2(0, -14), edge + Vector2(0, 14), edge + Vector2(-18, 0)])
	add_child(tail)
	# El: parmak ucu karonun sağ üst çeyreğinde.
	var svg := FileAccess.get_file_as_string(hand_svg).replace("#000000", "#2b1d44")
	var image := Image.new()
	image.load_svg_from_string(svg, 120.0 / 32.0)
	var tip := Vector2(hole.position.x + hole.size.x * 0.86, hole.position.y + hole.size.y * 0.3)
	for i in 2:
		var hand := TextureRect.new()
		hand.texture = ImageTexture.create_from_image(image)
		hand.size = Vector2(120, 120)
		hand.pivot_offset = Vector2(120 * 0.44, 120 * 0.06)
		hand.rotation_degrees = 200.0
		hand.position = tip - hand.pivot_offset + (Vector2(6, 10) if i == 0 else Vector2.ZERO)
		if i == 0:
			hand.modulate = Color(0.1, 0.05, 0.2, 0.35)
		add_child(hand)
	# Dokunma halkası.
	var ripple := Panel.new()
	var rs := StyleBoxFlat.new()
	rs.draw_center = false
	rs.set_border_width_all(4)
	rs.border_color = Color(1, 1, 1, 0.8)
	rs.set_corner_radius_all(40)
	ripple.add_theme_stylebox_override("panel", rs)
	ripple.size = Vector2(80, 40)
	ripple.position = tip - ripple.size * 0.5
	add_child(ripple)
