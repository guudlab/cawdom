class_name HuntChapters
extends RefCounted
## Av bölümleri (`res://data/chapters.json`): her bölümün adı, bossu ve
## dalgaları. Sunucu ve istemci aynı veriyi okur. Saf fonksiyonlardır.
##
## Dalga: düşman türü -> sayı ("chaser", "spitter", "bat", "slime", "skeleton", "ghost"),
## "boss" (bölümün boss türünden) ve "elite" (o dalgadaki elit sayısı).

## Sıradan düşman türleri, elitlerin seçildiği sırayla.
const KINDS: Array[String] = ["chaser", "bat", "slime", "skeleton", "spitter", "ghost"]
## Türün doğduğu yayın merkeze uzaklığı (öndekiler yakın, menzilliler arkada).
const SPAWN_DISTANCE: Dictionary = {"chaser": 8.0, "bat": 9.0, "slime": 7.5, "skeleton": 8.0,
	"spitter": 11.0, "ghost": 11.0, "boss": 10.0}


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


static func boss_kind(index: int) -> String:
	return text(index, "boss_kind", "bramble_king")


static func waves(index: int) -> Array:
	return chapter(index).get("waves", [])


static func wave_count(index: int) -> int:
	return waves(index).size()


## Dalgada `kind` türünden kaç düşman var (tek oyuncu için).
static func wave_amount(index: int, wave: int, kind: String) -> int:
	var list := waves(index)
	if wave < 0 or wave >= list.size():
		return 0
	return int((list[wave] as Dictionary).get(kind, 0))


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
