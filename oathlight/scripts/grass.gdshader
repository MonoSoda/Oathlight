shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://scripts/sight.gdshaderinc"
// Halme und Blumen, die sich im Wind wiegen. Sie werden nach den dunklen Raendern gezeichnet und bleiben so weich.
#include "res://scripts/noise.gdshaderinc"
varying vec2 at;
varying float tip;

void vertex() {
	tip = VERTEX.y;
	at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz;
	float t = TIME * 1.5 + at.x * 0.23 + at.y * 0.17;
	float push = (sin(t) + 0.4 * sin(t * 2.7)) * 0.16 * VERTEX.y;
	VERTEX.x += push;
	VERTEX.z += push * 0.5;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (fancy > 0.5) {
		c *= mix(0.76, 1.12, smoothstep(0.0, 0.45, tip));
		c *= 0.92 + 0.16 * puff(at * 0.25);
	}
	c = veil(vivid(c), lit(at));
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = 1.0;
	ROUGHNESS = 1.0;
}
