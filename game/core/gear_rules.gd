class_name GearRules
extends RefCounted
## Ekipman kuralları: şablonlar, nadirlik, düşüş ve takılı ekipmanın verdiği
## bonuslar. Saf hesap; sayılar `res://data/items.json` dosyasından gelir.
##
## Üç yuva var: Silah, Zırh, Tılsım. Her şablonun tek bir özelliği (stat) var:
## hasar, can, özel güç bekleme, savunma (alınan hasar azalır) ya da element
## gücü (ateş ve buz hasarı). Silahlar kahramana özeldir; zırh ve tılsım
## ortaktır. Bir eşya kaydı:
## {"uid": "...", "template": "kilic_diken", "rarity": "rare", "level": 1}
##
## Bonus = şablonun taban değeri x nadirlik gücü x (1 + 0.1 x (seviye - 1)).
## Örnek: Nadir Diken Kılıcı, 1. seviye: 0.06 x 1.8 = %10.8 hasar.
## Nadirlik eşyaya yan etki (perk) de verir: Sıradan 0, Nadir 1, Destansı 1,
## Efsanevi 2. Yan etkiler yuvaya göre `perks` listesinden, tekrarsız seçilir;
## etkilerini sunucu uygular (CombatServer, ReviveServer, HuntDirector).

const SLOTS: Array[String] = ["weapon", "armor", "charm"]
const SLOT_NAMES: Dictionary = {"weapon": "Silah", "armor": "Zırh", "charm": "Tılsım"}
## Özellikler, pencerede gösterilme sırasıyla.
const STATS: Array[String] = ["damage", "health", "defense", "elemental", "skill_cooldown"]
## Tılsımın bekleme süresi indirimi bu oranı geçemez.
const MAX_COOLDOWN_CUT: float = 0.4
## Savunma (alınan hasar azalması) bu oranı geçemez.
const MAX_DEFENSE: float = 0.4
const LEVEL_STEP: float = 0.1


static func _items() -> Dictionary:
	return GameData.table("items")


static func template(id: String) -> Dictionary:
	for entry: Dictionary in _items().get("templates", []):
		if entry.get("id", "") == id:
			return entry
	return {}


## Şablonun items.json "templates" sırası (-1: bilinmiyor). Ağda elde görünen
## silahı göndermek için (bkz. Player.weapon_skin).
static func template_index(id: String) -> int:
	var all: Array = _items().get("templates", [])
	for i in all.size():
		if (all[i] as Dictionary).get("id", "") == id:
			return i
	return -1


## Sıradaki şablonun kimliği ("" geçersiz sırada).
static func template_id_at(index: int) -> String:
	var all: Array = _items().get("templates", [])
	if index < 0 or index >= all.size():
		return ""
	return str((all[index] as Dictionary).get("id", ""))


static func rarity(id: String) -> Dictionary:
	for entry: Dictionary in _items().get("rarities", []):
		if entry.get("id", "") == id:
			return entry
	return {}


static func rarity_ids() -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in _items().get("rarities", []):
		ids.append(str(entry.get("id", "")))
	return ids


static func max_inventory() -> int:
	return int(_items().get("max_inventory", 60))


## Eşya kaydı geçerli mi (bilinen şablon ve nadirlik, geçerli seviye).
static func is_valid_item(item: Dictionary) -> bool:
	var info := rarity(str(item.get("rarity", "")))
	var level := int(item.get("level", 0))
	return not template(str(item.get("template", ""))).is_empty() and not info.is_empty() \
			and level >= 1 and level <= int(info.get("max_level", 1))


## Eşya bu kahramanın bu yuvasına takılabilir mi.
static func fits(item: Dictionary, slot: String, hero_id: String) -> bool:
	var tpl := template(str(item.get("template", "")))
	if tpl.is_empty() or tpl.get("slot", "") != slot:
		return false
	var owner := str(tpl.get("hero", ""))
	return owner == "" or owner == hero_id


## Eşyanın bonus oranı (0.108 = %10.8).
static func bonus(item: Dictionary) -> float:
	var tpl := template(str(item.get("template", "")))
	var info := rarity(str(item.get("rarity", "")))
	if tpl.is_empty() or info.is_empty():
		return 0.0
	var level := clampi(int(item.get("level", 1)), 1, int(info.get("max_level", 1)))
	return float(tpl.get("base", 0.0)) * float(info.get("power", 1.0)) * (1.0 + LEVEL_STEP * (level - 1))


## Takılı eşyaların toplam etkisi:
## {"damage": 0.1, "health": 0.14, "skill_cooldown": 0.07, "defense": 0.05, "elemental": 0.0}
static func totals(equipped_items: Array[Dictionary]) -> Dictionary:
	var result := {}
	for stat in STATS:
		result[stat] = 0.0
	for item in equipped_items:
		var stat := str(template(str(item.get("template", ""))).get("stat", ""))
		if result.has(stat):
			result[stat] = float(result[stat]) + bonus(item)
	result["skill_cooldown"] = minf(float(result["skill_cooldown"]), MAX_COOLDOWN_CUT)
	result["defense"] = minf(float(result["defense"]), MAX_DEFENSE)
	return result


## Eşyanın özelliği ("damage", "health"...; bilinmeyen şablonda "").
static func stat_of(item: Dictionary) -> String:
	return str(template(str(item.get("template", ""))).get("stat", ""))


## Kahramanın takılı eşyaları. `progress` Nakama ilerleme kaydıdır:
## inventory: [eşya...], equipped: {hero_id: {slot: uid}}
## Geçersiz ya da yuvaya uymayan kayıt yok sayılır (bozuk veri güç vermez).
static func equipped_items(progress: Dictionary, hero_id: String) -> Array[Dictionary]:
	var by_uid: Dictionary = {}
	var inventory: Variant = progress.get("inventory", [])
	if inventory is Array:
		for entry: Variant in inventory:
			if entry is Dictionary:
				by_uid[str((entry as Dictionary).get("uid", ""))] = entry
	var result: Array[Dictionary] = []
	var all: Variant = progress.get("equipped", {})
	if not all is Dictionary:
		return result
	var mine: Variant = (all as Dictionary).get(hero_id, {})
	if not mine is Dictionary:
		return result
	for slot in SLOTS:
		var item: Variant = by_uid.get(str((mine as Dictionary).get(slot, "")), null)
		if item is Dictionary and is_valid_item(item) and fits(item, slot, hero_id):
			result.append(item)
	return result


## Düşüş: eşya düşer mi ve hangisi. `chest` "boss_chest", "reduced_chest",
## "victory" ya da "" (yenilgi). `since_epic`: son Destansı/Efsanevi'den beri
## açılan boss sandığı sayısı (şanssızlık koruması). Eşya yoksa boş sözlük.
## `hero_id` silah şablonlarını o kahramanınkilerle sınırlar.
static func roll_item(chest: String, hero_id: String, since_epic: int,
		rng: RandomNumberGenerator) -> Dictionary:
	var chance := float((_items().get("drop_chance", {}) as Dictionary).get(chest, 0.0))
	if chance <= 0.0 or rng.randf() >= chance:
		return {}
	var pool: Array[Dictionary] = []
	for entry: Dictionary in _items().get("templates", []):
		var owner := str(entry.get("hero", ""))
		if owner == "" or owner == hero_id:
			pool.append(entry)
	if pool.is_empty():
		return {}
	var tpl: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	var rarity_id := _roll_rarity(rng)
	# Şanssızlık koruması: yalnızca boss sandıkları sayılır.
	var pity := int(_items().get("pity_epic_after", 10))
	if chest != "victory" and since_epic + 1 >= pity and not is_epic_or_better(rarity_id):
		rarity_id = "epic"
	return {"uid": "", "template": tpl["id"], "rarity": rarity_id, "level": 1,
		"perks": roll_perks(str(tpl.get("slot", "")), rarity_id, rng)}


## Yuvanın yan etki kimlikleri.
static func perk_pool(slot: String) -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in _items().get("perks", []):
		if entry.get("slot", "") == slot:
			ids.append(str(entry["id"]))
	return ids


static func perk(id: String) -> Dictionary:
	for entry: Dictionary in _items().get("perks", []):
		if entry.get("id", "") == id:
			return entry
	return {}


## Nadirliğe göre tekrarsız yan etki seçer.
static func roll_perks(slot: String, rarity_id: String, rng: RandomNumberGenerator) -> Array[String]:
	var pool := perk_pool(slot)
	var count := mini(int(rarity(rarity_id).get("perks", 0)), pool.size())
	var result: Array[String] = []
	for i in count:
		var pick := pool[rng.randi_range(0, pool.size() - 1)]
		pool.erase(pick)
		result.append(pick)
	return result


## Eşyanın yan etkileri (geçersiz ya da yuvaya ait olmayanlar atılır).
static func item_perks(item: Dictionary) -> Array[String]:
	var slot := str(template(str(item.get("template", ""))).get("slot", ""))
	var pool := perk_pool(slot)
	var result: Array[String] = []
	var raw: Variant = item.get("perks", [])
	if raw is Array:
		for id: Variant in raw:
			if pool.has(str(id)) and not result.has(str(id)):
				result.append(str(id))
	return result


## Takılı eşyaların bütün yan etkileri.
static func perks_of(equipped_items_list: Array[Dictionary]) -> Array[String]:
	var result: Array[String] = []
	for item in equipped_items_list:
		for id in item_perks(item):
			if not result.has(id):
				result.append(id)
	return result


## Kayıttaki şanssızlık koruması sayacı.
static func since_epic(progress: Dictionary) -> int:
	var pity: Variant = progress.get("pity", {})
	return int((pity as Dictionary).get("since_epic", 0)) if pity is Dictionary else 0


static func is_epic_or_better(rarity_id: String) -> bool:
	return rarity_id == "epic" or rarity_id == "legendary"


static func _roll_rarity(rng: RandomNumberGenerator) -> String:
	var rarities: Array = _items().get("rarities", [])
	var total := 0.0
	for entry: Dictionary in rarities:
		total += float(entry.get("weight", 0))
	var pick := rng.randf() * total
	for entry: Dictionary in rarities:
		pick -= float(entry.get("weight", 0))
		if pick < 0.0:
			return str(entry["id"])
	return str((rarities.back() as Dictionary).get("id", "common")) if not rarities.is_empty() else "common"


## Eşyanın görünen adı: "Nadir Diken Kılıcı".
static func display_name(item: Dictionary) -> String:
	var tpl := template(str(item.get("template", "")))
	var info := rarity(str(item.get("rarity", "")))
	return "%s %s" % [info.get("name", ""), tpl.get("name", "?")]


## Eşyanın yuvası ("weapon", "armor", "charm"; bilinmeyen şablonda "").
static func slot_of(item: Dictionary) -> String:
	return str(template(str(item.get("template", ""))).get("slot", ""))
