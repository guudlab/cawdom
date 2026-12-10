shader_type canvas_item;
// Tam sayfa ekranların "plaka"sı: dış çizgisi olmayan, alt kenarı kalınlık
// veren yuvarlak köşeli yüzey (kart, eşya karosu, panel). Boyutu UiPlate verir.
uniform vec4 top_color : source_color = vec4(1.0);
uniform vec4 bottom_color : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform vec4 lip_color : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform vec2 size = vec2(100.0, 100.0);
uniform float radius = 18.0;
// Alt kenarın yüksekliği (0: düz yüzey).
uniform float lip = 6.0;
// Üst yarıdaki yumuşak parlaklık.
uniform float sheen = 0.18;
// Ortadan yayılan ışık (nadir eşya).
uniform float glow = 0.0;
// Seçili: beyaz iç halkanın kalınlığı (0: yok).
uniform float ring = 0.0;

float rounded(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 px = UV * size;
	vec2 c = size * 0.5;
	float r = min(radius, min(size.x, size.y - lip) * 0.5);
	float d_all = rounded(px - c, size * 0.5, r);
	vec2 face = vec2(size.x, size.y - lip);
	vec2 fc = vec2(c.x, face.y * 0.5);
	float d_face = rounded(px - fc, face * 0.5, r);
	float a_all = 1.0 - smoothstep(-0.75, 0.75, d_all);
	float a_face = 1.0 - smoothstep(-0.75, 0.75, d_face);
	float t = clamp(px.y / face.y, 0.0, 1.0);
	vec3 col = mix(top_color.rgb, bottom_color.rgb, t);
	float dist = length((px - fc) / face);
	col = mix(col, vec3(1.0), glow * (1.0 - smoothstep(0.0, 0.55, dist)));
	// Üstte yumuşak parlaklık, kenardan biraz içeride.
	float d_in = rounded(px - fc, face * 0.5 - 3.0, max(r - 3.0, 0.0));
	float inside = 1.0 - smoothstep(-1.0, 1.0, d_in);
	float band = (1.0 - smoothstep(0.0, face.y * 0.55, px.y)) * inside;
	col += sheen * band;
	// Üst kenarda ince ışık çizgisi (kalınlık hissi).
	float rim = smoothstep(-3.5, -1.5, d_face) * (1.0 - smoothstep(0.0, face.y * 0.35, px.y));
	col += 0.22 * rim * step(0.001, sheen);
	if (ring > 0.0) {
		col = mix(col, vec3(1.0), smoothstep(-ring - 1.0, -ring, d_face));
	}
	col = mix(lip_color.rgb, col, a_face);
	COLOR = vec4(col, a_all * top_color.a);
}
