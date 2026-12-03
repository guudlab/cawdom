class_name Ui
extends RefCounted
## Arayüzün ortak görsel dili: renkler, yazı tipleri ve hazır kutu stilleri.
## Tüm ekranlar buradan beslenir; böylece lobi, oyun içi HUD ve sonuç ekranı
## aynı görünür ve bir renk tek yerden değişir.
##
## Ölçüler 1280x720 tasarım tuvaline göredir (proje `canvas_items` ile ölçekler).

# --- Palet (art direction belgesindeki renkler) ---
const NIGHT: Color = Color("121729")
const NAVY: Color = Color("29335C")
const CREAM: Color = Color("F6E9D0")
const MUTED: Color = Color("C9CFE6")
const GOLD: Color = Color("F2AD33")
const GOLD_LIGHT: Color = Color("FFC758")
const GOLD_DARK: Color = Color("D88F1C")
const CYAN: Color = Color("4CC9F0")
const PINK: Color = Color("F37BA8")
const MINT: Color = Color("7EE0A1")
const LIME: Color = Color("B6D94C")
const BERRY: Color = Color("8C336B")
const RED: Color = Color("FF4A3D")

## Oyuncu yuvalarının renkleri (0: altın, 1: mavi, 2: pembe, 3: yeşil).
const PLAYER_COLORS: Array[Color] = [GOLD, CYAN, PINK, MINT]

## Ekran kenarı boşluğunun en küçük değeri. Çentikli telefonlarda gerçek boşluk
## cihazın güvenli alanından hesaplanır (bkz. SafeArea).
const EDGE: float = 66.0
## Dokunulan her kontrolün en küçük kenarı. iPhone'da tuvalin 1 pikseli yaklaşık
## 0,55 pt eder; 82 piksel, Apple'ın önerdiği 44 pt'lik dokunma hedefine denk gelir.
const TOUCH_MIN: float = 82.0
## En küçük yazı boyu (iPhone'da yaklaşık 11 pt). Daha küçüğü telefonda okunmaz.
const TEXT_MIN: int = 20

const FONT_DISPLAY: FontFile = preload("res://assets/fonts/Baloo2-ExtraBold.ttf")
const FONT_DISPLAY_SOFT: FontFile = preload("res://assets/fonts/Baloo2-Bold.ttf")
const FONT_BODY: FontFile = preload("res://assets/fonts/Nunito-ExtraBold.ttf")
const FONT_BODY_SOFT: FontFile = preload("res://assets/fonts/Nunito-Bold.ttf")

const ICON_DIR: String = "res://assets/ui/icons/"
const PORTRAIT_DIR: String = "res://assets/ui/portraits/"


static func player_color(slot: int) -> Color:
	return PLAYER_COLORS[posmod(slot, PLAYER_COLORS.size())]


static func icon(icon_name: String) -> Texture2D:
	return load(ICON_DIR + icon_name + ".svg") as Texture2D


static func portrait(portrait_name: String) -> Texture2D:
	var path := PORTRAIT_DIR + portrait_name + ".png"
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


## Köşeleri yuvarlak, ince çerçeveli kutu stili.
static func box(
	fill: Color,
	border: Color = Color(CREAM, 0.22),
	radius: float = 26.0,
	border_width: float = 3.0
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(roundi(border_width))
	style.set_corner_radius_all(roundi(radius))
	style.anti_aliasing = true
	return style


## Koyu, yarı saydam panel (mockup'taki standart kutu).
static func dark_box(radius: float = 26.0, alpha: float = 0.84) -> StyleBoxFlat:
	return box(Color(NIGHT, alpha), Color(CREAM, 0.22), radius)


static func padded(style: StyleBoxFlat, left: float, top: float, right: float, bottom: float) -> StyleBoxFlat:
	style.content_margin_left = left
	style.content_margin_top = top
	style.content_margin_right = right
	style.content_margin_bottom = bottom
	return style


static func panel(style: StyleBox) -> PanelContainer:
	var node := PanelContainer.new()
	node.add_theme_stylebox_override("panel", style)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## Metin etiketi. `display` başlık yazı tipini (Baloo 2) seçer.
static func text(
	content: String,
	size: int,
	color: Color = CREAM,
	display: bool = false,
	soft: bool = false
) -> Label:
	var label := Label.new()
	label.text = content
	style_label(label, size, color, display, soft)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


static func style_label(label: Control, size: int, color: Color, display: bool = false, soft: bool = false) -> void:
	label.add_theme_font_override("font", font(display, soft))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)


static func font(display: bool, soft: bool = false) -> FontFile:
	if display:
		return FONT_DISPLAY_SOFT if soft else FONT_DISPLAY
	return FONT_BODY_SOFT if soft else FONT_BODY


## Sahnenin üstünde okunaklı kalsın diye koyu dış çizgi ekler.
static func outline(label: Control, size: int = 6, color: Color = NIGHT) -> void:
	label.add_theme_constant_override("outline_size", size)
	label.add_theme_color_override("font_outline_color", color)


## Başlıklar için aşağı doğru sert gölge.
static func drop_shadow(label: Control, offset: int = 5, color: Color = NIGHT) -> void:
	label.add_theme_color_override("font_shadow_color", color)
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", offset)
	label.add_theme_constant_override("shadow_outline_size", 0)


static func hbox(separation: int = 12) -> HBoxContainer:
	var node := HBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func vbox(separation: int = 8) -> VBoxContainer:
	var node := VBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## Simge (beyaz çizilmiş SVG) verilen renge boyanır.
static func icon_rect(icon_name: String, size: float, color: Color = Color.WHITE) -> TextureRect:
	var node := TextureRect.new()
	node.texture = icon(icon_name)
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.custom_minimum_size = Vector2(size, size)
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.modulate = color
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## Koyu, çerçeveli düğme (menü düğmeleri, ikincil eylemler). Dokununca yaylanır
## ve `sound` sesini çalar (bkz. PressFeel).
static func dark_button(
	label: String,
	size: int = 28,
	radius: float = 26.0,
	sound: StringName = &"ui_tap"
) -> Button:
	var button := Button.new()
	button.text = label
	button.focus_mode = Control.FOCUS_NONE
	style_label(button, size, CREAM, true, true)
	button.add_theme_color_override("font_hover_color", CREAM)
	button.add_theme_color_override("font_pressed_color", GOLD)
	button.add_theme_color_override("font_focus_color", CREAM)
	button.add_theme_color_override("font_disabled_color", Color(CREAM, 0.4))
	button.add_theme_color_override("icon_normal_color", GOLD)
	button.add_theme_color_override("icon_hover_color", GOLD)
	button.add_theme_color_override("icon_pressed_color", GOLD_LIGHT)
	button.add_theme_color_override("icon_disabled_color", Color(GOLD, 0.4))
	button.add_theme_constant_override("h_separation", 18)
	var normal := padded(dark_box(radius), 22, 10, 22, 10)
	var pressed := padded(box(Color(NAVY, 0.95), Color(GOLD, 0.9), radius), 22, 10, 22, 10)
	var disabled := padded(box(Color(NIGHT, 0.6), Color(CREAM, 0.12), radius), 22, 10, 22, 10)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", normal)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	PressFeel.attach(button, sound)
	return button


## Metin kutusu (adres, oyuncu adı).
static func line_edit(placeholder: String) -> LineEdit:
	var edit := LineEdit.new()
	edit.placeholder_text = placeholder
	style_label(edit, 26, CREAM)
	edit.add_theme_color_override("font_placeholder_color", Color(CREAM, 0.45))
	edit.add_theme_color_override("caret_color", GOLD)
	var normal := padded(box(Color(NIGHT, 0.9), Color(CREAM, 0.3), 18), 18, 10, 18, 10)
	var focus := padded(box(Color(NIGHT, 0.9), GOLD, 18), 18, 10, 18, 10)
	edit.add_theme_stylebox_override("normal", normal)
	edit.add_theme_stylebox_override("focus", focus)
	edit.custom_minimum_size = Vector2(0, TOUCH_MIN)
	return edit


## Binlik ayırıcılı sayı (12480 -> "12.480").
static func number(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	while digits.length() > 3:
		out = "." + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out


## Süre (tick) -> "04:12".
static func clock(ticks: int) -> String:
	var seconds := maxi(ticks, 0) / Balance.TICKRATE
	return "%02d:%02d" % [seconds / 60, seconds % 60]
