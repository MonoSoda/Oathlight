#include "res://scripts/look.gdshaderinc"
// Dunkelheit ausserhalb der Sicht, kraeftigere Farben und die Nacht. Gilt fuer alles, was fest auf der Karte steht.
global uniform sampler2D sight_a : filter_linear, repeat_disable;
global uniform sampler2D sight_b : filter_linear, repeat_disable;
global uniform float sight_mix;
global uniform float night;

global uniform float ash;
global uniform float salt;
global uniform float moor;

// Vulkanland: Gruen verbrennt zu grauer, warmer Asche
vec3 cinder(vec3 c) {
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(0.86, 0.68, 0.70) * g, ash * 0.80);
	// Moor: Laub und Gras matt, braun und oliv
	c = mix(c, vec3(0.74, 0.76, 0.58) * (0.10 + 0.95 * g), moor * 0.58);
	// Salzland: alles Gruen bleicht aus
	return mix(c, vec3(0.93, 0.88, 0.86) * (0.42 + 0.62 * g), salt * 0.72);
}

// Hinter dem Kartenrand laeuft das Land gespiegelt weiter
vec2 fold(vec2 p) {
	return sign(p) * (201.6 - abs(201.6 - abs(p)));
}

float lit(vec2 at) {
	vec2 uv = fold(at) / 403.2 + 0.5;
	return mix(texture(sight_a, uv).r, texture(sight_b, uv).r, sight_mix);
}

#if LOOK == 1
vec3 vivid(vec3 c) {
	return clamp(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.35), 0.0, 1.0);
}

vec3 veil(vec3 c, float light) {
	return mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))) * vec3(0.20, 0.34, 0.46) + vec3(0.01, 0.04, 0.07), c, light);
}
#elif LOOK == 2
vec3 vivid(vec3 c) {
	return clamp(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.15), 0.0, 1.0);
}

// Was man nicht sieht, ist noch nicht ausgemalt: graue Bleistiftzeichnung auf Papier
vec3 veil(vec3 c, float light) {
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	return mix(vec3(0.58, 0.57, 0.62) * (0.52 + 0.62 * g), c, light);
}
#elif LOOK == 4
vec3 vivid(vec3 c) {
	return clamp(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.85), 0.0, 1.0);
}

vec3 veil(vec3 c, float light) {
	return mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))) * vec3(0.30, 0.40, 0.46) + vec3(0.010, 0.018, 0.024), c, light);
}
#elif LOOK == 3
vec3 vivid(vec3 c) {
	return clamp(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.70), 0.0, 1.0);
}

vec3 veil(vec3 c, float light) {
	return mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))) * vec3(0.42, 0.49, 0.57) + vec3(0.022, 0.028, 0.036), c, light);
}
#else
vec3 vivid(vec3 c) {
	return clamp(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.28), 0.0, 1.0);
}

vec3 veil(vec3 c, float light) {
	vec3 dim = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.5) * mix(vec3(0.30, 0.34, 0.48), vec3(0.66, 0.56, 0.62), ash);
	return mix(dim, c, light);
}
#endif
