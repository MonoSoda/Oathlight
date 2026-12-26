shader_type spatial;
render_mode unshaded, cull_disabled;
// Meer der Weltkarte: tuerkis am Ufer, dunkel zum Rand, gemalte Wellen und Schaum.
#include "res://scripts/noise.gdshaderinc"
uniform sampler2D depths : filter_linear, repeat_disable; // Hoehe des Bodens
uniform float reach = 52.0;
uniform float dot_size = 0.2;
varying vec3 own;

void vertex() {
	own = VERTEX;
}

void fragment() {
	vec2 q = (floor(own.xz / dot_size) + 0.5) * dot_size;
	float t = floor(TIME * 8.0) / 8.0;
	float bed = texture(depths, q / (2.0 * reach) + 0.5).r;
	vec2 w = vec2(puff(q * 0.35 + t * 0.12), puff(q * 0.35 - t * 0.10 + 30.0)) - 0.5;
	vec3 c = mix(vec3(0.10, 0.27, 0.56), vec3(0.16, 0.48, 0.74), smoothstep(-3.2, -1.4, bed + w.x));
	c = mix(c, vec3(0.27, 0.72, 0.80), smoothstep(-1.7, -0.6, bed + w.y * 0.6));
	vec2 net = stones(q * 0.34 + w * 1.4 + vec2(t * 0.05, 0.0));
	c += vec3(0.16, 0.22, 0.20) * (1.0 - smoothstep(0.02, 0.07, net.x)) * smoothstep(0.35, 0.6, puff(q * 0.12 + 5.0));
	float ring = fract(bed * 1.3 - t * 0.16 + w.x * 0.7);
	c = mix(c, vec3(0.90, 0.98, 1.0), smoothstep(-1.35, -0.75, bed) * step(0.86, ring) * 0.8);
	c = mix(c, vec3(0.95, 1.0, 1.0), step(-0.62, bed + (puff(q * 1.3 + t * 0.4) - 0.5) * 0.35) * 0.85);
	float rim = length(own.xz);
	c = mix(c, vec3(0.80, 0.94, 1.0), smoothstep(49.6, 51.0, rim + puff(q * 0.9 + t * 0.5) * 1.2) * 0.8);
	if (NORMAL.y < 0.0 && !FRONT_FACING) {
		c *= 1.0;
	}
#if LOOK == 4
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.36) * vec3(0.38, 0.50, 0.50); // dunkles, stilles Wasser
#endif
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
