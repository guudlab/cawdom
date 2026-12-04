shader_type spatial;
render_mode unshaded, cull_disabled;
// Lav: yavaşça akan, parlayan sıcak renk ve koyu kabuk lekeleri. Doku yok;
// gürültü birkaç sinüsten üretilir (telefon için ucuz).

uniform vec3 hot : source_color = vec3(1.0, 0.55, 0.12);
uniform vec3 warm : source_color = vec3(0.86, 0.2, 0.04);
uniform vec3 crust : source_color = vec3(0.22, 0.07, 0.04);
uniform float flow_speed = 0.35;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float wave(vec2 p) {
	return sin(p.x * 1.3 + sin(p.y * 0.9)) * 0.5 + sin(p.y * 1.7 - p.x * 0.6) * 0.5;
}

void fragment() {
	vec2 p = world_position.xz;
	float t = TIME * flow_speed;
	float n = wave(p * 0.9 + vec2(t, t * 0.4)) * 0.6 + wave(p * 2.1 - vec2(t * 0.7, -t)) * 0.4;
	float bright = smoothstep(-0.2, 0.9, n);
	float crusted = smoothstep(0.45, 0.75, wave(p * 0.55 + vec2(-t * 0.3, 0.2)) * 0.5 + 0.5);
	vec3 color = mix(warm, hot, bright);
	color = mix(color, crust, crusted * 0.75);
	ALBEDO = color;
}
