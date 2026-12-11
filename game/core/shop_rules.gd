class_name ShopRules
extends RefCounted
## Altın Dükkânı (`res://data/shop.json`; Kaan'ın onayı 2026-12-11). Saf
## fonksiyonlardır.
##
## Değişmez kurallar: rastgele içerikli hiçbir şey satılmaz (sandık yok), her
## teklifin içeriği ve fiyatı baştan görünür, gerçek para yok, Mavi Elmas
## satılmaz. Günün teklifleri tarihten türetilir: o gün herkes aynı teklifleri
## görür (QuestRules.daily_ids ile aynı yöntem). Günün Yıldızı'nın yan etkisi de
## tarihten seçilir ve kartta yazar; alınca tam o eşya gelir.
##
## Teklif biçimi: {id, type ("currency" | "materials" | "item"), price, ...}
##   currency: {currency, amount}; materials: {material, amount};
##   item: {item: {template, rarity, level, perks}}.
##
## Kayıt (TestSave "shop"): {"day": "YYYY-MM-DD", "bought": [teklif kimliği],
## "gift_day": hediyenin alındığı gün}. Gün değişince "bought" boşalır.
## Kostümler ayrıca kaydedilmez: alınan kostüm kostüm kaydına (owned) girer.
##
## PLACEHOLDER: kayıt şimdilik cihazda (TestSave); sunucu gelince aynı kural
## sunucuda çalışacak (tarih ve fiyat sunucudan).

const FEATURED_ID: String = "yildiz"


static func _data() -> Dictionary:
	return GameData.table("shop")


static func gift_gold() -> int:
	return int((_data().get("gift", {}) as Dictionary).get("gold", 0))


# --- Günün Yıldızı ---

## Günün Yıldızı: nadir, belirli bir ekipman (yan etkisi dahil).
static func featured(today: String) -> Dictionary:
	var config: Dictionary = _data().get("featured", {})
	var templates: Array = config.get("templates", [])
	if templates.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("dukkan-yildiz-" + today)
	var template := str(templates[rng.randi_range(0, templates.size() - 1)])
	var rarity_id := str(config.get("rarity", "rare"))
	var slot := str(GearRules.template(template).get("slot", ""))
	var perks := GearRules.roll_perks(slot, rarity_id, rng)
	return {"id": FEATURED_ID, "type": "item", "price": int(config.get("price", 0)),
		"item": {"template": template, "rarity": rarity_id, "level": 1, "perks": perks}}


# --- Günün teklifleri ---

## Günün altın teklifleri: önce sabit olanlar (Mavi Tüy), sonra günün
## malzemeleri ve sıradan ekipmanları.
static func offers(today: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Variant in _data().get("fixed", []):
		if entry is Dictionary:
			result.append((entry as Dictionary).duplicate(true))
	var counts: Dictionary = _data().get("daily", {})
	for entry in _pick("materials", int(counts.get("materials", 0)), today):
		result.append({"id": str(entry["id"]), "type": "materials", "material": str(entry["material"]),
			"amount": int(entry["amount"]), "price": int(entry["price"])})
	for entry in _pick("items", int(counts.get("items", 0)), today):
		result.append({"id": str(entry["id"]), "type": "item", "price": int(entry["price"]),
			"item": {"template": str(entry["template"]), "rarity": "common", "level": 1, "perks": []}})
	return result


## Havuzdan tarihe bağlı, tekrarsız seçim (aynı malzeme ya da şablon bir kez).
static func _pick(pool_name: String, count: int, today: String) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for entry: Variant in _data().get(pool_name, []):
		if entry is Dictionary:
			pool.append(entry)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("dukkan-%s-%s" % [pool_name, today])
	var result: Array[Dictionary] = []
	var seen: Array[String] = []
	while result.size() < count and not pool.is_empty():
		var entry: Dictionary = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		var key := str(entry.get("material", entry.get("template", entry.get("id", ""))))
		if seen.has(key):
			continue
		seen.append(key)
		result.append(entry)
	return result


## Bugün satılan teklif (yıldız dahil); yoksa boş sözlük.
static func offer(id: String, today: String) -> Dictionary:
	if id == FEATURED_ID:
		return featured(today)
	for entry in offers(today):
		if str(entry["id"]) == id:
			return entry
	return {}


# --- Kostüm vitrini ---

## Haftanın vitrini: renk tonu (nadir) kostümler Mavi Tüy ile, bir destansı
## kostüm Mavi Elmas ile. Efsanevi kostüm satılmaz. Hafta pazartesi başlar.
## Döner: [{id, currency, price}].
static func costumes(today: String) -> Array[Dictionary]:
	var config: Dictionary = _data().get("costumes", {})
	var prices: Dictionary = config.get("prices", {})
	var count := int(config.get("count", 6))
	var epic_count := int(config.get("epic", 1))
	var rare: Array[String] = []
	var epic: Array[String] = []
	for entry in CostumeRules.all():
		match str(entry.get("rarity", "")):
			"rare":
				rare.append(str(entry["id"]))
			"epic":
				epic.append(str(entry["id"]))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("dukkan-vitrin-" + QuestRules.week_of(today))
	var picked: Array[String] = []
	while picked.size() < count - epic_count and not rare.is_empty():
		picked.append(rare.pop_at(rng.randi_range(0, rare.size() - 1)))
	while picked.size() < count and not epic.is_empty():
		picked.append(epic.pop_at(rng.randi_range(0, epic.size() - 1)))
	var result: Array[Dictionary] = []
	for id in picked:
		var price: Dictionary = prices.get(CostumeRules.rarity_of(id), {})
		if price.is_empty():
			continue
		result.append({"id": id, "currency": str(price.get("currency", "")), "price": int(price.get("price", 0))})
	return result


## Bu hafta vitrindeki kostüm; yoksa boş sözlük.
static func costume_offer(id: String, today: String) -> Dictionary:
	for entry in costumes(today):
		if str(entry["id"]) == id:
			return entry
	return {}


# --- Kayıt ---

static func state_of(progress: Dictionary, today: String) -> Dictionary:
	var raw: Variant = progress.get("shop", {})
	var saved: Dictionary = raw if raw is Dictionary else {}
	var bought: Array = []
	if str(saved.get("day", "")) == today and saved.get("bought") is Array:
		for id: Variant in saved["bought"]:
			if not bought.has(str(id)):
				bought.append(str(id))
	return {"day": today, "bought": bought, "gift_day": str(saved.get("gift_day", ""))}


static func is_bought(state: Dictionary, id: String) -> bool:
	return (state.get("bought", []) as Array).has(id)


static func gift_taken(state: Dictionary, today: String) -> bool:
	return str(state.get("gift_day", "")) == today


## Lobideki rozet: alınmamış günün hediyesi (1) ya da yok (0).
static func claimable_count(progress: Dictionary, today: String) -> int:
	return 0 if gift_taken(state_of(progress, today), today) or gift_gold() <= 0 else 1


## Teklifin karta dönüşü (ChestOpening ve TestSave._apply_cards biçimi).
static func cards_of(entry: Dictionary) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	match str(entry.get("type", "")):
		"currency":
			cards.append({"type": "currency", "id": str(entry["currency"]), "amount": int(entry["amount"])})
		"materials":
			cards.append({"type": "materials", "materials": {str(entry["material"]): int(entry["amount"])}})
		"item":
			cards.append({"type": "item", "item": (entry["item"] as Dictionary).duplicate(true)})
	return cards


# --- Gösterim ---

## Kartın başlığı.
static func title_of(entry: Dictionary) -> String:
	match str(entry.get("type", "")):
		"currency":
			return WalletRules.display_name(str(entry["currency"]))
		"materials":
			return material_name(str(entry["material"]))
		"item":
			return str(GearRules.template(str((entry["item"] as Dictionary)["template"])).get("name", "?"))
	return "?"


## Kartın alt satırı ("x10", "Sıradan zırh").
static func detail_of(entry: Dictionary) -> String:
	match str(entry.get("type", "")):
		"currency", "materials":
			return "x%d" % int(entry["amount"])
		"item":
			var item: Dictionary = entry["item"]
			var rarity_name := str(GearRules.rarity(str(item["rarity"])).get("name", ""))
			return "%s %s" % [rarity_name, slot_name(str(GearRules.template(str(item["template"])).get("slot", "")))]
	return ""


static func rarity_of(entry: Dictionary) -> String:
	match str(entry.get("type", "")):
		"currency":
			return "rare"
		"materials":
			var tier := ""
			for material: Dictionary in GameData.table("materials").get("materials", []):
				if str(material.get("id", "")) == str(entry["material"]):
					tier = str(material.get("tier", ""))
			return "rare" if tier == "boss" else "common"
		"item":
			return str((entry["item"] as Dictionary).get("rarity", "common"))
	return "common"


static func material_name(id: String) -> String:
	for material: Dictionary in GameData.table("materials").get("materials", []):
		if str(material.get("id", "")) == id:
			return str(material.get("name", id))
	return id


static func slot_name(slot: String) -> String:
	match slot:
		"weapon":
			return "silah"
		"armor":
			return "zırh"
		"charm":
			return "tılsım"
	return slot


## "Şövalye silahı" için iyelik eki almış yuva adı.
static func slot_owned_name(slot: String) -> String:
	match slot:
		"weapon":
			return "silahı"
		"armor":
			return "zırhı"
		"charm":
			return "tılsımı"
	return slot
