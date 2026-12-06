class_name TowerRules
extends RefCounted
## Karga Kulesi (`res://data/tower.json`): sonsuz katlar. Her kat bir dalgadır,
## her `boss_every`. kat boss katıdır ve ilk kez geçilince sandık verir. Haftalık
## iki kural (pazartesi değişir) bütün koşuyu etkiler. Saf fonksiyonlardır;
## sunucu ve istemci aynı veriden aynı sonucu bulur.
##
## Katlar 1'den sayılır. Her beş katlık blok bir av bölümünün düşmanlarını
## kullanır (`blocks`: 1-5 iskeletler, 6-10 iblisler, ...); liste bitince baştan
## ama daha kalabalık döner. Harita hep aynıdır: kulenin tepesi (`map_name`).
##
## Kayıt (TestSave "tower"): {week, best, best_ever, claimed: [kat, ...]}.
## Hafta değişince bu haftanın rekoru ve alınan sandıklar sıfırlanır.

const DEFAULT_BOSS_EVERY: int = 5


static func table() -> Dictionary:
	return GameData.table("tower")


static func map_chapter() -> int:
	return HuntChapters.clamp_index(int(table().get("map_chapter", 0)))


## Kulenin haritası (ArenaMap.LAYOUTS ve MapScenery teması). Yoksa
## `map_chapter` bölümünün haritası.
static func map_name() -> String:
	var name := str(table().get("map", ""))
	return name if ArenaMap.LAYOUTS.has(name) else HuntChapters.map_name(map_chapter())


static func boss_every() -> int:
	return maxi(int(table().get("boss_every", DEFAULT_BOSS_EVERY)), 1)


static func is_boss_floor(floor_number: int) -> bool:
	return floor_number >= 1 and floor_number % boss_every() == 0


## Kulenin düşmanlarını veren av bölümleri (tower.json "blocks", 0'dan): Kaan
## kulede yalnızca iskelet ve iblis istedi (2026-12-06), bu yüzden Donmuş
## Geçit (iskelet, hayalet, Buz Devi) ile Kor Kanyonu (iblis, alevli kafatası,
## Kül Ejderi) sırayla gelir. Liste boşsa bütün bölümler sırayla.
static func blocks() -> Array[int]:
	var result: Array[int] = []
	for value: Variant in table().get("blocks", []):
		var index := int(value)
		if index >= 0 and index < HuntChapters.count():
			result.append(index)
	if result.is_empty():
		for index in HuntChapters.count():
			result.append(index)
	return result


## Katın düşmanlarını veren av bölümü.
static func block_chapter(floor_number: int) -> int:
	var list := blocks()
	return list[(maxi(floor_number, 1) - 1) / boss_every() % list.size()]


## Kaçıncı tur (kulenin bütün bölümleri bir kez geçilince 1 artar).
static func cycle(floor_number: int) -> int:
	return (maxi(floor_number, 1) - 1) / (boss_every() * blocks().size())


static func boss_kind(floor_number: int) -> String:
	return HuntChapters.boss_kind(block_chapter(floor_number))


# --- Kurallar ---

static func rules() -> Array:
	return table().get("rules", [])


static func rule(id: String) -> Dictionary:
	for entry: Dictionary in rules():
		if str(entry.get("id", "")) == id:
			return entry
	return {}


## Haftanın kuralları: hafta tarihinden (pazartesi) türetilir, herkes aynısını görür.
static func weekly_rule_ids(week: String) -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in rules():
		ids.append(str(entry.get("id", "")))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("kule-" + week)
	var wanted := mini(int(table().get("weekly_rules", 2)), ids.size())
	var result: Array[String] = []
	while result.size() < wanted:
		var pick := ids[rng.randi_range(0, ids.size() - 1)]
		if not result.has(pick):
			result.append(pick)
	return result


## Kuralların toplam etkisi {etki: değer}. "*_every" etkilerinde en sık olan
## (en küçük) geçerlidir; diğerleri toplanır.
static func effects(rule_ids: Array) -> Dictionary:
	var total: Dictionary = {}
	for id: Variant in rule_ids:
		var entry_effects: Dictionary = rule(str(id)).get("effects", {})
		for stat: String in entry_effects.keys():
			total[stat] = combine(stat, float(total.get(stat, 0.0)), float(entry_effects[stat]))
	return total


## İki etki değerini birleştirir (lütuf ve kural ya da iki kural).
static func combine(stat: String, a: float, b: float) -> float:
	if a == 0.0:
		return b
	if b == 0.0:
		return a
	return minf(a, b) if stat.ends_with("_every") else a + b


# --- Katın düşmanları ---

## Katın dalgası: tür -> sayı (tek oyuncu için), "boss" ve "elite".
static func floor_wave(floor_number: int, rule_effects: Dictionary = {}) -> Dictionary:
	var chapter := block_chapter(floor_number)
	var waves := HuntChapters.waves(chapter)
	var plain: Array = []
	var boss_wave: Dictionary = {}
	for wave: Dictionary in waves:
		if int(wave.get("boss", 0)) > 0:
			boss_wave = wave
		else:
			plain.append(wave)
	var source: Dictionary = {}
	if is_boss_floor(floor_number) and not boss_wave.is_empty():
		source = boss_wave
	elif not plain.is_empty():
		var position := (maxi(floor_number, 1) - 1) % boss_every()
		source = plain[mini(position, plain.size() - 1)]
	var scale := (1.0 + float(table().get("count_per_cycle", 0.25)) * float(cycle(floor_number))) \
			* (1.0 + float(rule_effects.get("enemy_count", 0.0)))
	var result: Dictionary = {}
	var total := 0
	for kind: String in HuntChapters.KINDS:
		var amount := int(source.get(kind, 0))
		if amount > 0:
			result[kind] = maxi(1, roundi(float(amount) * scale))
			total += int(result[kind])
	result["boss"] = 1 if is_boss_floor(floor_number) else 0
	var elite_every := maxi(int(table().get("elite_every", 6)), 1)
	var elites := int(source.get("elite", 0)) + (maxi(floor_number, 1) - 1) / elite_every \
			+ int(rule_effects.get("elites", 0.0))
	result["elite"] = clampi(elites, 0, total)
	return result


## Katın düşman canı çarpanı (bossa da uygulanır).
static func health_scale(floor_number: int, rule_effects: Dictionary = {}) -> float:
	return (1.0 + float(table().get("health_per_floor", 0.07)) * float(maxi(floor_number, 1) - 1)) \
			* (1.0 + float(rule_effects.get("enemy_health", 0.0)))


# --- Sandıklar ve başlangıç katı ---

## Katın ilk geçişinde verilen sandık ("" sandıksız kat).
static func chest_for(floor_number: int) -> String:
	if not is_boss_floor(floor_number):
		return ""
	var chest := ""
	for tier: Array in table().get("chests", []):
		if tier.size() >= 2 and floor_number >= int(tier[0]):
			chest = str(tier[1])
	return chest


## Koşunun başladığı kat: geçilen son boss katının bir üstü (rekor 12 ise 11).
static func start_floor(best: int) -> int:
	return maxi(best, 0) / boss_every() * boss_every() + 1


# --- Kayıt ---

static func empty_state(week: String) -> Dictionary:
	return {"week": week, "best": 0, "best_ever": 0, "claimed": []}


## Bu haftanın kule kaydı (hafta değiştiyse rekor ve sandıklar sıfırlanır).
static func state_of(progress: Dictionary, today: String) -> Dictionary:
	var week := QuestRules.week_of(today)
	var raw: Variant = progress.get("tower", {})
	var saved: Dictionary = raw if raw is Dictionary else {}
	var state := empty_state(week)
	state["best_ever"] = maxi(int(saved.get("best_ever", 0)), 0)
	if str(saved.get("week", "")) == week:
		state["best"] = maxi(int(saved.get("best", 0)), 0)
		var claimed: Array = []
		for value: Variant in saved.get("claimed", []):
			claimed.append(int(value))
		state["claimed"] = claimed
	return state


## Koşu bitti: `reached` geçilen en yüksek kat (0: hiçbiri). Rekoru günceller.
static func record(state: Dictionary, reached: int) -> Dictionary:
	var next := state.duplicate(true)
	next["best"] = maxi(int(next.get("best", 0)), reached)
	next["best_ever"] = maxi(int(next.get("best_ever", 0)), reached)
	return next


## Alınmayı bekleyen sandıklı katlar (küçükten büyüğe).
static func claimable(state: Dictionary) -> Array[int]:
	var result: Array[int] = []
	var claimed: Array = state.get("claimed", [])
	var floor_number := boss_every()
	while floor_number <= int(state.get("best", 0)):
		if chest_for(floor_number) != "" and not claimed.has(floor_number):
			result.append(floor_number)
		floor_number += boss_every()
	return result


## Katın sandığını alır; durumu değiştirir. Döner: sandık ("" alınamaz).
static func claim(state: Dictionary, floor_number: int) -> String:
	if not claimable(state).has(floor_number):
		return ""
	(state["claimed"] as Array).append(floor_number)
	return chest_for(floor_number)


# --- Türkçe ekler ---

const _ONES: Array[String] = ["", "bir", "iki", "üç", "dört", "beş", "altı", "yedi", "sekiz", "dokuz"]
const _TENS: Array[String] = ["", "on", "yirmi", "otuz", "kırk", "elli", "altmış", "yetmiş", "seksen", "doksan"]


## Sayının okunuşunun son sözcüğü (ekin uyumu için): 12 -> "iki", 30 -> "otuz".
static func _last_word(n: int) -> String:
	n = absi(n)
	if n % 10 != 0:
		return _ONES[n % 10]
	if n % 100 != 0:
		return _TENS[n % 100 / 10]
	if n % 1000 != 0:
		return "yüz"
	return "bin" if n > 0 else "sıfır"


static func _back_vowel(word: String) -> bool:
	for i in range(word.length() - 1, -1, -1):
		var c := word[i]
		if "aıou".contains(c):
			return true
		if "eiöü".contains(c):
			return false
	return false


## "Kat 12'ye", "Kat 6'ya", "Kat 4'e" (yönelme eki).
static func to_floor(n: int) -> String:
	var word := _last_word(n)
	var vowel := "a" if _back_vowel(word) else "e"
	var buffer := "y" if "aeıioöuü".contains(word[word.length() - 1]) else ""
	return "Kat %d'%s%s" % [n, buffer, vowel]


## "Kat 11'den", "Kat 6'dan", "Kat 4'ten" (ayrılma eki).
static func from_floor(n: int) -> String:
	var word := _last_word(n)
	var vowel := "a" if _back_vowel(word) else "e"
	var hard := "çfhkpsşt".contains(word[word.length() - 1])
	return "Kat %d'%s%sn" % [n, "t" if hard else "d", vowel]
