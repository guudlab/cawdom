extends GutTest


func test_defaults_to_menu() -> void:
	var options := LaunchArgs.parse(PackedStringArray())
	assert_eq(options["mode"], LaunchArgs.MODE_MENU)
	assert_eq(options["port"], LaunchArgs.DEFAULT_PORT)
	assert_false(options["bot"])


func test_server_with_port() -> void:
	var options := LaunchArgs.parse(PackedStringArray(["--server", "--port=9000"]))
	assert_eq(options["mode"], LaunchArgs.MODE_SERVER)
	assert_eq(options["port"], 9000)


func test_client_with_host_and_bot() -> void:
	var options := LaunchArgs.parse(PackedStringArray(["--connect=10.0.0.5", "--bot", "--quit-after=13", "--metrics-at=11.5"]))
	assert_eq(options["mode"], LaunchArgs.MODE_CLIENT)
	assert_eq(options["host"], "10.0.0.5")
	assert_true(options["bot"])
	assert_eq(options["quit_after"], 13.0)
	assert_eq(options["metrics_at"], 11.5)


func test_invalid_port_is_ignored() -> void:
	var options := LaunchArgs.parse(PackedStringArray(["--port=abc", "--port=99999", "--port=-4"]))
	assert_eq(options["port"], LaunchArgs.DEFAULT_PORT)


func test_unknown_arguments_are_ignored() -> void:
	var options := LaunchArgs.parse(PackedStringArray(["--whatever", "x=y"]))
	assert_eq(options, LaunchArgs.defaults())


func test_solo_with_touch() -> void:
	var options := LaunchArgs.parse(PackedStringArray(["--solo", "--touch"]))
	assert_eq(options["mode"], LaunchArgs.MODE_SOLO)
	assert_true(options["touch"])


func test_backend_and_login_flags() -> void:
	var options := LaunchArgs.parse(PackedStringArray([
		"--backend=http://10.0.0.5:7350/", "--login", "--guest-id=abcdefghijklmnop"]))
	assert_eq(options["backend"], "http://10.0.0.5:7350")
	assert_true(options["login"])
	assert_eq(options["guest_id"], "abcdefghijklmnop")


func test_short_guest_id_is_ignored() -> void:
	var options := LaunchArgs.parse(PackedStringArray(["--guest-id=short"]))
	assert_eq(options["guest_id"], "")


func test_backend_is_off_by_default() -> void:
	var options := LaunchArgs.defaults()
	assert_eq(options["backend"], "")
	assert_false(options["login"])


func test_hero_and_name_overrides() -> void:
	var options := LaunchArgs.parse(PackedStringArray(["--hero=2", "--name=Ece"]))
	assert_eq(options["hero"], 2)
	assert_eq(options["player_name"], "Ece")


func test_hero_and_name_are_unset_by_default() -> void:
	var options := LaunchArgs.defaults()
	assert_eq(options["hero"], -1)
	assert_eq(options["player_name"], "")


func test_invalid_hero_is_ignored() -> void:
	var options := LaunchArgs.parse(PackedStringArray(["--hero=abc"]))
	assert_eq(options["hero"], -1)


func test_safe_area_override() -> void:
	var options := LaunchArgs.parse(PackedStringArray(["--safe-area=108,0,108,38"]))
	assert_eq(options["safe_area"], Vector4(108.0, 0.0, 108.0, 38.0))


func test_invalid_safe_area_is_ignored() -> void:
	for value: String in ["--safe-area=108,0,108", "--safe-area=a,b,c,d", "--safe-area=10,-4,10,0", "--safe-area"]:
		var options := LaunchArgs.parse(PackedStringArray([value]))
		assert_eq(options["safe_area"], Vector4.ZERO, value)


func test_chapter_is_one_based() -> void:
	assert_eq(LaunchArgs.parse(PackedStringArray(["--chapter=2"]))["chapter"], 1)
	assert_eq(LaunchArgs.parse(PackedStringArray(["--chapter=0"]))["chapter"], 0, "geçersiz: ilk bölüm")
	assert_eq(LaunchArgs.parse(PackedStringArray([]))["chapter"], 0)


func test_resume_test_switches() -> void:
	var options := LaunchArgs.parse(PackedStringArray(
		["--test-resume-at=6", "--test-socket-loss-at=7.5", "--test-rejoin-at=8"]))
	assert_eq(options["test_resume_at"], 6.0)
	assert_eq(options["test_socket_loss_at"], 7.5)
	assert_eq(options["test_rejoin_at"], 8.0)
	var off := LaunchArgs.parse(PackedStringArray(["--test-resume-at=-1", "--test-socket-loss-at=x"]))
	assert_eq(off["test_resume_at"], 0.0)
	assert_eq(off["test_socket_loss_at"], 0.0)
