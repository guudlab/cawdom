extends GutTest
## Av Yolu haritası: yerleşim hesabı ve ekranın durumları doğru göstermesi.

var _saved_progress: Dictionary = {}
var _saved_seen: int = -1


func before_each() -> void:
	_saved_progress = Backend.progress
	_saved_seen = HuntMapScreen.seen_cleared
	HuntMapScreen.seen_cleared = -1


func after_each() -> void:
	Backend.progress = _saved_progress
	HuntMapScreen.seen_cleared = _saved_seen


func test_layout_flows_down_and_stays_on_screen() -> void:
	for width: float in [1280.0, 1560.0, 2340.0]:
		var layout := HuntMapLayout.new(width)
		assert_eq(layout.centers.size(), HuntPath.count())
		for i in layout.centers.size():
			var c := layout.centers[i]
			assert_between(c.x, 80.0, width - 80.0, "nokta ekranda (%d, %.0f)" % [i, width])
			if i > 0:
				assert_gt(c.y, layout.centers[i - 1].y, "yol aşağı iner")
				assert_gt(layout.node_distance[i], layout.node_distance[i - 1], "yol boyunca sıralı")
			if HuntPath.kind(i) == HuntPath.Kind.BOSS:
				assert_eq(c.x, layout.axis_x, "boss yolun ortasında")
		assert_gt(layout.height, layout.centers[layout.centers.size() - 1].y)


func test_layout_winds_left_and_right() -> void:
	var layout := HuntMapLayout.new(1560.0)
	var left := false
	var right := false
	for c in layout.centers:
		left = left or c.x < layout.axis_x - 40.0
		right = right or c.x > layout.axis_x + 40.0
	assert_true(left and right, "yol sağa sola kıvrılır")


func test_scroll_centers_a_node() -> void:
	var layout := HuntMapLayout.new(1560.0)
	var index := HuntPath.boss_node_of(3)
	var scroll := layout.scroll_for(index, 720.0)
	assert_almost_eq(layout.centers[index].y - scroll, 720.0 * 0.52, 1.0)
	assert_eq(layout.scroll_for(0, 720.0), 0.0, "başta yukarı taşmaz")


func _screen() -> HuntMapScreen:
	var holder := Control.new()
	holder.size = Vector2(1560, 720)
	add_child_autofree(holder)
	var screen := HuntMapScreen.new()
	holder.add_child(screen)
	return screen


func test_map_shows_states_and_current_node() -> void:
	var cleared := HuntPath.cleared_after(1, 1)
	Backend.progress = {"path_cleared": cleared}
	var screen := _screen()
	screen.open()
	await wait_process_frames(2)
	var current := HuntPath.current(Backend.progress)
	var nodes := screen.find_children("PathNode*", "PathNodeButton", true, false)
	assert_eq(nodes.size(), HuntPath.count())
	var first := screen.find_child("PathNode1", true, false) as PathNodeButton
	assert_eq(first.state, HuntPath.State.COMPLETED)
	var now := screen.find_child("PathNode%d" % (current + 1), true, false) as PathNodeButton
	assert_eq(now.state, HuntPath.State.CURRENT)
	assert_gt(now.diameter, first.diameter, "sıradaki av daha büyük")
	var chest := screen.find_child("PathNode3", true, false) as PathNodeButton
	assert_eq(chest.kind, HuntPath.Kind.CHEST)
	assert_eq(chest.state, HuntPath.State.REWARD, "önündeki av geçildi, sandık hazır")
	var last := screen.find_child("PathNode%d" % HuntPath.count(), true, false) as PathNodeButton
	assert_eq(last.state, HuntPath.State.LOCKED)
	screen.close()


func test_card_offers_start_lock_reason_or_chest() -> void:
	Backend.progress = {"path_cleared": 1}
	var screen := _screen()
	screen.open()
	await wait_process_frames(1)
	screen.select(1)
	await wait_process_frames(1)
	assert_not_null(screen.find_child("StartNode", true, false), "sıradaki avda Başlat var")
	screen.select(HuntPath.boss_node_of(0))
	await wait_process_frames(1)
	assert_null(screen.find_child("StartNode", true, false))
	assert_not_null(screen.find_child("StartLocked", true, false), "kilitli boss başlatılamaz")
	Backend.progress = {"path_cleared": 3}
	screen.close()
	# Animasyonsuz açılsın (yeni ilerleme animasyonu ayrı denenir).
	HuntMapScreen.seen_cleared = -1
	screen.open()
	screen.select(2)
	await wait_process_frames(1)
	assert_not_null(screen.find_child("ClaimChest", true, false), "hazır sandık açılabilir")
	screen.close()


func test_start_button_requests_the_node() -> void:
	Backend.progress = {}
	var screen := _screen()
	screen.open()
	watch_signals(screen)
	screen.select(0)
	await wait_process_frames(1)
	var start := screen.find_child("StartNode", true, false) as BaseButton
	start.pressed.emit()
	assert_signal_emitted_with_parameters(screen, "start_requested", [0])
	screen.close()


func test_news_after_progress() -> void:
	HuntMapScreen.seen_cleared = -1
	HuntMapScreen.note_seen({"path_cleared": 1})
	assert_false(HuntMapScreen.has_news({"path_cleared": 1}))
	assert_true(HuntMapScreen.has_news({"path_cleared": 2}), "yeni nokta geçildi: harita animasyonla açılır")
