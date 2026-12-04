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
	"balta_bataklik": "axe",
	"kilic_dev": "sword_big",
	"yay_altin": "bow_golden",
	"ok_ayaz": "arrow_golden",
	"kitap_kizil": "book_red",
	"kitap_ayaz": "book_teal",
	"zirh_demir": "armor_metal",
	"zirh_kara": "armor_black",
	"zirh_altin": "armor_golden",
	"yuzuk_ay": "ring",
	"kolye_kalp": "necklace_heart",
	"tilsim_kar": "snowflake",
}

## Eşya özelliği (bkz. GearRules.STATS) -> ikon.
const STATS: Dictionary = {
	"damage": "sword",
	"health": "heart",
	"defense": "armor_metal",
	"elemental": "star",
	# Saat çizgi ikonudur (assets/ui/icons); diğerleri renkli eşya ikonları.
	"skill_cooldown": "clock",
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


static func for_stat(stat: String) -> Texture2D:
	var icon_name := str(STATS.get(stat, "star"))
	var texture := _load(icon_name)
	return texture if texture != null else Ui.icon(icon_name)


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


## Nadirliğe göre ikon kutusunun zemini ve çerçevesi (kart oyunlarındaki gibi
## nadirlik bir bakışta okunur). Bilinmeyen nadirlik sıradan sayılır.
const TILE_COLORS: Dictionary = {
	"common": [Color("dcc9a4"), Color("a88d66")],
	"rare": [Color("a8d9f0"), Color("3f8fbf")],
	"epic": [Color("d7bdf3"), Color("8a54c4")],
	"legendary": [Color("f7d77a"), Color("c88a12")],
}


## Nadirlik renginde kutu içinde eşya ikonu. `faded`: boş yuva için soluk ikon.
static func tile(texture: Texture2D, rarity_id: String, side: float, faded: bool = false) -> PanelContainer:
	var colors: Array = TILE_COLORS.get(rarity_id, TILE_COLORS["common"])
	var fill: Color = colors[0]
	var border: Color = colors[1]
	if faded:
		fill = Color(WindowSkin.color("card"), 0.6)
		border = WindowSkin.color("card_line")
	var box := Ui.box(fill, border, side * 0.22, 3.0)
	box.shadow_color = Color(border.darkened(0.4), 0.55)
	box.shadow_size = 1
	box.shadow_offset = Vector2(0, 3)
	var holder := Ui.panel(Ui.padded(box, 6, 6, 6, 6))
	holder.custom_minimum_size = Vector2(side, side)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if faded:
		picture.modulate = Color(1, 1, 1, 0.35)
	holder.add_child(picture)
	return holder


## Küçük ikon (malzeme, altın satırları için).
static func small(texture: Texture2D, side: float) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(side, side)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture
