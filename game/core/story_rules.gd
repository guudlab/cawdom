class_name StoryRules
extends RefCounted
## Hikâye (`res://data/story.json`): her bölümün Taç Tüyü, Gak'ın üç konuşma
## kartı (av başı, boss gelirken, zafer) ve Masal Defteri sayfası. Saf
## fonksiyonlardır; sunucu ve istemci aynı veriyi okur.
##
## Toplanan tüy sayısı ilerleme kaydındaki "chapters_cleared"dır (bossu sırayla
## yenilen bölüm sayısı); hikâye için ayrı kayıt verisi tutulmaz.

## Kart anları.
const INTRO: String = "intro"
const BOSS: String = "boss"
const VICTORY: String = "victory"
const MOMENTS: Array[String] = [INTRO, BOSS, VICTORY]


static func chapters() -> Array:
	return GameData.table("story").get("chapters", [])


static func count() -> int:
	return chapters().size()


static func chapter(index: int) -> Dictionary:
	var list := chapters()
	if index < 0 or index >= list.size():
		return {}
	return list[index]


## Bölümün `moment` kartı: {"speaker", "text"}; yoksa boş.
static func card(index: int, moment: String) -> Dictionary:
	var entry: Variant = chapter(index).get(moment, {})
	return entry if entry is Dictionary else {}


## Kartın cihazda "görüldü" diye tutulan anahtarı.
static func card_key(index: int, moment: String) -> String:
	return "%d_%s" % [index, moment]


static func feather_name(index: int) -> String:
	return str(chapter(index).get("feather", "Taç Tüyü"))


static func feather_color(index: int) -> Color:
	return Color(str(chapter(index).get("color", "ffc83d")))


## Toplanan tüy sayısı (0-10): bossu yenilen bölüm sayısı.
static func feathers(progress: Dictionary) -> int:
	return clampi(HuntChapters.cleared_of(progress), 0, count())


## Masal Defteri: açılış sayfası her zaman açık, her tüy bir sayfa açar.
## Her sayfa {"title", "text", "open", "color"}.
static func pages(progress: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var prologue: Dictionary = GameData.table("story").get("prologue", {})
	result.append({"title": str(prologue.get("title", "")), "text": str(prologue.get("text", "")),
		"open": true, "color": Color("ffc83d")})
	var have := feathers(progress)
	for i in count():
		var page: Dictionary = chapter(i).get("page", {})
		result.append({"title": str(page.get("title", feather_name(i))), "text": str(page.get("text", "")),
			"open": i < have, "color": feather_color(i), "chapter": i})
	return result
