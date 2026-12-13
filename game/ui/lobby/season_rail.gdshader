shader_type canvas_item;
// Sezon Yolu ışık rayı: ilerlemeye kadar dolu, içinden altın ışık akar; sonrası
// koyu, yarı saydam oluk. İlerlemenin ucunda parlak bir baş durur.
// `reveal_x`: açılışta ray soldan bu noktaya kadar çizilir.

uniform vec2 rail_size = vec2(3000.0, 60.0);
uniform float progress_x = 0.0;
uniform float reveal_x = 99999.0;
// 0: akış durur (Efektleri azalt).
uniform float flow_speed = 140.0;

void fragment() {
	vec2 p = UV * rail_size;
	float d = abs(p.y - rail_size.y * 0.5);
	float groove = 1.0 - smoothstep(8.0, 10.0, d);
	float lit = 1.0 - smoothstep(-1.5, 1.5, p.x - progress_x);
	float glow = exp(-d * d / (2.0 * 14.0 * 14.0));
	float flow = smoothstep(0.6, 1.0, fract((p.x - TIME * flow_speed) / 80.0)) * (1.0 - smoothstep(3.0, 7.0, d));
	flow *= step(0.5, flow_speed);
	vec3 dark = vec3(0.18, 0.05, 0.16);
	vec3 gold = mix(vec3(1.0, 0.72, 0.25), vec3(1.0, 0.95, 0.7), 1.0 - smoothstep(0.0, 7.0, d));
	vec3 col = mix(dark, gold + flow * 0.4, lit);
	float a = mix(groove * 0.4, clamp(groove + glow * 0.5, 0.0, 1.0), lit);
	float head = exp(-pow(p.x - progress_x, 2.0) / 300.0) * glow * 1.4;
	col += vec3(1.0, 0.95, 0.8) * head;
	a = clamp(a + head, 0.0, 1.0);
	a *= 1.0 - smoothstep(-40.0, 0.0, p.x - reveal_x);
	COLOR = vec4(col, a);
}
