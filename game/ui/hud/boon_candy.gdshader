shader_type canvas_item;
// Savaş Lütfu kartı, "Şeker Tezgâhı" görünüşü (Kaan'ın seçimi 2026-12-13):
// kalın beyaz kenarlı yuvarlak şeker kart, içinde ailenin renginde gökkuşağı
// sahne (dönen ışık huzmeleri, ortada parıltı), altında yumuşak gölge.
// Destansı kartın beyaz kenarında yavaşça dönen gökkuşağı şerit gezer.
//
// Ölçüler tuval pikselidir; çizim alanı kartın her yanında `pad` kadar büyüktür.

uniform vec2 rect_size = vec2(274.0, 364.0);
uniform float pad = 12.0;
uniform float radius = 30.0;
// Sahnenin kenardan içeri boşluğu ve yüksekliği.
uniform float inset = 10.0;
uniform float art_height = 176.0;
uniform float art_radius = 22.0;
uniform vec4 art_top : source_color = vec4(1.0, 0.63, 0.29, 1.0);
uniform vec4 art_bottom : source_color = vec4(0.88, 0.25, 0.12, 1.0);
uniform vec4 face_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 shadow_color : source_color = vec4(0.23, 0.08, 0.35, 1.0);
// 1: destansı (kenarda gökkuşağı).
uniform float epic = 0.0;
// 0..1: açılışta beyaz parlama.
uniform float flash = 0.0;
uniform float pressed = 0.0;
uniform float sink = 5.0;
// 0..1: huzmelerin dönmesi (Efektleri azalt açıksa 0).
uniform float motion = 1.0;

float rbox(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

vec3 hue(float h) {
	return clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
}

void fragment() {
	vec2 px = UV * rect_size - vec2(pad);
	vec2 card = rect_size - vec2(pad * 2.0);
	float down = pressed * sink;
	vec2 c = card * 0.5 + vec2(0.0, down);

	// Gölge (basılınca küçülür).
	float d_shadow = rbox(px - card * 0.5 - vec2(0.0, 9.0 - down * 0.6), card * 0.5, radius);
	float shadow = (1.0 - smoothstep(-6.0, 10.0, d_shadow)) * 0.32;

	float d = rbox(px - c, card * 0.5, radius);
	float inside = 1.0 - smoothstep(-0.8, 0.8, d);
	vec2 local = px - vec2(0.0, down);

	vec3 color = face_color.rgb;
	// Kartın altına doğru çok hafif krem gölge.
	color = mix(color, color * vec3(0.96, 0.94, 0.99), smoothstep(card.y * 0.55, card.y, local.y));

	// Destansı: beyaz kenarda dönen gökkuşağı şerit.
	if (epic > 0.5) {
		vec2 to_c = local - card * 0.5;
		float ang = atan(to_c.y, to_c.x) / 6.2832 + TIME * 0.12 * motion;
		float edge = smoothstep(-inset + 1.0, -inset + 4.0, d) * (1.0 - smoothstep(-1.5, -0.2, d));
		color = mix(color, mix(hue(fract(ang)), vec3(1.0), 0.25), edge * 0.9);
	}

	// Sahne.
	vec2 art_half = vec2(card.x * 0.5 - inset, art_height * 0.5);
	vec2 art_c = vec2(card.x * 0.5, inset + art_height * 0.5);
	float d_art = rbox(local - art_c, art_half, art_radius);
	float art = 1.0 - smoothstep(-0.8, 0.8, d_art);
	float v = clamp((local.y - inset) / art_height, 0.0, 1.0);
	vec3 scene = mix(art_top.rgb, art_bottom.rgb, v);
	vec2 sun = vec2(card.x * 0.5, inset + art_height * 0.52);
	vec2 to = local - sun;
	float angle = atan(to.y, to.x);
	float rays = smoothstep(0.4, 0.6, 0.5 + 0.5 * sin(angle * 10.0 + TIME * 0.7 * motion));
	float fall = 1.0 - smoothstep(0.0, card.x * 0.8, length(to));
	scene = mix(scene, vec3(1.0), rays * fall * 0.18);
	float glow = 1.0 - smoothstep(0.0, art_height * 0.5, length(to));
	scene = mix(scene, vec3(1.0), glow * glow * 0.45);
	// Sahnenin üst kenarında ince parlak çizgi.
	scene = mix(scene, vec3(1.0), (1.0 - smoothstep(0.0, 3.0, local.y - inset)) * 0.35);
	color = mix(color, scene, art);
	color = mix(color, vec3(1.0), flash);

	vec4 base = vec4(color, inside);
	vec4 shade = vec4(shadow_color.rgb, shadow);
	COLOR = mix(shade, base, inside);
}
