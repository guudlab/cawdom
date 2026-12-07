shader_type canvas_item;
// Oyun düğmelerinin gövdesini çizer ("Casual", Kaan'ın referansı 2026-12-07):
// rolün koyu tonunda dış çizgi, altta düğmeye kalınlık veren kenar (basınca
// düğme buna doğru çöker), parlak renk geçişli düz yüz, ince açık iç çizgi,
// üstte yumuşak parlama ve hafif nokta deseni. Metal çerçeve yoktur. Doku
// kullanmaz; her boyutta keskin kalır.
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
// Alt kenarın (kalınlık) rengi ve dış çizginin rengi (rolün koyu tonları).
uniform vec4 lip_color : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform vec4 edge_color : source_color = vec4(0.1, 0.11, 0.23, 1.0);
// Yüzün üst kısmındaki parlamanın gücü.
uniform float gloss = 0.42;
// Nokta deseninin gücü (0: yok, 1: tam).
uniform float bevel = 1.0;
// Düğmenin altındaki yumuşak gölgenin gücü.
uniform float shadow = 0.3;

const vec3 SHADOW_COLOR = vec3(0.03, 0.04, 0.09);

float rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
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

	// Dış çizgi: rolün en koyu tonu (mürekkep değil, aynı rengin koyusu).
	vec3 color = edge_color.rgb;
	// Alt kenar (kalınlık): yüzün koyu tonu, aşağı doğru biraz daha koyu.
	float lip_t = clamp((p.y - (2.0 * half_body.y + sunk)) / max(drop - sunk, 1.0), 0.0, 1.0);
	vec3 side = lip_color.rgb * (1.0 - 0.15 * lip_t);
	color = mix(color, side, cover(d_all + outline, w));

	// Üst yüz: düz, parlak renk geçişi (casual / şeker).
	float d_in = -(d_body + outline);
	float h = max(2.0 * half_body.y - 2.0 * outline, 1.0);
	float fill_t = clamp((p.y - (c_body.y - half_body.y + outline)) / h, 0.0, 1.0);
	vec3 fill = mix(face_top.rgb, face_bottom.rgb, smoothstep(0.0, 0.85, fill_t));
	// Alt kenara yakın koyu bant: yüz hafif bombeli görünsün.
	fill = mix(fill, face_deep.rgb, 0.55 * smoothstep(0.62, 1.0, fill_t) * smoothstep(0.0, 5.0, d_in));
	// İnce, rolün açık tonunda iç çizgi (kenarın hemen içinde).
	float inner = clamp(1.0 - abs(d_in - 1.6) / 1.3, 0.0, 1.0);
	fill = mix(fill, mix(face_top.rgb, vec3(1.0), 0.45), 0.75 * inner * (1.0 - smoothstep(0.55, 0.95, fill_t)));
	// Küçük nokta deseni (yüzün alt yarısında, çok hafif).
	vec2 cell = mod(p, 6.0) - 3.0;
	float dots = 1.0 - smoothstep(0.9, 1.6, length(cell));
	fill = mix(fill, face_deep.rgb, 0.10 * bevel * dots * smoothstep(0.45, 0.9, fill_t));
	// Parlama: üst yarıda, kenardan içeride yumuşak beyaz plaka.
	float gap = max(3.0, outline + 2.0);
	float g_h = max(5.0, 2.0 * half_body.y * 0.30);
	vec2 half_gloss = vec2(half_body.x - gap - outline, g_h * 0.5);
	vec2 c_gloss = vec2(c_body.x, c_body.y - half_body.y + outline + gap + half_gloss.y);
	float r_gloss = min(max(r - gap - outline, 2.0), half_gloss.y);
	float d_gloss = rounded_box(p - c_gloss, half_gloss, r_gloss);
	float fade = clamp((p.y - (c_gloss.y - half_gloss.y)) / g_h, 0.0, 1.0);
	fill = mix(fill, vec3(1.0), clamp(-d_gloss / 1.5, 0.0, 1.0) * gloss * (1.0 - 0.75 * fade));
	// Sol üst köşede küçük parlak nokta.
	vec2 spot = vec2(c_body.x - half_body.x + r * 0.55 + outline + 3.0, c_body.y - half_body.y + outline + max(4.0, g_h * 0.32));
	fill = mix(fill, vec3(1.0), 0.8 * gloss * (1.0 - smoothstep(1.0, 2.6, length((p - spot) * vec2(0.6, 1.0)))));
	// Basılı düğme biraz kararır.
	fill *= 1.0 - 0.10 * pressed;
	color = mix(color, fill, cover(-d_in, w));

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
