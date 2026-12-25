shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

#include "res://scripts/sight.gdshaderinc"
#include "res://scripts/noise.gdshaderinc"
#include "res://scripts/detail.gdshaderinc"
varying vec3 own;
varying vec3 stance;
varying float blaze; // Eidfeuer am Schwert des Hauptmanns
global uniform float pixel_style;
global uniform float rich;
uniform float clock; // Spielzeit, steht in der Pause

// INSTANCE_CUSTOM: x = Versatz, y = Lauftempo 0..1, z = kaempft 0..1, w = geduckt 0..1
// UV.x: -1/1 = Bein, 2 = Waffenarm. UV.y = Hoehe des Gelenks.
void vertex() {
	own = VERTEX;
	stance = NORMAL;
	blaze = step(8.5, UV.x);
	if (blaze > 0.5) {
		// Die Spitzen der Zungen wehen staerker als ihr Ansatz
		vec3 lick = vec3(sin(clock * 11.0 + VERTEX.y * 5.0), sin(clock * 13.0 + VERTEX.y * 7.0), cos(clock * 9.0 + VERTEX.y * 6.0));
		VERTEX += lick * vec3(0.04, 0.06, 0.04) * smoothstep(1.6, 2.6, VERTEX.y);
	}
	float walk = INSTANCE_CUSTOM.y;
	float fight = INSTANCE_CUSTOM.z;
	float beat = clock * 9.0 + INSTANCE_CUSTOM.x;
	float hit = sin(clock * 7.0 + INSTANCE_CUSTOM.x * 9.0);
	float a = abs(UV.x) < 1.5 ? sin(beat) * walk * UV.x * 0.65 : fight * (1.0 + 0.55 * hit);
	// Wer ruhig steht, regt sich ab und zu, jeder fuer sich: umschauen, Waffe heben, Gewicht verlagern, wippen
	float calm = (1.0 - walk) * (1.0 - fight) * (1.0 - INSTANCE_CUSTOM.w);
	float spin = 0.0;
	float sway = 0.0;
	float hop = 0.0;
	if (calm > 0.5) {
		float turn = clock * 0.10 + fract(INSTANCE_CUSTOM.x * 7.313) * 5.0;
		float part = fract(turn) / 0.32; // von zehn Sekunden gut drei
		if (part < 1.0) {
			float pick = fract(sin(floor(turn) * 12.9 + INSTANCE_CUSTOM.x * 78.2) * 43758.5);
			float g = smoothstep(0.0, 0.2, part) * (1.0 - smoothstep(0.8, 1.0, part));
			if (pick < 0.34) {
				spin = sin(part * 6.283) * 0.6 * g;
			} else if (pick < 0.58) {
				a -= step(1.5, abs(UV.x)) * g * (0.42 + 0.10 * sin(part * 25.0));
			} else if (pick < 0.82) {
				sway = sin(part * 6.283) * 0.075 * g;
			} else if (pick < 0.92) {
				hop = abs(sin(part * 12.566)) * 0.10 * g;
			}
		}
	}
	float y = VERTEX.y - UV.y;
	float z = VERTEX.z;
	VERTEX.y = UV.y + y * cos(a) - z * sin(a);
	VERTEX.z = y * sin(a) + z * cos(a) + fight * max(hit, 0.0) * 0.3;
	VERTEX.y += abs(cos(beat)) * 0.06 * walk + hop;
	VERTEX.x += max(VERTEX.y, 0.0) * sway;
	float s = spin; // die ganze Figur, sonst verbiegen sich Schilde
	VERTEX.xz = vec2(VERTEX.x * cos(s) + VERTEX.z * sin(s), VERTEX.z * cos(s) - VERTEX.x * sin(s));
	VERTEX.y *= 1.0 - 0.28 * INSTANCE_CUSTOM.w;
	VERTEX.z += VERTEX.y * 0.18 * INSTANCE_CUSTOM.w;
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (fancy > 0.5 && blaze < 0.5) {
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
	if (blaze > 0.5) {
		ALBEDO *= 0.35;
		EMISSION = (OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2))) * (0.95 + 0.12 * sin(clock * 17.0 + own.y * 4.0));
	}
	ROUGHNESS = 1.0;
}