shader_type canvas_item;
// Lobi bildirim rozeti: içinden düzenli aralıkla çapraz bir parıltı geçer.
// Rozet görünür olduğu sürece (ödül alınana kadar) çalışır; gizlenince çizilmez.
// Gölge pikselleri (yarı saydam) parıltı almaz.

uniform vec2 box_size = vec2(34.0, 34.0);
uniform float period = 2.4;     // iki parıltı arası saniye
uniform float sweep = 0.55;     // parıltının rozeti geçme süresi
uniform float width = 0.3;      // bant genişliği (rozet genişliğine oranla)
uniform float strength = 0.75;

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec2 uv = local_pos / max(box_size, vec2(1.0));
	float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	float t = mod(TIME, period) / sweep;          // 0..1 geçiş, sonrası bekleme
	float head = mix(-0.6, 1.6, t);
	float d = uv.x + (uv.y - 0.5) * 0.6 - head;   // eğik bant
	float band = 1.0 - smoothstep(0.0, width, abs(d));
	// Yalnızca rozetin dolu gövdesi parlar; yarı saydam gölge pikselleri değil.
	band *= step(t, 1.0) * inside * smoothstep(0.6, 0.95, COLOR.a);
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0), band * strength);
}
