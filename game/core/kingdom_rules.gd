class_name KingdomRules
extends RefCounted
## Krallık (`res://data/kingdom.json`): binalar, seviyeleri, yükseltme maliyeti
## ve süresi, üretim ve etkileri. Saf fonksiyonlardır; zaman Unix saniyesi
## olarak dışarıdan verilir (test kaydında cihaz saati, Nakama'da sunucu saati).
##
## Kayıt ("kingdom"): {
##   "levels": {bina: seviye},          # 0: kurulmadı
##   "upgrade": {"id", "to", "done_at"}, # tek inşaatçı; boşsa {} (bkz. builders)
##   "collected": {bina: unix},          # üreten binaların son toplama anı
## }
## Üretim "Topla"ya basınca geçen süreden hesaplanır; arka planda çalışan bir
## işlem yoktur. Depo `store_hours` saatte dolar, dolunca üretim durur.
##
## Etkiler yalnızca av ve ekonomidir: Demirci eşya yükseltmesinin altınını
## düşürür, Kütüphane avdan gelen XP'yi artırır, Karga Yuvası Yoldaş'ın topladığı
## paraları değerlendirir. Düelloya ve oyuncu gücüne hiçbir etkisi yoktur.

const HOUR: int = 3600


static func table() -> Dictionary:
	return GameData.table("kingdom")


static func buildings() -> Array:
	return table().get("buildings", [])


static func ids() -> Array[String]:
	var result: Array[String] = []
	for entry: Dictionary in buildings():
		result.append(str(entry.get("id", "")))
	return result


static func building(id: String) -> Dictionary:
	for entry: Dictionary in buildings():
		if str(entry.get("id", "")) == id:
			return entry
	return {}


static func display_name(id: String) -> String:
	return str(building(id).get("name", id))


static func max_level(id: String) -> int:
	return (building(id).get("levels", []) as Array).size()


static func builders() -> int:
	return maxi(int(table().get("builders", 1)), 1)


## Binanın `level` seviyesindeki değeri (0. seviyede 0).
static func value_at(id: String, level: int) -> float:
	var levels: Array = building(id).get("levels", [])
	if level < 1 or levels.is_empty():
		return 0.0
	return float((levels[mini(level, levels.size()) - 1] as Dictionary).get("value", 0.0))


## `level` seviyesinden bir üste çıkmanın maliyeti {gold, materials, seconds};
## en üstteyse boş.
static func next_cost(id: String, level: int) -> Dictionary:
	var levels: Array = building(id).get("levels", [])
	if level < 0 or level >= levels.size():
		return {}
	var entry: Dictionary = levels[level]
	var materials: Dictionary = {}
	var raw: Dictionary = entry.get("materials", {})
	for material: String in raw.keys():
		materials[material] = int(raw[material])
	return {"gold": int(entry.get("gold", 0)), "materials": materials, "seconds": int(entry.get("seconds", 0))}


# --- Kayıt ---

static func empty_state(now: int) -> Dictionary:
	var levels: Dictionary = {}
	for id in ids():
		levels[id] = 0
	var start: Dictionary = table().get("start", {})
	for id: String in start.keys():
		levels[id] = int(start[id])
	var collected: Dictionary = {}
	for id in ids():
		if is_producer(id):
			collected[id] = now
	return {"levels": levels, "upgrade": {}, "collected": collected}


## Kayıttaki krallık; bitmiş yükseltme varsa tamamlanmış olarak döner.
static func state_of(progress: Dictionary, now: int) -> Dictionary:
	var raw: Variant = progress.get("kingdom", {})
	var saved: Dictionary = raw if raw is Dictionary else {}
	var state := empty_state(now)
	if saved.is_empty():
		return state
	var levels: Dictionary = saved.get("levels", {}) if saved.get("levels") is Dictionary else {}
	for id in ids():
		if levels.has(id):
			(state["levels"] as Dictionary)[id] = clampi(int(levels[id]), 0, max_level(id))
	var collected: Dictionary = saved.get("collected", {}) if saved.get("collected") is Dictionary else {}
	for id: String in (state["collected"] as Dictionary).keys():
		if collected.has(id):
			(state["collected"] as Dictionary)[id] = mini(int(collected[id]), now)
	var upgrade: Dictionary = saved.get("upgrade", {}) if saved.get("upgrade") is Dictionary else {}
	if not upgrade.is_empty() and ids().has(str(upgrade.get("id", ""))):
		state["upgrade"] = {"id": str(upgrade["id"]), "to": int(upgrade.get("to", 0)),
			"done_at": int(upgrade.get("done_at", now))}
	finish(state, now)
	return state


static func level_of(state: Dictionary, id: String) -> int:
	return int((state.get("levels", {}) as Dictionary).get(id, 0))


## Diğer binaların çıkabileceği en yüksek seviye (Kale'nin seviyesi).
static func cap_of(state: Dictionary, id: String) -> int:
	if id == "kale":
		return max_level(id)
	return mini(level_of(state, "kale"), max_level(id))


## Bina kurulabilir mi (Kale seviyesi şartı; yoksa hep).
static func unlocked(state: Dictionary, id: String) -> bool:
	return level_of(state, "kale") >= int(building(id).get("needs_kale", 0))


static func is_producer(id: String) -> bool:
	return str(building(id).get("unit", "")) == "per_hour"


## Şu anki yükseltme (yoksa {}).
static func upgrading(state: Dictionary) -> Dictionary:
	return state.get("upgrade", {})


static func seconds_left(state: Dictionary, now: int) -> int:
	var upgrade := upgrading(state)
	return 0 if upgrade.is_empty() else maxi(int(upgrade["done_at"]) - now, 0)


## Bitmiş yükseltmeyi tamamlar. Döner: tamamlanan binanın kimliği ("" yoksa).
static func finish(state: Dictionary, now: int) -> String:
	var upgrade := upgrading(state)
	if upgrade.is_empty() or int(upgrade["done_at"]) > now:
		return ""
	var id := str(upgrade["id"])
	(state["levels"] as Dictionary)[id] = int(upgrade["to"])
	state["upgrade"] = {}
	return id


## Yükseltmenin neden yapılamayacağı ("" yapılabilir). `gold` ve `materials`
## oyuncunun elindekiler.
static func upgrade_error(state: Dictionary, id: String, gold: int, materials: Dictionary, now: int) -> String:
	if building(id).is_empty():
		return "Bilinmeyen bina"
	if not unlocked(state, id):
		return "Kale %d'te açılır" % int(building(id).get("needs_kale", 0))
	var level := level_of(state, id)
	if level >= max_level(id):
		return "En yüksek seviyede"
	if level >= cap_of(state, id):
		return "Önce Kale'yi yükselt"
	if not upgrading(state).is_empty() and seconds_left(state, now) > 0:
		return "İnşaatçı meşgul"
	var cost := next_cost(id, level)
	if gold < int(cost["gold"]):
		return "Altın yetersiz"
	var needed: Dictionary = cost["materials"]
	for material: String in needed.keys():
		if int(materials.get(material, 0)) < int(needed[material]):
			return "Malzeme yetersiz"
	return ""


## Yükseltmeyi başlatır (maliyet ödenmiş sayılır). Süresiz seviyeler hemen biter.
## Üreten binanın birikmişi önce toplanmalıdır (bkz. TestSave.kingdom_upgrade).
static func start_upgrade(state: Dictionary, id: String, now: int) -> void:
	var level := level_of(state, id)
	var cost := next_cost(id, level)
	state["upgrade"] = {"id": id, "to": level + 1, "done_at": now + int(cost.get("seconds", 0))}
	if level == 0 and is_producer(id):
		(state["collected"] as Dictionary)[id] = now + int(cost.get("seconds", 0))
	finish(state, now)


# --- Üretim ---

## Üreten binanın deposunda biriken miktar (bütün sayı). Yükselirken üretim sürer.
static func pending(state: Dictionary, id: String, now: int) -> int:
	if not is_producer(id):
		return 0
	var level := level_of(state, id)
	if level < 1:
		return 0
	var since := int((state.get("collected", {}) as Dictionary).get(id, now))
	var hours := minf(float(maxi(now - since, 0)) / float(HOUR), float(building(id).get("store_hours", 8)))
	return int(floor(value_at(id, level) * hours))


## Deponun alabileceği en çok miktar.
static func capacity(state: Dictionary, id: String) -> int:
	return int(floor(value_at(id, level_of(state, id)) * float(building(id).get("store_hours", 8))))


## Birikeni toplar; sayaç şimdiye alınır. Döner: {"gold": n} ya da
## {"materials": {id: n}} (boşsa {}).
static func collect(state: Dictionary, id: String, now: int) -> Dictionary:
	var amount := pending(state, id, now)
	if amount <= 0:
		return {}
	(state["collected"] as Dictionary)[id] = now
	var stat := str(building(id).get("stat", ""))
	if stat == "gold_per_hour":
		return {"gold": amount}
	# Malzeme: listedeki türler arasında sırayla paylaştırılır.
	var kinds: Array = building(id).get("materials", [])
	if kinds.is_empty():
		return {}
	var materials: Dictionary = {}
	for i in amount:
		var kind := str(kinds[i % kinds.size()])
		materials[kind] = int(materials.get(kind, 0)) + 1
	return {"materials": materials}


# --- Etkiler (yalnızca av ve ekonomi) ---

## Etkinin değeri: "upgrade_discount", "hunt_xp", "pet_gold".
static func effect(state: Dictionary, stat: String) -> float:
	for entry: Dictionary in buildings():
		if str(entry.get("stat", "")) == stat:
			return value_at(str(entry["id"]), level_of(state, str(entry["id"])))
	return 0.0


## Demirci indirimiyle eşya yükseltme maliyeti (yalnızca altın düşer).
static func discounted(cost: Dictionary, discount: float) -> Dictionary:
	if cost.is_empty() or discount <= 0.0:
		return cost
	var result := cost.duplicate(true)
	result["gold"] = int(round(float(cost.get("gold", 0)) * (1.0 - clampf(discount, 0.0, 0.9))))
	return result


## Kütüphane etkisiyle av XP'si.
static func hunt_xp(xp: int, state: Dictionary) -> int:
	return int(round(float(xp) * (1.0 + effect(state, "hunt_xp"))))


## Etkinin kısa yazısı (ör. "%15", "+35/sa", "Sv 4").
static func describe_value(id: String, level: int) -> String:
	var value := value_at(id, level)
	match str(building(id).get("unit", "")):
		"percent":
			return "%%%d" % roundi(value * 100.0)
		"per_hour":
			return "+%d/sa" % roundi(value)
		"flat":
			return "+%d" % roundi(value)
		_:
			return "Sv %d" % roundi(value)


## Etkinin satır başlığı.
static func stat_title(id: String) -> String:
	match str(building(id).get("stat", "")):
		"cap":
			return "Bina seviye sınırı"
		"gold_per_hour":
			return "Saatte altın"
		"materials_per_hour":
			return "Saatte malzeme"
		"upgrade_discount":
			return "Yükseltme indirimi"
		"hunt_xp":
			return "Av XP'si"
		"pet_gold":
			return "Para başına altın"
	return ""
