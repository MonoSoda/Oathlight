// Truppen der Pakete. Die Grundfarben bleiben, damit man jede Truppe wiedererkennt
#define LIGHT_AT (own.xy + own.zz)
#include "res://scripts/look_light.gdshaderinc"

void fragment() {
	vec3 c = COLOR.rgb;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
#if LOOK == 1
	// Grobe Tupfen im selben Mass wie am Boden, unten dunkler
	vec3 n = normalize(stance);
	vec3 d = floor(own / 0.13 - n * 0.2);
	c *= 0.93 + 0.14 * floor(rnd(vec2(d.x + d.z * 7.0, d.y)) * 3.0) / 2.0;
	c = clamp(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.18), 0.0, 1.0);
	c *= mix(0.90, 1.0, smoothstep(0.05, 0.4, max(max(c.r, c.g), c.b) - min(min(c.r, c.g), c.b))); // Weiss brennt sonst aus
	c *= mix(0.80, 1.04, smoothstep(0.0, 0.7, own.y)) * 0.88 * (n.y > 0.5 ? 1.08 : (abs(n.x) > 0.5 ? 0.90 : 1.0));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	EMISSION = ALBEDO * (0.06 + night * 0.42);
#elif LOOK == 2
	// Wie ausgemalt: zwei Toene, ein weicher Verlauf und helles Papier an der Lichtseite
	float wash = puff(vec2(own.x + own.z, own.y) * 3.4);
	c = clamp(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.24), 0.0, 1.0);
	c = mix(c, vec3(1.0, 0.97, 0.92), 0.04 + 0.14 * smoothstep(0.55, 0.70, wash));
	c *= mix(vec3(0.76, 0.72, 0.90), vec3(1.0), smoothstep(0.1, 0.8, own.y)) * 0.92;
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	EMISSION = ALBEDO * (0.10 + night * 0.42);
#elif LOOK == 4
	// Kraeftige Grundfarbe ohne Muster, unten dunkel, schmale warme Lichtkante. So bleibt jede Truppe klar lesbar
	// Gefaerbtes Leinen, Leder und altes Eisen: Weiss wird Knochen, Blau wird Schiefer, Gold wird Messing
	float top = max(max(c.r, c.g), c.b);
	float bare = 1.0 - smoothstep(0.10, 0.22, top - min(min(c.r, c.g), c.b));
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.62);
	c *= mix(vec3(0.86, 0.80, 0.72), vec3(0.66, 0.64, 0.62), bare * smoothstep(0.45, 0.85, top));
	// Falten und Schmutz in groben Tupfen
	float worn = puff(vec2(own.x + own.z * 0.7, own.y * 0.6) * 3.2);
	c *= worn > 0.60 ? 1.06 : (worn < 0.42 ? 0.86 : 1.0);
	c *= own.y < 0.35 ? 0.66 : (own.y < 0.8 ? 0.86 : 1.0);
	c *= FRONT_FACING ? 1.0 : 0.6;
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	EMISSION = ALBEDO * (0.16 + night * 0.34) + (ALBEDO * 0.30 + vec3(0.05, 0.037, 0.02)) * smoothstep(0.25, 0.6, rim);
#else
	// Matter Stoff, dunkler Stahl. Eine kalte Lichtkante hebt jede Figur vom Boden ab
	if (fancy > 0.5) {
		c = flesh > 0.5 ? c * settled(own, normalize(stance)) : finer(c, own, normalize(stance));
	}
	float top = max(max(c.r, c.g), c.b);
	float bare = 1.0 - smoothstep(0.10, 0.2, top - min(min(c.r, c.g), c.b));
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.92);
	c *= mix(vec3(0.95), vec3(0.62, 0.67, 0.74), bare) * mix(0.60, 1.0, smoothstep(0.0, 0.9, own.y));
	wet = bare;
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	EMISSION = ALBEDO * (0.16 + night * 0.36) + (ALBEDO * 0.5 + vec3(0.10, 0.13, 0.16)) * rim;
#endif
	ROUGHNESS = 1.0;
}
