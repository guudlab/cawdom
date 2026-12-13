class_name ChapterRules
extends RefCounted
## Bölüm kuralı: bazı bölümler dalgaları temizlemenin yanında kendi hedefini
## taşır (`res://data/chapters.json`, bölümün isteğe bağlı "rule" alanı).
## Alan yoksa bölüm her zamanki gibi oynanır. Saf fonksiyonlardır; sunucu ve
## istemci aynı veriyi okur (bkz. ChapterRuleDirector).
##
## Türler:
##   "nests": Yuva kır. Odalarda canavar doğuran yuvalar; dalga, yuvası
##            kırılıp doğurdukları ölünce biter (dalga verisinde "nest": sıra).
##
## Kule, Günün Avı ve Eğitim Avı'nda kural yoktur.
## Sayılar PLACEHOLDER: telefonda denendikten sonra ayarlanır.

const NONE: String = ""
const NESTS: String = "nests"


## Bölümün kuralı (yoksa boş sözlük).
static func rule(chapter: int) -> Dictionary:
	var data: Variant = HuntChapters.chapter(chapter).get("rule", {})
	return data if data is Dictionary else {}


## Bölümün kural türü ("" : kural yok).
static func type_of(chapter: int) -> String:
	return str(rule(chapter).get("type", NONE))


static func number(chapter: int, key: String, fallback: float) -> float:
	return float(rule(chapter).get(key, fallback))


## Ek oyuncu başına nesnelerin (yuva) canına eklenen oran. PLACEHOLDER.
const HEALTH_PER_EXTRA_PLAYER: float = 0.4


## Oyuncu sayısına göre kural nesnesinin canı.
static func scaled_health(base: float, players: int) -> int:
	return maxi(1, roundi(base * (1.0 + HEALTH_PER_EXTRA_PLAYER * float(maxi(players - 1, 0)))))


# --- Yuva kır ---------------------------------------------------------------


## Bölümdeki yuvaların yerleri.
static func nest_points(chapter: int) -> Array[Vector3]:
	var points: Array[Vector3] = []
	if type_of(chapter) != NESTS:
		return points
	for raw: Variant in rule(chapter).get("nests", []):
		var at := raw as Array
		if at != null and at.size() >= 2:
			points.append(Vector3(float(at[0]), 0.0, float(at[1])))
	return points


static func nest_count(chapter: int) -> int:
	return nest_points(chapter).size()


## Dalganın yuvası (dalga verisinde "nest"; yoksa -1).
static func wave_nest(chapter: int, wave: int) -> int:
	if type_of(chapter) != NESTS:
		return -1
	var list := HuntChapters.waves(chapter)
	if wave < 0 or wave >= list.size():
		return -1
	var index := int((list[wave] as Dictionary).get("nest", -1))
	return index if index >= 0 and index < nest_count(chapter) else -1


## Yuvanın canı (tek oyuncu).
static func nest_health(chapter: int) -> float:
	return number(chapter, "nest_health", 300.0)


## Yuvanın doğurma aralığı (tick).
static func spawn_ticks(chapter: int) -> int:
	return maxi(1, roundi(number(chapter, "spawn_seconds", 6.0) * float(Balance.TICKRATE)))


## Her doğurmada kaç canavar (tek oyuncu; ek oyuncuyla artar).
static func spawn_count(chapter: int, players: int) -> int:
	return HuntRules.scaled_count(int(number(chapter, "spawn_count", 2.0)), players, 99)


## Yuvanın aynı anda en çok kaç canlı canavarı olur.
static func max_alive(chapter: int, players: int) -> int:
	return int(number(chapter, "max_alive", 6.0)) + 2 * maxi(players - 1, 0)


## Yuvanın doğurduğu türler (sırayla).
static func spawn_kinds(chapter: int) -> Array[String]:
	var kinds: Array[String] = []
	for kind: Variant in rule(chapter).get("kinds", []):
		kinds.append(str(kind))
	return kinds


## Bu doğurmada kaç canavar çıkar: yuvanın canlı canavarları sınırı geçmez.
static func spawn_now(chapter: int, players: int, alive_from_nest: int) -> int:
	return clampi(max_alive(chapter, players) - alive_from_nest, 0, spawn_count(chapter, players))


## Yuvanın çevresinde `i`. doğan canavarın yeri (yuvanın kenarında bir halka).
static func nest_spawn_point(center: Vector3, i: int, count: int, distance: float) -> Vector3:
	var angle := TAU * float(i) / float(maxi(count, 1)) + 0.7 + 0.37 * float(i)
	return center + Vector3(sin(angle), 0.0, cos(angle)) * distance
