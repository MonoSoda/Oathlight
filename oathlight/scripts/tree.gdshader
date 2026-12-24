shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "res://scripts/sight.gdshaderinc"
global uniform float rich;
varying vec2 at;
varying float tall;

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	tall = VERTEX.y;
	float t = TIME * 1.1 + root.x * 0.13 + root.z * 0.17;
	VERTEX.x += (sin(t) + 0.4 * sin(t * 2.3)) * 0.022 * max(VERTEX.y - 0.8, 0.0) * rich;
}

void fragment() {
	vec3 c = COLOR.rgb;
	// Unten dunkler, oben von der Sonne aufgehellt
	c *= mix(1.0, mix(0.70, 1.13, smoothstep(0.9, 4.0, tall)), rich);
	c = veil(vivid(c), lit(at));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ROUGHNESS = 1.0;
}
