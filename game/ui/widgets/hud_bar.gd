class_name HudBar
extends ColorRect
## HUD'daki can çubuğu ("Şeker" stili, bkz. `bar_skin.gdshader`).
##
## Can düşünce kaybedilen kısım bir an açık renkli iz olarak kalır, sonra
## erir; böylece oyuncu ne kadar hasar aldığını görür. `health_colors` açıksa
## renk canın durumunu söyler: yeşil, yarının altında sarı, dörtte birin
## altında kırmızı.

const SHADER: Shader = preload("res://ui/theme/bar_skin.gdshader")
## İzin erimeye başlamadan önce beklediği süre (saniye).
const TRAIL_HOLD: float = 0.45
## İzin erime hızı (çubuk boyu / saniye).
const TRAIL_SPEED: float = 0.9
const FLASH_TIME: float = 0.18
## Hasar izinin rengi: kaybedilen can açık kırmızı görünür, boş oluktan ayrılır.
const TRAIL_COLOR: Color = Color("ff9d8c")
## Can rengi eşikleri (oran).
const WARN_BELOW: float = 0.5
const DANGER_BELOW: float = 0.25

## Doluluk oranı (0-1).
var ratio: float = 1.0:
	set(value):
		value = clampf(value, 0.0, 1.0)
		if is_equal_approx(value, ratio):
			return
		if value < ratio:
			_hold = TRAIL_HOLD
			_flash = 1.0
		ratio = value
		trail = maxf(trail, ratio)
		_refresh()

## Hasar izinin ucu (0-1); ratio'dan küçük olamaz.
var trail: float = 1.0

## Açıkken dolgu rengi cana göre değişir; kapalıyken `set_colors` geçerlidir.
var health_colors: bool = true:
	set(value):
		health_colors = value
		_refresh()

## Çubuğun ortasındaki yazı (boşsa gizli).
var label: Label

var _material: ShaderMaterial = ShaderMaterial.new()
var _hold: float = 0.0
var _flash: float = 0.0
var _top: Color = Color.WHITE
var _bottom: Color = Color.WHITE


## `notches`: çubuğu bölen parça sayısı (1: çentik yok). `text_size` 0 ise yazı yok.
func _init(width: float = 200.0, height: float = 24.0, notches: int = 1, text_size: int = 0) -> void:
	custom_minimum_size = Vector2(width, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE
	_material.shader = SHADER
	_material.set_shader_parameter(&"outline", outline_width())
	_material.set_shader_parameter(&"drop", drop_height())
	_material.set_shader_parameter(&"notches", float(maxi(notches, 1)))
	_material.set_shader_parameter(&"edge_color", ButtonSkin.EDGE)
	_material.set_shader_parameter(&"trail_color", TRAIL_COLOR)
	material = _material
	if text_size > 0:
		label = Ui.text("", text_size, Color.WHITE, true)
		Ui.outline(label, 6, ButtonSkin.EDGE)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.set_anchors_preset(Control.PRESET_FULL_RECT)
		label.offset_bottom = -drop_height()
		# Yazı tipinin alt boşluğu yüzünden yazı biraz aşağıda durur; ortalamak için.
		label.offset_top = -2.0
		add_child(label)
	resized.connect(_on_resized)
	_refresh()


func outline_width() -> float:
	return 3.0 if custom_minimum_size.y >= 18.0 else 2.0


func drop_height() -> float:
	return 3.0 if custom_minimum_size.y >= 18.0 else 2.0


## Can rengini kapatıp sabit bir renk geçişi verir (ör. boss çubuğu).
func set_colors(top: Color, bottom: Color) -> void:
	health_colors = false
	_top = top
	_bottom = bottom
	_refresh()


func set_text(content: String) -> void:
	if label != null:
		label.text = content


## Cana göre dolgunun üst ve alt rengi.
static func health_fill(value: float) -> Array[Color]:
	var role := ButtonSkin.Role.POSITIVE
	if value < DANGER_BELOW:
		role = ButtonSkin.Role.DANGER
	elif value < WARN_BELOW:
		role = ButtonSkin.Role.PRIMARY
	return [ButtonSkin.color(role, "top"), ButtonSkin.color(role, "bottom")]


func _process(delta: float) -> void:
	var changed := false
	if _flash > 0.0:
		_flash = maxf(_flash - delta / FLASH_TIME, 0.0)
		changed = true
	if trail > ratio:
		if _hold > 0.0:
			_hold -= delta
		else:
			trail = maxf(trail - TRAIL_SPEED * delta, ratio)
		changed = true
	if changed:
		_push_motion()


func _on_resized() -> void:
	_material.set_shader_parameter(&"rect_size", size)


func _refresh() -> void:
	var top := _top
	var bottom := _bottom
	if health_colors:
		var pair := health_fill(ratio)
		top = pair[0]
		bottom = pair[1]
	_material.set_shader_parameter(&"fill_top", top)
	_material.set_shader_parameter(&"fill_bottom", bottom)
	_material.set_shader_parameter(&"ratio", ratio)
	_push_motion()


func _push_motion() -> void:
	_material.set_shader_parameter(&"trail", trail)
	_material.set_shader_parameter(&"flash", _flash)
