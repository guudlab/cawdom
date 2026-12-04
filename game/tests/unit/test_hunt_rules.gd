extends GutTest

const P := HuntRules.Phase
const WAVES := 3


func _step(phase: int, wave: int, ticks: int, present: int, alive: int, enemies: int,
		restart: bool = true) -> Dictionary:
	return HuntRules.step(phase, wave, ticks, present, alive, enemies, WAVES, restart)


func test_waits_without_players() -> void:
	var r := _step(P.WAITING, 0, 0, 0, 0, 0)
	assert_eq(r["phase"], P.WAITING)
	assert_false(r["reset"])


func test_first_player_starts_hunt_with_reset() -> void:
	var r := _step(P.WAITING, 0, 50, 1, 1, 0)
	assert_eq(r["phase"], P.INTERMISSION)
	assert_eq(r["wave"], 0)
	assert_true(r["reset"])


func test_intermission_spawns_wave_after_delay() -> void:
	var early := _step(P.INTERMISSION, 1, 0, 2, 2, 0)
	assert_eq(early["phase"], P.INTERMISSION)
	assert_false(early["spawn_wave"])
	var due := _step(P.INTERMISSION, 1, Balance.HUNT_WAVE_DELAY_TICKS - 1, 2, 2, 0)
	assert_eq(due["phase"], P.FIGHT)
	assert_eq(due["wave"], 1)
	assert_true(due["spawn_wave"])


func test_cleared_wave_advances() -> void:
	var r := _step(P.FIGHT, 0, 100, 2, 2, 0)
	assert_eq(r["phase"], P.INTERMISSION)
	assert_eq(r["wave"], 1)
	assert_true(r["wave_cleared"])
	assert_false(r["victory"])


func test_last_wave_cleared_is_victory() -> void:
	var r := _step(P.FIGHT, WAVES - 1, 100, 2, 1, 0)
	assert_eq(r["phase"], P.VICTORY)
	assert_true(r["victory"])
	assert_true(r["wave_cleared"])


func test_fight_continues_while_enemies_remain() -> void:
	var r := _step(P.FIGHT, 0, 100, 2, 1, 2)
	assert_eq(r["phase"], P.FIGHT)
	assert_false(r["wave_cleared"])


func test_all_players_down_is_defeat_even_if_enemies_dead() -> void:
	var r := _step(P.FIGHT, 1, 100, 2, 0, 0)
	assert_eq(r["phase"], P.DEFEAT)
	assert_true(r["defeat"])
	assert_false(r["wave_cleared"])


func test_defeat_and_victory_restart_after_delay() -> void:
	for phase: int in [P.DEFEAT, P.VICTORY]:
		assert_eq(_step(phase, 2, 0, 1, 0, 0)["phase"], phase)
		var r := _step(phase, 2, Balance.HUNT_RESTART_DELAY_TICKS - 1, 1, 0, 0)
		assert_eq(r["phase"], P.INTERMISSION)
		assert_eq(r["wave"], 0)
		assert_true(r["reset"])


func test_restart_waits_for_everyone_ready() -> void:
	var min_t := Balance.HUNT_RESULTS_MIN_TICKS
	for phase: int in [P.DEFEAT, P.VICTORY]:
		# 3 oyuncudan 2'si hazır: beklemeye devam.
		assert_eq(HuntRules.step(phase, 2, min_t + 10, 3, 0, 0, WAVES, true, 2)["phase"], phase)
		# Herkes hazır ama en kısa gösterim dolmadı.
		assert_eq(HuntRules.step(phase, 2, min_t - 5, 3, 0, 0, WAVES, true, 3)["phase"], phase)
		# Herkes hazır ve süre doldu: yeni av.
		var r := HuntRules.step(phase, 2, min_t, 3, 0, 0, WAVES, true, 3)
		assert_eq(r["phase"], P.INTERMISSION)
		assert_true(r["reset"])


func test_restart_due() -> void:
	assert_false(HuntRules.restart_due(Balance.HUNT_RESULTS_MIN_TICKS, 2, 1))
	assert_true(HuntRules.restart_due(Balance.HUNT_RESULTS_MIN_TICKS, 2, 2))
	assert_true(HuntRules.restart_due(Balance.HUNT_RESTART_DELAY_TICKS, 2, 0))
	assert_false(HuntRules.restart_due(Balance.HUNT_RESTART_DELAY_TICKS - 1, 0, 0))


func test_victory_can_be_final() -> void:
	var r := _step(P.VICTORY, 2, Balance.HUNT_RESTART_DELAY_TICKS * 3, 1, 1, 0, false)
	assert_eq(r["phase"], P.VICTORY)


func test_everyone_leaving_resets_to_waiting() -> void:
	for phase: int in [P.INTERMISSION, P.FIGHT, P.VICTORY, P.DEFEAT]:
		var r := _step(phase, 1, 10, 0, 0, 3)
		assert_eq(r["phase"], P.WAITING)
		assert_true(r["reset"])


func test_enemy_count_scales_with_players() -> void:
	assert_eq(HuntRules.scaled_count(2, 1, 6), 2)
	assert_eq(HuntRules.scaled_count(2, 2, 6), 3)
	assert_eq(HuntRules.scaled_count(2, 4, 6), 5)
	assert_eq(HuntRules.scaled_count(0, 4, 6), 0, "dalgada olmayan düşman türü eklenmez")


func test_enemy_count_is_capped_by_pool() -> void:
	assert_eq(HuntRules.scaled_count(3, 4, 6), 6)


func test_boss_health_scales_with_players() -> void:
	assert_eq(HuntRules.boss_health_scale(1), 1.0)
	assert_gt(HuntRules.boss_health_scale(4), HuntRules.boss_health_scale(2))


func test_last_wave_is_the_boss_wave() -> void:
	var last := HuntChapters.wave_count(0) - 1
	assert_true(HuntChapters.is_boss_wave(0, last))


## Sonuç ekranında bekleyip "Sonraki bölüm"e basınca yeni av aynı tick'te başlar;
## seçim o tick'teki eski evreye (VICTORY) göre verilmeli.
func test_chosen_chapter_uses_phase_before_reset() -> void:
	assert_eq(HuntRules.chosen_chapter(HuntRules.Phase.VICTORY, 1), 1)
	assert_eq(HuntRules.chosen_chapter(HuntRules.Phase.VICTORY, -1), -1)
	assert_eq(HuntRules.chosen_chapter(HuntRules.Phase.FIGHT, 1), -1)
	assert_eq(HuntRules.chosen_chapter(HuntRules.Phase.INTERMISSION, 1), -1)
	# Aynı tick'te hazır olunca adım VICTORY'den INTERMISSION'a geçer ve sıfırlar.
	var step := HuntRules.step(HuntRules.Phase.VICTORY, 3, Balance.HUNT_RESULTS_MIN_TICKS + 10, 1, 1, 0, 4, true, 1)
	assert_true(step["reset"])
	assert_eq(HuntRules.chosen_chapter(HuntRules.Phase.VICTORY, 1), 1, "eski evreyle seçim korunur")
