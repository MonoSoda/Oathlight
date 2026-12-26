shader_type spatial;
render_mode unshaded, shadows_disabled;
// Wasser des Titelbilds: spiegelt den Himmelsverlauf und zieht eine Glitzerbahn zur Sonne oder zum Mond.
// UV.x = Abstand zum Ufer in Metern, UV.y = Laufrichtung (0 See, 1 Fluss/Fall)
#include "res://scripts/noise.gdshaderinc"
uniform vec3 deep = vec3(0.05, 0.25, 0.45);
uniform vec3 sky = vec3(0.6, 0.8, 0.95);
uniform vec3 far_sky = vec3(1.0, 0.8, 0.6);
uniform vec3 shine = vec3(1.0, 0.9, 0.7);
uniform vec3 sun = vec3(0.0, 0.3, -1.0);
uniform float sparkle = 1.0;
varying vec3 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float swell(vec2 p) {
	return puff(p * vec2(0.55, 0.9) + vec2(TIME * 0.22, TIME * 0.31)) + 0.6 * puff(p * vec2(1.2, 2.1) + vec2(-TIME * 0.35, TIME * 0.42)) + 0.35 * puff(p * vec2(2.6, 4.4) + vec2(TIME * 0.5, TIME * 0.7));
}

void fragment() {
	vec2 p = spot.xz;
	p /= 1.0 + smoothstep(40.0, 150.0, -spot.z) * 0.9; // hinten groessere Wellen, damit nichts flimmert. Nicht nach dem Abstand zur Kamera, sonst fliesst das Muster beim Flug
	float s = swell(p);
	vec2 lean = vec2(s - swell(p + vec2(0.2, 0.0)), s - swell(p + vec2(0.0, 0.2)));
	vec3 n = normalize(vec3(lean.x, 1.0, lean.y));
	vec3 v = normalize(CAMERA_POSITION_WORLD - spot);
	float skin = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 1.7);
	vec3 r = reflect(-v, n);
	vec3 c = mix(deep, mix(far_sky, sky, smoothstep(0.02, 0.45, r.y)), clamp(0.18 + skin, 0.0, 0.92));
	c *= 0.90 + 0.18 * smoothstep(0.6, 1.4, s);
	vec3 l = normalize(sun);
	float lane = exp(-pow(abs(r.x / max(-r.z, 0.05) - l.x / max(-l.z, 0.05)) * 3.4, 1.4)); // Bahn unter dem Gestirn
	c += shine * lane * sparkle * (0.22 + 0.95 * smoothstep(0.98, 1.30, s));
	c += shine * 0.5 * sparkle * step(0.985, rnd(floor(p * 3.0) + floor(TIME * 2.0 + rnd(floor(p * 3.0)) * 7.0))) * lane;
	// Schaum am Ufer
	float e = UV.x + (puff(spot.xz * 1.6 + TIME * 0.2) - 0.5) * 0.8;
	c = mix(c, vec3(0.95) * max(sky, vec3(0.45)), smoothstep(0.55, 0.15, e) * 0.65);
#if LOOK == 4
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.45) * vec3(0.44, 0.56, 0.56);
#endif
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
