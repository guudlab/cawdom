shader_type canvas_item;
// Ödül kartının arkasından yukarı vuran ışık sütunu (nadir ve üstü).
// Ortası parlak, kenarlara ve uçlara doğru söner; hafifçe dalgalanır.
uniform vec4 tint : source_color = vec4(1.0, 0.9, 0.6, 1.0);
uniform float strength = 1.0;

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float core = pow(max(1.0 - x, 0.0), 2.0);
	float fall = smoothstep(0.0, 0.7, UV.y) * (1.0 - smoothstep(0.85, 1.0, UV.y));
	float a = core * fall * strength * (0.85 + 0.15 * sin(TIME * 6.0 + UV.y * 8.0)) * 0.6;
	COLOR = vec4(tint.rgb, a * COLOR.a);
}
