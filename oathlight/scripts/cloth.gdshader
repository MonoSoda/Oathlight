shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://scripts/sight.gdshaderinc"
#include "res://scripts/gust.gdshaderinc"
// Fahnen und Torbanner in der Farbe des Besitzers
uniform vec3 tint;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	if (UV.x > 0.5) {
		// Die Dorffahne weht immer leicht, in einer Boee kraeftig
		vec2 root = MODEL_MATRIX[3].xz;
		float blow = breeze(root);
		float far = max(VERTEX.x - 0.05, 0.0);
		VERTEX.z += (sin(VERTEX.x * 2.6 - TIME * 2.2 + root.x) * 0.07 * (1.0 - blow) + sin(VERTEX.x * 3.1 - TIME * 7.5) * 0.15 * blow) * far;
		VERTEX.y -= far * 0.05 * (1.0 - blow);
	}
}

void fragment() {
#if LOOK == 4
	vec3 c = veil(min(tint, vec3(0.72, 0.66, 0.56)) * 0.82, lit(at));
#elif LOOK == 3
	vec3 c = veil(tint * 0.82, lit(at));
#else
	vec3 c = veil(tint, lit(at));
#endif
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ROUGHNESS = 1.0;
}
