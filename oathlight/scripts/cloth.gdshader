shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#include "res://scripts/sight.gdshaderinc"
// Fahnen und Torbanner in der Farbe des Besitzers
uniform vec3 tint;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 c = veil(tint, lit(at));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ROUGHNESS = 1.0;
}
