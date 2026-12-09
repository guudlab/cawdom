extends GutTest
## Av başlangıcı 3-2-1 geri sayımı: gösterge ve sunucu kuralı.


func test_counts_down_then_go() -> void:
	var countdown := StartCountdown.new()
	add_child_autofree(countdown)
	countdown.show_number(3)
	assert_eq(countdown.shown, 3)
	assert_true(countdown.visible)
	countdown.show_number(3)
	assert_eq(countdown.pops, 1, "aynı rakam ikinci kez atlamaz")
	countdown.show_number(2)
	countdown.show_number(1)
	countdown.show_go()
	assert_eq(countdown.shown, 0)
	assert_eq(countdown.pops, 4)
	countdown.hide_now()
	assert_false(countdown.visible)
	assert_eq(countdown.shown, -1)


func test_colours_move_towards_go() -> void:
	assert_eq(StartCountdown._role_for(3), ButtonSkin.Role.DANGER)
	assert_eq(StartCountdown._role_for(2), ButtonSkin.Role.PRIMARY)
	assert_eq(StartCountdown._role_for(1), ButtonSkin.Role.NEUTRAL)


func test_countdown_is_three_seconds() -> void:
	assert_eq(Balance.HUNT_COUNTDOWN_TICKS, 3 * Balance.TICKRATE)


func test_no_hunt_means_no_countdown() -> void:
	var saved := HuntDirector.current
	HuntDirector.current = null
	assert_false(HuntDirector.is_counting(100))
	HuntDirector.current = saved
