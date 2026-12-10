class_name ModeCurtain
extends Control
## İlk açılışta giriş ekranından oyuna geçiş perdesi (Kaan 2026-12-10: Eğitim
## Avı'ndan önce lobi görünmesin, doğrudan oyuna geçilsin ama güzel geçilsin).
##
## Giriş ekranının üstünde hızla belirir, oda kurulup sahne ısınırken modun
## adını, kısa ipucunu ve yükleniyor halkasını gösterir; oyun hazır olunca
## (GameUi.reveal çağırır) yumuşakça açılır ve kendini siler. Lobi arada hiç
## görünmez.

## Perde en az bu kadar görünür (çok hızlı yanıp sönmesin).
const MIN_SECONDS: float = 0.7
const FADE_IN: float = 0.22
const FADE_OUT: float = 0.4
const HERO: String = "hero_knight_full"
const BACKDROP_SHADER: String = """
shader_type canvas_item;
uniform vec4 top : source_color = vec4(0.18, 0.11, 0.34, 1.0);
uniform vec4 bottom : source_color = vec4(0.08, 0.05, 0.16, 1.0);
uniform vec4 glow : source_color = vec4(0.98, 0.72, 0.25, 1.0);
void fragment() {
	vec3 color = mix(top.rgb, bottom.rgb, UV.y);
	// Kahramanın arkasında sıcak, yumuşak bir ışık; kenarlar koyulaşır.
	float halo = 1.0 - smoothstep(0.0, 0.55, length((UV - vec2(0.5, 0.52)) * vec2(1.0, 1.5)));
	color += glow.rgb * halo * 0.16;
	float edge = smoothstep(0.35, 1.0, length((UV - vec2(0.5)) * vec2(1.1, 1.4)));
	color *= 1.0 - edge * 0.45;
	COLOR = vec4(color, 1.0);
}
"""

var _title_text: String
var _subtitle_text: String
var _tip_text: String
var _age: float = 0.0
var _revealing: bool = false
var _content: Control
var _hero: TextureRect
var _ring: ButtonLoader


## `instant`: hiç solmadan hemen tam görünür (altta lobi varken).
func _init(title: String, subtitle: String, tip: String, instant: bool = false) -> void:
	name = "ModeCurtain"
	_title_text = title
	_subtitle_text = subtitle
	_tip_text = tip
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 60
	modulate.a = 1.0 if instant or LocalProfile.reduce_effects else 0.0


## Oyun hazır mı diye GameUi sorar: perde yeterince göründüyse açılabilir.
func ready_to_reveal() -> bool:
	return not _revealing and _age >= MIN_SECONDS


## Perdeyi açar: içerik hafifçe büyüyüp solar, sonra perde kendini siler.
func reveal() -> void:
	if _revealing:
		return
	_revealing = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var time := 0.0 if LocalProfile.reduce_effects else FADE_OUT
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "modulate:a", 0.0, time).set_ease(Tween.EASE_IN)
	_content.pivot_offset = _content.size * 0.5
	tween.tween_property(_content, "scale", Vector2(1.08, 1.08), time).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)


func _ready() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = BACKDROP_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	backdrop.material = material
	add_child(backdrop)

	_content = Control.new()
	_content.name = "Content"
	_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)

	_hero = TextureRect.new()
	_hero.name = "Hero"
	_hero.texture = Ui.portrait(HERO)
	_hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_hero)

	var column := Ui.vbox(6)
	column.name = "Text"
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(column)
	var kicker := Ui.text(_subtitle_text.to_upper(), 22, Color(Ui.MUTED, 0.9), true)
	kicker.name = "Subtitle"
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(kicker)
	var title := Ui.text(_title_text, 76, Ui.GOLD_LIGHT, true)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.drop_shadow(title, 6)
	column.add_child(title)
	var tip := Ui.text(_tip_text, 24, Ui.CREAM, false, true)
	tip.name = "Tip"
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(tip)

	# Yükleniyor: düğmelerdeki halkanın aynısı, altında kısa yazı.
	var loading := Ui.hbox(14)
	loading.name = "Loading"
	loading.alignment = BoxContainer.ALIGNMENT_CENTER
	loading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(loading)
	var ring_box := Control.new()
	ring_box.custom_minimum_size = Vector2(46, 46 + ButtonSkin.DROP)
	ring_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring = ButtonLoader.new()
	_ring.color = Ui.GOLD_LIGHT
	ring_box.add_child(_ring)
	loading.add_child(ring_box)
	loading.add_child(Ui.text("Hazırlanıyor…", 24, Color(Ui.CREAM, 0.85), true))

	_layout()
	get_viewport().size_changed.connect(_layout)
	if modulate.a < 1.0:
		create_tween().tween_property(self, "modulate:a", 1.0, FADE_IN).set_ease(Tween.EASE_OUT)
	# Yazılar aşağıdan hafifçe yerine oturur.
	if not LocalProfile.reduce_effects:
		var start := column.position
		column.position = start + Vector2(0, 26)
		column.modulate.a = 0.0
		var tween := create_tween().set_parallel()
		tween.tween_property(column, "position", start, 0.45).set_trans(Tween.TRANS_BACK) \
				.set_ease(Tween.EASE_OUT).set_delay(0.08)
		tween.tween_property(column, "modulate:a", 1.0, 0.3).set_delay(0.08)


func _process(delta: float) -> void:
	_age += delta
	# Kahraman yavaşça nefes alır.
	if _hero != null and not LocalProfile.reduce_effects:
		_hero.pivot_offset = Vector2(_hero.size.x * 0.5, _hero.size.y)
		_hero.scale = Vector2.ONE * (1.0 + 0.012 * sin(_age * 2.4))


func _layout() -> void:
	var screen := get_viewport_rect().size
	var side := clampf(screen.y * 0.62, 260.0, 520.0)
	# Solda kahraman, sağda başlık: yatay ekranda dengeli bir kompozisyon.
	_hero.size = Vector2(side, side)
	_hero.position = Vector2(screen.x * 0.27 - side * 0.5, screen.y * 0.5 - side * 0.52)
	var column := _content.get_node("Text") as Control
	column.reset_size()
	var text_width := maxf(column.size.x, screen.x * 0.46)
	column.size = Vector2(text_width, column.size.y)
	column.position = Vector2(screen.x * 0.64 - text_width * 0.5, screen.y * 0.42 - column.size.y * 0.5)
	var loading := _content.get_node("Loading") as Control
	loading.reset_size()
	loading.position = Vector2(screen.x * 0.64 - loading.size.x * 0.5,
		screen.y - SafeArea.bottom_margin(48.0) - loading.size.y)
