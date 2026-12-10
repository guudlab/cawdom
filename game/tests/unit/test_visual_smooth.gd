extends GutTest


func test_turn_takes_short_way_and_converges() -> void:
	# 170° → -170° kısa yoldan (20°) döner, ters yönden dolanmaz.
	var angle := deg_to_rad(170.0)
	var target := deg_to_rad(-170.0)
	angle = VisualSmooth.turn(angle, target, 1.0 / 60.0)
	assert_gt(absf(angle), deg_to_rad(170.0) - 0.001)
	for i in 60:
		angle = VisualSmooth.turn(angle, target, 1.0 / 60.0)
	assert_almost_eq(angle_difference(angle, target), 0.0, 0.01)


func test_turn_is_frame_rate_independent() -> void:
	var at_60 := 0.0
	for i in 6:
		at_60 = VisualSmooth.turn(at_60, 1.0, 1.0 / 60.0)
	var at_120 := 0.0
	for i in 12:
		at_120 = VisualSmooth.turn(at_120, 1.0, 1.0 / 120.0)
	assert_almost_eq(at_60, at_120, 0.001)


func test_shader_bank_reuses_shader_for_same_code() -> void:
	var code := "shader_type canvas_item;\nvoid fragment() { COLOR = vec4(1.0); }\n"
	assert_same(ShaderBank.of(code), ShaderBank.of(code))
