extends GutTest
## Görsel efektlerin ayara bağlı kuralları: kamera sarsıntısı ve parçacık sayısı.

var _reduce_before: bool


func before_each() -> void:
	_reduce_before = LocalProfile.reduce_effects
	LocalProfile.reduce_effects = false
	CameraShake.reset()


func after_each() -> void:
	LocalProfile.reduce_effects = _reduce_before
	CameraShake.reset()


func test_shake_moves_camera_then_settles() -> void:
	CameraShake.add(0.6)
	var moved := false
	for i in 3:
		if CameraShake.offset(1.0 / 30.0).length() > 0.0:
			moved = true
	assert_true(moved, "sarsıntı kamerayı kaydırmalı")
	for i in 30:
		CameraShake.offset(1.0 / 30.0)
	assert_eq(CameraShake.offset(1.0 / 30.0), Vector3.ZERO, "sarsıntı bir saniyede sönmeli")


func test_shake_is_small() -> void:
	CameraShake.add(1.0)
	for i in 10:
		assert_lt(CameraShake.offset(1.0 / 30.0).length(), CameraShake.MAX_OFFSET * 1.01)


func test_reduce_effects_disables_shake() -> void:
	LocalProfile.reduce_effects = true
	CameraShake.add(1.0)
	assert_eq(CameraShake.offset(1.0 / 30.0), Vector3.ZERO)


func test_reduce_effects_lowers_particle_count() -> void:
	assert_eq(FxKit.amount(10), 10)
	LocalProfile.reduce_effects = true
	assert_eq(FxKit.amount(10), 4)
	assert_eq(FxKit.amount(1), 1, "en az bir parçacık kalmalı")
