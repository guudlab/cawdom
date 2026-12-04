class_name TrophyRules
extends RefCounted
## Kupa ve ligler (res://data/leagues.json). Kupa düellolardan kazanılır ve
## kaybedilir; ligin alt sınırına ulaşınca o ligin ödülü bir kez alınır.
## Yeni kahramanlar (4. ve 5.) ileride Gaga ve Kanat liglerinde açılacak.
##
## PLACEHOLDER: Sunucu yokken kupa cihazdaki test kaydında tutulur (bota
## karşı yarısı). Gerçek sıralı lig ve lig güç tavanı hosting ile gelecek.


static func _data() -> Dictionary:
	return GameData.table("leagues")


static func leagues() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Variant in _data().get("leagues", []):
		if entry is Dictionary:
			result.append(entry)
	return result


static func league(id: String) -> Dictionary:
	for entry in leagues():
		if str(entry.get("id", "")) == id:
			return entry
	return {}


## Kupaya göre ligin sırası (0 en alt).
static func league_index(trophies: int) -> int:
	var index := 0
	var all := leagues()
	for i in all.size():
		if trophies >= int(all[i].get("min", 0)):
			index = i
	return index


## Bir düellonun kupa değişimi. `result`: 1 kazandı, 0 berabere, -1 kaybetti.
static func duel_delta(result: int, against_bots: bool) -> int:
	var amount := 0
	if result > 0:
		amount = int(_data().get("win", 30))
	elif result < 0:
		amount = -int(_data().get("loss", 15))
	else:
		amount = int(_data().get("draw", 0))
	if against_bots:
		amount = roundi(amount * float(_data().get("bot_factor", 0.5)))
	return amount


static func trophies_of(progress: Dictionary) -> int:
	return maxi(0, int(progress.get("trophies", 0)))


static func claimed_of(progress: Dictionary) -> Array:
	var raw: Variant = progress.get("league_claimed", [])
	return raw if raw is Array else []


## Ligin ödülü şimdi alınabilir mi?
static func can_claim(progress: Dictionary, id: String) -> bool:
	var entry := league(id)
	if entry.is_empty() or (entry.get("reward", {}) as Dictionary).is_empty():
		return false
	return trophies_of(progress) >= int(entry.get("min", 0)) and not claimed_of(progress).has(id)


static func claimable_count(progress: Dictionary) -> int:
	var count := 0
	for entry in leagues():
		if can_claim(progress, str(entry.get("id", ""))):
			count += 1
	return count
