class_name ItemIcons
extends RefCounted
## Eşya ve malzeme ikonları (Quaternius, CC0; bkz. assets/LICENSES-CC0.md).
## Ekipman penceresi, sonuç ekranı ve ödül gösterimleri ikonları buradan alır;
## yeni bir eşya şablonu eklenince buraya da satırı eklenir.

const DIR: String = "res://assets/ui/items/"

## Eşya şablonu (data/items.json) -> ikon.
const TEMPLATES: Dictionary = {
	"kilic_diken": "sword",
	"yay_yosun": "bow",
	"asa_kor": "staff",
	"zirh_kabuk": "armor_leather",
	"tilsim_tuy": "necklace",
}

## Boş yuvada soluk gösterilen ikon.
const SLOTS: Dictionary = {
	"weapon": "sword",
	"armor": "armor_leather",
	"charm": "necklace",
}

## Malzeme (data/materials.json) -> ikon.
const MATERIALS: Dictionary = {
	"diken_lifi": "crystal_green",
	"yosun_kabugu": "mineral",
	"bogurtlen_taci_parcasi": "crown",
}


static func for_template(template_id: String) -> Texture2D:
	return _load(str(TEMPLATES.get(template_id, "pouch")))


static func for_slot(slot: String) -> Texture2D:
	return _load(str(SLOTS.get(slot, "pouch")))


static func for_material(material_id: String) -> Texture2D:
	return _load(str(MATERIALS.get(material_id, "pouch")))


static func named(icon_name: String) -> Texture2D:
	return _load(icon_name)


static func _load(icon_name: String) -> Texture2D:
	var path := DIR + icon_name + ".png"
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D
