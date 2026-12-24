shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

#include "res://scripts/sight.gdshaderinc"
global uniform float pixel_style;
global uniform float rich;
uniform float clock; // Spielzeit, steht in der Pause

// INSTANCE_CUSTOM: x = Versatz, y = Lauftempo 0..1, z = kaempft 0..1, w = geduckt 0..1
// UV.x: -1/1 = Bein, 2 = Waffenarm. UV.y = Hoehe des Gelenks.
void vertex() {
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
	vec3 c = COLOR.rgb * mix(1.0, 0.84, pixel_style); // sonst brennt Weiss aus
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	// Nachts behalten die Truppen ihre eigenen Farben, damit man sie weiter unterscheidet
	EMISSION = ALBEDO * night * 0.42;
	// Lichtkante, damit sich die Truppen vom Boden abheben
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5) * rich;
	EMISSION += (ALBEDO * 0.45 + vec3(0.05)) * rim * mix(1.0, 0.6, night);
	ROUGHNESS = 1.0;
}