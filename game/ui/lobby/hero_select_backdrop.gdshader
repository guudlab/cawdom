shader_type canvas_item;
// Kahraman seçme ekranının fonu: sınıf renginde zemin, kahramanın arkasında
// yavaş dönen ışık huzmeleri, sol altta nokta deseni ve sağda yazıların durduğu
// koyu, eğik kenarlı bölüm. Kahraman değişince yeni renk, dokunulan yerden
// büyüyen bir daireyle eskisinin üstünü kaplar.

uniform vec3 light_a : source_color = vec3(0.49, 0.77, 1.0);
uniform vec3 dark_a : source_color = vec3(0.16, 0.37, 0.82);
uniform vec3 light_b : source_color = vec3(0.49, 0.77, 1.0);
uniform vec3 dark_b : source_color = vec3(0.16, 0.37, 0.82);
// Ekran boyutu ve yerler tuval pikselidir.
uniform vec2 canvas = vec2(1280.0, 720.0);
uniform vec2 hero = vec2(560.0, 380.0);
uniform vec2 wipe_center = vec2(0.0);
// Yeni rengin dairesinin yarıçapı (0: yalnızca eski renk).
uniform float wipe_radius = 0.0;
// Koyu bölümün sol kenarının ekranın üstündeki yeri (piksel).
uniform float panel_edge = 900.0;
// 0: hareketsiz (Efektleri azalt).
uniform float motion = 1.0;

vec3 look(vec3 light, vec3 dark, vec2 p) {
	vec3 deep = dark * 0.42;
	vec3 color = mix(dark, deep, smoothstep(0.0, canvas.y, p.y) * 0.75);
	// Kahramanın arkasındaki aydınlık.
	vec2 from_hero = p - hero;
	float away = length(from_hero) / canvas.y;
	color = mix(color, light, 0.55 * exp(-away * away * 5.0));
	// Dönen huzmeler: kahramandan uzaklaştıkça solar.
	float angle = atan(from_hero.y, from_hero.x) / 6.2831853 + TIME * 0.012 * motion;
	float ray = smoothstep(0.42, 0.5, abs(fract(angle * 12.0) - 0.5));
	color += light * ray * 0.16 * exp(-away * 1.4);
	// Sol altta nokta deseni: köşeye doğru büyür.
	vec2 turned = vec2(p.x + p.y, p.y - p.x) * 0.7071;
	vec2 cell = fract(turned / 26.0) - 0.5;
	float corner = clamp(1.0 - length(p - vec2(0.0, canvas.y)) / (canvas.y * 0.9), 0.0, 1.0);
	float dot_mask = 1.0 - smoothstep(corner * 0.42, corner * 0.42 + 0.06, length(cell));
	color = mix(color, light, dot_mask * 0.2 * step(0.02, corner));
	// Sağdaki koyu bölüm: kenarı eğik, yanında ince açık şerit.
	float slant = p.x - (panel_edge - p.y * 0.16);
	color = mix(color, deep * 0.72, smoothstep(0.0, 2.0, slant));
	float stripe = smoothstep(-22.0, -20.0, slant) - smoothstep(-10.0, -8.0, slant);
	color = mix(color, light, stripe * 0.55);
	float thin = smoothstep(-40.0, -38.0, slant) - smoothstep(-34.0, -32.0, slant);
	color = mix(color, light, thin * 0.3);
	return color;
}

void fragment() {
	vec2 p = UV * canvas;
	vec3 old_color = look(light_a, dark_a, p);
	vec3 new_color = look(light_b, dark_b, p);
	float reach = length(p - wipe_center);
	// Dairenin kenarı hafif dalgalı; önünde parlak bir çizgi ilerler.
	float wobble = sin(atan(p.y - wipe_center.y, p.x - wipe_center.x) * 9.0) * 10.0;
	float inside = 1.0 - smoothstep(wipe_radius - 2.0, wipe_radius, reach + wobble);
	vec3 color = mix(old_color, new_color, inside);
	float front = smoothstep(wipe_radius - 34.0, wipe_radius, reach + wobble) * inside;
	color = mix(color, vec3(1.0), front * 0.7 * step(1.0, wipe_radius));
	COLOR = vec4(color, 1.0);
}
