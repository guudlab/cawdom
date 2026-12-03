class_name DuelRules
extends RefCounted
## Dost Düellosu (1v1, 2v2) kuralları. Saf fonksiyondur; yalnızca sunucu
## durum makinesini çalıştırır, istemci yalnızca süreyi ve skoru gösterir.
##
## WAITING (iki takımda da oyuncu yok) -> COUNTDOWN -> FIGHT -> FINISHED.
## FIGHT süre dolunca biter; rakibi daha çok yere düşüren takım kazanır,
## eşitlikte berabere. FINISHED, herkes "Tekrar oyna" deyince (en az
## results_min) ya da results_max dolunca yeni maçı geri sayımla başlatır.
##
## Yere düşen oyuncu respawn_seconds sonra kendi tarafında doğar; takım
## arkadaşı kaldırma ve takım içi hasar yoktur (bkz. tasarım belgesi).

enum Phase { WAITING, COUNTDOWN, FIGHT, FINISHED }

## Kazanan: takım numarası (0, 1) ya da berabere.
const DRAW: int = -1


static func _cfg() -> Dictionary:
	return GameData.table("duel")


static func _ticks(key: String, fallback: float) -> int:
	return roundi(float(_cfg().get(key, fallback)) * float(Balance.TICKRATE))


## Yalnızca test: maç süresi (saniye; 0 ise veri dosyasındaki). Bkz. `--duel-seconds`.
static var match_seconds_override: float = 0.0


static func match_ticks() -> int:
	if match_seconds_override > 0.0:
		return roundi(match_seconds_override * float(Balance.TICKRATE))
	return _ticks("match_seconds", 180.0)


## Oyuncudan oyuncuya hasarın çarpanı (kahramanların hasarı düşmanlara göre ayarlı).
static func damage_scale() -> float:
	return clampf(float(_cfg().get("damage_scale", 0.6)), 0.05, 2.0)


## Takımın doğuş noktası: takım 0 güneyde, takım 1 kuzeyde, yüz yüze.
## `index` takımdaki sıra (2v2'de 0 ya da 1).
static func spawn_point(team: int, index: int) -> Vector3:
	var x := -1.5 + 3.0 * float(index % 2)
	var z := 6.0 if team == 0 else -6.0
	return Vector3(x, 0.0, z)


static func countdown_ticks() -> int:
	return _ticks("countdown_seconds", 3.0)


static func respawn_ticks() -> int:
	return _ticks("respawn_seconds", 4.0)


## Doğduktan sonra hasar almadığı süre (doğuş noktasında beklemeyi önler).
static func spawn_shield_ticks() -> int:
	return _ticks("spawn_shield_seconds", 1.5)


static func results_min_ticks() -> int:
	return _ticks("results_min_seconds", 3.0)


static func results_max_ticks() -> int:
	return _ticks("results_max_seconds", 20.0)


## Yuvanın takımı: çift yuvalar 0, tek yuvalar 1. 1v1'de yuva 0 ve 1, 2v2'de
## 0+2 ve 1+3 karşı karşıya gelir.
static func team_of_slot(slot: int) -> int:
	return slot % 2


## Odadaki düellocu yuvası: takım başına oyuncu x 2 (1v1: 2, 2v2: 4).
static func seats(team_size: int) -> int:
	return clampi(team_size, 1, 2) * 2


## İki oyuncu birbirine vurabilir mi: yalnızca farklı takımlar.
static func can_damage(attacker_team: int, target_team: int) -> bool:
	return attacker_team != target_team


## Bir tick ilerletir. Dönen sözlük:
##   phase, phase_ticks: yeni durum
##   reset: skor sıfırlanmalı, oyuncular doğuş noktasına (yeni maç)
##   started: FIGHT bu tick'te başladı
##   finished: maç bu tick'te bitti; winner: kazanan takım ya da DRAW
static func step(
	phase: int,
	phase_ticks: int,
	team_sizes: Array[int],
	scores: Array[int],
	players_ready: int = 0
) -> Dictionary:
	var result := {
		"phase": phase, "phase_ticks": phase_ticks + 1,
		"reset": false, "started": false, "finished": false, "winner": DRAW,
	}
	var present := 0
	var both_sides := team_sizes.size() >= 2 and team_sizes[0] > 0 and team_sizes[1] > 0
	for size in team_sizes:
		present += size

	if not both_sides:
		# Rakip yoksa maç bekler; oyuncu doğuş noktasında kalır.
		if phase != Phase.WAITING:
			_enter(result, Phase.WAITING)
			result["reset"] = true
		return result

	match phase:
		Phase.WAITING:
			_enter(result, Phase.COUNTDOWN)
			result["reset"] = true
		Phase.COUNTDOWN:
			if phase_ticks + 1 >= countdown_ticks():
				_enter(result, Phase.FIGHT)
				result["started"] = true
		Phase.FIGHT:
			if phase_ticks + 1 >= match_ticks():
				_enter(result, Phase.FINISHED)
				result["finished"] = true
				result["winner"] = winner(scores)
		Phase.FINISHED:
			if restart_due(phase_ticks + 1, present, players_ready):
				_enter(result, Phase.COUNTDOWN)
				result["reset"] = true
	return result


## Skoru yüksek takım; eşitse DRAW.
static func winner(scores: Array[int]) -> int:
	if scores.size() < 2 or scores[0] == scores[1]:
		return DRAW
	return 0 if scores[0] > scores[1] else 1


static func restart_due(ticks_in_phase: int, players_present: int, players_ready: int) -> bool:
	if ticks_in_phase >= results_max_ticks():
		return true
	return players_present > 0 and players_ready >= players_present \
			and ticks_in_phase >= results_min_ticks()


## Kalan maç süresi (saniye, yukarı yuvarlanmış). Maç bitince 0, başlamadan
## önce tam süre.
static func seconds_left(phase: int, phase_ticks: int) -> int:
	if phase == Phase.FINISHED:
		return 0
	if phase != Phase.FIGHT:
		return ceili(float(match_ticks()) / float(Balance.TICKRATE))
	return maxi(0, ceili(float(match_ticks() - phase_ticks) / float(Balance.TICKRATE)))


## Yere düşen oyuncunun yeniden doğacağı tick.
static func respawn_tick(downed_tick: int) -> int:
	return downed_tick + respawn_ticks()


static func _enter(result: Dictionary, phase: int) -> void:
	result["phase"] = phase
	result["phase_ticks"] = 0
