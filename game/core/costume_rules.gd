class_name CostumeRules
extends RefCounted
## Kostümler (res://data/costumes.json). Kostüm yalnızca görünüştür, güç vermez;
## sunucu kostüme bakarak hiçbir sayı değiştirmez.
##
## Her kahramanın bir de "klasik" görünüşü vardır: kimliği boş metindir ("")
## ve herkeste açıktır.


static func _data() -> Dictionary:
	return GameData.table("costumes")


static func all() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Variant in _data().get("costumes", []):
		if entry is Dictionary:
			result.append(entry)
	return result


static func costume(id: String) -> Dictionary:
	for entry in all():
		if str(entry.get("id", "")) == id:
			return entry
	return {}


static func is_valid(id: String) -> bool:
	return not costume(id).is_empty()


static func hero_of(id: String) -> String:
	return str(costume(id).get("hero", ""))


## Kahramanın kostümleri (klasik hariç).
static func of_hero(hero_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in all():
		if str(entry.get("hero", "")) == hero_id:
			result.append(entry)
	return result


static func display_name(id: String) -> String:
	if id == "":
		return "Klasik"
	return str(costume(id).get("name", "?"))


static func rarity_of(id: String) -> String:
	if id == "":
		return "common"
	return str(costume(id).get("rarity", "common"))


## Görünüş ayarı: {hue (derece), saturation, value}. Klasikte değişiklik yok.
static func look(id: String) -> Dictionary:
	var raw: Variant = costume(id).get("look", {})
	var source: Dictionary = raw if raw is Dictionary else {}
	return {"hue": float(source.get("hue", 0.0)), "saturation": float(source.get("saturation", 1.0)),
		"value": float(source.get("value", 1.0))}


## Sandıktan çıkabilecek ve parçayla alınabilecek kostümler.
static func chest_pool() -> Array[String]:
	var result: Array[String] = []
	for entry in all():
		if str(entry.get("source", "")) == "chest":
			result.append(str(entry["id"]))
	return result


static func shards_per_costume() -> int:
	return int(GameData.table("chests").get("shards_per_costume", 10))


static func duplicate_shards() -> int:
	return int(GameData.table("chests").get("duplicate_shards", 3))


## Kayıttaki kostüm bölümü: {owned: [], equipped: {hero_id: id}, shards}.
static func state_of(progress: Dictionary) -> Dictionary:
	var raw: Variant = progress.get("costumes", {})
	var source: Dictionary = raw if raw is Dictionary else {}
	var owned: Array = []
	var raw_owned: Variant = source.get("owned", [])
	if raw_owned is Array:
		for id: Variant in raw_owned:
			if is_valid(str(id)) and not owned.has(str(id)):
				owned.append(str(id))
	var equipped := {}
	var raw_equipped: Variant = source.get("equipped", {})
	if raw_equipped is Dictionary:
		for hero: Variant in raw_equipped:
			var id := str((raw_equipped as Dictionary)[hero])
			if owned.has(id) and hero_of(id) == str(hero):
				equipped[str(hero)] = id
	return {"owned": owned, "equipped": equipped, "shards": maxi(0, int(source.get("shards", 0)))}


## Kostüm bu kahramanın değilse (ör. kahraman değişti) klasik görünüş ("").
static func equipped_or_classic(costume_id: String, hero_id: String) -> String:
	return costume_id if hero_of(costume_id) == hero_id else ""


## Kahramanın giydiği kostüm ("" klasik).
static func equipped_of(progress: Dictionary, hero_id: String) -> String:
	return str((state_of(progress)["equipped"] as Dictionary).get(hero_id, ""))
