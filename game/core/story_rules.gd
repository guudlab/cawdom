class_name StoryRules
extends RefCounted
## Hikâye (`res://data/story.json`): her bölümde Gak'ın iki konuşma kartı
## (av başı, boss gelirken). Saf fonksiyonlardır; sunucu ve istemci aynı
## veriyi okur. (Taç Tüyü toplama ve Masal Defteri 2026-12-10'da kaldırıldı.)

## Kart anları.
const INTRO: String = "intro"
const BOSS: String = "boss"
const MOMENTS: Array[String] = [INTRO, BOSS]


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
