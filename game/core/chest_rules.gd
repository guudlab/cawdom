class_name ChestRules
extends RefCounted
## Sandıklar ve içlerinden çıkanlar (res://data/chests.json).
##
## Sandık türleri: Tahta, Altın, Platin, Elmas. Sandık açılınca bir kart
## listesi çıkar; her kart bir ödüldür:
##   {type: "gold", amount}
##   {type: "materials", materials: {id: adet}}   (boss malzemesi dahil)
##   {type: "item", item: {...}}                  (GearRules biçiminde eşya)
##   {type: "costume", id}
##   {type: "shards", amount}                     (kostüm parçası)
## Sandıklar yalnızca oynayarak, Sezon ve Kupa Yolu'ndan kazanılır; gerçek
## parayla sandık satılmaz.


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


## Sandık açar. `owned_costumes`: oyuncunun sahip olduğu kostümler (tekrar
## çıkmasın diye). Kart listesi döner; bilinmeyen sandıkta boş.
static func open(id: String, hero_id: String, owned_costumes: Array,
		rng: RandomNumberGenerator) -> Array[Dictionary]:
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
	if rng.randf() < float(info.get("costume_chance", 0.0)):
		var pool: Array[String] = []
		for costume_id in CostumeRules.chest_pool():
			if not owned_costumes.has(costume_id):
				pool.append(costume_id)
		if pool.is_empty():
			cards.append({"type": "shards", "amount": CostumeRules.duplicate_shards()})
		else:
			cards.append({"type": "costume", "id": pool[rng.randi_range(0, pool.size() - 1)]})
	var shards := _range(info.get("shards", [0, 0]), rng)
	if shards > 0:
		cards.append({"type": "shards", "amount": shards})
	return cards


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
