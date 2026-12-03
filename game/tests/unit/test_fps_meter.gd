extends GutTest


func _run(meter: FpsMeter, fps: int, seconds: int) -> void:
	for i in fps * seconds:
		meter.frame(1.0 / float(fps))


func test_empty_until_first_second() -> void:
	var meter := FpsMeter.new()
	_run(meter, 30, 0)
	meter.frame(0.5)
	assert_false(meter.has_data())


func test_average_and_lowest() -> void:
	var meter := FpsMeter.new()
	_run(meter, 60, 3)
	_run(meter, 20, 1)
	assert_true(meter.has_data())
	assert_almost_eq(meter.lowest(), 20.0, 0.5)
	assert_almost_eq(meter.average(), 50.0, 1.0)


func test_window_forgets_old_seconds() -> void:
	var meter := FpsMeter.new()
	_run(meter, 15, 1)
	_run(meter, 60, FpsMeter.WINDOW_SECONDS)
	assert_almost_eq(meter.lowest(), 60.0, 0.5)
