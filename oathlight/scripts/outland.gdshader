shader_type spatial;
#include "res://scripts/noise.gdshaderinc"
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// Nebelwand hinter dem Kartenrand. Weit draussen dieselbe Farbe wie der Hintergrund in daylight.gd.
global uniform float night;

varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	vec3 c = mix(vec3(0.169, 0.212, 0.251), vec3(0.098, 0.086, 0.212), night);
#if LOOK == 1
	c = vec3(0.141, 0.275, 0.361); // dieselben Farben wie "edge" in looks.gd
#elif LOOK == 2
	c = vec3(0.725, 0.706, 0.714);
#elif LOOK == 4
	c = vec3(0.047, 0.043, 0.051);
#elif LOOK == 3
	c = vec3(0.071, 0.090, 0.110);
#endif
	// Langsam ziehende Schwaden, am Rand heller, damit die Grenze klar zu sehen ist
	float bank = puff(at * 0.055 + vec2(TIME * 0.03, TIME * 0.012)) * 0.6 + puff(at * 0.14 - vec2(TIME * 0.035, 0.0)) * 0.4;
	float near = 1.0 - smoothstep(14.0, 46.0, UV.x);
	c += (vec3(0.17, 0.20, 0.23) * (0.35 + 0.9 * bank)) * near * mix(1.0, 0.55, night);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = clamp(COLOR.a + (bank - 0.5) * 2.6 * COLOR.a * (1.0 - COLOR.a), 0.0, 1.0);
}
