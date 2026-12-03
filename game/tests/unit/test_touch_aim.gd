extends GutTest
## Saldırı ve özel güç düğmesini basılı tutup kaydırarak elle nişan alma.


func _controls() -> TouchControls:
	var controls := TouchControls.new()
	controls.size = Vector2(1560, 720)
	add_child_autofree(controls)
	return controls


func test_skill_fires_on_release_with_drag_direction() -> void:
	var c := _controls()
	c._on_press(3, c.skill_center())
	assert_false(c.take_skill(), "basılıyken atılmaz")
	c.skill_aim = JoystickMath.aim(c.skill_center(), c.skill_center() + Vector2(-120, 0), TouchControls.AIM_DEAD_DISTANCE)
	c._on_release(3)
	assert_true(c.take_skill())
	assert_eq(c.current_aim(), Vector2(-1, 0))
	assert_false(c.take_skill(), "bir kez atılır")
	assert_eq(c.current_aim(), Vector2.ZERO)


func test_tap_skill_uses_auto_aim() -> void:
	var c := _controls()
	c._on_press(1, c.skill_center())
	c._on_release(1)
	assert_true(c.take_skill())
	assert_eq(c.current_aim(), Vector2.ZERO)


func test_attack_aim_only_while_held() -> void:
	var c := _controls()
	c._on_press(2, c.attack_center())
	c.attack_aim = Vector2(0, -1)
	c.take_skill()
	assert_eq(c.current_aim(), Vector2(0, -1))
	c._on_release(2)
	c.take_skill()
	assert_eq(c.current_aim(), Vector2.ZERO)
