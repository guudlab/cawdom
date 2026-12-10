class_name UiPlate
extends MarginContainer
## Tam sayfa ekranların yüzeyi: dış çizgisi olmayan, alt kenarıyla kalınlık
## veren yuvarlak köşeli plaka (bkz. plate.gdshader). İçine konan çocukları
## kenar boşluğuyla yerleştirir; tek başına zemin olarak da kullanılır.
##
## Renkler [üst, alt, alt kenar] sırasıyla verilir (bkz. PageSkin).

const SHADER: Shader = preload("res://ui/theme/plate.gdshader")

var _material: ShaderMaterial = ShaderMaterial.new()


func _init(colors: Array, radius: float = 22.0, lip: float = 6.0, sheen: float = 0.16) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material.shader = SHADER
	_material.set_shader_parameter(&"radius", radius)
	_material.set_shader_parameter(&"lip", lip)
	_material.set_shader_parameter(&"sheen", sheen)
	material = _material
	set_colors(colors)
	set_padding(0.0, 0.0, 0.0, 0.0)


func set_colors(colors: Array) -> void:
	_material.set_shader_parameter(&"top_color", colors[0])
	_material.set_shader_parameter(&"bottom_color", colors[1])
	_material.set_shader_parameter(&"lip_color", colors[2])


## İçeriğin kenarlardan uzaklığı. Alt boşluğa plakanın alt kenarı kendiliğinden eklenir.
func set_padding(left: float, top: float, right: float, bottom: float) -> UiPlate:
	var lip := float(_material.get_shader_parameter(&"lip"))
	add_theme_constant_override("margin_left", roundi(left))
	add_theme_constant_override("margin_top", roundi(top))
	add_theme_constant_override("margin_right", roundi(right))
	add_theme_constant_override("margin_bottom", roundi(bottom + lip))
	return self


## Ortadan yayılan ışık (0-1).
func set_glow(amount: float) -> UiPlate:
	_material.set_shader_parameter(&"glow", amount)
	return self


## Seçili halkası (piksel; 0: yok).
func set_ring(width: float) -> UiPlate:
	_material.set_shader_parameter(&"ring", width)
	return self


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_material.set_shader_parameter(&"size", size)
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
