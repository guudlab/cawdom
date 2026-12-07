class_name ButtonSkin
extends RefCounted
## Oyun düğmelerinin görünüşü ("Mine ve Altın"): altın çerçeveye gömülü parlak
## mine yüzlü, kabartmalı düğmeler. Gövdeyi `button_skin.gdshader` çizer; bu sınıf ona ölçüleri ve
## renkleri verir.
##
## Renk, düğmenin ne yaptığını söyler (Role): ana eylem altın, olağan düğme
## mavi, onay yeşil, geri alınamayan eylem kırmızı, kilitli ya da kapalı olan
## gridir. Ekranlar renk seçmez, rol seçer; böylece palet tek yerden değişir.

enum Role {
	## Ekrandaki ana eylem ("Ava çık", "Bağlan"). Ekranda bir tane olmalı.
	PRIMARY,
	## Olağan düğme (menü, ayar, geri dön).
	NEUTRAL,
	## Olumlu seçim ya da açık ayar ("Seç", "Ses: Açık").
	POSITIVE,
	## Geri alınamayan ya da oyundan çıkaran eylem ("Ayrıl").
	DANGER,
	## Kilitli bölüm ya da kapalı ayar.
	QUIET,
}

const SHADER: Shader = preload("res://ui/theme/button_skin.gdshader")
## Gövdenin çevresinde yumuşak gölge için bırakılan pay.
const PAD: float = 12.0
## Köşe yarıçapının üst sınırı: küçük düğmeler hap biçimindedir, büyükler
## yuvarlak köşeli dikdörtgen kalır.
const MAX_RADIUS: float = 30.0
## Koyu dış çizginin kalınlığı.
const OUTLINE: float = 3.0
## Metal çerçevenin en az kalınlığı (büyük düğmelerde boyla artar).
const RIM: float = 6.0
## Dikdörtgen düğmelerin köşesi, yüksekliğin bu oranını geçmez ("Mine ve Altın":
## hap değil, yuvarlak köşeli plaka).
const CORNER_RATIO: float = 0.42
## Alt kenarın yüksekliği (düğmenin "kalınlığı"); içerik bu kadar yukarıda durur.
const DROP: float = 7.0
## Basılan düğmenin yüzü ve içeriği bu kadar aşağı iner.
const SINK: float = DROP - 2.0
const GLOSS: float = 0.42
const BEVEL: float = 1.0
const SHADOW: float = 0.3
## Yazının çevresindeki koyu çizginin kalınlığı. Şeker 2.0'dan beri düğme
## yazılarında dış çizgi yoktur; yalnızca sahne üstündeki eski etiketler kullanır.
const TEXT_OUTLINE: int = 7
## Düğme yazısının altındaki gölgenin aşağı kayması (dış çizginin yerine).
const TEXT_SHADOW: int = 3
const EDGE: Color = Color("2b1d44")

## Rol -> yüzün üst ve alt rengi, alt kenar, yazı ve yazının dış çizgisi.
const COLORS: Dictionary[Role, Dictionary] = {
	Role.PRIMARY: {"top": "ffe066", "bottom": "ffb21e", "deep": "e8780c", "lip": "d4700a", "rim": "gold", "text": "ffffff", "text_outline": "2b1d44"},
	Role.NEUTRAL: {"top": "5fb4ff", "bottom": "2c6fe6", "deep": "1b3fa8", "lip": "1b5db5", "rim": "gold", "text": "ffffff", "text_outline": "2b1d44"},
	Role.POSITIVE: {"top": "9bea6a", "bottom": "3dbe4e", "deep": "1e8a3e", "lip": "228a3c", "rim": "gold", "text": "ffffff", "text_outline": "2b1d44"},
	Role.DANGER: {"top": "ff8a7a", "bottom": "e8413f", "deep": "a81e34", "lip": "b02a2e", "rim": "gold", "text": "ffffff", "text_outline": "2b1d44"},
	Role.QUIET: {"top": "c9c6dc", "bottom": "8f8baa", "deep": "5e5a7c", "lip": "666e94", "rim": "steel", "text": "f3f1f8", "text_outline": "2b1d44"},
}

## Çerçeve metali: gölgeden parlamaya dört ton.
const RIMS: Dictionary[String, Array] = {
	"gold": ["8a4a0c", "f0a81e", "ffe27a", "fffbe0"],
	"steel": ["3e4668", "8e9bc0", "d5def5", "ffffff"],
}


const ART_DIR: String = "res://assets/ui/buttons/"


## Düğmenin üstündeki 3B görünümlü simge (tools/make_button_art.py üretir).
static func art(art_name: String) -> Texture2D:
	return load(ART_DIR + art_name + ".png") as Texture2D


static func has_art(art_name: String) -> bool:
	return ResourceLoader.exists(ART_DIR + art_name + ".png")


## Düz simgenin kabartmalı 3B karşılığı (glyph_<ad>); yoksa düz simgenin kendisi.
static func glyph(icon_name: String) -> Texture2D:
	if has_art("glyph_" + icon_name):
		return art("glyph_" + icon_name)
	return Ui.icon(icon_name)


## Yuvarlak düğmede metal çerçevenin iç kenarı (bekleme dilimi buraya kadar dolar).
static func inner_radius(radius_px: float) -> float:
	return radius_px - OUTLINE - clampf(radius_px * 2.0 * 0.085, RIM, 11.0)


static func color(role: Role, key: String) -> Color:
	return Color(str(COLORS[role][key]))


static func text_color(role: Role) -> Color:
	return color(role, "text")


static func text_outline_color(role: Role) -> Color:
	return color(role, "text_outline")


## Düğme yazısının gölgesi: mürekkep morunun yarı saydamı.
static func text_shadow_color(_role: Role) -> Color:
	return Color(EDGE, 0.55)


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
	made.set_shader_parameter(&"rim", RIM)
	made.set_shader_parameter(&"drop", DROP)
	made.set_shader_parameter(&"sink", SINK)
	made.set_shader_parameter(&"gloss", GLOSS)
	made.set_shader_parameter(&"bevel", BEVEL)
	made.set_shader_parameter(&"shadow", SHADOW)
	made.set_shader_parameter(&"edge_color", EDGE)
	return made


## Rolün renklerini malzemeye yazar.
static func paint(target: ShaderMaterial, role: Role) -> void:
	target.set_shader_parameter(&"face_top", color(role, "top"))
	target.set_shader_parameter(&"face_bottom", color(role, "bottom"))
	target.set_shader_parameter(&"face_deep", color(role, "deep"))
	target.set_shader_parameter(&"lip_color", color(role, "lip"))
	var rim: Array = RIMS[str(COLORS[role]["rim"])]
	target.set_shader_parameter(&"rim_dark", Color(str(rim[0])))
	target.set_shader_parameter(&"rim_mid", Color(str(rim[1])))
	target.set_shader_parameter(&"rim_light", Color(str(rim[2])))
	target.set_shader_parameter(&"rim_shine", Color(str(rim[3])))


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
