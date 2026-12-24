shader_type canvas_item;
// Schriftzug: Reines Magenta wird zur Metallflaeche mit Kante und Glanz, alle anderen Farben bleiben.
uniform vec3 top = vec3(1.0, 0.95, 0.70);
uniform vec3 mid = vec3(0.96, 0.70, 0.26);
uniform vec3 low = vec3(0.66, 0.34, 0.09);
uniform vec3 edge = vec3(1.0, 0.98, 0.86);
uniform float base = 70.0; // Grundlinie
uniform float tall = 50.0;
uniform float split = 1.0; // spiegelnder Horizont im Metall
varying vec2 at;
varying float fill;

void vertex() {
	at = VERTEX;
	fill = step(0.9, COLOR.r) * step(COLOR.g, 0.1) * step(0.9, COLOR.b);
}

void fragment() {
	if (fill > 0.5) {
		float a = texture(TEXTURE, UV).a;
		vec2 px = TEXTURE_PIXEL_SIZE;
		float rise = 0.0;
		for (int i = 1; i <= 4; i++) {
			vec2 o = px * vec2(0.55, 1.0) * float(i) * 1.1;
			rise += texture(TEXTURE, UV + o).a - texture(TEXTURE, UV - o).a;
		}
		rise /= 4.0;
		float t = clamp((base - at.y) / tall, -0.3, 1.1); // 0 unten, 1 oben
		vec3 c = mix(low, mid, smoothstep(-0.25, 0.42, t));
		c = mix(c, top, smoothstep(0.50, 1.0, t));
		c = mix(c, mix(low, mid, 0.35), split * smoothstep(0.03, 0.0, abs(t - 0.47)) * 0.0 + split * smoothstep(0.47, 0.44, t) * smoothstep(0.20, 0.44, t) * 0.65);
		c = mix(c, edge, clamp(rise, 0.0, 1.0) * 0.95);
		c = mix(c, low * 0.55, clamp(-rise, 0.0, 1.0) * 0.8);
		float run = at.x + at.y * 0.5 - (fract(TIME * 0.11) * 2.6 - 0.5) * 330.0;
		c += vec3(0.5, 0.45, 0.32) * exp(-run * run * 0.006);
		COLOR = vec4(c, a);
	}
}
