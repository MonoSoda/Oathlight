shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

#include "res://scripts/sight.gdshaderinc"
#include "res://scripts/noise.gdshaderinc"
#include "res://scripts/detail.gdshaderinc"
#include "res://scripts/stance.gdshaderinc"
varying vec3 own;
varying vec3 stance;
global uniform float pixel_style;
global uniform float rich;
uniform float clock; // Spielzeit, steht in der Pause

// Haltung siehe stance.gdshaderinc. UV.x = 9 sind die alten, festen Zungen am Schwert: Dort brennt jetzt flame.gdshader
void vertex() {
	own = VERTEX;
	stance = NORMAL;
	VERTEX = UV.x > 8.5 ? vec3(0.0) : stance_of(VERTEX, UV, INSTANCE_CUSTOM, clock);
}

#if LOOK > 0
#include "res://scripts/look_soldier.gdshaderinc"
#else
void fragment() {
	vec3 c = COLOR.rgb;
	if (fancy > 0.5) {
		c = finer(c, own, normalize(stance)) * 1.05;
	}
	c *= mix(1.0, 0.84, pixel_style); // sonst brennt Weiss aus
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	// Nachts behalten die Truppen ihre eigenen Farben, damit man sie weiter unterscheidet
	EMISSION = ALBEDO * night * 0.42;
	// Lichtkante, damit sich die Truppen vom Boden abheben
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5) * rich;
	EMISSION += (ALBEDO * 0.45 + vec3(0.05)) * rim * mix(1.0, 0.6, night);
	if (fancy > 0.5) {
		// Metall blitzt in der Sonne
		float bare = 1.0 - smoothstep(0.10, 0.2, max(max(c.r, c.g), c.b) - min(min(c.r, c.g), c.b));
		vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		EMISSION += vec3(1.0, 0.95, 0.8) * pow(max(dot(n, normalize(SUN + v)), 0.0), 24.0) * bare * 0.45 * (1.0 - night);
	}
	ROUGHNESS = 1.0;
}
#endif
