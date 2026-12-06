class_name ButtonSkin
extends RefCounted
## Oyun düğmelerinin görünüşü ("Şeker" stili): parlak, yuvarlak, oyuncak gibi
## düğmeler. Gövdeyi `button_skin.gdshader` çizer; bu sınıf ona ölçüleri ve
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
const MAX_RADIUS: float = 46.0
## Koyu dış çizginin kalınlığı.
const OUTLINE: float = 5.0
## Alt kenarın yüksekliği (düğmenin "kalınlığı"); içerik bu kadar yukarıda durur.
const DROP: float = 9.0
## Basılan düğmenin yüzü ve içeriği bu kadar aşağı iner.
const SINK: float = DROP - 2.0
const GLOSS: float = 0.34
const BEVEL: float = 0.55
const SHADOW: float = 0.3
## Yazının çevresindeki koyu çizginin kalınlığı. Şeker 2.0'dan beri düğme
## yazılarında dış çizgi yoktur; yalnızca sahne üstündeki eski etiketler kullanır.
const TEXT_OUTLINE: int = 7
## Düğme yazısının altındaki gölgenin aşağı kayması (dış çizginin yerine).
const TEXT_SHADOW: int = 3
const EDGE: Color = Color("2b1d44")

## Rol -> yüzün üst ve alt rengi, alt kenar, yazı ve yazının dış çizgisi.
const COLORS: Dictionary[Role, Dictionary] = {
	Role.PRIMARY: {"top": "ffd96b", "bottom": "ffa81f", "lip": "d4700a", "text": "ffffff", "text_outline": "2b1d44"},
	Role.NEUTRAL: {"top": "6fbcff", "bottom": "2f8ff0", "lip": "1b5db5", "text": "ffffff", "text_outline": "2b1d44"},
	Role.POSITIVE: {"top": "9bea6a", "bottom": "3dbe55", "lip": "228a3c", "text": "ffffff", "text_outline": "2b1d44"},
	Role.DANGER: {"top": "ff8c8c", "bottom": "f2474b", "lip": "b02a2e", "text": "ffffff", "text_outline": "2b1d44"},
	Role.QUIET: {"top": "bdb8d0", "bottom": "958fb0", "lip": "666e94", "text": "f3f1f8", "text_outline": "2b1d44"},
}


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
	return half if circle else minf(MAX_RADIUS, half)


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
	made.set_shader_parameter(&"edge_color", EDGE)
	return made


## Rolün renklerini malzemeye yazar.
static func paint(target: ShaderMaterial, role: Role) -> void:
	target.set_shader_parameter(&"face_top", color(role, "top"))
	target.set_shader_parameter(&"face_bottom", color(role, "bottom"))
	target.set_shader_parameter(&"lip_color", color(role, "lip"))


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
