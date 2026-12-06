class_name DifficultyRules
extends RefCounted
## Av zorluk kademeleri (`res://data/difficulty.json`): Normal, Zor, Kâbus.
## Her bölüm için ayrı açılır: Zor, o bölümün bossu Normal'de yenilince;
## Kâbus, Zor'da yenilince. Her bitirilen kademe bölüme bir yıldız verir.
## Saf fonksiyonlardır; kademeyi sunucu uygular (HuntDirector.tier), kaydı
## yalnızca sunucu yazar (test modunda TestSave "tier_clears").
##
## İlerleme kaydında "tier_clears": bölüm kimliği -> o bölümde bitirilen en
## yüksek kademe (1: Zor, 2: Kâbus). Normal, "chapters_cleared"dan okunur.

const NORMAL: int = 0
## Elit özelliği yok.
const NO_AFFIX: int = 0


static func tiers() -> Array:
	return GameData.table("difficulty").get("tiers", [])


static func count() -> int:
	return maxi(tiers().size(), 1)


static func clamp_tier(tier: int) -> int:
	return clampi(tier, 0, count() - 1)


static func tier(index: int) -> Dictionary:
	var list := tiers()
	if list.is_empty():
		return {}
	return list[clamp_tier(index)]


static func display_name(index: int) -> String:
	return str(tier(index).get("name", "Normal"))


static func color(index: int) -> Color:
	return Color.from_string(str(tier(index).get("color", "8fd070")), Color("8fd070"))


static func health(index: int) -> float:
	return float(tier(index).get("health", 1.0))


static func damage(index: int) -> float:
	return float(tier(index).get("damage", 1.0))


static func reward(index: int) -> float:
	return float(tier(index).get("reward", 1.0))


static func extra_elites(index: int) -> int:
	return int(tier(index).get("extra_elites", 0))


static func has_affixes(index: int) -> bool:
	return bool(tier(index).get("affixes", false))


## Ödülü kademeyle çarpar (altın ve XP; aşağı yuvarlanmaz, en yakına).
static func scaled(amount: int, index: int) -> int:
	return roundi(float(amount) * reward(index))


# --- Elit özellikleri (1'den; 0: yok) ---

static func affixes() -> Array:
	return GameData.table("difficulty").get("affixes", [])


static func affix(id: int) -> Dictionary:
	var list := affixes()
	if id <= 0 or id > list.size():
		return {}
	return list[id - 1]


## Dalgadaki `i`. elitin özelliği: kademe izin veriyorsa sırayla dağıtılır
## (aynı dalgada farklı özellikler görünsün), yoksa 0.
static func affix_for(tier_index: int, wave: int, i: int) -> int:
	var total := affixes().size()
	if not has_affixes(tier_index) or total == 0:
		return NO_AFFIX
	return 1 + posmod(wave * 2 + i, total)


static func affix_name(id: int) -> String:
	return str(affix(id).get("name", ""))


static func affix_color(id: int, fallback: Color) -> Color:
	var raw := str(affix(id).get("color", ""))
	return Color.from_string(raw, fallback) if raw != "" else fallback


## Elitin aldığı hasar çarpanı (Kalkanlı < 1).
static func damage_taken(id: int) -> float:
	return float(affix(id).get("damage_taken", 1.0))


static func speed(id: int) -> float:
	return float(affix(id).get("speed", 1.0))


static func death_cloud(id: int) -> bool:
	return bool(affix(id).get("death_cloud", false))


# --- İlerleme ---

static func _clears(progress: Dictionary) -> Dictionary:
	var raw: Variant = progress.get("tier_clears", {})
	return raw if raw is Dictionary else {}


## Bölümde bitirilen en yüksek kademe (-1: hiçbiri, 0: Normal, 1: Zor, 2: Kâbus).
static func best_cleared(progress: Dictionary, chapter: int) -> int:
	if chapter >= HuntChapters.cleared_of(progress):
		return -1
	var id := str(HuntChapters.chapter(chapter).get("id", ""))
	return clamp_tier(maxi(int(_clears(progress).get(id, 0)), 0))


## Bölümün yıldızı: bitirilen her kademe bir yıldız (0-3).
static func stars(progress: Dictionary, chapter: int) -> int:
	return best_cleared(progress, chapter) + 1


## Kademe oynanabilir mi: Normal bölüm açıksa; üstü, bir alt kademe bitince.
static func is_unlocked(progress: Dictionary, chapter: int, tier_index: int) -> bool:
	if not HuntChapters.is_unlocked(progress, chapter):
		return false
	return tier_index <= 0 or best_cleared(progress, chapter) >= tier_index - 1


## Bölümde oynanabilecek en yüksek kademe.
static func highest_unlocked(progress: Dictionary, chapter: int) -> int:
	var best := NORMAL
	for index in count():
		if is_unlocked(progress, chapter, index):
			best = index
	return best


## Bölümün bossu `tier_index` kademesinde yenildi: kayda yazılacak yeni
## "tier_clears". Sıra atlanamaz (Zor bitmeden Kâbus sayılmaz). Normal
## "chapters_cleared" ile yazılır; burada değişmez.
static func clears_after(progress: Dictionary, chapter: int, tier_index: int) -> Dictionary:
	var clears := _clears(progress).duplicate()
	if tier_index <= 0 or chapter < 0 or chapter >= HuntChapters.count():
		return clears
	if best_cleared(progress, chapter) < tier_index - 1:
		return clears
	var id := str(HuntChapters.chapter(chapter).get("id", ""))
	clears[id] = maxi(int(clears.get(id, 0)), clamp_tier(tier_index))
	return clears
