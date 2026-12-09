shader_type canvas_item;
render_mode blend_add;
// Ödül kartının üstünden sol alttan sağ üste geçen ışık yansıması (parıltı).
// Kartın üstüne binen saydam bir dikdörtgene uygulanır; yalnızca yuvarlak köşeli
// kartın içinde parlar. `progress` 0'da bant sol alt köşenin dışında, 1'de sağ
// üst köşenin dışındadır; RewardFx.sweep tween'i oynatır.

uniform vec2 card_size = vec2(180.0, 228.0);
uniform float radius = 20.0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float width : hint_range(0.01, 0.5) = 0.14;
uniform float strength : hint_range(0.0, 2.0) = 0.85;

float rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 px = UV * card_size;
	float d = rounded_box(px - card_size * 0.5, card_size * 0.5 - vec2(6.0), radius - 6.0);
	float inside = 1.0 - smoothstep(-0.8, 0.8, d);
	float diagonal = (UV.x * card_size.x / card_size.y + (1.0 - UV.y)) / (1.0 + card_size.x / card_size.y);
	float center = mix(-width, 1.0 + width, progress);
	float band = 1.0 - smoothstep(0.0, width, abs(diagonal - center));
	float core = 1.0 - smoothstep(0.0, width * 0.3, abs(diagonal - center));
	float light = (band * 0.5 + core * 0.5) * strength * inside;
	COLOR = vec4(vec3(1.0, 0.97, 0.88) * light, light);
}
