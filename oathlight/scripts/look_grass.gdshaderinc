// Halme und Blumen der Pakete
#define LIGHT_AT at
#include "res://scripts/look_light.gdshaderinc"

void fragment() {
	vec3 c = COLOR.rgb;
	float bloom = step(0.16, max(c.r, c.b) - c.g); // Blueten behalten mehr Farbe
#if LOOK == 1
	c = clamp(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.3), 0.0, 1.0) * mix(0.82, 1.08, smoothstep(0.0, 0.3, tip));
#elif LOOK == 2
	c = mix(c, vec3(0.62, 0.80, 0.56), 0.35 * (1.0 - bloom)) * mix(vec3(0.66, 0.74, 0.92), vec3(1.10, 1.06, 0.96), smoothstep(0.0, 0.4, tip));
#elif LOOK == 4
	c = bloom > 0.5 ? mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.45) * vec3(0.86, 0.80, 0.62) : mix(vec3(0.125, 0.170, 0.095), vec3(0.500, 0.500, 0.270), floor(smoothstep(0.02, 0.42, tip) * 4.0) / 4.0);
#else
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.30 + 0.25 * bloom) * vec3(0.80, 0.78, 0.68) * mix(0.55, 1.05, smoothstep(0.0, 0.5, tip));
	wet = 0.0;
#endif
	c *= 1.0 + 0.24 * blow * smoothstep(0.0, 0.4, tip);
	c = veil(cinder(c), lit(at));
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = 1.0;
	ROUGHNESS = 1.0;
}
