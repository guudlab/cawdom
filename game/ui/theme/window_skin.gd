class_name WindowSkin
extends RefCounted
## Açılan pencerelerin (ayarlar, ekipman, kahramanlar, menü) görünüşü. Varsayılan
## "Oyuncak" stilidir (Kaan'ın 2026-12-03 seçimi, tasarım yönü B: Oyuncak Kutusu):
## kalın koyu çizgili, yuvarlak köşeli krem kart ve üstünde mavi başlık bandı.
## Diğer stiller "low poly" macera tarzıdır. Çerçeve köşeleri kesik (sekizgen) çizilir, kenar
## yüzeyleri ışığa göre ayrı tonlarda durur (üst açık, alt koyu), altta düğmeler
## gibi bir kalınlık vardır. Doku kullanılmaz; her boyutta keskin kalır.
##
## Renkleri ve ölçüleri burası verir; çizimi WindowFrame ve RibbonTitle yapar.
## Ekranlar pencere içinde Ui renklerini (CREAM, MUTED, GOLD) kullanmayı sürdürür;
## açık zeminli bir stilde UiModal bu renkleri `ink` karşılıklarına çevirir.

enum Style { TOY, PARCHMENT, STONE, MOSS }

## Kesik köşenin boyu.
const CHAMFER: float = 26.0
## Çerçeve kenarının (yüzeyli bant) kalınlığı.
const RIM: float = 14.0
## Koyu dış çizgi.
const OUTLINE: float = 4.0
## Pencerenin alt kalınlığı (düğmelerdeki alt kenarın büyüğü).
const DROP: float = 10.0
## Kurdele başlığın yüksekliği.
const RIBBON_HEIGHT: float = 58.0
## Oyuncak stili: köşe yarıçapı, dış çizgi kalınlığı ve başlık bandının yüksekliği.
const TOY_RADIUS: float = 34.0
const TOY_OUTLINE: float = 5.0
const TOY_HEADER: float = 70.0

const NAMES: Dictionary = {
	Style.TOY: "Oyuncak",
	Style.PARCHMENT: "Parşömen",
	Style.STONE: "Gece taşı",
	Style.MOSS: "Yosun",
}

const PALETTES: Dictionary = {
	Style.TOY: {
		"edge": Color("2b1d44"),
		"rim_light": Color("6cc3ff"),
		"rim_mid": Color("3fa9ff"),
		"rim_dark": Color("1f72d6"),
		"face": Color("fff8e8"),
		"face_shade": Color("fdf0d6"),
		"card": Color("f3e6c8"),
		"card_line": Color("d8c49c"),
		"ink": Color("2b1d44"),
		"ink_soft": Color("5e507a"),
		"heading": Color("c4531a"),
		"warn": Color("b8322a"),
		"ribbon": Color("3fa9ff"),
		"ribbon_dark": Color("1f72d6"),
		"light": true,
	},
	Style.PARCHMENT: {
		"edge": Color("3a2314"),
		"rim_light": Color("d29a5c"),
		"rim_mid": Color("a8703f"),
		"rim_dark": Color("744826"),
		"face": Color("f8ecd2"),
		"face_shade": Color("efdfbd"),
		"card": Color("ead6ae"),
		"card_line": Color("cfb184"),
		"ink": Color("4a2c18"),
		"ink_soft": Color("86664a"),
		"heading": Color("a8442c"),
		"warn": Color("b8322a"),
		"ribbon": Color("d9503f"),
		"ribbon_dark": Color("9c2e2c"),
		"light": true,
	},
	Style.STONE: {
		"edge": Color("1a1d3a"),
		"rim_light": Color("8a9bd6"),
		"rim_mid": Color("5a6aa6"),
		"rim_dark": Color("394476"),
		"face": Color("242c52"),
		"face_shade": Color("1e2546"),
		"card": Color("2f3964"),
		"card_line": Color("44508a"),
		"ink": Color("f6e9d0"),
		"ink_soft": Color("c9cfe6"),
		"heading": Color("f2ad33"),
		"warn": Color("ff8d7d"),
		"ribbon": Color("f0a530"),
		"ribbon_dark": Color("b86f16"),
		"light": false,
	},
	Style.MOSS: {
		"edge": Color("1c2a16"),
		"rim_light": Color("a5cc62"),
		"rim_mid": Color("719a43"),
		"rim_dark": Color("4b6b2c"),
		"face": Color("fbf3dc"),
		"face_shade": Color("f1e6c6"),
		"card": Color("e6e6bf"),
		"card_line": Color("bfc58f"),
		"ink": Color("2f3a1f"),
		"ink_soft": Color("6c7454"),
		"heading": Color("4f7a26"),
		"warn": Color("b8322a"),
		"ribbon": Color("5f9a3a"),
		"ribbon_dark": Color("3c6a24"),
		"light": true,
	},
}

static var _style: int = -1


## Geçerli stil. Geliştirme için `--window-skin=parchment|stone|moss` ile
## değiştirilebilir (alternatifleri karşılaştırmak için).
static func style() -> Style:
	if _style < 0:
		_style = Style.TOY
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--window-skin="):
				match arg.substr(14):
					"parchment":
						_style = Style.PARCHMENT
					"stone":
						_style = Style.STONE
					"moss":
						_style = Style.MOSS
	return _style as Style


## Oyuncak stili mi? (yuvarlak kart + başlık bandı; diğerleri kesik köşeli çerçeve + kurdele)
static func is_toy() -> bool:
	return style() == Style.TOY


## Pencere içeriğinin gövdenin üst kenarından ne kadar aşağıda başlayacağı
## (başlık kurdelesinin ya da bandının altı).
static func content_top() -> float:
	return TOY_HEADER + 20.0 if is_toy() else 58.0


static func color(key: String) -> Color:
	return PALETTES[style()][key]


static func is_light() -> bool:
	return PALETTES[style()]["light"]


## Pencere içindeki kart (ör. ayar satırı, ekipman yuvası) kutusu.
static func card_box(radius: float = 18.0) -> StyleBoxFlat:
	var style_box := Ui.box(color("card"), color("card_line"), radius, 3.0)
	return style_box


## Nadirlik yazı rengi. Koyu zeminde sonuç ekranının renkleri; açık zeminde
## aynı tonların okunabilen koyuları.
static func rarity_ink(rarity_id: String) -> Color:
	if not is_light():
		return ResultsScreen.rarity_color(rarity_id)
	match rarity_id:
		"rare":
			return Color("1d6fa3")
		"epic":
			return Color("7a3cba")
		"legendary":
			return Color("a8640a")
	return color("ink")


## Ui renklerini bu stilin mürekkebine çevirir (koyu zemine göre seçilmiş
## renkler açık zeminde okunmaz). Saydamlık korunur.
static func ink_for(original: Color) -> Color:
	var mapped := original
	if _same(original, Ui.CREAM):
		mapped = color("ink")
	elif _same(original, Ui.MUTED):
		mapped = color("ink_soft")
	elif _same(original, Ui.GOLD):
		mapped = color("heading")
	elif _same(original, Color("ff8d7d")):
		mapped = color("warn")
	else:
		return original
	mapped.a = original.a
	return mapped


static func _same(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.01 and absf(a.g - b.g) < 0.01 and absf(a.b - b.b) < 0.01


## Düğümün (ve altındakilerin) yazı renklerini stile uyarlar. UiModal içerik
## eklendikçe çağırır.
static func adapt(node: Node) -> void:
	if not (node is Control):
		return
	var control := node as Control
	if control is Button:
		# Düğmeler kendi rengini (ButtonSkin) taşır.
		return
	for key: StringName in [&"font_color", &"font_placeholder_color"]:
		if control.has_theme_color_override(key):
			control.add_theme_color_override(key, ink_for(control.get_theme_color(key)))
	# Açık zeminde koyu yazının altına gölge gerekmez (Ui.outline sahne üstü
	# içindir); koyu gölge krem zeminde kirli durur.
	if control is Label and is_light() and control.has_theme_color_override(&"font_color") \
			and control.get_theme_color(&"font_color").get_luminance() < 0.5:
		control.add_theme_color_override(&"font_shadow_color", Color.TRANSPARENT)
	if control is LineEdit:
		var normal := Ui.padded(Ui.box(color("face"), color("card_line"), 18), 18, 10, 18, 10)
		var focus := Ui.padded(Ui.box(color("face"), color("heading"), 18), 18, 10, 18, 10)
		if not is_light():
			normal = Ui.padded(Ui.box(color("face_shade"), color("card_line"), 18), 18, 10, 18, 10)
			focus = Ui.padded(Ui.box(color("face_shade"), color("heading"), 18), 18, 10, 18, 10)
		control.add_theme_stylebox_override(&"normal", normal)
		control.add_theme_stylebox_override(&"focus", focus)
		control.add_theme_color_override(&"caret_color", color("heading"))
	elif control is PanelContainer and control.has_theme_stylebox_override(&"panel"):
		# Koyu yarı saydam iç kutular (ör. ekipman yuvası) kart olur.
		var box := control.get_theme_stylebox(&"panel") as StyleBoxFlat
		if box != null and box.bg_color.a < 0.95 and box.bg_color.get_luminance() < 0.3:
			var card := card_box(box.corner_radius_top_left)
			# Vurgulu (altın çerçeveli) kutu vurgusunu korur.
			if _same(box.border_color, Ui.GOLD):
				card.border_color = color("heading")
				card.set_border_width_all(4)
			card.content_margin_left = box.content_margin_left
			card.content_margin_top = box.content_margin_top
			card.content_margin_right = box.content_margin_right
			card.content_margin_bottom = box.content_margin_bottom
			control.add_theme_stylebox_override(&"panel", card)
