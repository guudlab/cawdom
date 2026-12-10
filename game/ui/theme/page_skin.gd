class_name PageSkin
extends RefCounted
## Tam sayfa ekranların ("Sahne" görünüşü, Kaan'ın 2026-12-10 seçimi) ortak
## parçaları: koyu, doygun zeminin üstünde dış çizgisiz plakalar, hap çipler ve
## nadirlik renkli eşya karoları. Sayfalar renk seçmez, buradan alır.
##
## Kurallar (docs/sayfa-sistemi.md): sayfada tek parlak (turuncu) ana düğme,
## "Al" yeşil, ikincil düğme beyaz (ButtonSkin.Role.LIGHT), gri yalnızca kilitli,
## kırmızı yalnızca rozet ve silme; kutu içinde kutu yok.

const INK: Color = Color("2b1d44")
const TEXT: Color = Color.WHITE
const TEXT_SOFT: Color = Color(1.0, 1.0, 1.0, 0.72)
## Çiplerin ve sekme yuvasının yarı saydam koyu zemini.
const CHIP: Color = Color(0.07, 0.04, 0.2, 0.5)
## Sayfadaki tek panel (ayrıntı) ve liste satırları: [üst, alt, alt kenar].
const PANEL: Array = [Color("2f2a78"), Color("1e1a56"), Color("120f3a")]
const ROW: Array = [Color(0.09, 0.06, 0.26, 0.62), Color(0.07, 0.04, 0.2, 0.62), Color(0.04, 0.02, 0.13, 0.62)]
## Boş yuva karosu.
const EMPTY: Array = [Color(0.07, 0.04, 0.2, 0.42), Color(0.07, 0.04, 0.2, 0.42), Color(0.04, 0.02, 0.13, 0.42)]
## Olumlu ve olumsuz fark (koyu zeminde okunur tonlar).
const BETTER: Color = Color("7dff9a")
const WORSE: Color = Color("ff8d86")
const BADGE: Color = Color("ff4d5e")

## Nadirlik -> [üst, alt, alt kenar] plaka renkleri.
const RARITY: Dictionary = {
	"common": [Color("e6e8f2"), Color("aeb4cc"), Color("7c83a6")],
	"rare": [Color("8fdcff"), Color("2f8fea"), Color("1a5cb4")],
	"epic": [Color("e0b0ff"), Color("9a4be0"), Color("6626ad")],
	"legendary": [Color("fff08a"), Color("ffab1f"), Color("c56f00")],
}


static func rarity(rarity_id: String) -> Array:
	return RARITY.get(rarity_id, RARITY["common"])


## Nadirliğin koyu zemindeki yazı rengi (plakanın açık tonu).
static func rarity_text(rarity_id: String) -> Color:
	return rarity(rarity_id)[0]


## Türkçe büyük harf ("Silah" -> "SİLAH"; to_upper "i"yi "I" yapar).
static func upper(content: String) -> String:
	return content.replace("i", "İ").replace("ı", "I").to_upper()


static func plate(colors: Array, radius: float = 22.0, lip: float = 6.0, sheen: float = 0.16) -> UiPlate:
	return UiPlate.new(colors, radius, lip, sheen)


## Sayfa yazısı: koyu zeminde beyaz, altında yumuşak gölge.
static func text(content: String, size: int, color: Color = TEXT, display: bool = true) -> Label:
	var label := Ui.text(content, size, color, display)
	label.add_theme_color_override("font_shadow_color", Color(0.05, 0.02, 0.15, 0.35))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 2 if size < 30 else 3)
	return label


static func picture(texture: Texture2D, side: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = Vector2(side, side)
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## Hap çip: ikon + sayı (cüzdan, güç, toplam bonus). `texture` null olabilir.
static func pill(texture: Texture2D, content: String, size: int = 22, height: float = 44.0) -> PanelContainer:
	var holder := Ui.panel(Ui.padded(Ui.box(CHIP, CHIP, height * 0.5, 0.0),
			10 if texture != null else 16, 2, 16, 2))
	holder.custom_minimum_size = Vector2(0, height)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := Ui.hbox(6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	holder.add_child(row)
	if texture != null:
		row.add_child(picture(texture, height - 14.0))
	var label := Ui.text(content, size, TEXT, true)
	label.name = "Value"
	row.add_child(label)
	return holder


## Kırmızı sayı rozeti (harcanmamış puan, alınacak ödül).
static func badge(count: int) -> PanelContainer:
	var holder := Ui.panel(Ui.padded(Ui.box(BADGE, BADGE, 14.0, 0.0), 8, 0, 8, 1))
	holder.custom_minimum_size = Vector2(28, 28)
	var label := Ui.text(str(count), 18, Color.WHITE, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	holder.add_child(label)
	return holder


## Nadirlik renginde eşya karosu. `rarity_id` boşsa soluk, boş yuva karosudur.
## Dönen düğümün "Plate" çocuğu plakadır (seçili halkası için).
static func item_tile(texture: Texture2D, rarity_id: String, side: float) -> Control:
	var empty := rarity_id == ""
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(side, side)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := plate(EMPTY if empty else rarity(rarity_id), side * 0.24, 6.0, 0.0 if empty else 0.2)
	back.name = "Plate"
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	if not empty:
		back.set_glow(0.2 if rarity_id == "common" else 0.38)
	holder.add_child(back)
	var art := picture(texture, side * 0.7)
	art.name = "Art"
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.offset_left = side * 0.15
	art.offset_top = side * 0.1
	art.offset_right = -side * 0.15
	art.offset_bottom = -side * 0.2
	if empty:
		art.modulate = Color(1, 1, 1, 0.3)
	holder.add_child(art)
	return holder


## Ortasında "yazı + ikon + sayı" duran düğme ("Yükselt 🪙 120"). Button kendi
## yazısıyla ikonu böyle yan yana ortalayamaz; içerik düğmenin üstünde ayrı bir
## satırdır ve basılınca gövdeyle birlikte iner. Satır "Content" adını taşır.
static func price_button(label: String, texture: Texture2D, amount: String,
		role: ButtonSkin.Role, size: int = 24) -> Button:
	var made := Ui.button("", role, size)
	var center := CenterContainer.new()
	center.name = "Content"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.offset_bottom = -ButtonSkin.DROP
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_child(center)
	var row := Ui.hbox(6)
	center.add_child(row)
	var ink := ButtonSkin.text_color(role)
	var shade := ButtonSkin.text_shadow_color(role)
	for part: String in [label, "", amount]:
		if part == "":
			if texture != null:
				row.add_child(picture(texture, float(size) + 6.0))
			continue
		var text_label := Ui.text(part, size, ink, true, true)
		text_label.add_theme_color_override("font_shadow_color", shade)
		text_label.add_theme_constant_override("shadow_offset_x", 0)
		text_label.add_theme_constant_override("shadow_offset_y", 3)
		row.add_child(text_label)
	var sink := func(down: bool) -> void:
		center.offset_top = ButtonSkin.SINK if down else 0.0
		center.offset_bottom = -ButtonSkin.DROP + (ButtonSkin.SINK if down else 0.0)
	made.button_down.connect(sink.bind(true))
	made.button_up.connect(sink.bind(false))
	# Kapalı düğmede içerik de solar (Button kendi yazısını soldurur, bunu değil).
	made.draw.connect(func() -> void: center.modulate.a = 0.6 if made.disabled else 1.0)
	return made
