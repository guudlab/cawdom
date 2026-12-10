class_name ShowdownRules
extends RefCounted
## Kuzgun Kapışı kuralları: 10 oyuncu tek başına kapışır, son ayakta kalan
## kazanır. Saf fonksiyonlardır; yalnızca sunucu durum makinesini çalıştırır.
##
## WAITING -> COUNTDOWN (3-2-1) -> FIGHT -> FINISHED (DuelRules.Phase).
## FIGHT, bu cihazın oyuncusu elenince ya da tek kişi kalınca biter. Yere
## düşen elenir (kaldırma ve yeniden doğma yoktur). Alan bir süre sonra
## daralmaya başlar; dışında kalan saniyede bir zehir hasarı alır.
##
## Güç Tüyü: sandık kırınca, canavar öldürünce ve elenen oyuncudan düşer. Her
## tüy hasarı ve en yüksek canı artırır (bkz. feather_scale).

const Phase := DuelRules.Phase


static func _cfg() -> Dictionary:
	return GameData.table("showdown")


static func _num(key: String, fallback: float) -> float:
	return float(_cfg().get(key, fallback))


static func _ticks(key: String, fallback: float) -> int:
	return roundi(_num(key, fallback) * float(Balance.TICKRATE))


static func player_count() -> int:
	return clampi(int(_num("players", 10)), 2, Session.SLOTS)


static func countdown_ticks() -> int:
	return _ticks("countdown_seconds", 3.0)


static func spawn_shield_ticks() -> int:
	return _ticks("spawn_shield_seconds", 2.0)


static func results_min_ticks() -> int:
	return _ticks("results_min_seconds", 3.0)


static func results_max_ticks() -> int:
	return _ticks("results_max_seconds", 45.0)


## Oyuncudan oyuncuya hasarın çarpanı.
static func damage_scale() -> float:
	return clampf(_num("damage_scale", 0.6), 0.05, 2.0)


## Yapay zekâ rakibin gerçek oyuncuya vurduğu hasarın ek çarpanı (ilk maçta
## daha düşük). Rakipler birbirine tam hasar vurur.
static func ai_damage_to_human(first: bool = false) -> float:
	var key := "ai_damage_to_human_first" if first else "ai_damage_to_human"
	return clampf(_num(key, 0.5 if first else 0.7), 0.1, 1.0)


## Yuvanın doğuş noktası: haritanın kenarına yakın bir halkada eşit aralıklı.
static func spawn_point(slot: int) -> Vector3:
	var angle := TAU * float(posmod(slot, player_count())) / float(player_count()) + 0.31
	var radius := _num("spawn_radius", 23.0)
	return Vector3(sin(angle) * radius, 0.0, cos(angle) * radius)


# --- Alan ---

## Güvenli alanın yarıçapı (metre), dövüşün `fight_ticks`. tick'inde. Önce bir
## süre tam boydur, sonra doğrusal daralır ve en küçük boyda kalır.
static func zone_radius(fight_ticks: int) -> float:
	var start := _num("zone_start_radius", 43.0)
	var end := _num("zone_end_radius", 4.0)
	var wait := _ticks("zone_shrink_after_seconds", 20.0)
	var span := maxi(_ticks("zone_shrink_seconds", 110.0), 1)
	var t := clampf(float(fight_ticks - wait) / float(span), 0.0, 1.0)
	return lerpf(start, end, t)


## Alan daralmaya başladı mı?
static func zone_shrinking(fight_ticks: int) -> bool:
	return fight_ticks >= _ticks("zone_shrink_after_seconds", 20.0)


## Nokta güvenli alanın dışında mı (merkez haritanın ortası)?
static func outside_zone(point: Vector3, radius: float) -> bool:
	return Vector2(point.x, point.z).length() > radius


## Alanın dışındakinin saniyedeki zehir hasarı: alan tamamen daralınca artar.
static func zone_damage(fight_ticks: int) -> int:
	var done := _ticks("zone_shrink_after_seconds", 20.0) + _ticks("zone_shrink_seconds", 110.0)
	if fight_ticks >= done:
		return int(_num("zone_damage_late_per_second", 22))
	return int(_num("zone_damage_per_second", 10))


## Zehir hasarı her saniyenin başında işler.
static func zone_hurts_on(fight_ticks: int) -> bool:
	return fight_ticks > 0 and fight_ticks % Balance.TICKRATE == 0


# --- Güç Tüyü ---

static func feather_max() -> int:
	return maxi(int(_num("feather_max", 10)), 0)


## Tüy sayısına göre hasar çarpanı (1 + her tüy için oran).
static func feather_damage_scale(feathers: int) -> float:
	return 1.0 + _num("feather_damage", 0.08) * float(clampi(feathers, 0, feather_max()))


## Tüy sayısına göre en yüksek can çarpanı.
static func feather_health_scale(feathers: int) -> float:
	return 1.0 + _num("feather_health", 0.08) * float(clampi(feathers, 0, feather_max()))


## Yere düşmüş tüylerden oyuncunun değdiği ilkinin sırası (yoksa -1). Her tüy
## (x, adet, z, kimlik).
static func touched_feather(list: PackedVector4Array, point: Vector3) -> int:
	var reach := _num("feather_pickup_radius", 1.1)
	for i in list.size():
		if Vector2(list[i].x - point.x, list[i].z - point.z).length() <= reach:
			return i
	return -1


## Elenen oyuncunun düşürdüğü tüy: taşıdığının hepsi, en az bir.
static func death_drop(feathers: int) -> int:
	return maxi(feathers, 1)


# --- Harita ---

static func crate_health() -> int:
	return maxi(int(_num("crate_health", 240)), 1)


## Sandıkların yerleri (x, 0, z). Sunucu ve istemci aynı listeyi kullanır.
static func crate_spots() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for item: Variant in _cfg().get("crates", []):
		var pair := item as Array
		if pair != null and pair.size() >= 2:
			spots.append(Vector3(float(pair[0]), 0.0, float(pair[1])))
	return spots


## Canavar kampları: {"at": Vector3, "kinds": Array[String]}.
static func camps() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: Variant in _cfg().get("camps", []):
		var camp := item as Dictionary
		if camp == null:
			continue
		var kinds: Array[String] = []
		for kind: Variant in camp.get("kinds", []):
			kinds.append(str(kind))
		result.append({"at": Vector3(float(camp.get("x", 0.0)), 0.0, float(camp.get("z", 0.0))), "kinds": kinds})
	return result


static func monster_aggro_radius() -> float:
	return _num("monster_aggro_radius", 7.0)


static func monster_health() -> float:
	return maxf(_num("monster_health", 0.8), 0.05)


# --- Maç akışı ---

## Bir tick ilerletir. `alive`: ayaktaki oyuncu sayısı, `human_alive`: bu
## cihazın oyuncusu (ya da gerçek oyuncular) hâlâ oyunda mı, `present`: odadaki
## oyuncu sayısı. Dönen sözlük DuelRules.step ile aynı biçimdedir.
static func step(phase: int, phase_ticks: int, present: int, alive: int, human_alive: bool,
		players_ready: int = 0, humans: int = 1) -> Dictionary:
	var result := {
		"phase": phase, "phase_ticks": phase_ticks + 1,
		"reset": false, "started": false, "finished": false,
	}
	if present < 2:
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
			if alive <= 1 or not human_alive:
				_enter(result, Phase.FINISHED)
				result["finished"] = true
		Phase.FINISHED:
			var ticks := phase_ticks + 1
			if ticks >= results_max_ticks() \
					or (humans > 0 and players_ready >= humans and ticks >= results_min_ticks()):
				_enter(result, Phase.COUNTDOWN)
				result["reset"] = true
	return result


## Elenen oyuncunun sırası: elendiği anda ayakta kalan sayısının bir fazlası.
## Son kalan 1. olur.
static func rank_on_elimination(alive_after: int) -> int:
	return maxi(alive_after, 0) + 1


## Sıraya göre kupa (1. en çok; sonlarda eksi).
static func trophies(rank: int) -> int:
	return _by_rank("trophies_by_rank", rank)


## Sıraya göre Sezon Yolu puanı.
static func pass_points(rank: int) -> int:
	return maxi(_by_rank("pass_points_by_rank", rank), 0)


static func _by_rank(key: String, rank: int) -> int:
	var table: Array = _cfg().get(key, [])
	if table.is_empty():
		return 0
	return int(table[clampi(rank - 1, 0, table.size() - 1)])


## Kalan dövüş süresi yoktur; arayüz için daralma başlayana kadar saniye.
static func seconds_to_shrink(fight_ticks: int) -> int:
	var wait := _ticks("zone_shrink_after_seconds", 20.0)
	return maxi(0, ceili(float(wait - fight_ticks) / float(Balance.TICKRATE)))


static func _enter(result: Dictionary, phase: int) -> void:
	result["phase"] = phase
	result["phase_ticks"] = 0
