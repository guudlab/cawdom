class_name ChestRules
extends RefCounted
## Sandıklar ve içlerinden çıkanlar (res://data/chests.json).
##
## Sandık türleri: Tahta, Altın, Platin, Elmas. Sandık açılınca bir kart
## listesi çıkar; her kart bir ödüldür:
##   {type: "gold", amount}
##   {type: "materials", materials: {id: adet}}   (boss malzemesi dahil)
##   {type: "item", item: {...}}                  (GearRules biçiminde eşya)
##   {type: "currency", id: "gems", amount}       (Mavi Elmas; Platin, Elmas)
## Altın ve malzeme her zaman çıkar; ekipman ve Mavi Elmas sandığın
## olasılığıyla çıkar (her sandıkta her şey çıkmaz). Olasılıklar odds() ile
## oyunda aynen gösterilir. Sandıktan kostüm çıkmaz: kostümler yalnızca Mavi
## Elmas ile alınır (Kaan 2026-12-13).
##
## Sandıklar oynayarak, Sezon/Kupa Yolu'ndan ve dükkândan (ücretsiz ya da
## oyunda kazanılan altınla) gelir; gerçek parayla sandık satılmaz. Gerçek
## para ya da Mavi Elmas ile sandık satılırsa mağaza kuralları değişir (bkz.
## docs/ekonomi-sandik-elmas.md).


static func _data() -> Dictionary:
	return GameData.table("chests")


static func ids() -> Array[String]:
	var result: Array[String] = []
	for entry: Variant in _data().get("chests", []):
		if entry is Dictionary:
			result.append(str((entry as Dictionary).get("id", "")))
	return result


static func chest(id: String) -> Dictionary:
	for entry: Variant in _data().get("chests", []):
		if entry is Dictionary and str((entry as Dictionary).get("id", "")) == id:
			return entry
	return {}


static func display_name(id: String) -> String:
	return str(chest(id).get("name", "Sandık"))


## Sandık açar. Kart listesi döner; bilinmeyen sandıkta boş.
static func open(id: String, hero_id: String, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var info := chest(id)
	var cards: Array[Dictionary] = []
	if info.is_empty():
		return cards
	cards.append({"type": "gold", "amount": _range(info.get("gold", [0, 0]), rng)})
	var materials := split_materials(_range(info.get("materials", [0, 0]), rng), rng)
	var boss := int(info.get("boss", 0))
	if boss > 0:
		var boss_id := str(GameData.table("economy").get("boss_material", ""))
		if boss_id != "":
			materials[boss_id] = int(materials.get(boss_id, 0)) + boss
	if not materials.is_empty():
		cards.append({"type": "materials", "materials": materials})
	if rng.randf() < float(info.get("item_chance", 0.0)):
		var item := roll_item(hero_id, _weighted(info.get("item_rarity", {}), rng), rng)
		if not item.is_empty():
			cards.append({"type": "item", "item": item})
	if rng.randf() < float(info.get("gems_chance", 0.0)):
		var gems := _range(info.get("gems", [0, 0]), rng)
		if gems > 0:
			cards.append({"type": "currency", "id": "gems", "amount": gems})
	return cards


## Sandıktan ne çıkabileceği, oyunda gösterilecek biçimde. Sıra: her zaman
## çıkanlar, sonra olasılıklı olanlar. Döner: [{kind ("gold" | "materials" |
## "boss" | "item" | "gems"), label, amount ("40-80"), chance (0..1)}].
## Ekipman satırında nadirlik payları da vardır: rarities [{id, name, chance}]
## (chance: o nadirlikte ekipman çıkma olasılığının tamamı).
static func odds(id: String) -> Array[Dictionary]:
	var info := chest(id)
	var rows: Array[Dictionary] = []
	if info.is_empty():
		return rows
	rows.append({"kind": "gold", "label": "Altın", "amount": _range_text(info.get("gold", 0)), "chance": 1.0})
	rows.append({"kind": "materials", "label": "Malzeme", "amount": _range_text(info.get("materials", 0)),
		"chance": 1.0})
	var boss := int(info.get("boss", 0))
	if boss > 0:
		var boss_id := str(GameData.table("economy").get("boss_material", ""))
		rows.append({"kind": "boss", "label": _material_name(boss_id, "Boss malzemesi"),
			"amount": str(boss), "chance": 1.0})
	var item_chance := float(info.get("item_chance", 0.0))
	if item_chance > 0.0:
		var weights: Variant = info.get("item_rarity", {})
		var total := 0.0
		if weights is Dictionary:
			for key: Variant in weights:
				total += float(weights[key])
		var rarities: Array[Dictionary] = []
		if total > 0.0:
			for key: Variant in weights:
				rarities.append({"id": str(key), "name": str(GearRules.rarity(str(key)).get("name", str(key))),
					"chance": item_chance * float(weights[key]) / total})
		rows.append({"kind": "item", "label": "Ekipman", "amount": "1", "chance": item_chance,
			"rarities": rarities})
	var gems_chance := float(info.get("gems_chance", 0.0))
	if gems_chance > 0.0:
		rows.append({"kind": "gems", "label": WalletRules.display_name("gems"),
			"amount": _range_text(info.get("gems", 0)), "chance": gems_chance})
	return rows


## Bu sandıktan Mavi Elmas çıkabilir mi (yüksek seviyeli sandık).
static func gives_gems(id: String) -> bool:
	return float(chest(id).get("gems_chance", 0.0)) > 0.0


## Olasılığın yazısı: 1.0 -> "Kesin", 0.08 -> "%8", 0.025 -> "%2,5".
static func chance_text(chance: float) -> String:
	if chance >= 0.9999:
		return "Kesin"
	var percent := chance * 100.0
	if absf(percent - roundf(percent)) < 0.05:
		return "%%%d" % int(roundf(percent))
	return ("%%%.1f" % percent).replace(".", ",")


static func _range_text(value: Variant) -> String:
	if value is Array and (value as Array).size() == 2:
		if int(value[0]) == int(value[1]):
			return str(int(value[0]))
		return "%d-%d" % [int(value[0]), int(value[1])]
	return str(int(value)) if (value is int or value is float) else "0"


static func _material_name(id: String, fallback: String) -> String:
	for entry: Variant in GameData.table("materials").get("materials", []):
		if entry is Dictionary and str((entry as Dictionary).get("id", "")) == id:
			return str((entry as Dictionary).get("name", fallback))
	return fallback


## `count` sıradan malzemeyi sıradan malzeme türlerine rastgele böler.
static func split_materials(count: int, rng: RandomNumberGenerator) -> Dictionary:
	var common: Array[String] = []
	for entry: Variant in GameData.table("materials").get("materials", []):
		if entry is Dictionary and str((entry as Dictionary).get("tier", "")) == "common":
			common.append(str((entry as Dictionary)["id"]))
	var result := {}
	if common.is_empty():
		return result
	for i in count:
		var id := common[rng.randi_range(0, common.size() - 1)]
		result[id] = int(result.get(id, 0)) + 1
	return result


## Kahramana uygun rastgele şablonda, verilen nadirlikte eşya.
static func roll_item(hero_id: String, rarity_id: String, rng: RandomNumberGenerator) -> Dictionary:
	if GearRules.rarity(rarity_id).is_empty():
		return {}
	var pool: Array[Dictionary] = []
	for entry: Variant in GameData.table("items").get("templates", []):
		if not entry is Dictionary:
			continue
		var owner := str((entry as Dictionary).get("hero", ""))
		if owner == "" or owner == hero_id:
			pool.append(entry)
	if pool.is_empty():
		return {}
	var tpl: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	return {"uid": "", "template": tpl["id"], "rarity": rarity_id, "level": 1,
		"perks": GearRules.roll_perks(str(tpl.get("slot", "")), rarity_id, rng)}


static func _range(value: Variant, rng: RandomNumberGenerator) -> int:
	if value is Array and (value as Array).size() == 2:
		return rng.randi_range(int(value[0]), int(value[1]))
	return int(value) if (value is int or value is float) else 0


static func _weighted(weights: Variant, rng: RandomNumberGenerator) -> String:
	if not weights is Dictionary or (weights as Dictionary).is_empty():
		return "common"
	var total := 0.0
	for key: Variant in weights:
		total += float(weights[key])
	var pick := rng.randf() * total
	for key: Variant in weights:
		pick -= float(weights[key])
		if pick < 0.0:
			return str(key)
	return str((weights as Dictionary).keys().back())
