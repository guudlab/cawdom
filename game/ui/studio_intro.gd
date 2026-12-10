class_name StudioIntro
extends Control
## Oyun açılışı: önce stüdyo logosu (GUUDLAB), sonra Cawdom logosu, sonra lobi.
##
## Motorun açılış görüntüsü (boot splash, bkz. project.godot) aynı logoyu aynı
## yerde ve aynı açık zeminde gösterir; bu ekran onu kaldığı yerden devralır,
## böylece yükleme ile animasyon arasında sıçrama olmaz. Sıra:
##   1. Logo durur, yaratık sevinçle zıplar, yazının üstünden bir parıltı geçer.
##   2. Mor zeminli Cawdom logosu üstünde belirir.
##   3. Ekran açılır, lobi görünür; `finished` yayılır ve düğüm kendini siler.
## Ekrana dokunmak açılışı kısaltır (doğrudan lobiye geçer).
##
## Logo katmanları docs/brand/guudlab-logo.svg dosyasından üretilmiştir
## (rozet, yaratık, yazı ayrı PNG; yeniden üretim: docs/marka.md).

signal finished

## Açılışı tümden kapatır (ekran görüntüsü aracı ve testler için).
static var skip: bool = false

## Açık zemin: logonun koyu çizgileri bunun üstünde okunur. Boot splash zemin
## rengiyle (project.godot `boot_splash/bg_color`) aynı olmalıdır.
const PAPER: Color = Color("f4f6f1")
## Cawdom açılış zemini (eski boot splash rengi).
const CAWDOM_BG: Color = Color("2b1a55")

## Boot splash görüntüsünün tuvali ve logonun o tuvaldeki genişliği (piksel).
## Motor görüntüyü oranını koruyarak pencereye sığdırır; aynısı burada yapılır.
const SPLASH_SIZE: Vector2 = Vector2(1600, 900)
const SPLASH_LOGO_WIDTH: float = 880.0
## Logonun kendi ölçüsü ve katmanların o ölçüdeki yerleri (x, y, en, boy).
const LOGO_SIZE: Vector2 = Vector2(1222.5, 340.5)
const BADGE_RECT: Rect2 = Rect2(18, 16, 278, 278)
const MONSTER_RECT: Rect2 = Rect2(21, 76, 287, 246)
const WORDMARK_RECT: Rect2 = Rect2(332, 40, 871, 228)

# Zaman çizelgesi (saniye).
const HOP_AT: float = 0.25
const STUDIO_END: float = 1.9
const CAWDOM_IN: float = 0.35
const CAWDOM_HOLD: float = 0.85
const REVEAL: float = 0.4
## Bu süreden önce dokunuş açılışı kısaltmaz (yanlışlıkla atlamayı önler).
const SKIP_AFTER: float = 0.4

const DIR: String = "res://assets/brand/guudlab/"
const SHINE_SHADER: String = """
shader_type canvas_item;
uniform float progress = -1.0;
void fragment() {
	// COLOR dokuyla ve düğümün rengiyle çarpılmış gelir; ekran solarken yazı da solar.
	vec4 c = COLOR;
	float band = 1.0 - smoothstep(0.0, 0.09, abs(UV.x + UV.y * 0.25 - progress));
	c.rgb = mix(c.rgb, vec3(1.0), band * 0.55);
	COLOR = c;
}
"""

var _bg: ColorRect
var _logo: Control
var _monster: TextureRect
var _wordmark: TextureRect
var _cawdom_stage: Control
var _cawdom: TextureRect
var _tween: Tween
var _elapsed: float = 0.0
var _leaving: bool = false
## Açılış ısınması (BootWarmup) sürerken logo motorun açılış görüntüsündeki
## gibi durur; animasyon ısınma bitince başlar. GameUi atar.
var warmup: BootWarmup = null
var _playing: bool = false


## Açılış gösterilsin mi? Yalnızca oyuncunun gördüğü olağan açılışta (menü):
## sunucuda, ekransız süreçte ve doğrudan oyuna giren test açılışlarında yok.
static func wanted(mode: String, headless: bool) -> bool:
	return not skip and not headless and mode == LaunchArgs.MODE_MENU


## Logonun, verilen ekran boyutunda kapladığı dikdörtgen (boot splash ile aynı).
static func logo_rect(screen: Vector2) -> Rect2:
	var fit := minf(screen.x / SPLASH_SIZE.x, screen.y / SPLASH_SIZE.y)
	var width := SPLASH_LOGO_WIDTH * fit
	var logo_size := Vector2(width, width * LOGO_SIZE.y / LOGO_SIZE.x)
	return Rect2((screen - logo_size) * 0.5, logo_size)


## Açılışın toplam süresi (saniye).
static func total_seconds() -> float:
	return STUDIO_END + CAWDOM_IN + CAWDOM_HOLD + REVEAL


func _ready() -> void:
	name = "StudioIntro"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Açılış sürerken alttaki lobiye dokunulmasın.
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Her şeyin üstünde çizilir: lobi rozetleri (z_index 5), Sezon Yolu eli (4),
	# pencereler (UiModal.Z_INDEX) ve sandık açılışı (20), ödül uçuşları (50) açılışın üstüne taşmasın.
	z_index = 100

	_bg = ColorRect.new()
	_bg.color = PAPER
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	_logo = Control.new()
	_logo.size = LOGO_SIZE
	_logo.pivot_offset = LOGO_SIZE * 0.5
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo)
	_layer("guudlab_badge", BADGE_RECT)
	_monster = _layer("guudlab_monster", MONSTER_RECT)
	# Zıplarken ayaklarından ezilip uzasın.
	_monster.pivot_offset = Vector2(MONSTER_RECT.size.x * 0.5, MONSTER_RECT.size.y)
	_wordmark = _layer("guudlab_wordmark", WORDMARK_RECT)
	var material := ShaderMaterial.new()
	material.shader = ShaderBank.of(SHINE_SHADER)
	_wordmark.material = material

	# Cawdom sahnesi stüdyo sahnesinin üstünde belirir (zemin ve logo birlikte).
	_cawdom_stage = Control.new()
	_cawdom_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cawdom_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cawdom_stage.modulate.a = 0.0
	add_child(_cawdom_stage)
	var purple := ColorRect.new()
	purple.color = CAWDOM_BG
	purple.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	purple.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cawdom_stage.add_child(purple)
	_cawdom = TextureRect.new()
	_cawdom.texture = load("res://assets/brand/cawdom_splash.png") as Texture2D
	_cawdom.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cawdom.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cawdom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cawdom_stage.add_child(_cawdom)

	resized.connect(_layout)
	_layout()
	if warmup != null and is_instance_valid(warmup) and not warmup.is_done():
		await warmup.finished
	_playing = true
	_play()


func _process(delta: float) -> void:
	if _playing:
		_elapsed += delta


func _gui_input(event: InputEvent) -> void:
	var pressed := (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed) \
			or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed)
	if pressed and _elapsed >= SKIP_AFTER:
		_leave()


## Açılış sürüyor mu? (Lobi müziği bitene kadar bekler.)
func is_playing() -> bool:
	return not _leaving


func _layer(file: String, rect: Rect2) -> TextureRect:
	var layer := TextureRect.new()
	layer.texture = load(DIR + file + ".png") as Texture2D
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.stretch_mode = TextureRect.STRETCH_SCALE
	layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	layer.position = rect.position
	layer.size = rect.size
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.add_child(layer)
	return layer


func _layout() -> void:
	var rect := logo_rect(size)
	# Logo kendi ölçüsünde kurulur, ortasından ölçeklenerek yerine oturur.
	_logo.position = rect.get_center() - LOGO_SIZE * 0.5
	_logo.scale = Vector2.ONE * (rect.size.x / LOGO_SIZE.x)
	# Cawdom logosu da motorun eski açılış görüntüsündeki gibi ekrana sığar.
	var side := minf(size.x, size.y)
	_cawdom.size = Vector2(side, side)
	_cawdom.position = (size - _cawdom.size) * 0.5
	_cawdom.pivot_offset = _cawdom.size * 0.5


func _play() -> void:
	var rest := MONSTER_RECT.position.y
	_tween = create_tween()
	_tween.tween_interval(HOP_AT)
	_tween.tween_callback(Sfx.play.bind(&"studio_sting"))
	# Yaratık: çömel, zıpla, kon, toparlan.
	_tween.tween_property(_monster, "scale", Vector2(1.08, 0.88), 0.12) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_monster, "scale", Vector2(0.94, 1.1), 0.1)
	_tween.parallel().tween_property(_monster, "position:y", rest - 46.0, 0.2) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_monster, "position:y", rest, 0.17) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(_monster, "scale", Vector2.ONE, 0.17)
	_tween.tween_property(_monster, "scale", Vector2(1.1, 0.9), 0.07)
	_tween.tween_property(_monster, "scale", Vector2.ONE, 0.32) \
			.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	# Yazının üstünden parıltı (konuşla birlikte başlar).
	_tween.parallel().tween_method(_set_shine, -0.2, 1.4, 0.6)
	_tween.tween_interval(maxf(STUDIO_END - HOP_AT - 1.25, 0.0))
	# Cawdom sahnesi stüdyo logosunun üstünde belirir; logo hafifçe büyüyerek oturur.
	_cawdom.scale = Vector2.ONE * 0.92
	_tween.tween_property(_cawdom_stage, "modulate:a", 1.0, CAWDOM_IN)
	_tween.parallel().tween_property(_cawdom, "scale", Vector2.ONE, CAWDOM_IN + 0.15) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Alttaki stüdyo sahnesi artık görünmez; ekran açılırken araya girmesin.
	_tween.tween_callback(func() -> void:
		_bg.visible = false
		_logo.visible = false)
	_tween.tween_interval(CAWDOM_HOLD - 0.15)
	_tween.tween_callback(_leave)


func _set_shine(value: float) -> void:
	(_wordmark.material as ShaderMaterial).set_shader_parameter(&"progress", value)


## Ekranı açıp lobiyi gösterir; bir kez çalışır.
func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	if _tween != null:
		_tween.kill()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var out := create_tween()
	out.tween_property(self, "modulate:a", 0.0, REVEAL)
	out.tween_callback(func() -> void:
		finished.emit()
		queue_free())
