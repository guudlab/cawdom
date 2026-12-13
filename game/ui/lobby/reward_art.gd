class_name RewardArt
extends RefCounted
## Sezon Yolu ödüllerinin ve sandık kartlarının ikonu, yazısı ve nadirliği.
## Ödül biçimi için bkz. data/season.json, kart biçimi için ChestRules.

const CHEST_DIR: String = "res://assets/ui/rewards/reward_chest_%s.png"
## Ödül resimleri: Microsoft Fluent Emoji 3D (MIT; lisans aynı klasörde).
const FLUENT_DIR: String = "res://assets/ui/rewards/fluent/%s.png"
## Eşya şablonu -> Fluent resmi.
const FLUENT_TEMPLATES: Dictionary = {
	"kilic_diken": "dagger",
	"kilic_dev": "crossed_swords",
	"balta_bataklik": "axe",
	"yay_yosun": "bow_and_arrow",
	"yay_altin": "bow_and_arrow",
	"ok_ayaz": "bow_and_arrow",
	"asa_kor": "magic_wand",
	"kitap_kizil": "closed_book",
	"kitap_ayaz": "blue_book",
	"zirh_kabuk": "shield",
	"zirh_demir": "shield",
	"zirh_kara": "shield",
	"zirh_altin": "shield",
	"tilsim_tuy": "nazar_amulet",
	"yuzuk_ay": "ring",
	"kolye_kalp": "heart_with_ribbon",
	"tilsim_kar": "snowflake",
}
## Malzeme -> Fluent resmi.
const FLUENT_MATERIALS: Dictionary = {
	"diken_lifi": "herb",
	"yosun_kabugu": "spiral_shell",
	"bogurtlen_taci_parcasi": "crown",
}
## Para birimi -> Fluent resmi.
const FLUENT_CURRENCY: Dictionary = {
	"feathers": "feather",
	"gems": "gem_stone",
	"level_points": "glowing_star",
}
## Kostüm parçası rengi (mor).
const SHARD_COLOR: Color = Color("8a54c4")


static func chest_texture(chest_id: String) -> Texture2D:
	var path := CHEST_DIR % chest_id
	if not ResourceLoader.exists(path):
		path = CHEST_DIR % "gold"
	return load(path) as Texture2D


static func gold_texture() -> Texture2D:
	return fluent("coin")


## Fluent ödül resmi; yoksa null.
static func fluent(icon_name: String) -> Texture2D:
	var path := FLUENT_DIR % icon_name
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Sezon Yolu ödülünün (ya da sandık kartının) ikonu.
static func texture(reward: Dictionary) -> Texture2D:
	match str(reward.get("type", "")):
		"gold":
			return gold_texture()
		"chest":
			return chest_texture(str(reward.get("chest", "")))
		"materials":
			var materials: Dictionary = reward.get("materials", {})
			var most := ""
			for id: String in materials:
				if most == "" or int(materials[id]) > int(materials[most]):
					most = id
			if FLUENT_MATERIALS.has(most):
				return fluent(FLUENT_MATERIALS[most])
			return ItemIcons.for_material(most) if most != "" else fluent("herb")
		"item":
			var item: Dictionary = reward.get("item", {})
			var template := str(item.get("template", ""))
			if FLUENT_TEMPLATES.has(template):
				return fluent(FLUENT_TEMPLATES[template])
			if template != "":
				return ItemIcons.for_template(template)
			return ItemIcons.named("backpack")
		"costume":
			return Ui.portrait(CostumeRules.hero_of(str(reward.get("id", ""))) + "_full")
		"shards":
			return fluent("puzzle_piece")
		"currency":
			var currency := str(reward.get("id", ""))
			if FLUENT_CURRENCY.has(currency):
				return fluent(FLUENT_CURRENCY[currency])
			return load(WalletRules.texture_path(currency)) as Texture2D
	return ItemIcons.named("pouch")


## Kısa yazı (hücrenin altındaki).
static func short_label(reward: Dictionary) -> String:
	match str(reward.get("type", "")):
		"gold":
			return Ui.number(int(reward.get("amount", 0)))
		"chest":
			return ChestRules.display_name(str(reward.get("chest", ""))).trim_suffix(" Sandık")
		"materials":
			return "Malzeme x%d" % int(reward.get("amount", 0))
		"item":
			return "%s eşya" % GearRules.rarity(str(reward.get("rarity", ""))).get("name", "")
		"costume":
			return "Kostüm"
		"shards":
			return "Parça x%d" % int(reward.get("amount", 0))
		"currency":
			return Ui.number(int(reward.get("amount", 0)))
	return "?"


## Ödülün nadirliği (hücre ve kart rengi için).
static func rarity(reward: Dictionary) -> String:
	match str(reward.get("type", "")):
		"item":
			if reward.has("item"):
				return str((reward["item"] as Dictionary).get("rarity", "common"))
			return str(reward.get("rarity", "common"))
		"costume":
			return CostumeRules.rarity_of(str(reward.get("id", "")))
		"chest":
			match str(reward.get("chest", "")):
				"gold":
					return "rare"
				"platinum":
					return "epic"
				"diamond":
					return "legendary"
		"shards":
			return "epic"
		"currency":
			return "rare" if str(reward.get("id", "")) == "gems" else "common"
	return "common"


## Ödül ikonu: kostümde portre kostüm renginde boyanır.
static func picture(reward: Dictionary, side: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture(reward)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = Vector2(side, side)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if str(reward.get("type", "")) == "costume":
		rect.material = CostumeLook.portrait_material(str(reward.get("id", "")))
	return rect


## Sandık kartının başlığı ve ayrıntısı: [başlık, ayrıntı].
static func card_text(card: Dictionary) -> Array[String]:
	match str(card.get("type", "")):
		"gold":
			return ["ALTIN", "+" + Ui.number(int(card.get("amount", 0)))]
		"materials":
			var lines: Array[String] = []
			var materials: Dictionary = card.get("materials", {})
			for id: String in materials:
				lines.append("%s x%d" % [LootRules.material_name(id), int(materials[id])])
			return ["MALZEME", "\n".join(lines)]
		"item":
			var item: Dictionary = card.get("item", {})
			var note := "\n(çanta dolu, eritildi)" if card.get("salvaged", false) else ""
			return [str(GearRules.rarity(str(item.get("rarity", ""))).get("name", "")).to_upper(),
				GearRules.display_name(item) + note]
		"costume":
			var id := str(card.get("id", ""))
			return ["KOSTÜM", "%s\n%s" % [CostumeRules.display_name(id),
				HeroCatalog.name_of(_hero_index(CostumeRules.hero_of(id)))]]
		"shards":
			var extra := ""
			if card.has("duplicate"):
				extra = "\n(%s zaten sende)" % CostumeRules.display_name(str(card["duplicate"]))
			return ["KOSTÜM PARÇASI", "+%d%s" % [int(card.get("amount", 0)), extra]]
		"chest":
			return ["SANDIK", ChestRules.display_name(str(card.get("chest", "")))]
		"currency":
			return [WalletRules.display_name(str(card.get("id", ""))).to_upper(), "+" + Ui.number(int(card.get("amount", 0)))]
	return ["?", ""]


static func _hero_index(hero_id: String) -> int:
	for i in HeroCatalog.count():
		if HeroCatalog.id_of(i) == hero_id:
			return i
	return 0
