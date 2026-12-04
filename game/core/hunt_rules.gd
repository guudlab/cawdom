class_name HuntRules
extends RefCounted
## Av döngüsünün durum makinesi. Saf fonksiyondur; yalnızca sunucu çalıştırır.
##
## WAITING (oyuncu yok) -> INTERMISSION (dalga hazırlanıyor) -> FIGHT ->
## sonraki dalga için INTERMISSION ... -> VICTORY. Tüm oyuncular yere düşerse
## DEFEAT. VICTORY ve DEFEAT, odadaki herkes "Tekrar oyna" deyince (en az
## HUNT_RESULTS_MIN_TICKS sonra) ya da HUNT_RESTART_DELAY_TICKS dolunca avı
## baştan başlatır.

enum Phase { WAITING, INTERMISSION, FIGHT, VICTORY, DEFEAT }


## Bir tick ilerletir. Dönen sözlük:
##   phase, wave, phase_ticks: yeni durum
##   spawn_wave: bu tick'te `wave` dalgası doğurulmalı
##   reset: düşmanlar temizlenmeli ve oyuncular iyileştirilmeli (av baştan)
##   wave_cleared, victory, defeat: bu tick'te gerçekleşen olaylar (istatistik)
## `gate_open`: dalganın yerine bir oyuncu vardı mı (bkz. HuntChapters.gate_reached).
static func step(
	phase: int,
	wave: int,
	phase_ticks: int,
	players_present: int,
	players_alive: int,
	enemies_alive: int,
	wave_count: int,
	restart_after_victory: bool,
	players_ready: int = 0,
	gate_open: bool = true
) -> Dictionary:
	var result := {
		"phase": phase, "wave": wave, "phase_ticks": phase_ticks + 1,
		"spawn_wave": false, "reset": false,
		"wave_cleared": false, "victory": false, "defeat": false,
	}

	if players_present == 0:
		if phase != Phase.WAITING:
			_enter(result, Phase.WAITING, 0)
			result["reset"] = true
		return result

	match phase:
		Phase.WAITING:
			_enter(result, Phase.INTERMISSION, 0)
			result["reset"] = true
		Phase.INTERMISSION:
			# Büyük haritada dalga, oyuncular yerine varınca başlar (`gate_open`).
			if phase_ticks + 1 >= Balance.HUNT_WAVE_DELAY_TICKS and gate_open:
				_enter(result, Phase.FIGHT, wave)
				result["spawn_wave"] = true
		Phase.FIGHT:
			if players_alive == 0:
				_enter(result, Phase.DEFEAT, wave)
				result["defeat"] = true
			elif enemies_alive == 0:
				result["wave_cleared"] = true
				if wave + 1 >= wave_count:
					_enter(result, Phase.VICTORY, wave)
					result["victory"] = true
				else:
					_enter(result, Phase.INTERMISSION, wave + 1)
		Phase.VICTORY:
			if restart_after_victory and restart_due(phase_ticks + 1, players_present, players_ready):
				_enter(result, Phase.INTERMISSION, 0)
				result["reset"] = true
		Phase.DEFEAT:
			if restart_due(phase_ticks + 1, players_present, players_ready):
				_enter(result, Phase.INTERMISSION, 0)
				result["reset"] = true
	return result


## "Sonraki bölüm" isteğinin seçtiği bölüm; geçersizse -1. `phase_before` isteğin
## işlendiği tick'teki adımdan ÖNCEKİ evredir: sonuç ekranında bir süre bekleyip
## basınca herkes hazır olur ve yeni av aynı tick'te başlar. O tick'teki yeni
## evre (INTERMISSION) yerine öncekine bakılmazsa seçim kaybolur ve aynı bölüm
## yeniden başlar (Kaan'ın telefonda gördüğü hata, 2026-12-04).
static func chosen_chapter(phase_before: Phase, next_chapter: int) -> int:
	if phase_before != Phase.VICTORY and phase_before != Phase.DEFEAT:
		return -1
	return next_chapter if next_chapter >= 0 else -1


## Sonuç ekranından yeni ava geçme zamanı geldi mi: herkes hazırsa en kısa
## gösterim süresinden sonra, değilse en uzun bekleme dolunca.
static func restart_due(ticks_in_phase: int, players_present: int, players_ready: int) -> bool:
	if ticks_in_phase >= Balance.HUNT_RESTART_DELAY_TICKS:
		return true
	return players_present > 0 and players_ready >= players_present \
			and ticks_in_phase >= Balance.HUNT_RESULTS_MIN_TICKS


## Oyuncu sayısına göre bir dalgadaki düşman sayısı. Tek oyuncuda `base` kadar;
## her ek oyuncu HUNT_ENEMIES_PER_EXTRA_PLAYER oranında ekler. `pool` üst sınırdır.
static func scaled_count(base: int, players: int, pool: int) -> int:
	if base <= 0:
		return 0
	var extra := maxi(players - 1, 0)
	var scaled := roundi(float(base) * (1.0 + Balance.HUNT_ENEMIES_PER_EXTRA_PLAYER * float(extra)))
	return clampi(scaled, 1, maxi(pool, 1))


## Oyuncu sayısına göre boss can çarpanı.
static func boss_health_scale(players: int) -> float:
	return 1.0 + Balance.HUNT_BOSS_HEALTH_PER_EXTRA_PLAYER * float(maxi(players - 1, 0))


static func _enter(result: Dictionary, phase: int, wave: int) -> void:
	result["phase"] = phase
	result["wave"] = wave
	result["phase_ticks"] = 0
