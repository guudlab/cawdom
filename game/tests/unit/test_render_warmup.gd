extends GutTest


func test_focus_is_ground_point_under_screen_center() -> void:
	var camera := Camera3D.new()
	add_child_autofree(camera)
	camera.global_position = Vector3(2.0, 10.0, 10.0)
	camera.look_at(Vector3(2.0, 0.0, 0.0))
	var focus := RenderWarmup._focus(camera)
	assert_almost_eq(focus.x, 2.0, 0.01)
	assert_almost_eq(focus.y, 0.0, 0.01)
	assert_almost_eq(focus.z, 0.0, 0.01)


func test_headless_does_nothing() -> void:
	# Sunucu ve testler ekransızdır; ısınma hiçbir düğüm eklememeli.
	var world := Node3D.new()
	add_child_autofree(world)
	var camera := Camera3D.new()
	world.add_child(camera)
	assert_null(RenderWarmup.run(world, camera))
	assert_eq(world.get_child_count(), 1)
