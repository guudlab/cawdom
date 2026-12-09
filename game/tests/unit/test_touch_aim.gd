extends GutTest
## Saldırı ve özel güç: bırakınca bir kez atılır; basılı tutup kaydırınca
## elle nişan, kaydırıp geri dönmek iptal.


func _controls() -> TouchControls:
	var controls := TouchControls.new()
	controls.size = Vector2(1560, 720)
	add_child_autofree(controls)
	return controls


func _drag(c: TouchControls, center: Vector2, offset: Vector2) -> Vector2:
	return c._aim_from(center, center + offset)


func test_skill_fires_on_release_with_drag_aim() -> void:
	var c := _controls()
	c._on_press(3, c.skill_center())
	assert_false(c.take_skill(), "basılıyken atılmaz")
	c.skill_aim = _drag(c, c.skill_center(), Vector2(-TouchControls.AIM_MAX_DISTANCE, 0))
	assert_eq(c.preview_kind(), InputSource.Preview.SKILL)
	c._on_release(3)
	assert_eq(c.preview_kind(), InputSource.Preview.NONE)
	assert_true(c.take_skill())
	assert_eq(c.current_aim(), Vector2(-1, 0))


func test_drag_length_sets_range_fraction() -> void:
	var c := _controls()
	var aim := _drag(c, c.attack_center(), Vector2(0, -TouchControls.AIM_MAX_DISTANCE * 0.5))
	assert_almost_eq(aim.length(), 0.5, 0.001)
	assert_eq(_drag(c, c.attack_center(), Vector2(0, 10)), Vector2.ZERO, "ölü bölge")


func test_tap_attack_fires_once_with_auto_aim() -> void:
	var c := _controls()
	c._on_press(1, c.attack_center())
	assert_false(c.take_attack(), "basılı tutmak saldırmaz")
	assert_false(c.take_attack())
	c._on_release(1)
	assert_true(c.take_attack())
	assert_eq(c.current_aim(), Vector2.ZERO, "dokunuş otomatik hedefler")


func test_attack_fire_is_buffered_then_stops() -> void:
	var c := _controls()
	c._on_press(1, c.attack_center())
	c._on_release(1)
	for i in TouchControls.FIRE_BUFFER_GATHERS:
		assert_true(c.take_attack())
	assert_false(c.take_attack(), "tampon biter, otomatik tekrar yok")
	assert_eq(c.current_aim(), Vector2.ZERO)


func test_aimed_attack_uses_drag_aim() -> void:
	var c := _controls()
	c._on_press(2, c.attack_center())
	c.attack_aim = Vector2(0, -0.7)
	c._attack_dragged = true
	assert_eq(c.preview_kind(), InputSource.Preview.ATTACK)
	assert_eq(c.preview_aim(), Vector2(0, -0.7))
	c._on_release(2)
	assert_true(c.take_attack())
	assert_eq(c.current_aim(), Vector2(0, -0.7))


func test_drag_back_to_button_cancels() -> void:
	var c := _controls()
	c._on_press(2, c.attack_center())
	c.attack_aim = Vector2(1, 0)
	c._attack_dragged = true
	c.attack_aim = Vector2.ZERO
	c._on_release(2)
	assert_false(c.take_attack(), "geri dönüp bırakmak iptal")


func test_skill_aim_wins_when_both_fire() -> void:
	var c := _controls()
	c._attack_fire_left = 1
	c._attack_fire_aim = Vector2(1, 0)
	c._skill_fire_left = 1
	c._skill_fire_aim = Vector2(0, 1)
	c.take_attack()
	c.take_skill()
	assert_eq(c.current_aim(), Vector2(0, 1))


func test_composite_forwards_aim_and_preview() -> void:
	var c := _controls()
	var composite := CompositeInputSource.new([KeyboardInputSource.new(), TouchInputSource.new(c)] as Array[InputSource])
	c._on_press(2, c.attack_center())
	c.attack_aim = Vector2(0.5, 0)
	c._attack_dragged = true
	assert_eq(composite.preview_kind(), InputSource.Preview.ATTACK)
	assert_eq(composite.preview_aim(), Vector2(0.5, 0))
	c._on_release(2)
	assert_true(composite.get_attack())
	assert_eq(composite.get_aim(), Vector2(0.5, 0))


func test_tutorial_lock_blocks_other_controls() -> void:
	var c := _controls()
	c.allowed = "stick"
	c._on_press(1, c.attack_center())
	c._on_release(1)
	assert_false(c.take_attack(), "kilitliyken saldırı çalışmamalı")
	c._on_press(2, c.dodge_center())
	assert_false(c.dodge_pressed)
	c._on_press(3, c.stick_rest())
	c._input(_drag_event(3, c.stick_rest() + Vector2(80, 0)))
	assert_gt(c.movement.x, 0.0, "çubuk açık olmalı")


func test_tutorial_lock_only_target_button_and_unlock() -> void:
	var c := _controls()
	c.allowed = "attack"
	c._on_press(1, c.stick_rest())
	assert_eq(c.movement, Vector2.ZERO)
	c._on_press(2, c.attack_center())
	c._on_release(2)
	assert_true(c.take_attack())
	c.allowed = ""
	c._on_press(4, c.dodge_center())
	assert_true(c.dodge_pressed)


func _drag_event(index: int, position: Vector2) -> InputEventScreenDrag:
	var drag := InputEventScreenDrag.new()
	drag.index = index
	drag.position = position
	return drag
