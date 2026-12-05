class_name QuestRules
extends RefCounted
## Görevler (bkz. data/quests.json): günlük görevler, haftalık görevler,
## başarımlar, günün sandığı ve gün serisi. Saf kurallar; kaydı TestSave
## tutar (sunucu gelince Nakama), sayaçlar sunucunun av ve düello sonu
## verisinden gelir (QuestService, DuelDirector).
##
## Kayıttaki biçim (`progress["quests"]`):
##   day, day_stats, daily_claimed, chest_day       günlük (UTC gün)
##   week, week_stats, weekly_claimed               haftalık (pazartesi başlar)
##   stats, achievements_claimed                    hesap ömrü
##   streak, streak_day                             günün sandığı serisi

const KINDS: Array[String] = ["daily", "weekly", "achievements"]
## Sayılan olaylar. best_streak dışındakiler eklenerek artar.
const STATS: Array[String] = [
	"kills", "boss_kills", "hunts", "hunt_wins", "waves", "friend_hunts", "revives",
	"clean_wins", "chapters", "boons", "duels", "duel_wins", "knockdowns", "best_streak",
]
const DAY_SECONDS: int = 86400


static func table() -> Dictionary:
	return GameData.table("quests")


static func pool(kind: String) -> Array:
	return table().get(kind, [])


static func find(kind: String, id: String) -> Dictionary:
	for quest: Dictionary in pool(kind):
		if quest.get("id", "") == id:
			return quest
	return {}


## Görevin ekranda yazan metni ({n} hedefle değişir).
static func describe(quest: Dictionary) -> String:
	return str(quest.get("text", "")).replace("{n}", str(int(quest.get("goal", 1))))


static func daily_count() -> int:
	return int(table().get("daily_count", 4))


static func daily_chest() -> String:
	return str(table().get("daily_chest", "wood"))


# --- Takvim ---

static func _unix(day: String) -> int:
	return Time.get_unix_time_from_datetime_string(day + "T00:00:00")


static func _date(unix: int) -> String:
	return Time.get_date_string_from_unix_time(unix)


static func yesterday(today: String) -> String:
	return _date(_unix(today) - DAY_SECONDS)


## Haftanın anahtarı: o haftanın pazartesisinin tarihi.
static func week_of(today: String) -> String:
	var unix := _unix(today)
	var weekday := int(Time.get_datetime_dict_from_unix_time(unix)["weekday"])
	return _date(unix - ((weekday + 6) % 7) * DAY_SECONDS)


## Günlük görevlerin yenilenmesine kalan saniye (UTC gece yarısı).
static func seconds_to_daily_reset(now_unix: int) -> int:
	return DAY_SECONDS - posmod(now_unix, DAY_SECONDS)


## Haftalık görevlerin yenilenmesine kalan saniye (pazartesi 00:00 UTC).
static func seconds_to_weekly_reset(now_unix: int) -> int:
	var today := _date(now_unix)
	var next_monday := _unix(week_of(today)) + 7 * DAY_SECONDS
	return next_monday - now_unix


## "5 sa 12 dk" ya da "2 gün 4 sa".
static func countdown(seconds: int) -> String:
	seconds = maxi(seconds, 0)
	var days := seconds / DAY_SECONDS
	var hours := (seconds % DAY_SECONDS) / 3600
	var minutes := (seconds % 3600) / 60
	if days > 0:
		return "%d gün %d sa" % [days, hours]
	if hours > 0:
		return "%d sa %d dk" % [hours, minutes]
	return "%d dk" % maxi(minutes, 1)


# --- Görev seçimi ---

## Günün görevleri: havuzdan, günün tarihine bağlı (herkes aynı günü görür).
static func daily_ids(today: String) -> Array[String]:
	var ids: Array[String] = []
	for quest: Dictionary in pool("daily"):
		ids.append(str(quest["id"]))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("gunluk-" + today)
	var result: Array[String] = []
	while result.size() < daily_count() and not ids.is_empty():
		result.append(ids.pop_at(rng.randi_range(0, ids.size() - 1)))
	return result


## Bir türün o anki görevleri (günlükte günün görevleri, diğerlerinde hepsi).
static func quests(kind: String, today: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if kind == "daily":
		for id in daily_ids(today):
			result.append(find("daily", id))
	else:
		for quest: Dictionary in pool(kind):
			result.append(quest)
	return result


# --- Durum ---

static func empty_state() -> Dictionary:
	return {
		"day": "", "day_stats": {}, "daily_claimed": [], "chest_day": "",
		"week": "", "week_stats": {}, "weekly_claimed": [],
		"stats": {}, "achievements_claimed": [],
		"streak": 0, "streak_day": "",
	}


## Kayıttaki görev durumu, bugüne göre: gün ya da hafta değiştiyse o dönemin
## sayaçları ve alınanları sıfırlanmış kopya.
static func state_of(progress: Dictionary, today: String) -> Dictionary:
	var state := empty_state()
	var saved: Variant = progress.get("quests", {})
	if saved is Dictionary:
		for key: String in state:
			var value: Variant = (saved as Dictionary).get(key)
			if value != null and typeof(value) == typeof(state[key]):
				state[key] = value.duplicate(true) if value is Dictionary or value is Array else value
			elif key == "streak" and (value is float or value is int):
				state[key] = int(value)
	if state["day"] != today:
		state["day"] = today
		state["day_stats"] = {}
		state["daily_claimed"] = []
	var week := week_of(today)
	if state["week"] != week:
		state["week"] = week
		state["week_stats"] = {}
		state["weekly_claimed"] = []
	return state


static func _stats(state: Dictionary, kind: String) -> Dictionary:
	match kind:
		"daily":
			return state["day_stats"]
		"weekly":
			return state["week_stats"]
	return state["stats"]


static func _claimed(state: Dictionary, kind: String) -> Array:
	match kind:
		"daily":
			return state["daily_claimed"]
		"weekly":
			return state["weekly_claimed"]
	return state["achievements_claimed"]


## Görevin ilerlemesi (hedefte durur).
static func progress_of(state: Dictionary, kind: String, quest: Dictionary) -> int:
	var value := int(_stats(state, kind).get(str(quest.get("stat", "")), 0))
	return mini(value, int(quest.get("goal", 1)))


static func is_done(state: Dictionary, kind: String, quest: Dictionary) -> bool:
	return progress_of(state, kind, quest) >= int(quest.get("goal", 1))


static func is_claimed(state: Dictionary, kind: String, id: String) -> bool:
	return _claimed(state, kind).has(id)


static func can_claim(state: Dictionary, kind: String, id: String, today: String) -> bool:
	var available := false
	for quest in quests(kind, today):
		if quest.get("id", "") == id:
			available = is_done(state, kind, quest)
	return available and not is_claimed(state, kind, id)


## Olayları sayaçlara ekler (günlük, haftalık ve ömür boyu). Bilinmeyen ya da
## eksi sayılar yok sayılır.
static func add_events(state: Dictionary, events: Dictionary) -> Dictionary:
	for stat: String in events:
		var amount := int(events[stat])
		if not STATS.has(stat) or stat == "best_streak" or amount <= 0:
			continue
		for key: String in ["day_stats", "week_stats", "stats"]:
			var stats: Dictionary = state[key]
			stats[stat] = int(stats.get(stat, 0)) + amount
	return state


## Görev ödülünü alındı sayar. Döner: ödül sözlüğü ({} alınamazsa).
static func claim(state: Dictionary, kind: String, id: String, today: String) -> Dictionary:
	if not can_claim(state, kind, id, today):
		return {}
	_claimed(state, kind).append(id)
	return find(kind, id).get("reward", {})


# --- Günün sandığı ve seri ---

static func daily_done_count(state: Dictionary, today: String) -> int:
	var done := 0
	for quest in quests("daily", today):
		if is_done(state, "daily", quest):
			done += 1
	return done


static func can_claim_chest(state: Dictionary, today: String) -> bool:
	return daily_done_count(state, today) >= daily_count() and state.get("chest_day", "") != today


## Gösterilecek seri: dün ya da bugün sandık açıldıysa sürer, yoksa 0.
static func streak_of(state: Dictionary, today: String) -> int:
	var last := str(state.get("streak_day", ""))
	if last == today or last == yesterday(today):
		return int(state.get("streak", 0))
	return 0


## Günün sandığını açar: seri dünden sürüyorsa artar, kopmuşsa 1'den başlar.
## Döner: {"chest": tür, "gold": seri ödülü} ({} açılamazsa).
static func claim_chest(state: Dictionary, today: String) -> Dictionary:
	if not can_claim_chest(state, today):
		return {}
	var streak := int(state.get("streak", 0)) + 1 if state.get("streak_day", "") == yesterday(today) else 1
	state["streak"] = streak
	state["streak_day"] = today
	state["chest_day"] = today
	var stats: Dictionary = state["stats"]
	stats["best_streak"] = maxi(int(stats.get("best_streak", 0)), streak)
	var bonus := int(table().get("streak_bonus_gold", 0)) * mini(streak, int(table().get("streak_bonus_max_days", 7)))
	return {"chest": daily_chest(), "gold": bonus}


## Alınabilir görev ve sandık sayısı (lobideki kırmızı rozet için).
static func claimable_count(progress: Dictionary, today: String) -> int:
	var state := state_of(progress, today)
	var count := 1 if can_claim_chest(state, today) else 0
	for kind in KINDS:
		for quest in quests(kind, today):
			if can_claim(state, kind, str(quest["id"]), today):
				count += 1
	return count
