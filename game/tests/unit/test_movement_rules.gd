extends GutTest

const DT: float = 1.0 / 30.0


func test_moves_right_at_speed() -> void:
	var next := MovementRules.step(Vector3.ZERO, Vector2(1, 0), 6.0, DT, 12.0)
	assert_almost_eq(next.x, 6.0 * DT, 0.0001)
	assert_eq(next.z, 0.0)


func test_input_y_maps_to_world_z() -> void:
	var next := MovementRules.step(Vector3.ZERO, Vector2(0, 1), 6.0, DT, 12.0)
	assert_almost_eq(next.z, 6.0 * DT, 0.0001)


func test_oversized_input_cannot_exceed_speed() -> void:
	# Değiştirilmiş bir istemci uzunluğu 50 olan girdi yollasa da hız artmaz.
	var next := MovementRules.step(Vector3.ZERO, Vector2(50, 0), 6.0, DT, 12.0)
	assert_almost_eq(next.x, 6.0 * DT, 0.0001)


func test_diagonal_is_not_faster() -> void:
	var next := MovementRules.step(Vector3.ZERO, Vector2(1, 1), 6.0, DT, 12.0)
	assert_almost_eq(next.length(), 6.0 * DT, 0.0001)


func test_invalid_input_is_ignored() -> void:
	var next := MovementRules.step(Vector3(1, 0, 1), Vector2(NAN, INF), 6.0, DT, 12.0)
	assert_eq(next, Vector3(1, 0, 1))


func test_clamped_to_arena() -> void:
	var next := MovementRules.step(Vector3(11.99, 0, -11.99), Vector2(1, -1), 6.0, 1.0, 12.0)
	assert_eq(next.x, 12.0)
	assert_eq(next.z, -12.0)


func test_height_is_always_zero() -> void:
	var next := MovementRules.step(Vector3(0, 5, 0), Vector2.ZERO, 6.0, DT, 12.0)
	assert_eq(next.y, 0.0)


func test_same_input_gives_same_result() -> void:
	# Tahmin ve sunucu simülasyonu aynı sonucu vermelidir.
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	for i in 300:
		var input := Vector2(cos(i * 0.1), sin(i * 0.07))
		a = MovementRules.step(a, input, 6.0, DT, 12.0)
		b = MovementRules.step(b, input, 6.0, DT, 12.0)
	assert_eq(a, b)


func test_facing_follows_input() -> void:
	var facing := MovementRules.facing(Vector3(0, 0, -1), Vector2(1, 0))
	assert_almost_eq(facing.x, 1.0, 0.0001)


func test_facing_kept_without_input() -> void:
	var facing := MovementRules.facing(Vector3(1, 0, 0), Vector2.ZERO)
	assert_eq(facing, Vector3(1, 0, 0))
