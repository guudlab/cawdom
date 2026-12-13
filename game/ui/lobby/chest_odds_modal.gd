class_name ChestOddsModal
extends UiModal
## "Ne çıkar?" penceresi: sandıktan neyin hangi olasılıkla çıkabileceği
## (ChestRules.odds; Kaan 2026-12-13). Her satır: resim, ad, miktar ve
## olasılık ("Kesin", "%30"). Ekipman satırının altında nadirlik payları.
## Mağaza kuralı: rastgele içerikli bir şey satılıyorsa olasılıklar satın
## almadan önce görünmelidir; bu pencere o yüzden dükkândaki her sandık
## kartından açılır.

const WIDTH: float = 620.0
const ICON: float = 54.0

var _chest_art: TextureRect
var _rows: VBoxContainer
var _note: Label


func _init() -> void:
	super._init("Ne çıkar?", WIDTH, "quest")
	name = "ChestOddsModal"
	var top := Ui.hbox(16)
	content.add_child(top)
	_chest_art = ItemIcons.small(null, 96.0)
	top.add_child(_chest_art)
	_note = Ui.text("", 20, Ui.INK, false, true)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_note)
	_rows = Ui.vbox(8)
	_rows.name = "Rows"
	content.add_child(_rows)


## Pencereyi `chest_id` sandığının olasılıklarıyla açar.
func open_for(chest_id: String) -> void:
	set_title(ChestRules.display_name(chest_id))
	_chest_art.texture = RewardArt.chest_texture(chest_id)
	_note.text = "Altın ve malzeme her açılışta çıkar. Diğerleri yazan olasılıkla çıkar; her sandıkta her şey çıkmaz."
	for child in _rows.get_children():
		child.queue_free()
	for row in ChestRules.odds(chest_id):
		_rows.add_child(_row(row))
	open()


func _row(row: Dictionary) -> Control:
	var plate := Ui.panel(Ui.padded(WindowSkin.card_box(16.0), 12, 6, 16, 6))
	plate.name = "Odds_" + str(row["kind"])
	var line := Ui.hbox(14)
	plate.add_child(line)
	line.add_child(ItemIcons.small(_icon(str(row["kind"])), ICON))
	var column := Ui.vbox(0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(column)
	var amount := str(row.get("amount", ""))
	var title := str(row["label"]) if amount == "" or amount == "1" else "%s  x%s" % [row["label"], amount]
	column.add_child(Ui.text(title, 24, Ui.INK, true))
	var parts: Array[String] = []
	for rarity: Dictionary in row.get("rarities", []):
		parts.append("%s %s" % [rarity["name"], ChestRules.chance_text(float(rarity["chance"]))])
	if not parts.is_empty():
		column.add_child(Ui.text(" · ".join(parts), 18, WindowSkin.color("ink_soft")))
	var chance := float(row["chance"])
	var pill_fill := Color("7ee0a1") if chance >= 0.9999 else Color("ffd34d")
	var pill := Ui.panel(Ui.padded(Ui.box(pill_fill, Ui.INK, 16.0, 3.0), 14, 2, 14, 4))
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_child(Ui.text(ChestRules.chance_text(chance), 24, Ui.INK, true))
	line.add_child(pill)
	return plate


static func _icon(kind: String) -> Texture2D:
	match kind:
		"gold":
			return load(WalletRules.texture_path("gold")) as Texture2D
		"gems":
			return load(WalletRules.texture_path("gems")) as Texture2D
		"materials":
			return ItemIcons.for_material("diken_lifi")
		"boss":
			return ItemIcons.for_material(str(GameData.table("economy").get("boss_material", "")))
		"item":
			return ItemIcons.named("sword")
	return ItemIcons.named("pouch")
