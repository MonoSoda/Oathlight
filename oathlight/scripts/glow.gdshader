shader_type spatial;
render_mode unshaded;
#include "res://scripts/sight.gdshaderinc"
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

// Kristalle und Pilze leuchten nachts auch im Dunkeln
void fragment() {
	vec3 c = mix(vivid(COLOR.rgb), COLOR.rgb + 0.12, night);
#if LOOK == 4
	// Tuerkise Pilze glimmen warm wie kleine Laternen, Kristalle bleiben kalt
	c = COLOR.g > COLOR.b * 0.88 && COLOR.g > COLOR.r ? mix(vec3(0.70, 0.32, 0.12), vec3(1.0, 0.74, 0.36), smoothstep(0.4, 0.9, COLOR.g)) : c * 0.85;
	c *= mix(0.55, 1.05, floor(clamp(dot(NORMAL, VIEW), 0.0, 1.0) * 4.0 + 0.5) / 4.0);
#endif
	c = veil(c, max(lit(at), night * 0.75));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
