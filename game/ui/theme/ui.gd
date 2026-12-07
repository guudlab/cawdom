class_name Ui
extends RefCounted
## Arayüzün ortak görsel dili: renkler, yazı tipleri ve hazır kutu stilleri.
## Tüm ekranlar buradan beslenir; böylece lobi, oyun içi HUD ve sonuç ekranı
## aynı görünür ve bir renk tek yerden değişir.
##
## Ölçüler 1280x720 tasarım tuvaline göredir (proje `canvas_items` ile ölçekler).

# --- Palet ---
# Tasarım yönü B "Oyuncak Kutusu" (Kaan'ın 2026-12-03 seçimi): koyu mürekkep
# moru panellerin ve kalın dış çizgilerin rengidir; düğmeler şeker renkli kalır.
const NIGHT: Color = Color("231a3a")
## Kalın dış çizgilerin ve çiplerin kenar rengi (ButtonSkin.EDGE ile aynı).
const INK: Color = Color("2b1d44")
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
## Düğmelerin olağan iç boşluğu (sol, üst, sağ, alt).
const BUTTON_MARGINS: Vector4 = Vector4(22, 10, 22, 10)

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


## Koyu, yarı saydam "çip" panel: kalın mürekkep çizgisi ve altında sert gölge
## (Oyuncak Kutusu stilinin standart kutusu).
static func dark_box(radius: float = 26.0, alpha: float = 0.84) -> StyleBoxFlat:
	var style := box(Color(NIGHT, alpha), INK, radius, 4.0)
	style.shadow_color = Color(INK, 0.45)
	style.shadow_size = 1
	style.shadow_offset = Vector2(0.0, 5.0)
	return style


## Açık krem kart: kalın mürekkep çizgisi, altında koyu kalınlık (ör. lobideki
## av kartı). İçindeki yazılar INK rengindedir.
static func cream_card(radius: float = 26.0) -> StyleBoxFlat:
	var style := box(Color("fff8e8"), INK, radius, 5.0)
	style.shadow_color = INK
	style.shadow_size = 1
	style.shadow_offset = Vector2(0.0, 7.0)
	return style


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


## Sahnenin üstünde okunaklı kalsın diye yazının altına koyu, yumuşak gölge
## koyar. Şeker 2.0'da yazılarda sert dış çizgi yoktur: gölge aşağı kayar ve
## biraz kalınlaşır, harflerin içi temiz kalır. `size`, eski dış çizgi
## kalınlığıdır; gölgenin kayması ve kalınlığı ondan türetilir.
static func outline(label: Control, size: int = 6, color: Color = INK) -> void:
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_color_override("font_shadow_color", Color(color, 0.6))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", clampi(size / 2, 2, 4))
	label.add_theme_constant_override("shadow_outline_size", clampi(size / 2, 1, 4))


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
## Altın: 3B karga parası (tools/render_icons_blender.py). Yer kaplaması
## `size` kadardır; resim biraz daha büyüktür ve çevresine taşar, böylece hap
## şeklindeki kutular büyümez.
static func coin_icon(size: float) -> Control:
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(size, size)
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var side := size * 1.3
	var picture := UiArt.picture(ButtonSkin.art("coin"), Vector2(side, side))
	picture.position = Vector2.ONE * (size - side) * 0.5
	slot.add_child(picture)
	return slot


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


## Oyun düğmesi. `role` düğmenin ne yaptığını söyler ve rengini belirler (bkz.
## ButtonSkin.Role). Dokununca çöker, yaylanır ve `sound` sesini çalar.
static func button(
	label: String,
	role: ButtonSkin.Role = ButtonSkin.Role.NEUTRAL,
	size: int = 28,
	sound: StringName = &"ui_tap"
) -> Button:
	var made := Button.new()
	made.text = label
	made.focus_mode = Control.FOCUS_NONE
	made.add_theme_font_override("font", font(true, true))
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_constant_override("h_separation", 18)
	made.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	set_button_role(made, role)
	PressFeel.attach(made, sound)
	return made


## Yalnızca simgeden oluşan yuvarlak düğme (ayarlar, duraklat, kapat).
static func icon_button(
	icon_name: String,
	role: ButtonSkin.Role = ButtonSkin.Role.NEUTRAL,
	side: float = TOUCH_MIN,
	icon_size: float = 38.0
) -> Button:
	var made := button("", role)
	# Kabartmalı 3B simge varsa o kullanılır; çizgisi ve gölgesi kendi üstünde
	# olduğu için düz simgeden biraz büyük çizilir.
	made.icon = ButtonSkin.glyph(icon_name)
	if ButtonSkin.has_art("glyph_" + icon_name):
		icon_size = minf(icon_size * 1.45, side - ButtonSkin.DROP - 8.0)
	made.expand_icon = true
	made.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.custom_minimum_size = Vector2(side, side)
	# Simge, alt kenarın üstünde kalan gövdenin ortasında durur.
	var across := (side - icon_size) * 0.5
	var down := (side - ButtonSkin.DROP - icon_size) * 0.5
	set_button_margins(made, Vector4(across, down, across, down))
	return made


## Düğmenin rolünü (rengini) değiştirir; sonradan da çağrılabilir (ör. açılıp
## kapanan ayar düğmesi).
static func set_button_role(target: Button, role: ButtonSkin.Role) -> void:
	_style_button(target, role, target.get_meta(&"button_margins", BUTTON_MARGINS))


## Düğmenin iç boşluklarını ayarlar (sol, üst, sağ, alt).
static func set_button_margins(target: Button, margins: Vector4) -> void:
	target.set_meta(&"button_margins", margins)
	var face := target.get_node_or_null(^"Face") as ButtonFace
	_style_button(target, face.role if face != null else ButtonSkin.Role.NEUTRAL, margins)


static func _style_button(target: Button, role: ButtonSkin.Role, margins: Vector4) -> void:
	ButtonFace.attach(target, role)
	var color := ButtonSkin.text_color(role)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
			"font_hover_pressed_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color",
			"icon_focus_color", "icon_hover_pressed_color"]:
		target.add_theme_color_override(state, color)
	target.add_theme_color_override("font_disabled_color", Color(color, 0.75))
	target.add_theme_color_override("icon_disabled_color", Color(color, 0.75))
	# Şeker 2.0: yazıda dış çizgi yok, altında yumuşak koyu gölge var.
	target.add_theme_constant_override("outline_size", 0)
	target.add_theme_color_override("font_shadow_color", ButtonSkin.text_shadow_color(role))
	target.add_theme_constant_override("shadow_offset_x", 0)
	target.add_theme_constant_override("shadow_offset_y", ButtonSkin.TEXT_SHADOW)
	target.add_theme_constant_override("shadow_outline_size", 0)
	# Gövdenin alt kenarı içerik alanına girmez; basılınca içerik gövdeyle iner.
	var rest := StyleBoxEmpty.new()
	rest.content_margin_left = margins.x
	rest.content_margin_top = margins.y
	rest.content_margin_right = margins.z
	rest.content_margin_bottom = margins.w + ButtonSkin.DROP
	var down := StyleBoxEmpty.new()
	down.content_margin_left = margins.x
	down.content_margin_top = margins.y + ButtonSkin.SINK
	down.content_margin_right = margins.z
	down.content_margin_bottom = margins.w + ButtonSkin.DROP - ButtonSkin.SINK
	for state: String in ["normal", "hover", "disabled"]:
		target.add_theme_stylebox_override(state, rest)
	target.add_theme_stylebox_override("pressed", down)
	target.add_theme_stylebox_override("hover_pressed", down)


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
