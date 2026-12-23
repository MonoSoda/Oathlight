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
	c = veil(c, max(lit(at), night * 0.75));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
