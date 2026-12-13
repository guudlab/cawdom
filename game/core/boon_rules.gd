class_name BoonRules
extends RefCounted
## Savaş Lütufları: avda her dalga temizlenince oyuncunun seçtiği geçici
## güçlendirmeler (bkz. data/boons.json). Saf kurallar: teklif çekme, seviye
## toplamları, kart metni. Seçimi sunucu yönetir (BoonServer); etkileri
## CombatServer ve Player uygular. Av bitince silinir, düelloda işlemez.
##
## Seviyeler `{id: seviye}` sözlüğüyle taşınır; ağda "id=seviye;id=seviye"
## metniyle (bkz. encode/decode).
##
## Lütuf Evrimleri (boons.json "evolutions"): iki lütfun ikisi de en yüksek
## seviyedeyse teklifte altın EVRİM kartı çıkar. Seçilince iki parça silinir,
## yerine evrim gelir (seviyesi hep 1). Evrimin etkileri "effects"te toplam
## değer olarak yazar. Bir parçayı tüketen evrim varsa o parça bir daha sunulmaz.
##
## Lütuf Aileleri (Kaan'ın onayı 2026-12-11): lütufların bir kısmı bir aileye
## bağlıdır (kor, ayaz, firtina, kan). Aynı aileden FAMILY_SIZE lütuf olunca aile
## gücü açılır; etkileri `value` toplamına eklenir. Evrim, parçalarının
## ailelerinde sayılır. "hero" alanı olan lütuf yalnızca o kahramana sunulur
## (özel gücünü değiştirir). Kuzgun Pazarlığı (DEAL) sıradan havuzda değildir:
## BoonServer kartlardan birine koyar (bkz. deal_ready, take_deal).

const EVOLUTION: String = "evolution"
const DEAL_RARITY: String = "deal"
## Kuzgun Pazarlığı kartının kimliği.
const DEAL: String = "kuzgun_pazarligi"
const RARITIES: Array[String] = ["common", "rare", "epic", EVOLUTION]
## Kartın üstündeki kurdelede yazan ad.
const RARITY_NAMES: Dictionary = {"common": "SIRADAN", "rare": "NADİR", "epic": "DESTANSI", EVOLUTION: "EVRİM",
	DEAL_RARITY: "PAZARLIK"}
## Değeri yüzde olarak gösterilen etkiler (diğerleri düz sayı).
const PERCENT_STATS: Array[String] = [
	"damage", "health", "defense", "skill_damage", "leech", "big_damage", "double", "phoenix",
	"burn_bonus", "fire_splash", "chill_bonus", "crit", "chain", "low_hp_damage",
]
## Yapay zekâ takım arkadaşı Kuzgun Pazarlığı'nı canı bu oranın altındayken almaz.
const DEAL_AI_MIN_HEALTH: float = 0.7
## Kalın Kabuk ile toplam savunma (ekipmanla birlikte) bu sınırı aşmaz.
const MAX_DEFENSE: float = 0.5


static func table() -> Dictionary:
	return GameData.table("boons")


static func all() -> Array:
	return table().get("boons", [])


## Herkese sunulan lütufların kimlikleri (evrimler, kahramana özel lütuflar ve
## Kuzgun Pazarlığı hariç).
static func ids() -> Array[String]:
	var result: Array[String] = []
	for entry: Dictionary in all():
		if str(entry.get("hero", "")) == "" and not entry.get("deal", false):
			result.append(str(entry["id"]))
	return result


## Yalnızca bu kahramana sunulan lütuflar.
static func hero_ids(hero_id: String) -> Array[String]:
	var result: Array[String] = []
	if hero_id == "":
		return result
	for entry: Dictionary in all():
		if str(entry.get("hero", "")) == hero_id:
			result.append(str(entry["id"]))
	return result


## Kahramana özel lütfun kahramanı ("" herkesin).
static func hero_of(id: String) -> String:
	return str(find(id).get("hero", ""))


static func is_deal(id: String) -> bool:
	return id == DEAL


# --- Aileler ---

static func families() -> Array:
	return table().get("families", [])


static func family_ids() -> Array[String]:
	var result: Array[String] = []
	for entry: Dictionary in families():
		result.append(str(entry["id"]))
	return result


static func family(id: String) -> Dictionary:
	for entry: Dictionary in families():
		if str(entry.get("id", "")) == id:
			return entry
	return {}


## Lütfun ailesi ("" ailesiz).
static func family_of(id: String) -> String:
	return str(find(id).get("family", ""))


static func family_size() -> int:
	return maxi(1, int(table().get("family_size", 3)))


## Ailelerin sayısı {aile: sahip olunan farklı lütuf}. Evrim, parçalarının
## ailelerinde sayılır.
static func family_counts(levels: Dictionary) -> Dictionary:
	var counts: Dictionary = {}
	for id in family_ids():
		counts[id] = 0
	for id: String in levels.keys():
		if int(levels[id]) <= 0:
			continue
		var members: Array[String] = [id]
		if is_evolution(id):
			members = parts(id)
		for member in members:
			var name := family_of(member)
			if counts.has(name):
				counts[name] = int(counts[name]) + 1
	return counts


## Gücü açılmış aileler.
static func active_families(levels: Dictionary) -> Array[String]:
	var result: Array[String] = []
	var counts := family_counts(levels)
	for id in family_ids():
		if int(counts.get(id, 0)) >= family_size():
			result.append(id)
	return result


static func evolutions() -> Array:
	return table().get("evolutions", [])


static func evolution_ids() -> Array[String]:
	var result: Array[String] = []
	for entry: Dictionary in evolutions():
		result.append(str(entry["id"]))
	return result


## Bütün lütuflar (kahramana özel ve Pazarlık dahil) ve evrimler (ağ metni ve HUD sırası).
static func all_ids() -> Array[String]:
	var result: Array[String] = []
	for entry: Dictionary in all():
		result.append(str(entry["id"]))
	result.append_array(evolution_ids())
	return result


static func find(id: String) -> Dictionary:
	for entry: Dictionary in all():
		if entry.get("id", "") == id:
			return entry
	for entry: Dictionary in evolutions():
		if entry.get("id", "") == id:
			return entry
	return {}


static func is_evolution(id: String) -> bool:
	return evolution_ids().has(id)


## Evrimin iki parçası (evrim değilse boş).
static func parts(id: String) -> Array[String]:
	var result: Array[String] = []
	if not is_evolution(id):
		return result
	for part: Variant in find(id).get("from", []):
		result.append(str(part))
	return result


## Evrim şimdi alınabilir mi: kendisi yok, iki parçası da en yüksek seviyede.
static func evolution_ready(levels: Dictionary, id: String) -> bool:
	if not is_evolution(id) or levels.has(id):
		return false
	var need := parts(id)
	if need.size() != 2:
		return false
	for part in need:
		if int(levels.get(part, 0)) < max_level(part):
			return false
	return true


## Şimdi alınabilecek evrimler (tablo sırasıyla).
static func ready_evolutions(levels: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for id in evolution_ids():
		if evolution_ready(levels, id):
			result.append(id)
	return result


## Sahip olunan evrimlerin tükettiği parçalar (bir daha sunulmaz).
static func consumed(levels: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for id: String in levels.keys():
		if is_evolution(id):
			result.append_array(parts(id))
	return result


static func exists(id: String) -> bool:
	return not find(id).is_empty()


static func max_level(id: String) -> int:
	return int(find(id).get("max", 1))


static func rarity(id: String) -> String:
	if is_evolution(id):
		return EVOLUTION
	if is_deal(id):
		return DEAL_RARITY
	return str(find(id).get("rarity", "common"))


static func display_name(id: String) -> String:
	return str(find(id).get("name", id))


static func icon(id: String) -> String:
	return str(find(id).get("icon", "star"))


## Lütuf kartındaki düz beyaz simge (assets/ui/icons). Yoksa ailesinin simgesi.
static func glyph(id: String) -> String:
	var made := str(find(id).get("glyph", ""))
	if made != "":
		return made
	var own := family_of(id)
	return str(family(own).get("icon", "star")) if own != "" else "star"


## Seçimin süresi (tick). Süre dolunca sunucu rastgele seçer.
static func pick_ticks() -> int:
	return int(round(float(table().get("pick_seconds", 10)) * Balance.TICKRATE))


## Bir avda oyuncunun kullanabileceği "Yenile" hakkı.
static func rerolls() -> int:
	return int(table().get("rerolls", 1))


static func offer_size() -> int:
	return int(table().get("offer_size", 3))


## `stat` etkisinin `levels`e göre toplam değeri (ör. "damage" -> 0.24); açılmış
## aile güçleri dahil.
static func value(levels: Dictionary, stat: String) -> float:
	var total := 0.0
	if levels.is_empty():
		return total
	for name in active_families(levels):
		total += float((family(name).get("effects", {}) as Dictionary).get(stat, 0.0))
	for id: String in levels.keys():
		var entry := find(id)
		if entry.has("effects"):
			total += float((entry["effects"] as Dictionary).get(stat, 0.0))
			continue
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
	if is_evolution(id) or entry.has("effects"):
		return str(entry.get("text", ""))
	var amount := level_value(id, level)
	var shown: String
	if PERCENT_STATS.has(str(entry.get("stat", ""))):
		shown = str(int(round(amount * 100.0)))
	else:
		shown = str(int(round(amount)))
	return str(entry.get("text", "")).replace("{v}", shown)


## Seçimde sunulabilecek lütuflar: en yüksek seviyeye varmamış ve bir evrime
## dönüşmemiş olanlar; `hero_id` verilirse o kahramanın özel lütufları da.
static func available(levels: Dictionary, hero_id: String = "") -> Array[String]:
	var result: Array[String] = []
	var used := consumed(levels)
	var pool := ids()
	pool.append_array(hero_ids(hero_id))
	for id in pool:
		if int(levels.get(id, 0)) < max_level(id) and not used.has(id):
			result.append(id)
	return result


## Teklif: nadirlik ağırlığıyla, birbirinden farklı en çok `count` lütuf.
## `exclude` (ör. yenilemeden önceki kartlar) yeterince seçenek varsa dışarıda kalır.
static func offer(levels: Dictionary, rng: RandomNumberGenerator, count: int = -1,
		exclude: Array[String] = [], hero_id: String = "") -> Array[String]:
	if count < 0:
		count = offer_size()
	var pool := available(levels, hero_id)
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
	# Hazır evrim varsa biri (rastgele) ortadaki karta geçer; yenilemede de kalır.
	var ready := ready_evolutions(levels)
	if not ready.is_empty() and count > 0:
		var evolution := ready[rng.randi_range(0, ready.size() - 1)]
		if result.size() >= count:
			result.resize(count - 1)
		result.insert(mini(1, result.size()), evolution)
	return result


## Seçilen lütfu ekler; geçersizse ya da en yüksek seviyedeyse değişmez.
## Evrim seçilince iki parçası silinir, yerine evrim gelir.
static func add(levels: Dictionary, id: String) -> Dictionary:
	var result := levels.duplicate()
	if is_evolution(id):
		if evolution_ready(levels, id):
			for part in parts(id):
				result.erase(part)
			result[id] = 1
		return result
	if exists(id) and not is_deal(id) and int(result.get(id, 0)) < max_level(id):
		result[id] = int(result.get(id, 0)) + 1
	return result


## Yapay zekâ takım arkadaşının seçimi: en nadir kart (eşitse ilki). Kuzgun
## Pazarlığı destansı sayılır; canı DEAL_AI_MIN_HEALTH oranının altındaysa hiç alınmaz.
static func companion_choice(offer_ids: Array[String], health_ratio: float = 1.0) -> int:
	var best := -1
	var best_rank := -2
	for i in offer_ids.size():
		var rank := RARITIES.find(rarity(offer_ids[i]))
		if is_deal(offer_ids[i]):
			rank = RARITIES.find("epic") if health_ratio >= DEAL_AI_MIN_HEALTH else -1
		if rank > best_rank:
			best = i
			best_rank = rank
	return maxi(best, 0)


# --- Kuzgun Pazarlığı ---

static func deal_chance() -> float:
	return float(table().get("deal_chance", 0.2))


## Pazarlık kartı en erken bu dalga temizlenince çıkar.
static func deal_from_wave() -> int:
	return int(table().get("deal_from_wave", 2))


## Pazarlıkla gelebilecek destansı lütuflar (kahramanınkiler dahil).
static func deal_pool(levels: Dictionary, hero_id: String) -> Array[String]:
	var result: Array[String] = []
	for id in available(levels, hero_id):
		if rarity(id) == "epic":
			result.append(id)
	return result


## Pazarlık sunulabilir mi: bu avda alınmadı ve verilecek destansı lütuf var.
static func deal_ready(levels: Dictionary, hero_id: String) -> bool:
	return exists(DEAL) and not levels.has(DEAL) and not deal_pool(levels, hero_id).is_empty()


## Kartlardan birini pazarlık kartı yapar (evrim kartına dokunmaz; sondaki kart).
static func with_deal(offer_ids: Array[String]) -> Array[String]:
	var result := offer_ids.duplicate()
	if result.is_empty():
		return [DEAL] as Array[String]
	for i in range(result.size() - 1, -1, -1):
		if not is_evolution(result[i]):
			result[i] = DEAL
			return result
	result.append(DEAL)
	return result


## Pazarlığı alır: en yüksek can düşer (DEAL lütfunun etkisi) ve rastgele bir
## destansı lütuf gelir. Döner: {levels, gained} (gained: gelen lütuf).
static func take_deal(levels: Dictionary, hero_id: String, rng: RandomNumberGenerator) -> Dictionary:
	if not deal_ready(levels, hero_id):
		return {"levels": levels.duplicate(), "gained": ""}
	var pool := deal_pool(levels, hero_id)
	var gained := pool[rng.randi_range(0, pool.size() - 1)]
	var result := levels.duplicate()
	result[DEAL] = 1
	result = add(result, gained)
	return {"levels": result, "gained": gained}


## Ağ için: {id: seviye} -> "id=2;id=1" (sıra lütuf tablosundaki gibi).
static func encode(levels: Dictionary) -> String:
	var pieces: PackedStringArray = []
	for id in all_ids():
		if int(levels.get(id, 0)) > 0:
			pieces.append("%s=%d" % [id, int(levels[id])])
	return ";".join(pieces)


static func decode(text: String) -> Dictionary:
	var result: Dictionary = {}
	for part in text.split(";", false):
		var pair := part.split("=")
		if pair.size() == 2 and exists(pair[0]):
			result[pair[0]] = clampi(int(pair[1]), 0, max_level(pair[0]))
	return result
