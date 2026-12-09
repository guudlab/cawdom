extends GutTest
## GUUDLAB ID: takma ad kuralları, Supabase hata okuma ve ilk açılışın ne zaman
## gösterildiği. Ağ çağrısı yapılmaz.


func after_each() -> void:
	FirstLaunch.skip = false
	Account.force_onboarding = -1


func test_nickname_clean_collapses_spaces() -> void:
	assert_eq(NicknameRules.clean("  Kara   Karga \t"), "Kara Karga")
	assert_eq(NicknameRules.clean("Kaan\nBey"), "Kaan Bey")


func test_nickname_problems_match_server_codes() -> void:
	assert_eq(NicknameRules.problem("Kaan"), "")
	assert_eq(NicknameRules.problem("Şövalye Ali"), "", "Türkçe harf ve boşluk serbest")
	assert_eq(NicknameRules.problem("a.b_c-1"), "")
	assert_eq(NicknameRules.problem("ab"), "bad_length")
	assert_eq(NicknameRules.problem("Kaan#1"), "bad_chars", "# etikete ayrılmış")
	assert_eq(NicknameRules.problem("Kral👑"), "bad_chars")


func test_random_names_are_valid() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 50:
		var made := NicknameRules.random_name(rng)
		assert_eq(NicknameRules.problem(made), "", made)


func test_supabase_errors_are_read() -> void:
	var gotrue := SupabaseClient._error_from(403, {"code": 403, "error_code": "otp_expired", "msg": "Token has expired"})
	assert_eq(gotrue["code"], "otp_expired")
	assert_eq(gotrue["error"], "Token has expired")
	var raised := SupabaseClient._error_from(400, {"code": "P0001", "message": "name_change_used"})
	assert_eq(raised["code"], "name_change_used")
	var plain := SupabaseClient._error_from(500, null)
	assert_eq(plain["code"], "http_500")
	assert_false(plain["ok"])


func test_first_launch_only_on_menu_and_until_done() -> void:
	Account.force_onboarding = 1
	assert_true(FirstLaunch.wanted(LaunchArgs.MODE_MENU, false))
	assert_false(FirstLaunch.wanted(LaunchArgs.MODE_MENU, true), "ekransız süreç")
	assert_false(FirstLaunch.wanted(LaunchArgs.MODE_SOLO, false))
	FirstLaunch.skip = true
	assert_false(FirstLaunch.wanted(LaunchArgs.MODE_MENU, false), "araçlar kapatabilir")
	FirstLaunch.skip = false
	Account.force_onboarding = 0
	assert_false(FirstLaunch.wanted(LaunchArgs.MODE_MENU, false), "akış bitti")


func test_full_name_shows_tag() -> void:
	var saved_name: String = Account.nickname
	var saved_tag: int = Account.tag
	Account.nickname = "Kaan"
	Account.tag = 3447
	assert_eq(Account.full_name(), "Kaan#3447")
	Account.nickname = saved_name
	Account.tag = saved_tag
