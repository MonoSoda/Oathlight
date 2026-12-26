#include "res://scripts/look.gdshaderinc"
// Gemeinsame Muster fuer die schoenen Grafikstufen (fancy: 0 = aus, 1 = Hoch, 2 = Ultra).
global uniform float fancy;
const vec3 SUN = vec3(-0.396, 0.766, 0.507); // Richtung zur Sonne, wie in daylight.gd

float rnd(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13 + p.y);
}

// Weiches Rauschen aus einer vorberechneten Karte (Gfx.prepare). Selbst gerechnet kostet es ein Vielfaches.
global uniform sampler2D grain_map : filter_linear, repeat_enable;

float puff(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return textureLod(grain_map, (i + f + 0.5) / 256.0, 0.0).r;
}

// Ziehende Wolken: 0 = Sonne, 1 = Schatten
float overcast(vec2 p) {
#if LOOK == 1
	p = floor(p / 3.2) * 3.2 + floor(TIME * 1.5) * vec2(-1.6, 0.0); // eckig und in Rucken
	return step(0.60, puff(p * 0.034) * 0.65 + puff(p * 0.090) * 0.35);
#endif
	return smoothstep(0.52, 0.72, puff(p * 0.021 + vec2(TIME * 0.018, TIME * 0.011)) * 0.65 + puff(p * 0.052 + vec2(TIME * 0.03, 0.0)) * 0.35);
}

// Steine: x = Abstand zur Fuge, y = Zufallswert des Steins
// Dieselben Steine, nur mit vier statt neun Proben: reicht aus der Ferne
vec2 stones_far(vec2 p) {
	vec2 i = floor(p - 0.5);
	float a = 9.0;
	float b = 9.0;
	float who = 0.0;
	for (int k = 0; k < 4; k++) {
		vec2 q = i + vec2(float(k & 1), float(k >> 1));
		float d = length(q + 0.15 + 0.7 * vec2(rnd(q), rnd(q + 31.7)) - p);
		if (d < a) {
			b = a;
			a = d;
			who = rnd(q + 7.3);
		} else if (d < b) {
			b = d;
		}
	}
	return vec2(b - a, who);
}

vec2 stones(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = 9.0;
	float b = 9.0;
	float who = 0.0;
	for (int z = -1; z <= 1; z++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(z));
			vec2 q = i + o;
			float d = length(o + 0.15 + 0.7 * vec2(rnd(q), rnd(q + 31.7)) - f);
			if (d < a) {
				b = a;
				a = d;
				who = rnd(q + 7.3);
			} else if (d < b) {
				b = d;
			}
		}
	}
	return vec2(b - a, who);
}

// Alter Wald: Laubbueschel mit fuenf bis sieben Lappen auf einer Karte von 3 x 3. Unter 0 liegt ausserhalb
float clump(vec2 cut) {
	vec2 i = floor(cut / 3.0);
	vec2 f = fract(cut / 3.0) - 0.5;
	float who = fract(sin(dot(i, vec2(12.9898, 78.233))) * 43758.5453);
	float a = atan(f.y, f.x);
	return 0.43 + 0.035 * cos(a * (5.0 + floor(who * 2.99)) + who * 20.0) + 0.028 * cos(a * 13.0 + who * 9.0) - length(f);
}
