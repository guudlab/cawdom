class_name BoonRules
extends RefCounted
## Savaş Lütufları: avda her dalga temizlenince oyuncunun seçtiği geçici
## güçlendirmeler (bkz. data/boons.json). Saf kurallar: teklif çekme, seviye
## toplamları, kart metni. Seçimi sunucu yönetir (BoonServer); etkileri
## CombatServer ve Player uygular. Av bitince silinir, düelloda işlemez.
##
## Seviyeler `{id: seviye}` sözlüğüyle taşınır; ağda "id=seviye;id=seviye"
## metniyle (bkz. encode/decode).

const RARITIES: Array[String] = ["common", "rare", "epic"]
## Kartın üstündeki kurdelede yazan ad.
const RARITY_NAMES: Dictionary = {"common": "SIRADAN", "rare": "NADİR", "epic": "DESTANSI"}
## Değeri yüzde olarak gösterilen etkiler (diğerleri düz sayı).
const PERCENT_STATS: Array[String] = [
	"damage", "health", "defense", "skill_damage", "leech", "big_damage", "double", "phoenix",
]
## Kalın Kabuk ile toplam savunma (ekipmanla birlikte) bu sınırı aşmaz.
const MAX_DEFENSE: float = 0.5


static func table() -> Dictionary:
	return GameData.table("boons")


static func all() -> Array:
	return table().get("boons", [])


static func ids() -> Array[String]:
	var result: Array[String] = []
	for entry: Dictionary in all():
		result.append(str(entry["id"]))
	return result


static func find(id: String) -> Dictionary:
	for entry: Dictionary in all():
		if entry.get("id", "") == id:
			return entry
	return {}


static func exists(id: String) -> bool:
	return not find(id).is_empty()


static func max_level(id: String) -> int:
	return int(find(id).get("max", 1))


static func rarity(id: String) -> String:
	return str(find(id).get("rarity", "common"))


static func display_name(id: String) -> String:
	return str(find(id).get("name", id))


static func icon(id: String) -> String:
	return str(find(id).get("icon", "star"))


## Seçimin süresi (tick). Süre dolunca sunucu rastgele seçer.
static func pick_ticks() -> int:
	return int(round(float(table().get("pick_seconds", 10)) * Balance.TICKRATE))


## Bir avda oyuncunun kullanabileceği "Yenile" hakkı.
static func rerolls() -> int:
	return int(table().get("rerolls", 1))


static func offer_size() -> int:
	return int(table().get("offer_size", 3))


## `stat` etkisinin `levels`e göre toplam değeri (ör. "damage" -> 0.24).
static func value(levels: Dictionary, stat: String) -> float:
	var total := 0.0
	for id: String in levels.keys():
		var entry := find(id)
		if entry.get("stat", "") == stat:
			total += float(entry.get("per", 0.0)) * float(mini(int(levels[id]), int(entry.get("max", 1))))
	return total


## Lütfun seviyesindeki değeri (kart metni için).
static func level_value(id: String, level: int) -> float:
	var entry := find(id)
	return float(entry.get("per", 0.0)) * float(clampi(level, 0, int(entry.get("max", 1))))


## Kart metni, `level` seviyesindeki toplam değerle.
static func describe(id: String, level: int) -> String:
	var entry := find(id)
	var amount := level_value(id, level)
	var shown: String
	if PERCENT_STATS.has(str(entry.get("stat", ""))):
		shown = str(int(round(amount * 100.0)))
	else:
		shown = str(int(round(amount)))
	return str(entry.get("text", "")).replace("{v}", shown)


## Seçimde sunulabilecek lütuflar: en yüksek seviyeye varmamış olanlar.
static func available(levels: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for id in ids():
		if int(levels.get(id, 0)) < max_level(id):
			result.append(id)
	return result


## Teklif: nadirlik ağırlığıyla, birbirinden farklı en çok `count` lütuf.
## `exclude` (ör. yenilemeden önceki kartlar) yeterince seçenek varsa dışarıda kalır.
static func offer(levels: Dictionary, rng: RandomNumberGenerator, count: int = -1,
		exclude: Array[String] = []) -> Array[String]:
	if count < 0:
		count = offer_size()
	var pool := available(levels)
	var fresh: Array[String] = []
	for id in pool:
		if not exclude.has(id):
			fresh.append(id)
	if fresh.size() >= count:
		pool = fresh
	var weights: Dictionary = table().get("rarity_weights", {})
	var result: Array[String] = []
	while result.size() < count and not pool.is_empty():
		var total := 0.0
		for id in pool:
			total += float(weights.get(rarity(id), 1))
		var roll := rng.randf() * total
		var chosen := pool[pool.size() - 1]
		for id in pool:
			roll -= float(weights.get(rarity(id), 1))
			if roll < 0.0:
				chosen = id
				break
		result.append(chosen)
		pool.erase(chosen)
	return result


## Seçilen lütfu ekler; geçersizse ya da en yüksek seviyedeyse değişmez.
static func add(levels: Dictionary, id: String) -> Dictionary:
	var result := levels.duplicate()
	if exists(id) and int(result.get(id, 0)) < max_level(id):
		result[id] = int(result.get(id, 0)) + 1
	return result


## Yapay zekâ takım arkadaşının seçimi: en nadir kart (eşitse ilki).
static func companion_choice(offer_ids: Array[String]) -> int:
	var best := 0
	for i in offer_ids.size():
		if RARITIES.find(rarity(offer_ids[i])) > RARITIES.find(rarity(offer_ids[best])):
			best = i
	return best


## Ağ için: {id: seviye} -> "id=2;id=1" (sıra lütuf tablosundaki gibi).
static func encode(levels: Dictionary) -> String:
	var parts: PackedStringArray = []
	for id in ids():
		if int(levels.get(id, 0)) > 0:
			parts.append("%s=%d" % [id, int(levels[id])])
	return ";".join(parts)


static func decode(text: String) -> Dictionary:
	var result: Dictionary = {}
	for part in text.split(";", false):
		var pair := part.split("=")
		if pair.size() == 2 and exists(pair[0]):
			result[pair[0]] = clampi(int(pair[1]), 0, max_level(pair[0]))
	return result
