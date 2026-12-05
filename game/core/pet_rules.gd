class_name PetRules
extends RefCounted
## Karga Yoldaş (bkz. data/pets.json): görünüşler, açılma koşulu ve avda yere
## düşen altının sayıları. Karga yalnızca görünüştür; güç vermez ve düelloda
## altın toplamaz.
##
## Kayıttaki biçim (`progress["pet"]`): {"equipped": id, "owned": [id, ...]}.
## Görünüş, o sezonun Sezon Yolu basamağına ulaşınca açılır; bir kez giyilen
## görünüş sonraki sezonlarda da kalır.


static func table() -> Dictionary:
	return GameData.table("pets")


static func skins() -> Array:
	return table().get("skins", [])


static func ids() -> Array[String]:
	var result: Array[String] = []
	for skin: Dictionary in skins():
		result.append(str(skin["id"]))
	return result


static func skin(id: String) -> Dictionary:
	for entry: Dictionary in skins():
		if entry.get("id", "") == id:
			return entry
	return {}


static func default_id() -> String:
	return ids()[0] if not ids().is_empty() else ""


static func index_of(id: String) -> int:
	return maxi(ids().find(id), 0)


## Ağdan gelen sıra -> görünüş kimliği.
static func id_at(index: int) -> String:
	var all := ids()
	return all[index] if index >= 0 and index < all.size() else default_id()


static func display_name(id: String) -> String:
	return str(skin(id).get("name", id))


static func unlock_tier(id: String) -> int:
	return int(skin(id).get("tier", 0))


static func color(id: String, part: String) -> Color:
	return Color(str(skin(id).get(part, "2b2440")))


static func _saved(progress: Dictionary) -> Dictionary:
	var raw: Variant = progress.get("pet", {})
	return raw if raw is Dictionary else {}


## Açık görünüşler: baştan açıklar, bu sezonun ulaşılan basamağıyla açılanlar
## ve kayıtta kalanlar.
static func owned(progress: Dictionary, today: String) -> Array[String]:
	var tier := SeasonRules.tier_for_points(int(SeasonRules.state_of(progress, today)["points"]))
	var saved: Variant = _saved(progress).get("owned", [])
	var result: Array[String] = []
	for id in ids():
		if unlock_tier(id) <= tier or (saved is Array and (saved as Array).has(id)):
			result.append(id)
	return result


## Giyilen görünüş (açık değilse varsayılan).
static func equipped(progress: Dictionary, today: String) -> String:
	var id := str(_saved(progress).get("equipped", ""))
	return id if owned(progress, today).has(id) else default_id()


static func coin_chance() -> float:
	return float(table().get("coin_chance", 0.35))


static func boss_coins() -> int:
	return int(table().get("boss_coins", 5))


static func coin_gold() -> int:
	return int(table().get("coin_gold", 3))


static func pickup_range() -> float:
	return float(table().get("pickup_range", 5.0))


static func coin_ticks() -> int:
	return int(round(float(table().get("coin_seconds", 20)) * Balance.TICKRATE))


static func max_coins() -> int:
	return int(table().get("max_coins", 14))
