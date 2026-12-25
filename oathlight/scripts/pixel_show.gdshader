shader_type canvas_item;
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
	if (fancy < 0.5) {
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
	if (fancy > 0.5) {
		// Weiches Leuchten um helle Stellen
		c = 1.0 - (1.0 - clamp(c, 0.0, 1.0)) * (1.0 - halo * mix(0.26, 0.55, night));
		// Sonnenlicht faellt schraeg von links oben herein
		c += vec3(0.10, 0.075, 0.03) * smoothstep(1.1, 0.0, length((UV - vec2(0.02, -0.05)) * vec2(1.0, 1.25))) * (1.0 - night);
		c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.06);
	}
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
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.04);
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.15);
	// Waermeres Licht, kuehlere Schatten
	float v = dot(c, vec3(0.3, 0.59, 0.11));
	c *= mix(vec3(1.0), mix(vec3(0.93, 0.97, 1.08), vec3(1.05, 1.01, 0.94), smoothstep(0.15, 0.7, v)), rich * (1.0 - night));
	vec2 q = UV - 0.5;
	c *= 1.0 - dot(q, q) * 0.38;
	COLOR = vec4(c, 1.0);
}
