shader_type canvas_item;
// HUD çubuklarını (can, boss canı) düğmelerle aynı "Şeker" dilinde çizer:
// koyu dış çizgi, altta ince kalınlık payı, içi gölgeli oluk, renk geçişli
// parlak dolgu, hasar izi ve bölme çentikleri. Doku kullanmaz.
//
// Değerleri HudBar verir. Ölçüler tuval pikselidir.

uniform vec2 rect_size = vec2(220.0, 30.0);
// Koyu dış çizginin kalınlığı.
uniform float outline = 3.0;
// Altta çubuğa kalınlık veren pay.
uniform float drop = 3.0;
// Dolu oran (0-1) ve hasardan sonra yavaşça eriyen iz (0-1, ratio'dan büyük ya da eşit).
uniform float ratio = 1.0;
uniform float trail = 1.0;
// 0'dan büyükse dolgu bir an beyaza çalar (hasar ya da iyileşme anı).
uniform float flash = 0.0;
// Çentik sayısı: çubuk bu kadar eşit parçaya bölünür (1: çentik yok).
uniform float notches = 1.0;

uniform vec4 fill_top : source_color = vec4(0.6, 0.92, 0.42, 1.0);
uniform vec4 fill_bottom : source_color = vec4(0.24, 0.75, 0.33, 1.0);
uniform vec4 trail_color : source_color = vec4(1.0, 0.95, 0.84, 1.0);
uniform vec4 trough_color : source_color = vec4(0.07, 0.08, 0.16, 1.0);
uniform vec4 edge_color : source_color = vec4(0.1, 0.11, 0.23, 1.0);

float rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float cover(float d, float w) {
	return clamp(0.5 - d / w, 0.0, 1.0);
}

// Sol kenara yaslı, sağ ucu yuvarlak dolgu şeridinin uzaklık alanı.
float strip(vec2 p, vec2 origin, vec2 full, float amount) {
	float width = max(full.x * clamp(amount, 0.0, 1.0), min(full.y, full.x));
	vec2 half_size = vec2(width, full.y) * 0.5;
	return rounded_box(p - origin - half_size, half_size, full.y * 0.5);
}

void fragment() {
	vec2 p = UV * rect_size;
	float w = max(fwidth(p.x), 0.001);

	vec2 half_body = vec2(rect_size.x, rect_size.y - drop) * 0.5;
	float r = half_body.y;
	float d_body = rounded_box(p - half_body, half_body, r);
	float d_base = rounded_box(p - half_body - vec2(0.0, drop), half_body, r);
	float d_all = min(d_body, d_base);

	// Oluk: üstte iç gölge, aşağı doğru biraz açılır.
	vec2 inner_origin = vec2(outline);
	vec2 inner = half_body * 2.0 - vec2(outline * 2.0);
	float t = clamp((p.y - inner_origin.y) / max(inner.y, 1.0), 0.0, 1.0);
	vec3 color = trough_color.rgb * mix(0.55, 1.15, smoothstep(0.0, 0.7, t));

	// Hasar izi, sonra dolgu.
	float has_fill = step(0.001, ratio);
	float d_trail = strip(p, inner_origin, inner, trail);
	color = mix(color, trail_color.rgb, cover(d_trail, w) * step(ratio + 0.001, trail));

	float d_fill = strip(p, inner_origin, inner, ratio);
	vec3 fill = mix(fill_top.rgb, fill_bottom.rgb, smoothstep(0.1, 1.0, t));
	// Parlama: dolgunun üst yarısında, kenardan içeride açık şerit.
	vec2 gloss_half = vec2(max(inner.x * ratio - inner.y * 0.6, 0.0) * 0.5, inner.y * 0.19);
	vec2 gloss_center = inner_origin + vec2(inner.y * 0.3 + gloss_half.x, inner.y * 0.3);
	float d_gloss = rounded_box(p - gloss_center, gloss_half, gloss_half.y);
	fill = mix(fill, vec3(1.0), 0.42 * cover(d_gloss, w));
	// Alt kenarda koyu ince şerit.
	fill *= 1.0 - 0.18 * smoothstep(0.75, 1.0, t);
	// Çentikler: çubuğu eşit parçalara böler.
	if (notches > 1.5) {
		float seg = inner.x / notches;
		float x = p.x - inner_origin.x;
		float local_x = mod(x, seg);
		float near = min(local_x, seg - local_x);
		float inside = step(seg * 0.5, x) * step(x, inner.x - seg * 0.5);
		fill *= 1.0 - 0.32 * inside * (1.0 - smoothstep(0.6, 1.6, near));
	}
	fill = mix(fill, vec3(1.0), clamp(flash, 0.0, 1.0) * 0.7);
	color = mix(color, fill, cover(d_fill, w) * has_fill);

	// Dış çizgi.
	float a_inner = cover(d_body + outline, w);
	color = mix(edge_color.rgb, color, a_inner);
	COLOR = vec4(color, cover(d_all, w));
}
