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
##   "defend": Savun. Haritada bir totem; dalga canavarlarının bir kısmı
##            oyuncu yerine toteme yürür ve vurur. Totem yıkılırsa av kaybedilir.
##   "lanterns": Fener yak. Harita sisle kaplı; fenerin yanında durunca fener
##            yanar ve çevresini açar. Hepsi yanınca boss dalgası gelir, sis kalkar.
##
## Kule, Günün Avı ve Eğitim Avı'nda kural yoktur.
## Sayılar PLACEHOLDER: telefonda denendikten sonra ayarlanır.

const NONE: String = ""
const NESTS: String = "nests"
const DEFEND: String = "defend"
const LANTERNS: String = "lanterns"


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


# --- Savun -------------------------------------------------------------------


## Totemin yeri (kural "defend" değilse haritanın ortası).
static func totem_point(chapter: int) -> Vector3:
	var at: Array = rule(chapter).get("totem", [])
	if type_of(chapter) != DEFEND or at.size() < 2:
		return Vector3.ZERO
	return Vector3(float(at[0]), 0.0, float(at[1]))


## Totemin canı (tek oyuncu).
static func totem_health(chapter: int) -> float:
	return number(chapter, "totem_health", 600.0)


## Totemin gövde yarıçapı: düşmanlar bu kenara kadar yürür.
static func totem_radius(chapter: int) -> float:
	return number(chapter, "totem_radius", 0.9)


## Dalganın sıradan düşmanlarından kaçta kaçı toteme yürür (0..1).
static func totem_share(chapter: int) -> float:
	return clampf(number(chapter, "share", 0.5), 0.0, 1.0)


## Dalganın `count` düşmanından `i`. sıradaki toteme mi yürür? Paylar düşmanlara
## eşit dağılır (yarısıysa her ikinci).
static func walks_to_totem(chapter: int, i: int, count: int) -> bool:
	var share := totem_share(chapter)
	if type_of(chapter) != DEFEND or share <= 0.0 or count <= 0:
		return false
	return floori(float(i + 1) * share) > floori(float(i) * share)


## Totemi vuran düşmanın hedef noktası: totemin düşmana bakan kenarı.
static func totem_edge(center: Vector3, radius: float, from: Vector3) -> Vector3:
	var flat := Vector3(from.x - center.x, 0.0, from.z - center.z)
	if flat.length() < 0.001:
		flat = Vector3(0.0, 0.0, 1.0)
	return center + flat.normalized() * radius


## Düşmanın vuruşu toteme yetişir mi (vuruş anındaki konumuyla)?
static func strike_reaches_totem(center: Vector3, radius: float, enemy_at: Vector3, attack_range: float) -> bool:
	var flat := Vector2(enemy_at.x - center.x, enemy_at.z - center.z).length()
	return flat <= radius + attack_range + 0.4


## Totemin aldığı vuruş hasarı: düşmanın vuruşu, bölüm ve kademe çarpanıyla.
static func totem_damage(chapter: int, base: int, tier_scale: float) -> int:
	return maxi(1, roundi(float(base) * HuntChapters.damage_difficulty(chapter) * tier_scale
			* number(chapter, "damage_scale", 1.0)))


# --- Fener yak -----------------------------------------------------------------


## Bölümdeki fenerlerin yerleri.
static func lantern_points(chapter: int) -> Array[Vector3]:
	var points: Array[Vector3] = []
	if type_of(chapter) != LANTERNS:
		return points
	for raw: Variant in rule(chapter).get("lanterns", []):
		var at := raw as Array
		if at != null and at.size() >= 2:
			points.append(Vector3(float(at[0]), 0.0, float(at[1])))
	return points


## Feneri yakmak için yanında durulacak mesafe (metre).
static func light_radius(chapter: int) -> float:
	return number(chapter, "light_radius", 1.5)


## Feneri yakmak için yanında durulacak süre (tick).
static func light_ticks(chapter: int) -> int:
	return maxi(1, roundi(number(chapter, "light_seconds", 2.0) * float(Balance.TICKRATE)))


## Yanan fenerin sisi açtığı yarıçap (metre).
static func reveal_radius(chapter: int) -> float:
	return number(chapter, "reveal_radius", 7.0)


## Oyuncunun sisin içinde gördüğü yarıçap (metre).
static func sight_radius(chapter: int) -> float:
	return number(chapter, "sight_radius", 6.0)


## Fenerin yanma ilerlemesi bir tick sonra (0..1; 1: yandı, geri sönmez).
## Yanında ayakta bir oyuncu varken dolar, yoksa olduğu yerde kalır.
static func lantern_step(chapter: int, progress: float, someone_near: bool) -> float:
	if progress >= 1.0 or not someone_near:
		return progress
	return minf(progress + 1.0 / float(light_ticks(chapter)), 1.0)


## Oyunculardan biri fenerin yanında mı?
static func near_lantern(chapter: int, lantern: Vector3, positions: Array[Vector3]) -> bool:
	var reach := light_radius(chapter)
	for p in positions:
		if Vector2(p.x - lantern.x, p.z - lantern.z).length() <= reach:
			return true
	return false


## Yanan fener sayısı.
static func lit_count(progress: PackedFloat32Array) -> int:
	var count := 0
	for value in progress:
		if value >= 1.0:
			count += 1
	return count


## Sıradaki dalga başlayabilir mi? Boss dalgası bütün fenerler yanınca açılır.
static func lantern_gate_open(chapter: int, wave: int, progress: PackedFloat32Array) -> bool:
	if type_of(chapter) != LANTERNS or not HuntChapters.is_boss_wave(chapter, wave):
		return true
	return lit_count(progress) >= lantern_points(chapter).size()
