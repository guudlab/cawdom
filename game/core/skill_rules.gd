class_name SkillRules
extends RefCounted
## Yetenek dalları: her kahramanın özel gücünün üç dalı (bkz. data/skills.json).
## Saf hesap: durum tutmaz. Nakama modülü (crowzi.lua) aynı dosyayla puan
## dağılımını doğrular; sunucu bonusları buradan hesaplayıp oyuncuya uygular.
##
## Dağılım biçimi: {dal_kimliği: puan}. Kayıtta heroes[kahraman].skills altındadır.

const EFFECTS: Array[String] = ["area", "power", "leech", "guard", "haste"]
## Bonusların güvenlik sınırı (veri yanlış girilse bile).
const MAX_BONUS: float = 0.6


static func _cfg() -> Dictionary:
	return GameData.table("skills")


static func max_points() -> int:
	return int(_cfg().get("max_points", 5))


## Güçten sonraki koruma süresi (tick).
static func guard_ticks() -> int:
	return int(_cfg().get("guard_ticks", 60))


## Kahramanın dalları (veri sırasıyla).
static func branches(hero_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Variant in (_cfg().get("heroes", {}) as Dictionary).get(hero_id, []):
		if entry is Dictionary:
			result.append(entry)
	return result


static func branch(hero_id: String, branch_id: String) -> Dictionary:
	for entry in branches(hero_id):
		if entry.get("id", "") == branch_id:
			return entry
	return {}


## Kayıttaki dağılım (bozuk değerler atılır).
static func allocation(progress: Dictionary, hero_id: String) -> Dictionary:
	var heroes: Variant = progress.get("heroes", {})
	var hero: Variant = (heroes as Dictionary).get(hero_id, {}) if heroes is Dictionary else {}
	var skills: Variant = (hero as Dictionary).get("skills", {}) if hero is Dictionary else {}
	var result := {}
	if skills is Dictionary:
		for id: Variant in skills:
			if not branch(hero_id, str(id)).is_empty():
				result[str(id)] = int((skills as Dictionary)[id])
	return result


static func spent(alloc: Dictionary) -> int:
	var total := 0
	for id: String in alloc:
		total += int(alloc[id])
	return total


## Dağılım bu seviyede geçerli mi: bilinen dallar, 0..max_points, toplam ≤ açılan puan.
static func is_valid(alloc: Dictionary, hero_id: String, level: int) -> bool:
	for id: Variant in alloc:
		var points := int(alloc[id])
		if branch(hero_id, str(id)).is_empty() or points < 0 or points > max_points():
			return false
	return spent(alloc) <= ProgressionRules.skill_points(level)


## Dağılımın etkileri: {area, power, leech, guard, haste} (0 ile MAX_BONUS arası).
## Geçersiz dağılım (ör. seviye düştüyse) yok sayılır.
static func bonuses(alloc: Dictionary, hero_id: String, level: int) -> Dictionary:
	var result := {}
	for effect in EFFECTS:
		result[effect] = 0.0
	if not is_valid(alloc, hero_id, level):
		return result
	for id: String in alloc:
		var entry := branch(hero_id, id)
		var effect := str(entry.get("effect", ""))
		if result.has(effect):
			result[effect] = minf(float(result[effect]) + float(entry.get("per_point", 0.0)) * int(alloc[id]),
					MAX_BONUS)
	return result
