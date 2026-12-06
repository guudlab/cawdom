shader_type canvas_item;
// Savaş Lütfu kartının gövdesi (Şeker 2.0): kalın mürekkep çizgili, altında
// düğmeler gibi kalınlığı olan yuvarlak kart. Üst kısım nadirlik renginde
// "sahne": ortadan dönen ışık huzmeleri ve ikonun arkasında yumuşak parıltı.
// Alt kısım krem; ad plakası ve yazılar düğüm olarak üstüne konur. Destansı
// kartın üstünden ara ara parlak bir bant geçer.
//
// Ölçüler tuval pikselidir; çizim alanı kartın her yanında `pad` kadar büyüktür.

uniform vec2 rect_size = vec2(274.0, 374.0);
uniform float pad = 12.0;
uniform float radius = 26.0;
uniform float outline = 5.0;
uniform float drop = 9.0;
// Sahnenin (üst renkli kısım) yüksekliği, kartın üstünden.
uniform float art_height = 150.0;
uniform vec4 art_top : source_color = vec4(1.0, 0.85, 0.45, 1.0);
uniform vec4 art_bottom : source_color = vec4(0.95, 0.65, 0.2, 1.0);
uniform vec4 cream : source_color = vec4(1.0, 0.97, 0.91, 1.0);
uniform vec4 edge_color : source_color = vec4(0.17, 0.11, 0.27, 1.0);
uniform vec4 lip_color : source_color = vec4(0.5, 0.4, 0.6, 1.0);
// 1: destansı (parıltı bandı ve altın kenar).
uniform float epic = 0.0;
// 0..1: açılışta beyaz parlama.
uniform float flash = 0.0;
uniform float pressed = 0.0;
uniform float sink = 6.0;

float rbox(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 px = UV * rect_size - vec2(pad);
	vec2 card = rect_size - vec2(pad * 2.0);
	float face_h = card.y - drop;
	float down = pressed * sink;

	// Alt kalınlık (kenar) ve yumuşak gölge.
	vec2 c_lip = vec2(card.x * 0.5, face_h * 0.5 + drop);
	float d_lip = rbox(px - c_lip, vec2(card.x, face_h) * 0.5, radius);
	float shadow = 1.0 - smoothstep(-4.0, 10.0, rbox(px - c_lip - vec2(0.0, 5.0), vec2(card.x, face_h) * 0.5, radius));

	vec2 c_face = vec2(card.x * 0.5, face_h * 0.5 + down);
	float d = rbox(px - c_face, vec2(card.x, face_h) * 0.5, radius);
	float inside = 1.0 - smoothstep(-0.8, 0.8, d);
	float inner = 1.0 - smoothstep(-outline - 0.8, -outline + 0.8, d);

	vec2 local = px - vec2(0.0, down);
	vec3 color = cream.rgb;
	// Krem gövdenin alt kısmı biraz gölgeli.
	color = mix(color, color * 0.93, smoothstep(face_h * 0.6, face_h, local.y));

	// Sahne.
	float art = 1.0 - smoothstep(art_height - 0.8, art_height + 0.8, local.y);
	vec3 scene = mix(art_top.rgb, art_bottom.rgb, clamp(local.y / art_height, 0.0, 1.0));
	vec2 sun = vec2(card.x * 0.5, art_height * 0.56);
	vec2 to = local - sun;
	float angle = atan(to.y, to.x);
	float rays = smoothstep(0.35, 0.65, 0.5 + 0.5 * sin(angle * 12.0 + TIME * 0.9));
	float fall = 1.0 - smoothstep(0.0, card.x * 0.75, length(to));
	scene = mix(scene, vec3(1.0), rays * fall * 0.22);
	float glow = 1.0 - smoothstep(0.0, art_height * 0.48, length(to));
	scene = mix(scene, vec3(1.0), glow * glow * 0.55);
	color = mix(color, scene, art);
	// Sahne ile gövde arasında koyu ayrım çizgisi.
	float seam = 1.0 - smoothstep(1.6, 2.6, abs(local.y - art_height));
	color = mix(color, edge_color.rgb, seam);

	// Destansı: çapraz parlak bant ve altın iç kenar.
	if (epic > 0.5) {
		float t = fract(TIME / 3.2);
		float sweep = mix(-0.4, 1.6, t);
		float band = UV.x + UV.y * 0.5 - sweep;
		float shine = (1.0 - smoothstep(0.0, 0.07, abs(band))) * 0.35;
		color = mix(color, vec3(1.0), shine);
	}
	color = mix(color, vec3(1.0), flash);

	vec3 rim = mix(edge_color.rgb, vec3(1.0, 0.79, 0.3), epic);
	vec3 face = mix(rim, color, inner);
	float lip_inside = 1.0 - smoothstep(-0.8, 0.8, d_lip);
	vec3 lip = mix(edge_color.rgb, lip_color.rgb, 1.0 - smoothstep(-outline - 0.8, -outline + 0.8, d_lip));
	vec3 out_color = mix(lip, face, inside);
	float alpha = max(inside, lip_inside);
	vec4 base = vec4(out_color, alpha);
	vec4 shade = vec4(edge_color.rgb, shadow * 0.35);
	COLOR = mix(shade, base, alpha);
}
