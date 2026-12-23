shader_type spatial;
render_mode diffuse_lambert, specular_disabled, shadows_disabled;
#include "res://scripts/sight.gdshaderinc"
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float ripple = sin(at.x * 1.3 + TIME * 0.8) * sin(at.y * 1.1 - TIME * 0.6) * sin((at.x + at.y) * 0.45 + TIME * 0.3);
	vec3 c = vec3(0.08, 0.62, 0.74) + smoothstep(0.55, 0.9, ripple) * mix(vec3(0.16), vec3(0.35, 0.5, 0.75), night);
	c = veil(c, lit(at));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = 0.78;
}
