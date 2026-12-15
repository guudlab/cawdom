class_name ModePage
extends UiPage
## Modlar sayfası: lobideki "Modlar" düğmesi açar (Kaan'ın 2026-12-15 seçimi,
## "A · Modlar düğmesi"). Lobide tek tek duran oyun modları (Günün Avı, Kule,
## Kapışma, Düello) burada yan yana büyük karolar olur; lobi sade kalır.
##
## Bu sayfa yalnızca seçimi bildirir (`mode_picked`); seçilen modun sayfasını,
## penceresini ya da oyununu lobi açar. "Av" seçilince sayfa kapanır ve lobideki
## bölüm kartı ile AVA ÇIK zaten avı başlatır.

signal mode_picked(id: String)

## Sayfanın rengi: [ışığın ortası, orta ton, kenar] (gece moru).
const COLORS: Array = [Color("a35cff"), Color("4a2499"), Color("170a3d")]
const CARD_SIZE: Vector2 = Vector2(214, 262)
const CARD_ART: float = 96.0
const GAP: int = 22

## Modlar: kimlik, simge (ButtonSkin.art; "icon:" önekliyse düz beyaz Ui.icon), ad.
const MODES: Array = [
	["hunt", "attack", "Av"],
	["daily", "icon:skull_fill", "Günün Avı"],
	["tower", "tower", "Kule"],
	["showdown", "emote_sword", "Kapışma"],
	["duel", "duel", "Düello"],
]

var _subtitles: Dictionary = {}
var _badges: Dictionary = {}


func _init() -> void:
	super._init("Modlar", COLORS)
	name = "ModePage"
	var column := Ui.vbox(0)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(column)
	var row := Ui.hbox(GAP)
	row.name = "Cards"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	for mode: Array in MODES:
		row.add_child(_card(mode[0], mode[1], mode[2]))
	set_subtitle("showdown", "10 kişi\nson kalan kazanır")
	set_subtitle("duel", "1v1 · 2v2\narkadaşınla")


## Karonun altındaki kısa bilgi (iki satıra kadar).
func set_subtitle(id: String, content: String) -> void:
	if _subtitles.has(id):
		(_subtitles[id] as Label).text = content


## Karonun köşesindeki kırmızı sayı rozeti (0: gizli).
func set_badge(id: String, count: int) -> void:
	if not _badges.has(id):
		return
	var badge := _badges[id] as PanelContainer
	badge.visible = count > 0
	(badge.get_child(0) as Label).text = str(count)


func _card(id: String, art: String, title: String) -> Button:
	# Av, lobinin ana eylemi: sayfadaki tek turuncu karo.
	var card := Ui.button("", ButtonSkin.Role.PRIMARY if id == "hunt" else ButtonSkin.Role.NEUTRAL)
	card.name = "Mode" + id.capitalize()
	card.custom_minimum_size = CARD_SIZE
	card.pressed.connect(func() -> void:
		close()
		mode_picked.emit(id))
	var column := Ui.vbox(4)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_top = 6.0
	column.offset_bottom = -ButtonSkin.DROP - 8.0
	card.add_child(column)
	card.button_down.connect(func() -> void: column.position.y = ButtonSkin.SINK)
	card.button_up.connect(func() -> void: column.position.y = 0.0)
	var image: Texture2D = Ui.icon(art.substr(5)) if art.begins_with("icon:") else ButtonSkin.art(art)
	var picture := UiArt.picture(image, Vector2(CARD_ART, CARD_ART))
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(picture)
	var role := ButtonSkin.Role.PRIMARY if id == "hunt" else ButtonSkin.Role.NEUTRAL
	var name_label := Ui.text(title, 30, Color.WHITE, true, true)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(name_label, ButtonSkin.TEXT_OUTLINE + 3, ButtonSkin.text_outline_color(role))
	column.add_child(name_label)
	var sub := Ui.text("", 18, Color.WHITE, true, true)
	sub.name = "Subtitle"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.outline(sub, ButtonSkin.TEXT_OUTLINE, ButtonSkin.text_outline_color(role))
	column.add_child(sub)
	_subtitles[id] = sub
	_badges[id] = _make_badge(card)
	return card


## Lobideki rozetin aynısı: sağ üst köşeye çivili kırmızı hap.
func _make_badge(card: Button) -> PanelContainer:
	var style := Ui.padded(Ui.box(PageSkin.BADGE, Color.TRANSPARENT, 17.0, 0.0), 8, 0, 8, 1)
	var badge := Ui.panel(style)
	badge.name = "Badge"
	badge.custom_minimum_size = Vector2(34, 34)
	badge.visible = false
	badge.z_index = 5
	badge.anchor_left = 1.0
	badge.anchor_right = 1.0
	badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	badge.offset_right = 10.0
	badge.offset_left = 10.0 - 34.0
	badge.offset_top = -10.0
	badge.offset_bottom = 24.0
	var label := Ui.text("", 19, Color.WHITE, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(label)
	card.add_child(badge)
	return badge
