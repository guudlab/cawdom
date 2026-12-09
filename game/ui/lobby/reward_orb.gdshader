shader_type canvas_item;
// Sezon Yolu ödül küresi: ışıklı küre gölgelemesi, mürekkep çizgi, üstte
// parlama. ColorRect üstüne uygulanır (kare olmalı).

uniform vec4 fill : source_color = vec4(1.0, 0.8, 0.2, 1.0);
uniform vec4 ink : source_color = vec4(0.17, 0.11, 0.27, 1.0);
uniform float side = 120.0;
uniform float outline_px = 5.0;
uniform float dim = 0.0;
// 1: sade disk (parlama ve küre gölgesi yok, üstten alta yumuşak geçiş).
uniform float flat_look = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float px = 2.0 / side;
	float alpha = 1.0 - smoothstep(1.0 - px, 1.0, r);
	float inner = 1.0 - outline_px * 2.0 / side;
	if (r > inner) {
		COLOR = vec4(ink.rgb, ink.a * alpha);
	} else {
		float q = r / inner;
		vec3 n = vec3(p / inner, sqrt(max(1.0 - q * q, 0.0)));
		vec3 l = normalize(vec3(-0.45, -0.75, 0.75));
		float diffuse = 0.62 + 0.42 * dot(n, l);
		vec3 col = fill.rgb * diffuse;
		// Alt kenarda koyu, üst kenarda açık halka.
		col = mix(col, fill.rgb * 0.6, smoothstep(0.75, 1.0, q) * smoothstep(-0.2, 0.9, p.y));
		col = mix(col, mix(fill.rgb, vec3(1.0), 0.45), smoothstep(0.82, 1.0, q) * smoothstep(0.1, -0.8, p.y) * 0.7);
		// Parlama: sol üstte yumuşak beyaz leke + keskin nokta.
		vec2 g = (p / inner - vec2(-0.32, -0.5)) * vec2(1.0, 1.6);
		col = mix(col, vec3(1.0), (1.0 - smoothstep(0.0, 0.42, length(g))) * 0.55);
		col += vec3(1.0) * pow(max(dot(reflect(-l, n), vec3(0.0, 0.0, 1.0)), 0.0), 24.0) * 0.5;
		vec3 soft = mix(mix(fill.rgb, vec3(1.0), 0.22), fill.rgb * 0.88, smoothstep(-1.0, 1.0, p.y));
		soft = mix(soft, mix(fill.rgb, vec3(1.0), 0.35), (1.0 - smoothstep(0.0, 0.08, abs(q - 0.9))) * 0.0);
		col = mix(col, soft, flat_look);
		col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))) * 0.75, dim);
		COLOR = vec4(col, alpha);
	}
}
