shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;
// Kahramanın çevresinde koyu çizgi (ters kabuk). Kalınlık metre cinsinden.
uniform vec3 line_color : source_color = vec3(0.12, 0.08, 0.1);
uniform float width = 0.035;

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = line_color;
}
