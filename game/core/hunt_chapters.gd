class_name HuntChapters
extends RefCounted
## Av bölümleri (`res://data/chapters.json`): her bölümün adı, bossu ve
## dalgaları. Sunucu ve istemci aynı veriyi okur. Saf fonksiyonlardır.
##
## Dalga: düşman türü -> sayı ("chaser", "spitter", "bat", "slime", "skeleton", "ghost",
## "imp", "flame_skull", "cactus", "crab", "mushroom", "bee"), "boss" (bölümün boss türünden) ve "elite" (o dalgadaki elit sayısı).
## Büyük haritalarda dalganın yeri de verilir: "at": [x, z] (düşmanlar bu noktanın
## haritanın ortasından uzak yanındaki yayda doğar, ortadaysa kuzeyinde; yoksa
## haritanın ortası) ve "gate": metre (dalga, bir
## oyuncu bu noktaya bu kadar yaklaşınca başlar; yoksa hemen).

## Eğitim Avı (ilk açılış): açıkken ilk bölüm "tutorial_waves" dalgalarını ve
## "tutorial_difficulty" zorluğunu kullanır (iki kısa dalga ve küçük bir boss).
## Sunucu HuntDirector._apply_mode'da ayarlar; Eğitim Avı hep tek kişilik ve
## cihazda oynandığı için istemci aynı değeri görür.
static var tutorial: bool = false

## Sıradan düşman türleri, elitlerin seçildiği sırayla.
const KINDS: Array[String] = ["chaser", "bat", "slime", "skeleton", "imp", "spitter", "ghost", "flame_skull",
	"cactus", "crab", "mushroom", "bee", "alien", "squidle", "blue_demon", "pigeon", "bunny", "monkroose", "ninja",
	"hywirl"]
## Türün doğduğu yayın merkeze uzaklığı (öndekiler yakın, menzilliler arkada).
const SPAWN_DISTANCE: Dictionary = {"chaser": 8.0, "bat": 9.0, "slime": 7.5, "skeleton": 8.0,
	"imp": 7.5, "spitter": 11.0, "ghost": 11.0, "flame_skull": 10.0, "cactus": 7.0, "crab": 8.0,
	"mushroom": 7.5, "bee": 7.0, "alien": 11.0, "squidle": 9.0, "blue_demon": 8.0, "pigeon": 7.0, "bunny": 7.5, "monkroose": 8.0, "ninja": 8.0, "hywirl": 11.0, "boss": 10.0}


static func all() -> Array:
	return GameData.table("chapters").get("chapters", [])


static func count() -> int:
	return all().size()


## Geçerli bölüm sırası (bozuk değer ilk bölüme döner).
static func clamp_index(index: int) -> int:
	return clampi(index, 0, maxi(count() - 1, 0))


static func chapter(index: int) -> Dictionary:
	var list := all()
	if list.is_empty():
		return {}
	return list[clamp_index(index)]


static func text(index: int, key: String, fallback: String = "") -> String:
	return str(chapter(index).get(key, fallback))


static func display_name(index: int) -> String:
	return text(index, "name", "Av")


## Bölümün haritası (bkz. ArenaMap.LAYOUTS ve MapScenery temaları).
static func map_name(index: int) -> String:
	return text(index, "map", "forest")


## Zorluk çarpanı: düşmanların canı ve vuruşu bununla çarpılır (bölüm verisinde
## "difficulty"; yoksa 1).
static func difficulty(index: int) -> float:
	if _tutorial_on(index):
		return float(chapter(index).get("tutorial_difficulty", 1.0))
	return float(chapter(index).get("difficulty", 1.0))


## Düşman vuruşlarının çarpanı: zorluğun %40ı kadar artar (x2,25 zorlukta x1,5).
## Böylece geç bölümler daha uzun sürer ama tek vuruşta öldürmez. PLACEHOLDER.
static func damage_difficulty(index: int) -> float:
	return 1.0 + (difficulty(index) - 1.0) * 0.4


static func boss_kind(index: int) -> String:
	return text(index, "boss_kind", "bramble_king")


static func waves(index: int) -> Array:
	if _tutorial_on(index):
		return chapter(index).get("tutorial_waves", [])
	return chapter(index).get("waves", [])


## Eğitim Avı bu bölümün dalgalarını mı değiştiriyor? (Yalnızca ilk bölüm.)
static func _tutorial_on(index: int) -> bool:
	return tutorial and clamp_index(index) == 0 and chapter(0).has("tutorial_waves")


static func wave_count(index: int) -> int:
	return waves(index).size()


## Dalgada `kind` türünden kaç düşman var (tek oyuncu için).
static func wave_amount(index: int, wave: int, kind: String) -> int:
	var list := waves(index)
	if wave < 0 or wave >= list.size():
		return 0
	return int((list[wave] as Dictionary).get(kind, 0))


## Dalganın yeri (düşmanların doğduğu yayın merkezi).
static func wave_anchor(index: int, wave: int) -> Vector3:
	var list := waves(index)
	if wave < 0 or wave >= list.size():
		return Vector3.ZERO
	var at: Array = (list[wave] as Dictionary).get("at", [])
	if at.size() < 2:
		return Vector3.ZERO
	return Vector3(float(at[0]), 0.0, float(at[1]))


## Dalganın başlaması için bir oyuncunun yerine yaklaşması gereken mesafe (0: beklemez).
static func wave_gate(index: int, wave: int) -> float:
	var list := waves(index)
	if wave < 0 or wave >= list.size():
		return 0.0
	return maxf(float((list[wave] as Dictionary).get("gate", 0.0)), 0.0)


## Oyunculardan biri dalganın yerine yeterince yakın mı (kapısız dalga hep açık).
static func gate_reached(index: int, wave: int, positions: Array[Vector3]) -> bool:
	var gate := wave_gate(index, wave)
	if gate <= 0.0:
		return true
	var anchor := wave_anchor(index, wave)
	for p in positions:
		if Vector2(p.x - anchor.x, p.z - anchor.z).length() <= gate:
			return true
	return false


## `count` düşmanın `i`. sırasındakinin doğum noktası: dalganın yerinden
## `distance` uzakta, ±0,9 radyanlık bir yay. Yer haritanın orta hattındaysa
## (|x| <= 1) yay kuzeye (-z) bakar; yanlardaysa ortadan uzağa. Böylece
## dalgalar farklı yanlardan gelir.
static func wave_point(index: int, wave: int, i: int, count: int, distance: float) -> Vector3:
	var anchor := wave_anchor(index, wave)
	var t := 0.5 if count <= 1 else float(i) / float(count - 1)
	var angle := lerpf(-0.9, 0.9, t)
	if absf(anchor.x) > 1.0:
		angle += atan2(anchor.x, -anchor.z)
	return anchor + Vector3(sin(angle) * distance, 0.0, -cos(angle) * distance)


static func is_boss_wave(index: int, wave: int) -> bool:
	return wave_amount(index, wave, "boss") > 0


static func has_boss(index: int) -> bool:
	for wave in wave_count(index):
		if is_boss_wave(index, wave):
			return true
	return false


## Boss dalgalarının sıraları (dalga şeridi için).
static func boss_waves(index: int) -> Array[int]:
	var result: Array[int] = []
	for wave in wave_count(index):
		if is_boss_wave(index, wave):
			result.append(wave)
	return result


## Renk alanı (onaltılık); yoksa `fallback`.
static func color(index: int, key: String, fallback: Color) -> Color:
	var raw := text(index, key)
	return Color.from_string(raw, fallback) if raw != "" else fallback


static func number(index: int, key: String, fallback: float) -> float:
	return float(chapter(index).get(key, fallback))


# --- Bölüm ilerlemesi (sırayla açılır) ---
# İlerleme kaydında "chapters_cleared": bossu sırayla yenilen bölüm sayısı.
# Kaydı yalnızca sunucu yazar (Nakama grant_hunt_reward; test modunda TestSave).


## Kayıtta bossu yenilmiş bölüm sayısı (0: hiçbiri).
static func cleared_of(progress: Dictionary) -> int:
	return maxi(int(progress.get("chapters_cleared", 0)), 0)


## Oynanabilecek en son bölümün sırası: yenilenlerin bir sonrası (son bölümde durur).
static func last_unlocked(progress: Dictionary) -> int:
	return clamp_index(cleared_of(progress))


static func is_unlocked(progress: Dictionary, index: int) -> bool:
	return index >= 0 and index <= last_unlocked(progress)


## `index` bölümünün bossu yenilince yeni "yenilen bölüm" sayısı. Sıra atlanamaz:
## henüz açılmamış bir bölüm (index > cleared) sayıyı değiştirmez.
static func cleared_after(cleared: int, index: int) -> int:
	if index < 0 or index > cleared or index >= count():
		return cleared
	return maxi(cleared, index + 1)
