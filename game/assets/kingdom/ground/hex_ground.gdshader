shader_type spatial;
// Krallık adasının altıgen karoları: KayKit atlasındaki yeşil (çimen) yerler
// dünya koordinatında döşenen boyalı çimenle (orman haritasıyla aynı doku),
// dik yan yüzler toprakla değişir; kum ve su atlas renginde kalır. Karolar
// arasında doku dikişsiz devam eder; `tint` karo tonunu hafifçe değiştirir.

uniform sampler2D atlas_tex : source_color, filter_linear_mipmap;
uniform sampler2D grass_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D dirt_tex : source_color, repeat_enable, filter_linear_mipmap;
uniform float tile_size = 4.0;
uniform vec3 tint : source_color = vec3(1.0);

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 base = texture(atlas_tex, UV).rgb;
	float green = smoothstep(0.02, 0.12, base.g - max(base.r, base.b));
	vec3 grass = texture(grass_tex, world_pos.xz / tile_size).rgb * tint;
	vec2 side_uv = abs(world_normal.x) > abs(world_normal.z) ? world_pos.zy : world_pos.xy;
	vec3 dirt = texture(dirt_tex, side_uv / (tile_size * 0.5)).rgb * 0.8;
	float top = smoothstep(0.2, 0.45, world_normal.y);
	vec3 painted = mix(dirt, grass, top);
	ALBEDO = mix(base, painted, max(green, 1.0 - top));
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
