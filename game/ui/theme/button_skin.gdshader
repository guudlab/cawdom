shader_type canvas_item;
// Oyun düğmelerinin gövdesini çizer: koyu dış çizgi, altta düğmeye kalınlık
// veren kenar (basınca düğme buna doğru çöker), renk geçişli yüz, kenar
// kabartması ve üstte parlama. Doku kullanmaz; her boyutta keskin kalır.
//
// Renkleri ve ölçüleri ButtonSkin verir. Ölçüler tuval pikselidir.

// Çizim alanı; düğmenin kendisi bundan her yanda `pad` kadar küçüktür
// (kalan pay yumuşak gölge içindir).
uniform vec2 rect_size = vec2(220.0, 100.0);
uniform float pad = 12.0;
uniform float radius = 30.0;
// Koyu dış çizginin kalınlığı.
uniform float outline = 4.0;
// Alt kenarın yüksekliği (düğmenin "kalınlığı").
uniform float drop = 9.0;
// Basılan düğmenin yüzü bu kadar aşağı iner.
uniform float sink = 7.0;
// 0: serbest, 1: basılı.
uniform float pressed = 0.0;
// 0: normal, 1: devre dışı (soluk ve gri).
uniform float dim = 0.0;

uniform vec4 face_top : source_color = vec4(1.0);
uniform vec4 face_bottom : source_color = vec4(0.8, 0.8, 0.8, 1.0);
// Yüzün en altındaki koyu ton (mine derinliği).
uniform vec4 face_deep : source_color = vec4(0.5, 0.5, 0.5, 1.0);
// Eski "Şeker" gövdesinden kalan alt kenar rengi; artık çerçeveden türetilir.
uniform vec4 lip_color : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform vec4 edge_color : source_color = vec4(0.1, 0.11, 0.23, 1.0);
// Metal çerçeve: gölgeden parlamaya dört ton (altın ya da çelik).
uniform vec4 rim_dark : source_color = vec4(0.54, 0.29, 0.05, 1.0);
uniform vec4 rim_mid : source_color = vec4(0.94, 0.66, 0.12, 1.0);
uniform vec4 rim_light : source_color = vec4(1.0, 0.89, 0.48, 1.0);
uniform vec4 rim_shine : source_color = vec4(1.0, 0.98, 0.88, 1.0);
// Çerçevenin en az kalınlığı; büyük düğmelerde boyla birlikte artar.
uniform float rim = 6.0;
// Yüzün üst yarısındaki cam parlamasının gücü.
uniform float gloss = 0.42;
// Kabartma ışığının gücü (0: düz, 1: tam).
uniform float bevel = 1.0;
// Düğmenin altındaki yumuşak gölgenin gücü.
uniform float shadow = 0.3;

const vec3 SHADOW_COLOR = vec3(0.03, 0.04, 0.09);

float rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

// Uzaklık alanının dışa bakan yönü (kabartma ışığı için yüzey eğimi).
vec2 rounded_box_dir(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	vec2 s = vec2(p.x < 0.0 ? -1.0 : 1.0, p.y < 0.0 ? -1.0 : 1.0);
	if (max(q.x, q.y) > 0.0) {
		return normalize(max(q, 0.0) + 0.0001) * s;
	}
	return q.x > q.y ? vec2(s.x, 0.0) : vec2(0.0, s.y);
}

vec3 metal(float v) {
	v = clamp(v, 0.0, 1.0) * 3.0;
	vec3 c = mix(rim_dark.rgb, rim_mid.rgb, clamp(v, 0.0, 1.0));
	c = mix(c, rim_light.rgb, clamp(v - 1.0, 0.0, 1.0));
	return mix(c, rim_shine.rgb, clamp(v - 2.0, 0.0, 1.0));
}

// Uzaklık alanından kenarı yumuşatılmış örtme oranı (w: bir ekran pikselinin eni).
float cover(float d, float w) {
	return clamp(0.5 - d / w, 0.0, 1.0);
}

void fragment() {
	vec2 p = UV * rect_size - vec2(pad);
	vec2 box = rect_size - vec2(2.0 * pad);
	float w = max(fwidth(p.y), 0.001);
	float sunk = pressed * sink;

	vec2 half_body = vec2(box.x, box.y - drop) * 0.5;
	float r = min(radius, min(half_body.x, half_body.y));
	vec2 c_body = vec2(half_body.x, half_body.y + sunk);
	vec2 c_base = vec2(half_body.x, half_body.y + drop);
	float d_body = rounded_box(p - c_body, half_body, r);
	float d_base = rounded_box(p - c_base, half_body, r);
	// Gövde ile alt kenarın birleşimi: düğmenin dış hattı.
	float d_all = min(d_body, d_base);

	// Alt kenar: çerçeveyle aynı metalin gölgede kalan yanı.
	float lip_t = clamp((p.y - (2.0 * half_body.y + sunk)) / max(drop - sunk, 1.0), 0.0, 1.0);
	vec3 side = metal(0.34 - 0.22 * lip_t);
	vec3 color = mix(edge_color.rgb, side, cover(d_all + outline, w));
	// Üst yüz ile alt kenar arasındaki ince koyu ayrım.
	color *= 1.0 - 0.45 * clamp(1.0 - abs(d_body + outline - 0.8) / 1.0, 0.0, 1.0) * step(c_body.y, p.y);

	// Üst yüz: metal çerçeve ve içine gömülü mine. Işık sol üstten gelir.
	const vec3 L_DIR = vec3(-0.3489, -0.7476, 0.5582);
	const vec3 H_DIR = vec3(-0.1957, -0.4193, 0.8865);
	float d_in = -(d_body + outline);
	float min_side = 2.0 * min(half_body.x, half_body.y);
	float rim_w = clamp(min_side * 0.085, rim, 11.0);
	float e = d_in - rim_w;
	float bev = max(3.0, min_side * 0.10);
	vec2 dir = rounded_box_dir(p - c_body, half_body, r);
	float t = clamp(d_in / rim_w, 0.0, 1.0);
	float u = clamp(e / bev, 0.0, 1.0);
	float slope = e < 0.0 ? 2.6 * 3.14159 / rim_w * cos(3.14159 * t) : 2.2 * 6.0 * u * (1.0 - u) / bev;
	vec3 n = normalize(vec3(dir * slope * bevel, 1.0));
	float diff = max(dot(n, L_DIR), 0.0);
	float spec = max(dot(n, H_DIR), 0.0);

	vec3 rim_color = metal(0.15 + 0.62 * diff - 0.20 * n.y + 0.35 * pow(spec, 40.0));

	vec2 half_fill = half_body - vec2(outline + rim_w);
	float r_fill = max(r - outline - rim_w, 0.0);
	float fill_t = clamp((p.y - c_body.y + half_body.y) / max(2.0 * half_body.y, 1.0), 0.0, 1.0);
	vec3 fill = mix(face_top.rgb, face_bottom.rgb, clamp(fill_t * 2.0, 0.0, 1.0));
	fill = mix(fill, face_deep.rgb, clamp(fill_t * 2.0 - 1.0, 0.0, 1.0));
	fill *= 0.72 + 0.42 * diff;
	// Çerçevenin mineye düşürdüğü gölge (üstte belirgin).
	fill *= 1.0 - 0.38 * exp(-max(e, 0.0) / 2.2) * (1.0 - 0.6 * smoothstep(0.3, 0.8, fill_t));
	// Cam parlaması: yüzün üst kısmında, çerçeveden biraz içeride.
	float gap = 3.0;
	float height = max(6.0, 2.0 * half_body.y * 0.34);
	vec2 half_gloss = vec2(half_fill.x - gap, height * 0.5);
	vec2 c_gloss = vec2(c_body.x, c_body.y - half_fill.y + gap + half_gloss.y);
	float r_gloss = min(max(r_fill - gap, 2.0), half_gloss.y);
	float d_gloss = rounded_box(p - c_gloss, half_gloss, r_gloss);
	float fade = clamp((p.y - (c_gloss.y - half_gloss.y)) / height, 0.0, 1.0);
	fill += (1.0 - fill) * clamp(-d_gloss / 1.2, 0.0, 1.0) * (gloss - 0.7 * gloss * fade);
	// Alttan yansıyan ince ışık.
	fill += (1.0 - fill) * clamp(1.0 - abs(e - 3.5) / 2.0, 0.0, 1.0) * smoothstep(0.62, 0.95, fill_t) * 0.22;
	fill += vec3(pow(spec, 60.0) * 0.5);

	vec3 top = mix(rim_color, fill, cover(-e, w));
	// Minenin oturduğu yuva: çerçeve ile yüz arasında ince koyu çizgi.
	top = mix(top, rim_dark.rgb * 0.6, 0.55 * clamp(1.0 - abs(e) / 0.9, 0.0, 1.0));
	// Basılı düğme biraz kararır.
	top *= 1.0 - 0.10 * pressed;
	color = mix(color, top, cover(-d_in, w));

	// Devre dışı: grileşir ve solar.
	float grey = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(color, vec3(grey) * 0.82 + 0.06, dim * 0.85);

	// Yumuşak gölge: basılınca düğme "yere indiği" için kısalır.
	float a_body = cover(d_all, w);
	vec2 shift = vec2(0.0, 5.0 * (1.0 - 0.6 * pressed));
	float d_shadow = min(
		rounded_box(p - c_body - shift, half_body, r),
		rounded_box(p - c_base - shift, half_body, r));
	float a_shadow = shadow * (1.0 - smoothstep(-5.0, 9.0, d_shadow)) * (1.0 - dim * 0.4);
	float alpha = a_body + (1.0 - a_body) * a_shadow;
	COLOR = vec4(mix(SHADOW_COLOR, color, a_body / max(alpha, 0.0001)), alpha);
}
