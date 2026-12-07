class_name DailyRules
extends RefCounted
## Günün Avı (`res://data/daily.json`): günde iki hak, iki dakika, tek boss.
## Boss ölmez; süre boyunca takımın ona verdiği hasar puandır. Günün bossu,
## kuralı (tower.json kurallarından) ve herkese verilen lütuflar tarihten
## türetilir: aynı gün herkes aynı avı oynar. Saf fonksiyonlardır.
##
## Kayıt (TestSave "daily_hunt"): {day, used, best, claimed: [eşik, ...],
## week, week_total}. Gün değişince hak, günün rekoru ve sandıklar; hafta
## değişince haftalık toplam sıfırlanır. Haftalık toplam, her günün en iyi
## puanlarının toplamıdır.
##
## PLACEHOLDER: arkadaş sıralaması sunucu (hosting) gelince açılır.


static func table() -> Dictionary:
	return GameData.table("daily")


static func seconds() -> float:
	return maxf(float(table().get("seconds", 120)), 1.0)


static func fight_ticks(override_seconds: float = 0.0) -> int:
	var length := override_seconds if override_seconds > 0.0 else seconds()
	return int(round(length * Balance.TICKRATE))


static func tries() -> int:
	return maxi(int(table().get("tries", 2)), 1)


## Bossun canı bu oranın altına inince yeniden dolar (boss ölmez).
static func refill_below() -> float:
	return clampf(float(table().get("refill_below", 0.25)), 0.05, 0.9)


static func _rng(day: String, salt: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("gunun-avi-%s-%s" % [salt, day])
	return rng


## Günün bossunun bölümü (bossu, haritası ve sözleri o bölümün).
static func boss_chapter(day: String) -> int:
	var list: Array[int] = []
	for value: Variant in table().get("bosses", []):
		var index := int(value)
		if index >= 0 and index < HuntChapters.count():
			list.append(index)
	if list.is_empty():
		for index in HuntChapters.count():
			if HuntChapters.has_boss(index):
				list.append(index)
	if list.is_empty():
		return 0
	return list[_rng(day, "boss").randi_range(0, list.size() - 1)]


static func boss_name(day: String) -> String:
	return HuntChapters.text(boss_chapter(day), "boss_name", "Boss")


## Günün kuralı (tower.json'daki kurallardan biri; yoksa "").
static func rule_id(day: String) -> String:
	var list: Array[String] = []
	for value: Variant in table().get("rules", []):
		if not TowerRules.rule(str(value)).is_empty():
			list.append(str(value))
	if list.is_empty():
		return ""
	return list[_rng(day, "kural").randi_range(0, list.size() - 1)]


## Herkesin başladığı lütuflar {id: seviye} (evrimler hariç).
static func boons(day: String) -> Dictionary:
	var pool := BoonRules.ids()
	var rng := _rng(day, "lutuf")
	var wanted := mini(int(table().get("boons", 3)), pool.size())
	var level := maxi(int(table().get("boon_level", 1)), 1)
	var result: Dictionary = {}
	while result.size() < wanted:
		var id := pool[rng.randi_range(0, pool.size() - 1)]
		if not result.has(id):
			result[id] = mini(level, BoonRules.max_level(id))
	return result


# --- Sandıklar ---

## [[puan, sandık], ...] küçükten büyüğe.
static func chests() -> Array:
	var result: Array = []
	for entry: Variant in table().get("chests", []):
		if entry is Array and (entry as Array).size() >= 2:
			result.append([int(entry[0]), str(entry[1])])
	result.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	return result


static func chest_for(threshold: int) -> String:
	for entry: Array in chests():
		if int(entry[0]) == threshold:
			return str(entry[1])
	return ""


# --- Kayıt ---

static func empty_state(day: String) -> Dictionary:
	return {"day": day, "used": 0, "best": 0, "claimed": [], "week": QuestRules.week_of(day), "week_total": 0}


## Bugünün kaydı (gün değiştiyse hak ve rekor, hafta değiştiyse toplam sıfırlanır).
static func state_of(progress: Dictionary, today: String) -> Dictionary:
	var raw: Variant = progress.get("daily_hunt", {})
	var saved: Dictionary = raw if raw is Dictionary else {}
	var state := empty_state(today)
	if str(saved.get("week", "")) == state["week"]:
		state["week_total"] = maxi(int(saved.get("week_total", 0)), 0)
	if str(saved.get("day", "")) == today:
		state["used"] = clampi(int(saved.get("used", 0)), 0, tries())
		state["best"] = maxi(int(saved.get("best", 0)), 0)
		var claimed: Array = []
		for value: Variant in saved.get("claimed", []):
			claimed.append(int(value))
		state["claimed"] = claimed
	return state


static func tries_left(state: Dictionary) -> int:
	return maxi(tries() - int(state.get("used", 0)), 0)


## Bir hak kullanır. Döner: yeni durum (hak yoksa boş sözlük).
static func start(state: Dictionary) -> Dictionary:
	if tries_left(state) <= 0:
		return {}
	var next := state.duplicate(true)
	next["used"] = int(next["used"]) + 1
	return next


## Koşu bitti: puan günün rekorunu geçtiyse yazılır; haftalık toplam günün
## en iyi puanları toplamı olarak artar.
static func record(state: Dictionary, score: int) -> Dictionary:
	var next := state.duplicate(true)
	var gain := maxi(score - int(next.get("best", 0)), 0)
	next["best"] = int(next.get("best", 0)) + gain
	next["week_total"] = int(next.get("week_total", 0)) + gain
	return next


## Açılmayı bekleyen sandık eşikleri (küçükten büyüğe).
static func claimable(state: Dictionary) -> Array[int]:
	var result: Array[int] = []
	var claimed: Array = state.get("claimed", [])
	for entry: Array in chests():
		var threshold := int(entry[0])
		if int(state.get("best", 0)) >= threshold and not claimed.has(threshold):
			result.append(threshold)
	return result


## Eşiğin sandığını alır; durumu değiştirir. Döner: sandık ("" alınamaz).
static func claim(state: Dictionary, threshold: int) -> String:
	if not claimable(state).has(threshold):
		return ""
	(state["claimed"] as Array).append(threshold)
	return chest_for(threshold)


## Puanın gösterimi: 18400 -> "18.400".
static func format_score(score: int) -> String:
	var digits := str(absi(score))
	var out := ""
	while digits.length() > 3:
		out = "." + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if score < 0 else "") + digits + out
