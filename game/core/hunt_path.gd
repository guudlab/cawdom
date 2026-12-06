class_name HuntPath
extends RefCounted
## Av Yolu: bölümleri sıradaki noktalara böler (`res://data/hunt_path.json`).
## Her nokta bir av (bölümün ilk N dalgası), bir sandık ya da bölümün bossudur.
## Saf fonksiyonlardır; sunucu, istemci ve arayüz aynı kuralları okur.
##
## İlerleme kaydında:
##   "path_cleared": yolun başından sırayla geçilen nokta sayısı (sandıklar
##                   kendiliğinden geçilir; yolu kesmez).
##   "path_chests":  açılmış sandık noktalarının kimlikleri.
## İkisini de yalnızca sunucu yazar (RewardService / TestSave). Eski kayıtlarda
## bossu yenilmiş bölümlerin ("chapters_cleared") noktaları geçilmiş sayılır.

enum Kind { HUNT, CHEST, BOSS }
enum State { LOCKED, CURRENT, COMPLETED, REWARD, CLAIMED }

const KIND_NAMES: Dictionary = {"hunt": Kind.HUNT, "chest": Kind.CHEST, "boss": Kind.BOSS}

static var _nodes: Array[Dictionary] = []
static var _first: Array[int] = []
static var _source_chapters: Dictionary = {}
static var _source_path: Dictionary = {}


# --- Yolun yapısı ---

## Bütün noktalar, yolun başından sonuna. Her biri:
## {index, id, chapter, kind (Kind), name, waves (oynanacak dalga sayısı; sandıkta 0),
##  blurb, chest (sandık türü; yalnızca sandıkta), step (bölüm içindeki sıra, 1'den)}
static func nodes() -> Array[Dictionary]:
	var chapters := GameData.table("chapters")
	var path := GameData.table("hunt_path")
	if is_same(chapters, _source_chapters) and is_same(path, _source_path) and not _nodes.is_empty():
		return _nodes
	_source_chapters = chapters
	_source_path = path
	_nodes = []
	_first = []
	var templates: Array = path.get("nodes", [])
	var overrides: Dictionary = path.get("chapters", {})
	for chapter in HuntChapters.count():
		_first.append(_nodes.size())
		var chapter_id := HuntChapters.text(chapter, "id")
		var list: Array = templates
		var own: Variant = overrides.get(chapter_id, {})
		if own is Dictionary and (own as Dictionary).get("nodes") is Array:
			list = (own as Dictionary)["nodes"]
		var step := 0
		for raw: Variant in list:
			if not raw is Dictionary:
				continue
			var entry := raw as Dictionary
			var kind: int = KIND_NAMES.get(str(entry.get("kind", "hunt")), Kind.HUNT)
			step += 1
			var node := {
				"index": _nodes.size(),
				"id": "%s/%s" % [chapter_id, str(entry.get("id", str(step)))],
				"chapter": chapter,
				"kind": kind,
				"name": str(entry.get("name", "")),
				"waves": _wave_limit(chapter, kind, entry.get("waves", 0)),
				"blurb": str(entry.get("blurb", "")),
				"chest": chest_kind_for(chapter) if kind == Kind.CHEST else "",
				"step": step,
			}
			if kind == Kind.BOSS:
				node["name"] = HuntChapters.text(chapter, "boss_name", "Boss")
				node["blurb"] = HuntChapters.text(chapter, "boss_intro", "")
			_nodes.append(node)
	return _nodes


static func count() -> int:
	return nodes().size()


static func node(index: int) -> Dictionary:
	var list := nodes()
	if index < 0 or index >= list.size():
		return {}
	return list[index]


static func kind(index: int) -> int:
	return int(node(index).get("kind", Kind.HUNT))


static func chapter_of(index: int) -> int:
	return int(node(index).get("chapter", 0))


static func is_playable(index: int) -> bool:
	return not node(index).is_empty() and kind(index) != Kind.CHEST


## Bu noktada oynanacak dalga sayısı (bölümün ilk N dalgası).
static func wave_limit(index: int) -> int:
	return int(node(index).get("waves", 0))


## Noktanın gösterilecek adı ("Öncü Av", bossta bossun adı).
static func title(index: int) -> String:
	return str(node(index).get("name", ""))


## "Dikenli Koru · Öncü Av" gibi tam ad (sonuç ekranı ve oda başlığı).
static func label(index: int) -> String:
	if node(index).is_empty():
		return ""
	return "%s · %s" % [HuntChapters.display_name(chapter_of(index)), title(index)]


## Bölümün ilk noktası (bölüm yoksa yolun sonu).
static func first_node_of(chapter: int) -> int:
	nodes()
	if chapter < 0:
		return 0
	if chapter >= _first.size():
		return count()
	return _first[chapter]


## Bölümün boss noktası (yoksa -1).
static func boss_node_of(chapter: int) -> int:
	for entry in nodes():
		if int(entry["chapter"]) == chapter and int(entry["kind"]) == Kind.BOSS:
			return int(entry["index"])
	return -1


## Bölümdeki nokta sırası (ilk, son+1).
static func chapter_range(chapter: int) -> Vector2i:
	return Vector2i(first_node_of(chapter), first_node_of(chapter + 1))


## Bölümün sandık türü (veride; yoksa altın sandık).
static func chest_kind_for(chapter: int) -> String:
	var chest: Dictionary = GameData.table("hunt_path").get("chest", {})
	var by_chapter: Dictionary = chest.get("by_chapter", {})
	return str(by_chapter.get(HuntChapters.text(chapter, "id"), chest.get("default", "gold")))


## `index`ten sonraki ilk oynanabilir nokta (yoksa -1).
static func next_playable(index: int) -> int:
	for i in range(maxi(index + 1, 0), count()):
		if is_playable(i):
			return i
	return -1


## Kimliği verilen noktanın sırası (yoksa -1).
static func index_of(id: String) -> int:
	for entry in nodes():
		if entry["id"] == id:
			return int(entry["index"])
	return -1


# --- İlerleme (kayıttan; kaydı sunucu yazar) ---

## Yolun başından sırayla geçilmiş nokta sayısı. Eski kayıtlar için bossu
## yenilmiş bölümlerin noktaları da sayılır.
static func cleared_of(progress: Dictionary) -> int:
	var own := maxi(int(progress.get("path_cleared", 0)), 0)
	var from_chapters := first_node_of(HuntChapters.cleared_of(progress))
	return mini(maxi(own, from_chapters), count())


## Sıradaki av: geçilmişlerden sonraki ilk oynanabilir nokta (yol bittiyse -1).
static func current_from(cleared: int) -> int:
	for i in range(maxi(cleared, 0), count()):
		if is_playable(i):
			return i
	return -1


static func current(progress: Dictionary) -> int:
	return current_from(cleared_of(progress))


## Lobide seçilecek nokta: sıradaki av; yol bittiyse son boss.
static func focus(progress: Dictionary) -> int:
	var now := current(progress)
	return now if now >= 0 else boss_node_of(HuntChapters.count() - 1)


## `index` noktası kazanılınca yeni "geçilen" sayısı. Sıra atlanamaz: sıradaki
## avdan ilerideki bir nokta sayıyı değiştirmez. Hemen ardındaki sandıklar da
## geçilmiş olur (açılmaya hazır).
static func cleared_after(cleared: int, index: int) -> int:
	if not is_playable(index):
		return cleared
	var now := current_from(cleared)
	if now < 0 or index > now:
		return cleared
	var after := index + 1
	while after < count() and kind(after) == Kind.CHEST:
		after += 1
	return maxi(cleared, after)


static func claimed_chests(progress: Dictionary) -> Array:
	var list: Variant = progress.get("path_chests", [])
	return list if list is Array else []


static func state(progress: Dictionary, index: int) -> int:
	var cleared := cleared_of(progress)
	if kind(index) == Kind.CHEST:
		if index >= cleared:
			return State.LOCKED
		return State.CLAIMED if claimed_chests(progress).has(str(node(index).get("id", ""))) \
				else State.REWARD
	if index < cleared:
		return State.COMPLETED
	return State.CURRENT if index == current_from(cleared) else State.LOCKED


## Bu nokta oynanabilir mi (geçilmiş ya da sıradaki av).
static func can_start(progress: Dictionary, index: int) -> bool:
	if not is_playable(index):
		return false
	var at := state(progress, index)
	return at == State.COMPLETED or at == State.CURRENT


## Geçilmiş bir noktayı yeniden oynamak (ödül azalır; bkz. LootRules.replay).
static func is_replay(progress: Dictionary, index: int) -> bool:
	return is_playable(index) and index < cleared_of(progress)


## Sandık açılabilir mi: önündeki av geçildi ve henüz açılmadı.
static func can_claim(progress: Dictionary, index: int) -> bool:
	return kind(index) == Kind.CHEST and state(progress, index) == State.REWARD


## Açılabilir (alınmamış) sandık sayısı (lobideki rozet).
static func claimable_count(progress: Dictionary) -> int:
	var total := 0
	for entry in nodes():
		if int(entry["kind"]) == Kind.CHEST and state(progress, int(entry["index"])) == State.REWARD:
			total += 1
	return total


## Kilitli noktanın neden kilitli olduğu (açık noktada boş).
static func lock_reason(progress: Dictionary, index: int) -> String:
	if state(progress, index) != State.LOCKED:
		return ""
	var before := index - 1
	while before >= 0 and not is_playable(before):
		before -= 1
	if before < 0:
		return ""
	var chapter := chapter_of(index)
	if chapter_of(before) != chapter:
		return "Önceki bölümün bossunu yen: %s." % title(before)
	if kind(index) == Kind.CHEST:
		return "\"%s\" avını bitirince açılır." % title(before)
	return "Önce \"%s\" avını bitir." % title(before)


# --- Gösterim bilgisi (arayüz) ---

## Noktada çıkan düşman türleri, ilk geldikleri sırayla (boss hariç).
static func enemy_kinds(index: int) -> Array[String]:
	var result: Array[String] = []
	if not is_playable(index):
		return result
	var chapter := chapter_of(index)
	var waves := HuntChapters.waves(chapter)
	for wave in mini(wave_limit(index), waves.size()):
		for key: String in (waves[wave] as Dictionary).keys():
			if HuntChapters.KINDS.has(key) and not result.has(key):
				result.append(key)
	return result


static func enemy_name(enemy_kind: String) -> String:
	var names: Dictionary = GameData.table("hunt_path").get("enemy_names", {})
	return str(names.get(enemy_kind, enemy_kind.capitalize()))


## Noktada elit düşman var mı.
static func has_elite(index: int) -> bool:
	var chapter := chapter_of(index)
	for wave in mini(wave_limit(index), HuntChapters.wave_count(chapter)):
		if HuntChapters.wave_amount(chapter, wave, "elite") > 0:
			return true
	return false


## Bu noktanın dalgalarında boss var mı.
static func has_boss(index: int) -> bool:
	var chapter := chapter_of(index)
	for wave in HuntChapters.boss_waves(chapter):
		if wave < wave_limit(index):
			return true
	return false


## Zorluk 1-5: bölümün zorluk çarpanından (1,0 -> 1; 2,25 -> 5). Boss bir üst.
static func difficulty_level(index: int) -> int:
	var raw := HuntChapters.difficulty(chapter_of(index))
	var level := 1 + roundi((raw - 1.0) / 0.3125)
	if kind(index) == Kind.BOSS:
		level += 1
	return clampi(level, 1, 5)


## Kazanınca verilen XP (ilk kez; tekrar oynayınca azalır).
static func victory_xp(index: int) -> int:
	return ProgressionRules.hunt_xp(true, wave_limit(index), has_boss(index))


static func _wave_limit(chapter: int, node_kind: int, raw: Variant) -> int:
	var total := HuntChapters.wave_count(chapter)
	if node_kind == Kind.CHEST:
		return 0
	if node_kind == Kind.BOSS:
		return total
	var before_boss := total
	var bosses := HuntChapters.boss_waves(chapter)
	if not bosses.is_empty():
		before_boss = bosses[0]
	if str(raw) == "before_boss":
		return maxi(before_boss, 1)
	return clampi(int(raw), 1, maxi(before_boss, 1))
