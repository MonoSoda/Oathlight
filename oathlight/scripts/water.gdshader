shader_type spatial;
render_mode diffuse_lambert, specular_disabled, shadows_disabled;
#include "res://scripts/sight.gdshaderinc"
global uniform float rich;
uniform sampler2D bed : filter_linear, repeat_disable; // 0 = tief, 1 = Ufer
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float ripple = sin(at.x * 1.3 + TIME * 0.8) * sin(at.y * 1.1 - TIME * 0.6) * sin((at.x + at.y) * 0.45 + TIME * 0.3);
	vec3 c = vec3(0.08, 0.62, 0.74) + smoothstep(0.55, 0.9, ripple) * mix(vec3(0.16), vec3(0.35, 0.5, 0.75), night);
	float thick = 0.78;
	if (rich > 0.1) {
		float shore = texture(bed, at / 336.0 + 0.5).r;
		vec3 deep = mix(vec3(0.03, 0.36, 0.60), vec3(0.16, 0.74, 0.76), smoothstep(0.25, 0.95, shore));
		// Stroemung: lange, schmale Glanzlichter
		float run = sin(at.x * 2.1 + sin(at.y * 0.35 + TIME * 0.5) * 1.6) * sin(at.y * 0.55 - TIME * 1.1 + sin(at.x * 0.8));
		c = mix(c, deep + smoothstep(0.72, 0.95, run) * mix(vec3(0.20), vec3(0.30, 0.42, 0.6), night), rich);
		// Schaum am Ufer
		float edge = shore + 0.05 * sin(at.x * 1.7 + TIME * 0.9) + 0.05 * sin(at.y * 1.9 - TIME * 0.7);
		float foam = smoothstep(0.86, 0.94, edge) * (1.0 - smoothstep(1.0, 1.1, edge));
		c = mix(c, vec3(0.88, 0.97, 0.96), foam * 0.75 * rich);
		thick = mix(0.90, 0.66, smoothstep(0.3, 0.95, shore)) + foam * 0.2;
	}
	c = veil(c, lit(at));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = thick;
}
