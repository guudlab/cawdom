shader_type canvas_item;
// Yıldızın içinden sol alttan sağ üste geçen ışık yansıması (parlak cam/metal
// hissi). `progress` 0'da bant sol alt köşenin dışında, 1'de sağ üst köşenin
// dışındadır; GDScript tween'i oynatır (bkz. ResultsScreen._shine).
// Yalnızca dokunun dolu (opak) yerlerinde parlar, dış çizgiye taşmaz.

uniform float progress : hint_range(0.0, 1.0) = 0.0;
// Bandın kalınlığı (köşegen boyunca, 0-1).
uniform float width : hint_range(0.01, 0.5) = 0.16;
uniform float strength : hint_range(0.0, 2.0) = 1.3;

void fragment() {
	// COLOR burada zaten doku × modulate.
	vec4 base = COLOR;
	// 0: sol alt köşe, 1: sağ üst köşe.
	float diagonal = (UV.x + (1.0 - UV.y)) * 0.5;
	float center = mix(-width, 1.0 + width, progress);
	float band = 1.0 - smoothstep(0.0, width, abs(diagonal - center));
	// İnce, daha parlak bir çekirdek ve yumuşak bir hale.
	float core = 1.0 - smoothstep(0.0, width * 0.35, abs(diagonal - center));
	// Dış çizginin (koyu mürekkep) üstünde parlamasın: yalnızca açık renkli yüzey.
	float surface = smoothstep(0.25, 0.55, max(base.r, max(base.g, base.b)));
	float light = (band * 0.55 + core * 0.45) * strength * surface;
	COLOR = vec4(base.rgb + vec3(1.0, 0.98, 0.9) * light, base.a);
}
