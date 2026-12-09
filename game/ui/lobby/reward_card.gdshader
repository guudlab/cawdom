shader_type canvas_item;
// Sezon Yolu ödül kartının yüzü: yuvarlak köşeli degrade dolgu, parlak iç çerçeve,
// ikonun arkasında yumuşak ışık ve kartın üstünden ara ara geçen bir parıltı.

uniform vec2 card_size = vec2(160.0, 220.0);
uniform float radius = 13.0;
uniform vec4 fill_top : source_color = vec4(0.55, 0.47, 1.0, 1.0);
uniform vec4 fill_bottom : source_color = vec4(0.40, 0.31, 0.88, 1.0);
uniform vec4 rim : source_color = vec4(0.80, 0.76, 1.0, 1.0);
uniform float rim_width = 5.0;
uniform vec2 glow_center = vec2(0.5, 0.4);
uniform float glow_radius = 0.36;
uniform float glow_strength = 0.55;
uniform float shine_phase = 0.0;
uniform float shine_period = 4.0;
// 0: parıltı ve iç koyu hat yok (konturlu olmayan sade kart).
uniform float detail = 1.0;

float rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 px = UV * card_size;
	float d = rounded_box(px - card_size * 0.5, card_size * 0.5, radius);
	float inside = 1.0 - smoothstep(-0.8, 0.8, d);

	vec3 color = mix(fill_top.rgb, fill_bottom.rgb, smoothstep(0.0, 1.0, UV.y));

	// İkon arkasındaki ışık.
	vec2 g = (UV - glow_center) * vec2(card_size.x / card_size.y, 1.0);
	float glow = 1.0 - smoothstep(0.0, glow_radius, length(g));
	color = mix(color, vec3(1.0), glow * glow * glow_strength);

	// Parlak iç çerçeve: üstü daha açık, içe doğru ince bir koyu hat.
	float rim_mask = smoothstep(-rim_width - 0.8, -rim_width + 0.8, d);
	vec3 rim_color = mix(rim.rgb, vec3(1.0), 0.45 * (1.0 - UV.y));
	color = mix(color, rim_color, rim_mask);
	float inner_line = smoothstep(-rim_width - 2.6, -rim_width - 1.2, d) * (1.0 - rim_mask);
	color = mix(color, color * 0.82, inner_line * 0.6 * detail);

	// Çapraz parıltı bandı: her shine_period saniyede bir soldan sağa geçer.
	float t = fract((TIME + shine_phase) / shine_period);
	float sweep = mix(-0.6, 1.9, t);
	float band = UV.x + UV.y * 0.45 - sweep;
	float shine = (1.0 - smoothstep(0.0, 0.09, abs(band))) * 0.35;
	shine += (1.0 - smoothstep(0.0, 0.025, abs(band - 0.14))) * 0.25;
	color = mix(color, vec3(1.0), shine * detail);

	COLOR = vec4(color, inside);
}
