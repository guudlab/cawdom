class_name ShinyButton
extends BaseButton
## Parlak, kabartmalı ana eylem düğmesi ("AVA ÇIK" gibi): yukarıdan aşağı renk
## geçişi, koyu çerçeve ve altında sert gölge. Basılınca gölgesine doğru çöker.

const SHADER: String = """
shader_type canvas_item;
uniform vec2 rect_size = vec2(100.0, 50.0);
uniform float radius = 30.0;
uniform float border = 4.0;
uniform float drop = 9.0;
uniform float pressed = 0.0;
uniform vec4 top_color : source_color = vec4(1.0, 0.78, 0.35, 1.0);
uniform vec4 mid_color : source_color = vec4(0.95, 0.68, 0.2, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.85, 0.56, 0.11, 1.0);
uniform vec4 edge_color : source_color = vec4(0.07, 0.09, 0.16, 1.0);

float rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = UV * rect_size;
	float sink = pressed * drop;
	vec2 body = vec2(rect_size.x, rect_size.y - drop);
	float r = min(radius, body.y * 0.5);
	float d_shadow = rounded_box(p - vec2(body.x * 0.5, body.y * 0.5 + drop), body * 0.5, r);
	float d_body = rounded_box(p - vec2(body.x * 0.5, body.y * 0.5 + sink), body * 0.5, r);
	float t = clamp((p.y - sink - border) / (body.y - 2.0 * border), 0.0, 1.0);
	vec3 fill = t < 0.55 ? mix(top_color.rgb, mid_color.rgb, t / 0.55)
		: mix(mid_color.rgb, bottom_color.rgb, (t - 0.55) / 0.45);
	// Üst kenarın hemen altında ince bir parlama.
	float gloss = (1.0 - smoothstep(0.0, 5.0, -(d_body + border))) * (1.0 - smoothstep(0.0, 0.5, t));
	fill = mix(fill, vec3(1.0), 0.42 * gloss);
	float a_shadow = 1.0 - smoothstep(-0.75, 0.75, d_shadow);
	float a_body = 1.0 - smoothstep(-0.75, 0.75, d_body);
	float a_fill = 1.0 - smoothstep(-0.75, 0.75, d_body + border);
	vec4 color = vec4(edge_color.rgb, max(a_shadow, a_body));
	color.rgb = mix(color.rgb, fill, a_fill);
	COLOR = color;
}
"""

const DROP: float = 9.0

static var _shader: Shader

var title: String = "":
	set(value):
		title = value
		if _title != null:
			_title.text = value

var subtitle: String = "":
	set(value):
		subtitle = value
		if _subtitle != null:
			_subtitle.text = value
			_subtitle.visible = value != ""

var _material: ShaderMaterial
var _back: ColorRect
var _content: VBoxContainer
var _title: Label
var _subtitle: Label


func _init(text: String = "", sub: String = "", title_size: int = 46, radius: float = 33.0) -> void:
	focus_mode = Control.FOCUS_NONE
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	_material = ShaderMaterial.new()
	_material.shader = _shader
	_material.set_shader_parameter(&"radius", radius)
	_material.set_shader_parameter(&"drop", DROP)
	_back = ColorRect.new()
	_back.material = _material
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_back)

	_content = Ui.vbox(-8)
	_content.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_content)
	_title = Ui.text(text, title_size, Ui.NIGHT, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(_title)
	_subtitle = Ui.text(sub, Ui.TEXT_MIN, Ui.NIGHT)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(_subtitle)
	title = text
	subtitle = sub
	resized.connect(_layout)
	button_down.connect(_layout)
	button_up.connect(_layout)
	# Zaten gölgesine doğru çöktüğü için ölçeği az oynar.
	PressFeel.attach(self, &"ui_confirm", 0.97)
	_layout()


func _layout() -> void:
	var sink := DROP if button_pressed or is_pressed() else 0.0
	_material.set_shader_parameter(&"rect_size", size)
	_material.set_shader_parameter(&"pressed", 1.0 if sink > 0.0 else 0.0)
	_content.position = Vector2(0.0, sink)
	_content.size = Vector2(size.x, size.y - DROP)
	modulate = Color(1, 1, 1, 0.55) if disabled else Color.WHITE
