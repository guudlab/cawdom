class_name SeasonRules
extends RefCounted
## Sezon Yolu (battle pass) kuralları (res://data/season.json).
##
## Oyuncu oynadıkça Yol Puanı (YP) kazanır; her `points_per_tier` puan bir
## basamak geçer. Her basamağın iki ödülü vardır: herkese açık ücretsiz şerit
## ve Kraliyet Yolu (ücretli) şeridi. Kraliyet Yolu sonradan açılsa bile o ana
## kadar geçilen basamakların ücretli ödülleri de alınabilir.
##
## Sezonlar `first_start` gününden itibaren `days` günde bir yenilenir; yeni
## sezonda puan ve alınan ödüller sıfırlanır, kazanılanlar oyuncuda kalır.
##
## PLACEHOLDER: Gerçek satın alma (App Store / Play) doğrulaması sunucu ister;
## şimdilik Kraliyet Yolu test düğmesiyle açılır (bkz. TestSave).

const TRACKS: Array[String] = ["free", "royal"]


static func _data() -> Dictionary:
	return GameData.table("season")


static func tier_count() -> int:
	return (_data().get("tiers", []) as Array).size()


static func points_per_tier() -> int:
	return maxi(1, int(_data().get("points_per_tier", 100)))


static func _start_unix() -> int:
	return int(Time.get_unix_time_from_datetime_string(str(_data().get("first_start", "2026-12-01"))))


static func _days() -> int:
	return maxi(1, int(_data().get("days", 28)))


static func _day_of(today: String) -> int:
	var unix := int(Time.get_unix_time_from_datetime_string(today))
	return floori(float(unix - _start_unix()) / 86400.0)


## Bugünün sezon numarası (1'den başlar). `today`: "YYYY-MM-DD" (UTC).
static func season_index(today: String) -> int:
	return maxi(1, floori(float(_day_of(today)) / float(_days())) + 1)


## Sezonun bitmesine kalan gün (bugün dahil).
static func days_left(today: String) -> int:
	var day := maxi(0, _day_of(today))
	return _days() - posmod(day, _days())


static func season_name(index: int) -> String:
	var names: Array = _data().get("names", [])
	if names.is_empty():
		return "Sezon %d" % index
	return "Sezon %d: %s" % [index, names[(index - 1) % names.size()]]


## Puanla geçilmiş basamak sayısı (0..tier_count).
static func tier_for_points(points: int) -> int:
	return clampi(floori(float(maxi(0, points)) / float(points_per_tier())), 0, tier_count())


## Sıradaki basamağa ilerleme: [bu basamakta toplanan, gereken]. Yol bittiyse [gereken, gereken].
static func tier_progress(points: int) -> Array[int]:
	var need := points_per_tier()
	if tier_for_points(points) >= tier_count():
		return [need, need]
	return [maxi(0, points) % need, need]


## Basamağın ödülü. `tier` 1'den başlar, `track` "free" ya da "royal".
static func reward(tier: int, track: String) -> Dictionary:
	var tiers: Array = _data().get("tiers", [])
	if tier < 1 or tier > tiers.size() or not TRACKS.has(track):
		return {}
	var entry: Variant = tiers[tier - 1]
	if not entry is Dictionary:
		return {}
	var value: Variant = (entry as Dictionary).get(track, {})
	return value if value is Dictionary else {}


## Bir avdan kazanılan YP (Kraliyet Yolu çarpanı dahil).
static func hunt_points(victory: bool, boss_defeated: bool, royal: bool) -> int:
	var table: Dictionary = _data().get("points", {})
	var points := int(table.get("hunt", 0))
	if victory:
		points += int(table.get("hunt_victory", 0))
	if boss_defeated:
		points += int(table.get("boss", 0))
	return _with_bonus(points, royal)


## Bir düellodan kazanılan YP.
static func duel_points(won: bool, royal: bool) -> int:
	var table: Dictionary = _data().get("points", {})
	var points := int(table.get("duel", 0)) + (int(table.get("duel_win", 0)) if won else 0)
	return _with_bonus(points, royal)


## Kuzgun Kapışı'ndan kazanılan YP (sıraya göre; bkz. ShowdownRules.pass_points).
static func showdown_points(rank: int, royal: bool) -> int:
	return _with_bonus(ShowdownRules.pass_points(rank), royal)


## Kraliyet Yolu'ndaki YP çarpanı (1,1: %10 fazla).
static func royal_bonus() -> float:
	return float(_data().get("royal_bonus", 1.0))


static func _with_bonus(points: int, royal: bool) -> int:
	if royal:
		return roundi(points * royal_bonus())
	return points


## Boş sezon kaydı.
static func fresh_state(index: int) -> Dictionary:
	return {"index": index, "points": 0, "royal": false, "claimed_free": [], "claimed_royal": []}


## Kayıttaki sezon bölümü, bugünün sezonuna göre temizlenmiş halde. Sezon
## değiştiyse yeni (boş) kayıt döner.
static func state_of(progress: Dictionary, today: String) -> Dictionary:
	var index := season_index(today)
	var raw: Variant = progress.get("season", {})
	if not raw is Dictionary or int((raw as Dictionary).get("index", 0)) != index:
		return fresh_state(index)
	var source: Dictionary = raw
	var state := fresh_state(index)
	state["points"] = maxi(0, int(source.get("points", 0)))
	state["royal"] = bool(source.get("royal", false))
	for track in TRACKS:
		var key := "claimed_" + track
		var clean: Array = []
		var list: Variant = source.get(key, [])
		if list is Array:
			for tier: Variant in list:
				var number := int(tier)
				if number >= 1 and number <= tier_count() and not clean.has(number):
					clean.append(number)
		state[key] = clean
	return state


## Basamağın ödülü şimdi alınabilir mi?
static func can_claim(state: Dictionary, tier: int, track: String) -> bool:
	if reward(tier, track).is_empty() or tier > tier_for_points(int(state.get("points", 0))):
		return false
	if track == "royal" and not bool(state.get("royal", false)):
		return false
	return not (state.get("claimed_" + track, []) as Array).has(tier)


## Alınmayı bekleyen ödül sayısı (lobideki rozet için).
static func claimable_count(state: Dictionary) -> int:
	var count := 0
	for tier in range(1, tier_count() + 1):
		for track in TRACKS:
			if can_claim(state, tier, track):
				count += 1
	return count
