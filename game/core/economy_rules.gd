class_name EconomyRules
extends RefCounted
## Ekipman ekonomisi: seviye yükseltme, eritme ve üretim maliyetleri.
## Sayılar `res://data/economy.json` dosyasındadır; Nakama modülü (crowzi.lua)
## aynı dosyayı okuyup maliyeti kendisi doğrular ve düşer. Bu sınıf yalnızca
## arayüzde maliyeti göstermek ve testler içindir.
##
## Maliyet biçimi: {"gold": n, "materials": {id: adet}}


static func _eco() -> Dictionary:
	return GameData.table("economy")


static func _cost(entry: Dictionary, material: String) -> Dictionary:
	var materials := {}
	if int(entry.get("material", 0)) > 0:
		materials[material] = int(entry["material"])
	var boss := str(_eco().get("boss_material", ""))
	if int(entry.get("boss", 0)) > 0:
		materials[boss] = int(materials.get(boss, 0)) + int(entry["boss"])
	return {"gold": int(entry.get("gold", 0)), "materials": materials}


static func _material_of(template_id: String) -> String:
	return str(GearRules.template(template_id).get("material", ""))


## Şablonun yükseltme ve üretim malzemesi.
static func material_of(template_id: String) -> String:
	return _material_of(template_id)


## Eşyayı bir seviye yükseltmenin maliyeti. En yüksek seviyedeyse boş sözlük.
static func upgrade_cost(item: Dictionary) -> Dictionary:
	var rarity_id := str(item.get("rarity", ""))
	var max_level := int(GearRules.rarity(rarity_id).get("max_level", 1))
	var level := int(item.get("level", 1))
	var table: Array = (_eco().get("upgrade", {}) as Dictionary).get(rarity_id, [])
	if level < 1 or level >= max_level or level - 1 >= table.size():
		return {}
	return _cost(table[level - 1], _material_of(str(item.get("template", ""))))


## Eşyayı eritince geri gelen altın ve malzeme.
static func salvage_value(item: Dictionary) -> Dictionary:
	var entry: Dictionary = (_eco().get("salvage", {}) as Dictionary).get(str(item.get("rarity", "")), {})
	if entry.is_empty():
		return {}
	var material := _material_of(str(item.get("template", "")))
	var value := _cost(entry, material)
	var extra := (int(item.get("level", 1)) - 1) * int(_eco().get("salvage_level_material", 0))
	if extra > 0:
		(value["materials"] as Dictionary)[material] = int((value["materials"] as Dictionary).get(material, 0)) + extra
	return value


## Bir şablonu bu nadirlikte üretmenin maliyeti. Üretilemiyorsa boş sözlük.
static func craft_cost(template_id: String, rarity_id: String) -> Dictionary:
	var entry: Dictionary = (_eco().get("craft", {}) as Dictionary).get(rarity_id, {})
	if entry.is_empty() or GearRules.template(template_id).is_empty():
		return {}
	return _cost(entry, _material_of(template_id))


## Üretilebilen nadirlikler (ucuzdan pahalıya).
static func craft_rarities() -> Array[String]:
	var result: Array[String] = []
	var craft: Dictionary = _eco().get("craft", {})
	for id in GearRules.rarity_ids():
		if craft.has(id):
			result.append(id)
	return result


## Oyuncunun bu maliyeti karşılayıp karşılayamadığı.
static func can_afford(cost: Dictionary, gold: int, materials: Dictionary) -> bool:
	if cost.is_empty() or gold < int(cost.get("gold", 0)):
		return false
	var needed: Dictionary = cost.get("materials", {})
	for id: String in needed:
		if int(materials.get(id, 0)) < int(needed[id]):
			return false
	return true


## Maliyeti kısa yazar: "35 altın · Diken Lifi 1".
static func describe(cost: Dictionary) -> String:
	if cost.is_empty():
		return ""
	var parts: Array[String] = ["%d altın" % int(cost.get("gold", 0))]
	var materials: Dictionary = cost.get("materials", {})
	for id: String in materials:
		parts.append("%s %d" % [LootRules.material_name(id), int(materials[id])])
	return " · ".join(parts)
