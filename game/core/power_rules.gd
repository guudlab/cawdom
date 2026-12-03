class_name PowerRules
extends RefCounted
## Güç Puanı (power score): kahramanın seviyesi, takılı ekipmanı (nadirlik ve
## seviye), yan etkileri ve harcanan yetenek puanları tek bir sayıda toplanır.
## Ağırlıklar `res://data/power.json` dosyasındadır. Saf hesap: durum tutmaz.
##
## Bugün yalnızca gösterilir. Arena (Faz 4C) eşleştirmesi ve lig tavanı bu
## sayıyı kullanacak; o zaman sunucu da aynı fonksiyonla hesaplayacak.


static func _cfg() -> Dictionary:
	return GameData.table("power")


## Tek bir eşyanın puana katkısı (yan etkiler dahil).
static func item_power(item: Dictionary) -> int:
	if not GearRules.is_valid_item(item):
		return 0
	var cfg := _cfg()
	var rarity_power := float(GearRules.rarity(str(item.get("rarity", ""))).get("power", 1.0))
	var base := float(cfg.get("item_base", 10)) + float(cfg.get("item_per_level", 2)) * (int(item.get("level", 1)) - 1)
	return int(round(rarity_power * base)) + int(cfg.get("per_perk", 15)) * GearRules.item_perks(item).size()


## Kahramanın kayıttaki Güç Puanı.
static func hero_power(progress: Dictionary, hero_id: String) -> int:
	var cfg := _cfg()
	var level := ProgressionRules.level_for_xp(LootRules.hero_xp(progress, hero_id))
	var total := int(cfg.get("per_level", 10)) * level
	for item in GearRules.equipped_items(progress, hero_id):
		total += item_power(item)
	var alloc := SkillRules.allocation(progress, hero_id)
	if SkillRules.is_valid(alloc, hero_id, level):
		total += int(cfg.get("per_skill_point", 5)) * SkillRules.spent(alloc)
	return total
