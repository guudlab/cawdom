extends GutTest

const CENTER: Vector2 = Vector2(200, 500)


func test_zero_inside_dead_zone() -> void:
	assert_eq(JoystickMath.vector(CENTER, CENTER + Vector2(5, 0), 100.0, 0.12), Vector2.ZERO)


func test_full_strength_at_radius() -> void:
	var v := JoystickMath.vector(CENTER, CENTER + Vector2(100, 0), 100.0, 0.12)
	assert_almost_eq(v.x, 1.0, 0.0001)
	assert_almost_eq(v.y, 0.0, 0.0001)


func test_never_exceeds_one_beyond_radius() -> void:
	var v := JoystickMath.vector(CENTER, CENTER + Vector2(-400, 300), 100.0, 0.12)
	assert_almost_eq(v.length(), 1.0, 0.0001)


func test_strength_grows_smoothly_after_dead_zone() -> void:
	var v := JoystickMath.vector(CENTER, CENTER + Vector2(0, 56), 100.0, 0.12)
	assert_almost_eq(v.y, 0.5, 0.0001)
	assert_eq(v.x, 0.0)


func test_down_on_screen_is_positive_y() -> void:
	var v := JoystickMath.vector(CENTER, CENTER + Vector2(0, 100), 100.0, 0.12)
	assert_gt(v.y, 0.0)


func test_zero_radius_is_safe() -> void:
	assert_eq(JoystickMath.vector(CENTER, CENTER + Vector2(10, 10), 0.0, 0.12), Vector2.ZERO)


func test_knob_is_clamped_to_radius() -> void:
	var knob := JoystickMath.knob_position(CENTER, CENTER + Vector2(300, 0), 100.0)
	assert_eq(knob, CENTER + Vector2(100, 0))


func test_composite_source_limits_and_ors() -> void:
	var a := _Fixed.new(Vector2(1, 0), false)
	var b := _Fixed.new(Vector2(1, 0), true)
	var both := CompositeInputSource.new([a, b] as Array[InputSource])
	assert_almost_eq(both.get_movement().length(), 1.0, 0.0001)
	assert_true(both.get_attack())


class _Fixed:
	extends InputSource
	var _m: Vector2
	var _a: bool

	func _init(m: Vector2, a: bool) -> void:
		_m = m
		_a = a

	func get_movement() -> Vector2:
		return _m

	func get_attack() -> bool:
		return _a


func test_aim_needs_drag_past_dead_distance() -> void:
	assert_eq(JoystickMath.aim(Vector2(100, 100), Vector2(110, 100), 34.0, 160.0), Vector2.ZERO)
	assert_eq(JoystickMath.aim(Vector2(100, 100), Vector2(100, 180), 34.0, 160.0), Vector2(0, 0.5))
	# Uzun kaydırma menzilin sonunda kalır.
	assert_almost_eq(JoystickMath.aim(Vector2.ZERO, Vector2(400, 400), 34.0, 160.0).length(), 1.0, 0.0001)

