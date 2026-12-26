shader_type canvas_item;
#include "res://scripts/look.gdshaderinc"
// Zeigt das kleine Bild gross: harte Pixel, abgestufte Farben, etwas Glanz, am Rand ein Hauch Unschaerfe.
uniform sampler2D view : filter_linear, repeat_disable;
uniform sampler2D small : filter_linear, repeat_disable; // helle Stellen, weich (glow_small)
global uniform float night;
global uniform float rich;
global uniform float fancy;

vec3 step_tone(vec3 c) {
	float v = max(max(c.r, c.g), c.b);
	return c * (floor(v * 20.0 + 0.5) / 20.0) / max(v, 0.001);
}

void fragment() {
	vec2 size = vec2(textureSize(view, 0));
	vec2 p = UV * size;
	// Pixelkanten liegen auch dann sauber, wenn die Bildschirmhoehe nicht genau aufgeht
	vec2 cell = floor(p) + 0.5;
	vec2 f = p - cell;
	vec2 w = max(fwidth(p), vec2(0.0001));
	vec2 at = cell + clamp((abs(f) - 0.5) / w + 0.5, 0.0, 0.5) * sign(f);
	vec3 c = texture(view, at / size).rgb;
	if (fancy < 0.5 && LOOK != 2) {
		c = step_tone(c);
	}
	float y = abs(UV.y - 0.52) * 2.0;
	float soft = smoothstep(0.78, 1.0, y) * 0.45;
	if (soft > 0.0) {
		vec3 b = vec3(0.0);
		for (int i = 0; i < 4; i++) {
			vec2 o = vec2(i < 2 ? -0.6 : 0.6, (i % 2) == 0 ? -0.6 : 0.6);
			b += texture(view, (p + o) / size).rgb;
		}
		c = mix(c, b * 0.25, soft);
	}
	vec3 halo = texture(small, UV).rgb;
	c += halo * mix(0.05, 0.30, night) * (fancy > 0.5 ? 0.0 : 1.0);
#if LOOK != 1 && LOOK != 2 && LOOK != 4
	if (fancy > 0.5) {
		// Weiches Leuchten um helle Stellen
		c = 1.0 - (1.0 - clamp(c, 0.0, 1.0)) * (1.0 - halo * mix(0.26, 0.55, night));
		// Sonnenlicht faellt schraeg von links oben herein
		c += vec3(0.10, 0.075, 0.03) * smoothstep(1.1, 0.0, length((UV - vec2(0.02, -0.05)) * vec2(1.0, 1.25))) * (1.0 - night);
		c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.06);
	}
#endif
#if LOOK == 0
	if (fancy > 1.5) {
		// Ultra: Lichtbahnen, die langsam wandern, nachts Mondlicht, dazu tiefere Farben
		vec2 from = vec2((UV.x + 0.22) * size.x / size.y, UV.y + 0.42);
		float a = atan(from.x, from.y);
		float beam = (0.5 + 0.5 * sin(a * 31.0 + TIME * 0.11)) * (0.55 + 0.45 * sin(a * 13.0 - TIME * 0.07 + 1.3));
		beam *= smoothstep(2.1, 0.35, length(from));
		c += beam * mix(vec3(0.30, 0.235, 0.105), vec3(0.05, 0.08, 0.15), night) * (0.45 + 0.55 * dot(c, vec3(0.3, 0.59, 0.11)));
		c = mix(c, c * c * (3.0 - 2.0 * c), 0.22);
		c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.10);
	}
#endif
#if LOOK == 1
	// Klar und hell wie Bauklotzfarbe, ohne Schleier und fast ohne dunkle Ecken
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.08);
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.18);
	vec2 mid = UV - 0.5;
	COLOR = vec4(c * (1.03 - dot(mid, mid) * 0.16), 1.0);
#elif LOOK == 2
	// Auf Papier: nie ganz schwarz, feine Fasern, zum Rand hin laeuft die Farbe aus
	c = mix(vec3(0.15, 0.12, 0.25), vec3(1.02, 1.0, 0.965), c);
	vec2 at_px = floor(p);
	float fiber = fract(sin(dot(floor(at_px / 2.0), vec2(12.9898, 78.233))) * 43758.5453);
	c *= 0.985 + 0.03 * fiber;
	vec2 mid = abs(UV - 0.5) * 2.0;
	float out_part = max(mid.x + 0.012 * sin(UV.y * 41.0 + 2.0 * sin(UV.y * 13.0)), mid.y + 0.020 * sin(UV.x * 37.0 + 2.0 * sin(UV.x * 17.0)));
	c = mix(c, vec3(0.97, 0.95, 0.915), smoothstep(0.955, 0.995, out_part) * 0.85);
	COLOR = vec4(c, 1.0);
#elif LOOK == 4
	// Schummriges Licht: braune Schatten, warme Lichter, weiches Leuchten, zum Rand hin fast schwarz
	float v = dot(c, vec3(0.3, 0.59, 0.11));
	c *= mix(vec3(0.98, 0.94, 0.98), vec3(1.10, 1.02, 0.86), smoothstep(0.05, 0.45, v)) * 1.12;
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.94);
	c = 1.0 - (1.0 - clamp(c, 0.0, 1.0)) * (1.0 - halo * vec3(0.62, 0.42, 0.24));
	if (fancy > 1.5) {
		// Ultra: Lichtbahnen durch die Kronen, in denselben groben Bildpunkten, Feuer leuchtet weiter
		vec2 px = cell / size;
		vec2 from = vec2((px.x + 0.18) * size.x / size.y, px.y + 0.36);
		float a = atan(from.x, from.y);
		float beam = (0.5 + 0.5 * sin(a * 27.0 + TIME * 0.09)) * (0.5 + 0.5 * sin(a * 11.0 - TIME * 0.06 + 1.0));
		beam = floor(beam * smoothstep(2.0, 0.3, length(from)) * 7.0 + 0.5) / 7.0;
		c += beam * mix(vec3(0.30, 0.20, 0.085), vec3(0.05, 0.08, 0.14), night) * (0.35 + 0.65 * v);
		c += halo * halo * vec3(0.55, 0.30, 0.12);
	}
	vec2 mid = (UV - vec2(0.5, 0.48)) * vec2(1.0, 0.92);
	c *= mix(0.62, 1.12, smoothstep(0.50, 0.06, dot(mid, mid)));
	float top = max(max(c.r, c.g), c.b);
	c *= floor(sqrt(max(top, 0.0)) * 30.0 + 0.5) / 30.0 / max(sqrt(top), 0.001);
	COLOR = vec4(c, 1.0);
#elif LOOK == 3
	// Bleierne Farben, nur Feuer, Gold und Rot behalten ihre Kraft
	float grey = dot(c, vec3(0.3, 0.59, 0.11));
	float warm = smoothstep(0.10, 0.34, c.r - c.b) * smoothstep(0.35, 0.75, c.r);
	c = mix(mix(vec3(grey), c, 0.82) * vec3(0.95, 1.0, 1.05), c * vec3(1.12, 1.02, 0.88), warm);
	c += halo * vec3(0.42, 0.24, 0.10);
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.40);
	vec2 mid = UV - 0.5;
	COLOR = vec4(c * (1.16 - dot(mid, mid) * 0.70), 1.0);
#else
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.04);
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.15);
	// Waermeres Licht, kuehlere Schatten
	float v = dot(c, vec3(0.3, 0.59, 0.11));
	c *= mix(vec3(1.0), mix(vec3(0.93, 0.97, 1.08), vec3(1.05, 1.01, 0.94), smoothstep(0.15, 0.7, v)), rich * (1.0 - night));
	vec2 q = UV - 0.5;
	c *= 1.0 - dot(q, q) * 0.38;
	COLOR = vec4(c, 1.0);
#endif
}
