class_name UiPortrait
extends Control
## Yuvarlak (ya da köşeleri yuvarlak kare) çerçeveli portre.

const MASK_SHADER: String = """
shader_type canvas_item;
// Köşe yarıçapı, kenarın oranı olarak (0.5: tam daire).
uniform float corner = 0.5;
// 1.0: gri ve soluk (yere düşmüş oyuncu).
uniform float gray = 0.0;

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	vec2 q = abs(UV - 0.5) - (0.5 - corner);
	float distance_out = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner;
	float inside = 1.0 - smoothstep(-0.012, 0.0, distance_out);
	float luma = dot(color.rgb, vec3(0.299, 0.587, 0.114));
	color.rgb = mix(color.rgb, vec3(luma), gray);
	COLOR = vec4(color.rgb, color.a * inside * mix(1.0, 0.65, gray));
}
"""

static var _shader: Shader

var _image: TextureRect
var _back: Panel
var _frame: Panel
var _material: ShaderMaterial
var _corner: float = 0.5
var _ring_width: float = 3.0


## `corner`: köşe yarıçapı, kenarın oranı olarak (0.5 daire, 0.3 yuvarlak kare).
func _init(size_px: float = 72.0, ring: Color = Ui.GOLD, corner: float = 0.5, back: Color = Ui.NAVY) -> void:
	custom_minimum_size = Vector2(size_px, size_px)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corner = corner
	_ring_width = maxf(2.0, roundf(size_px * 0.045))
	if _shader == null:
		_shader = Shader.new()
		_shader.code = MASK_SHADER

	_back = Panel.new()
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.add_theme_stylebox_override("panel", Ui.box(back, Color.TRANSPARENT, size_px * corner, 0.0))
	add_child(_back)

	_material = ShaderMaterial.new()
	_material.shader = _shader
	_material.set_shader_parameter(&"corner", corner)
	_image = TextureRect.new()
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_SCALE
	_image.set_anchors_preset(Control.PRESET_FULL_RECT)
	_image.material = _material
	add_child(_image)

	_frame = Panel.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_frame)
	set_ring(ring)


func set_texture(texture: Texture2D) -> void:
	_image.texture = texture


func set_ring(color: Color) -> void:
	var style := Ui.box(Color.TRANSPARENT, color, custom_minimum_size.x * _corner, _ring_width)
	style.draw_center = false
	_frame.add_theme_stylebox_override("panel", style)


func set_gray(gray: bool) -> void:
	_material.set_shader_parameter(&"gray", 1.0 if gray else 0.0)
