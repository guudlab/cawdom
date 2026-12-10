class_name ButtonSkin
extends RefCounted
## Oyun düğmelerinin görünüşü ("Casual", Kaan'ın referansı 2026-12-07): rolün
## koyu tonunda dış çizgisi, kalın alt kenarı ve parlak düz yüzü olan şeker
## düğmeler; metal çerçeve ve 3B simge yoktur. Gövdeyi `button_skin.gdshader` çizer; bu sınıf ona ölçüleri ve
## renkleri verir.
##
## Renk, düğmenin ne yaptığını söyler (Role): ana eylem altın, olağan düğme
## mavi, onay yeşil, geri alınamayan eylem kırmızı, kilitli ya da kapalı olan
## gridir. Ekranlar renk seçmez, rol seçer; böylece palet tek yerden değişir.

enum Role {
	## Ekrandaki ana eylem ("Ava çık", "Bağlan"), koyu turuncu. Ekranda bir tane olmalı.
	PRIMARY,
	## Olağan düğme (menü, ayar, geri dön), turuncumsu sarı (Kaan, 2026-12-07).
	NEUTRAL,
	## Olumlu seçim ya da açık ayar ("Seç", "Ses: Açık").
	POSITIVE,
	## Geri alınamayan ya da oyundan çıkaran eylem ("Ayrıl").
	DANGER,
	## Kilitli bölüm ya da kapalı ayar.
	QUIET,
	## Tam sayfa ekranlardaki ikincil düğme: beyaz plaka, koyu yazı. Gri (QUIET)
	## "kilitli" demektir; ikincil ama açık olan eylemler bununla ayrılır.
	LIGHT,
}

const SHADER: Shader = preload("res://ui/theme/button_skin.gdshader")
## Gövdenin çevresinde yumuşak gölge için bırakılan pay.
const PAD: float = 12.0
## Köşe yarıçapının üst sınırı: küçük düğmeler hap biçimindedir, büyükler
## yuvarlak köşeli dikdörtgen kalır.
const MAX_RADIUS: float = 30.0
## Koyu dış çizginin kalınlığı.
const OUTLINE: float = 3.0
## Yuvarlak düğmede bekleme diliminin kenardan içeride kaldığı pay.
const INSET: float = 4.0
## Dikdörtgen düğmelerin köşesi, yüksekliğin bu oranını geçmez (hap değil,
## yuvarlak köşeli şeker plaka).
const CORNER_RATIO: float = 0.42
## Alt kenarın yüksekliği (düğmenin "kalınlığı"); içerik bu kadar yukarıda durur.
const DROP: float = 7.0
## Basılan düğmenin yüzü ve içeriği bu kadar aşağı iner.
const SINK: float = DROP - 2.0
const GLOSS: float = 0.5
const BEVEL: float = 1.0
const SHADOW: float = 0.3
## Yazının çevresindeki koyu çizginin kalınlığı. Şeker 2.0'dan beri düğme
## yazılarında dış çizgi yoktur; yalnızca sahne üstündeki eski etiketler kullanır.
const TEXT_OUTLINE: int = 7
## Düğme yazısının altındaki gölgenin aşağı kayması (dış çizginin yerine).
const TEXT_SHADOW: int = 3
const EDGE: Color = Color("2b1d44")

## Rol -> yüzün üst, alt ve en alt tonu, alt kenar (kalınlık), dış çizgi ve
## yazı rengi. Yazının gölgesi dış çizgi rengindedir.
const COLORS: Dictionary[Role, Dictionary] = {
	Role.PRIMARY: {"top": "ffb43a", "bottom": "ff8414", "deep": "f06a08", "lip": "cc4f00", "edge": "9a3600", "text": "ffffff", "text_outline": "9a3600"},
	Role.NEUTRAL: {"top": "ffe05a", "bottom": "ffb81e", "deep": "f79c0c", "lip": "d97a00", "edge": "a85400", "text": "ffffff", "text_outline": "a85400"},
	Role.POSITIVE: {"top": "9af06a", "bottom": "4ccf48", "deep": "34b13c", "lip": "23902f", "edge": "176e22", "text": "ffffff", "text_outline": "176e22"},
	Role.DANGER: {"top": "ff8676", "bottom": "f0483f", "deep": "d6302f", "lip": "a81e28", "edge": "7e1220", "text": "ffffff", "text_outline": "7e1220"},
	Role.QUIET: {"top": "e4e1ef", "bottom": "bdb8d2", "deep": "a8a2c2", "lip": "8a84a8", "edge": "625c84", "text": "ffffff", "text_outline": "625c84"},
	Role.LIGHT: {"top": "ffffff", "bottom": "efeafb", "deep": "ddd5f2", "lip": "b7acd9", "edge": "8f85ba", "text": "2b1d44", "text_outline": "ffffff"},
}


const ART_DIR: String = "res://assets/ui/buttons/"


## Düğmenin üstündeki düz simge (tools/make_button_art.py üretir).
static func art(art_name: String) -> Texture2D:
	return load(ART_DIR + art_name + ".png") as Texture2D


static func has_art(art_name: String) -> bool:
	return ResourceLoader.exists(ART_DIR + art_name + ".png")


## Düz simgenin gölgeli düğme karşılığı (glyph_<ad>); yoksa düz simgenin kendisi.
static func glyph(icon_name: String) -> Texture2D:
	if has_art("glyph_" + icon_name):
		return art("glyph_" + icon_name)
	return Ui.icon(icon_name)


## Yuvarlak düğmede bekleme diliminin dış sınırı (kenarın içinde kalır).
static func inner_radius(radius_px: float) -> float:
	return radius_px - OUTLINE - INSET


static func color(role: Role, key: String) -> Color:
	return Color(str(COLORS[role][key]))


static func text_color(role: Role) -> Color:
	return color(role, "text")


static func text_outline_color(role: Role) -> Color:
	return color(role, "text_outline")


## Düğme yazısının düz gölgesi: rolün dış çizgi rengi, "Ava çık" yazısıyla aynı
## saydamlıkta (bkz. ButtonTextShadow, Ui.outline).
static func text_shadow_color(role: Role) -> Color:
	# Beyaz düğmede yazı koyudur; altına gölge konmaz.
	if role == Role.LIGHT:
		return Color(1, 1, 1, 0)
	return Color(color(role, "edge"), 0.6)


## Gövdenin köşe yarıçapı. `box`, düğmenin kapladığı alandır (alt kenar dahil).
## `circle`: dokunmatik eylem düğmeleri gibi tam daire olanlar için.
static func radius(box: Vector2, circle: bool = false) -> float:
	var half := minf(box.x, box.y - DROP) * 0.5
	return half if circle else minf(MAX_RADIUS, (box.y - DROP) * CORNER_RATIO)


static func material() -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = SHADER
	made.set_shader_parameter(&"pad", PAD)
	made.set_shader_parameter(&"outline", OUTLINE)
	made.set_shader_parameter(&"drop", DROP)
	made.set_shader_parameter(&"sink", SINK)
	made.set_shader_parameter(&"gloss", GLOSS)
	made.set_shader_parameter(&"bevel", BEVEL)
	made.set_shader_parameter(&"shadow", SHADOW)
	return made


## Rolün renklerini malzemeye yazar.
static func paint(target: ShaderMaterial, role: Role) -> void:
	target.set_shader_parameter(&"face_top", color(role, "top"))
	target.set_shader_parameter(&"face_bottom", color(role, "bottom"))
	target.set_shader_parameter(&"face_deep", color(role, "deep"))
	target.set_shader_parameter(&"lip_color", color(role, "lip"))
	target.set_shader_parameter(&"edge_color", color(role, "edge"))


## Gövdenin o anki boyutunu ve durumunu malzemeye yazar. `box`, düğmenin
## kapladığı alandır (alt kenar dahil, gölge payı hariç).
static func pose(
	target: ShaderMaterial,
	box: Vector2,
	is_pressed: bool,
	is_dim: bool,
	circle: bool = false
) -> void:
	target.set_shader_parameter(&"rect_size", box + Vector2.ONE * PAD * 2.0)
	target.set_shader_parameter(&"radius", radius(box, circle))
	target.set_shader_parameter(&"pressed", 1.0 if is_pressed else 0.0)
	target.set_shader_parameter(&"dim", 1.0 if is_dim else 0.0)
