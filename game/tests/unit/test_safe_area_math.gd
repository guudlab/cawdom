extends GutTest

const CANVAS: Vector2 = Vector2(1560.0, 720.0)


func test_full_screen_safe_area_has_no_insets() -> void:
	var insets := SafeAreaMath.insets(Vector2(2556, 1179), Rect2(0, 0, 2556, 1179), CANVAS)
	assert_eq(insets, Vector4.ZERO)


## Dynamic Island'lı bir iPhone, yatay: iki yanda 59 pt, altta 21 pt (3x ekran).
func test_notched_phone_in_landscape() -> void:
	var screen := Vector2(2556, 1179)
	var safe := Rect2(177, 0, 2556 - 2 * 177, 1179 - 63)
	var insets := SafeAreaMath.insets(screen, safe, CANVAS)
	assert_almost_eq(insets.x, 108.0, 0.5, "sol")
	assert_eq(insets.y, 0.0, "üst")
	assert_almost_eq(insets.z, 108.0, 0.5, "sağ")
	assert_almost_eq(insets.w, 38.5, 0.5, "alt")


func test_insets_follow_the_canvas_scale() -> void:
	var screen := Vector2(2000, 1000)
	var safe := Rect2(100, 50, 1800, 900)
	var insets := SafeAreaMath.insets(screen, safe, Vector2(1000, 500))
	assert_eq(insets, Vector4(50.0, 25.0, 50.0, 25.0))


func test_one_sided_inset() -> void:
	var insets := SafeAreaMath.insets(Vector2(1560, 720), Rect2(100, 0, 1460, 720), CANVAS)
	assert_eq(insets, Vector4(100.0, 0.0, 0.0, 0.0))


func test_oversized_insets_are_capped() -> void:
	var insets := SafeAreaMath.insets(Vector2(1560, 720), Rect2(700, 300, 100, 100), CANVAS)
	assert_almost_eq(insets.x, CANVAS.x * SafeAreaMath.MAX_SIDE_RATIO, 0.01)
	assert_almost_eq(insets.z, CANVAS.x * SafeAreaMath.MAX_SIDE_RATIO, 0.01)
	assert_almost_eq(insets.y, CANVAS.y * SafeAreaMath.MAX_VERTICAL_RATIO, 0.01)
	assert_almost_eq(insets.w, CANVAS.y * SafeAreaMath.MAX_VERTICAL_RATIO, 0.01)


func test_safe_area_outside_the_screen_gives_no_negative_insets() -> void:
	var insets := SafeAreaMath.insets(Vector2(1560, 720), Rect2(-40, -10, 1700, 800), CANVAS)
	assert_eq(insets, Vector4.ZERO)


func test_missing_values_give_no_insets() -> void:
	assert_eq(SafeAreaMath.insets(Vector2.ZERO, Rect2(0, 0, 100, 100), CANVAS), Vector4.ZERO)
	assert_eq(SafeAreaMath.insets(Vector2(1560, 720), Rect2(), CANVAS), Vector4.ZERO)


func test_clamped_keeps_reasonable_values() -> void:
	assert_eq(SafeAreaMath.clamped(Vector4(108, 0, 108, 38), CANVAS), Vector4(108, 0, 108, 38))
