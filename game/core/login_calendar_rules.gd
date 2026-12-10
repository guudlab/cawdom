class_name LoginCalendarRules
extends RefCounted
## Günlük giriş takvimi (`res://data/login_calendar.json`): her gün bir kez,
## sıradaki günün ödülü alınır. 7. gün sandıktır; sonra takvim baştan başlar.
## Gün kaçırmak sıfırlamaz, kaldığın günden devam edersin (kibar takvim).
## Saf fonksiyonlardır.
##
## Kayıt (TestSave "login_calendar"): {"claimed": alınan gün sayısı (bu turda,
## 0-7), "last": son alınan gün "YYYY-MM-DD", "rounds": biten tur sayısı}.
##
## PLACEHOLDER: kayıt şimdilik cihazda (TestSave); sunucu gelince aynı kural
## sunucuda çalışacak (tarih sunucudan gelecek).


static func days() -> Array:
	return GameData.table("login_calendar").get("days", [])


static func day_count() -> int:
	return maxi(days().size(), 1)


## Gün ödülü (0'dan). Ödül biçimi Sezon Yolu ile aynıdır.
static func reward(index: int) -> Dictionary:
	var list := days()
	if index < 0 or index >= list.size() or not (list[index] is Dictionary):
		return {}
	return list[index]


static func state_of(progress: Dictionary) -> Dictionary:
	var raw: Variant = progress.get("login_calendar", {})
	var saved: Dictionary = raw if raw is Dictionary else {}
	return {
		"claimed": clampi(int(saved.get("claimed", 0)), 0, day_count()),
		"last": str(saved.get("last", "")),
		"rounds": maxi(int(saved.get("rounds", 0)), 0),
	}


## Bugün alınacak günün sırası (0'dan). Tur bittiyse yeni tur 0'dan başlar.
static func next_index(state: Dictionary) -> int:
	var claimed := int(state.get("claimed", 0))
	return 0 if claimed >= day_count() else claimed


static func can_claim(state: Dictionary, today: String) -> bool:
	return str(state.get("last", "")) != today


## Takvimde gösterilecek "alınmış" gün sayısı: tur bitmiş ve bugün yeni gün
## başlamışsa takvim boş görünür (yeni tur).
static func shown_claimed(state: Dictionary, today: String) -> int:
	var claimed := int(state.get("claimed", 0))
	if claimed >= day_count() and can_claim(state, today):
		return 0
	return claimed


## Bugünün ödülünü alır. Döner: {"state": yeni kayıt, "reward": ödül, "day": gün (1'den)}
## ya da bugün zaten alındıysa boş sözlük.
static func claim(state: Dictionary, today: String) -> Dictionary:
	if not can_claim(state, today):
		return {}
	var index := next_index(state)
	var next := state.duplicate(true)
	if int(state.get("claimed", 0)) >= day_count():
		next["rounds"] = int(next.get("rounds", 0)) + 1
	next["claimed"] = index + 1
	next["last"] = today
	return {"state": next, "reward": reward(index), "day": index + 1}


## Lobideki rozet: bugün alınacak ödül var mı (1) yok mu (0).
static func claimable_count(progress: Dictionary, today: String) -> int:
	return 1 if can_claim(state_of(progress), today) and not days().is_empty() else 0
