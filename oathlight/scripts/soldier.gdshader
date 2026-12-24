shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

#include "res://scripts/sight.gdshaderinc"
#include "res://scripts/noise.gdshaderinc"
#include "res://scripts/detail.gdshaderinc"
varying vec3 own;
varying vec3 stance;
global uniform float pixel_style;
global uniform float rich;
uniform float clock; // Spielzeit, steht in der Pause

// INSTANCE_CUSTOM: x = Versatz, y = Lauftempo 0..1, z = kaempft 0..1, w = geduckt 0..1
// UV.x: -1/1 = Bein, 2 = Waffenarm. UV.y = Hoehe des Gelenks.
void vertex() {
	own = VERTEX;
	stance = NORMAL;
	float walk = INSTANCE_CUSTOM.y;
	float fight = INSTANCE_CUSTOM.z;
	float beat = clock * 9.0 + INSTANCE_CUSTOM.x;
	float hit = sin(clock * 7.0 + INSTANCE_CUSTOM.x * 9.0);
	float a = abs(UV.x) < 1.5 ? sin(beat) * walk * UV.x * 0.65 : fight * (1.0 + 0.55 * hit);
	float y = VERTEX.y - UV.y;
	float z = VERTEX.z;
	VERTEX.y = UV.y + y * cos(a) - z * sin(a);
	VERTEX.z = y * sin(a) + z * cos(a) + fight * max(hit, 0.0) * 0.3;
	VERTEX.y += abs(cos(beat)) * 0.06 * walk;
	VERTEX.y *= 1.0 - 0.28 * INSTANCE_CUSTOM.w;
	VERTEX.z += VERTEX.y * 0.18 * INSTANCE_CUSTOM.w;
}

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