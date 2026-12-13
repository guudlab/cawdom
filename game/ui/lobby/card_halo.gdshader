shader_type canvas_item;
// Ödül kartının yumuşak gölgesi ya da ışığı: kartla aynı yuvarlak köşeli
// biçim, kenardan dışa doğru yumuşakça söner (sert bant yok).
// Dikdörtgen kartın her yanından `margin` kadar büyüktür.
uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.0, 0.5);
uniform vec2 rect_size = vec2(300.0, 360.0);
uniform vec2 card_size = vec2(200.0, 260.0);
uniform float radius = 26.0;
uniform float blur = 18.0;
// Kartın kenarından içeri (eksi) ya da dışarı (artı) kayma.
uniform float grow = 0.0;
uniform vec2 offset = vec2(0.0);

float rounded(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 px = UV * rect_size - rect_size * 0.5 - offset;
	float d = rounded(px, card_size * 0.5 + grow, radius + grow);
	float a = 1.0 - smoothstep(-blur * 0.5, blur, d);
	COLOR = vec4(tint.rgb, tint.a * a * a * COLOR.a);
}
