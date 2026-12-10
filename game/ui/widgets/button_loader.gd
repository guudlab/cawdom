class_name ButtonLoader
extends Control
## Düğmenin içinde dönen yükleniyor halkası (Kaan 2026-12-10: başlangıç
## ekranında düğmeye basılınca beklerken düğmenin içinde yükleme görünsün).
##
## `ButtonLoader.start(button)` yazıyı gizler, düğmenin boyunu korur, yerine
## dönen bir halka koyar ve dokunuşu kapatır; düğmenin rengi solmaz (basılan
## düğme "çalışıyor" görünür, devre dışı gibi değil). `stop(button)` geri alır.

const NODE_NAME: String = "ButtonLoader"
## Halkanın dönüş hızı (tur/saniye) ve yayın açısı.
const TURNS_PER_SECOND: float = 1.15
const ARC: float = TAU * 0.28

var color: Color = Color.WHITE
var _angle: float = 0.0
var _time: float = 0.0


## Düğmeyi yükleniyor durumuna geçirir (zaten öyleyse bir şey yapmaz).
static func start(button: Button) -> void:
	if button == null or is_loading(button):
		return
	button.set_meta(&"loader_text", button.text)
	button.set_meta(&"loader_icon", button.icon)
	button.set_meta(&"loader_min", button.custom_minimum_size)
	button.set_meta(&"loader_filter", button.mouse_filter)
	# Yazı gidince düğme küçülmesin.
	button.custom_minimum_size = button.custom_minimum_size.max(button.size)
	button.text = ""
	button.icon = null
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var loader := ButtonLoader.new()
	loader.name = NODE_NAME
	loader.color = button.get_theme_color(&"font_color")
	button.add_child(loader)


## Düğmeyi eski haline döndürür.
static func stop(button: Button) -> void:
	if button == null or not is_loading(button):
		return
	var loader := button.get_node(NODE_NAME)
	button.remove_child(loader)
	loader.queue_free()
	button.text = str(button.get_meta(&"loader_text", button.text))
	button.icon = button.get_meta(&"loader_icon", null)
	button.custom_minimum_size = button.get_meta(&"loader_min", Vector2.ZERO)
	button.mouse_filter = int(button.get_meta(&"loader_filter", Control.MOUSE_FILTER_STOP))


static func is_loading(button: Button) -> bool:
	return button != null and button.has_node(NODE_NAME)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_time += delta
	_angle = fposmod(_angle + TAU * TURNS_PER_SECOND * delta, TAU)
	queue_redraw()


func _draw() -> void:
	# Düğmenin yüzü alttaki kabartma kadar yukarıdadır; halka yüzün ortasında.
	var face := Rect2(Vector2.ZERO, size - Vector2(0.0, ButtonSkin.DROP))
	var center := face.get_center()
	var radius := clampf(face.size.y * 0.24, 9.0, 22.0)
	var width := maxf(radius * 0.3, 3.5)
	# Yay nefes alır gibi uzayıp kısalır; altında soluk bir iz halkası.
	var sweep := ARC * (1.0 + 0.55 * sin(_time * 3.2))
	draw_arc(center + Vector2(0, 2), radius, 0.0, TAU, 48, Color(0, 0, 0, 0.18), width, true)
	draw_arc(center, radius, 0.0, TAU, 48, Color(color, 0.28), width, true)
	draw_arc(center, radius, _angle, _angle + sweep, 32, color, width, true)
