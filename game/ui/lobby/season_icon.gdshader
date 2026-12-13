shader_type canvas_item;
// Sezon Yolu ödül resmi: alınmışsa soluk ve gri (`gray`), alınırken beyaz
// parlama (`flash`), Kraliyet sırasında soldan sağa geçen parıltı (`shine`).

uniform float gray = 0.0;
uniform float flash = 0.0;
uniform float shine = -1.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float g = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	c.rgb = mix(c.rgb, vec3(g) * vec3(0.85, 0.75, 0.85), gray);
	float s = 1.0 - smoothstep(0.0, 0.12, abs((UV.x + UV.y * 0.5) - shine));
	c.rgb += vec3(1.0, 0.95, 0.8) * s * 0.75;
	c.rgb = mix(c.rgb, vec3(1.0), flash);
	COLOR = c * COLOR;
}
