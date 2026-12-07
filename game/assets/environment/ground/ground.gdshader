shader_type spatial;
// Arena zemini: döşenen çim ve yol dokuları, haritaya özel bir boya maskesiyle
// karıştırılır. Tek çizim çağrısı, üç doku okuması; telefon için ucuzdur.
// Dokuları tools/gen_ground.py üretir.

uniform sampler2D grass_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D path_tex : source_color, repeat_enable, filter_linear_mipmap;
// R: yol, G: açık çim lekeleri, B: arena dışı gölge.
uniform sampler2D mask_tex : repeat_disable, filter_linear;
// Çim dokusunun bir karosu kaç metre?
uniform float tile_size = 10.0;
// Maskenin kapladığı karenin yarı kenarı (metre); gen_ground.py ile aynı.
uniform float mask_extent = 24.0;
// Maskenin merkezi (x, z metre); uzun haritalarda (Kor Kanyonu) ortaya kaydırılır.
uniform vec2 mask_center = vec2(0.0, 0.0);

// Dokular ekranda görünmesi istenen renkte boyandı; güneş ve ortam ışığı üstüne
// eklendiği için burada kısılır.
uniform float brightness = 0.8;
// Dokuların üstüne renk ayarı: çim biraz soluk ve koyu, yol ise parlamayan bir
// kum rengi olsun.
uniform vec3 grass_tint : source_color = vec3(0.9, 0.8, 1.0);
uniform vec3 path_tint : source_color = vec3(0.76, 0.74, 0.72);

// Zemini sakinleştirir (0..1): renk doygunluğu ve parlaklık düşer, kahramanlar
// ve düşmanlar öne çıkar.
uniform float calm = 1.0;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 tile_uv = world_position.xz / tile_size;
	vec2 mask_uv = clamp((world_position.xz - mask_center) / (2.0 * mask_extent) + 0.5, 0.0, 1.0);
	vec3 mask = texture(mask_tex, mask_uv).rgb;

	vec3 grass = texture(grass_tex, tile_uv).rgb * grass_tint * mix(0.94, 1.08, mask.g);
	vec3 path = texture(path_tex, tile_uv * 1.3).rgb * path_tint;

	float on_path = smoothstep(0.45, 0.53, mask.r);
	// Yolun kenarında ince, koyu bir çim bandı.
	float rim = smoothstep(0.28, 0.45, mask.r) * (1.0 - on_path);
	vec3 color = mix(grass * (1.0 - 0.16 * rim), path, on_path);
	color *= mix(1.0, 0.6, mask.b);

	float lum = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(color, vec3(lum), 0.45 * calm) * (1.0 - 0.18 * calm);
	ALBEDO = color * brightness;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	METALLIC = 0.0;
}
