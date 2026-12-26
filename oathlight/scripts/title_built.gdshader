shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Mauern, Daecher, Zelte und Holz des Titelbilds: Fugen, Schindeln, Maserung. Muster wie in paint.gdshader.
#include "res://scripts/noise.gdshaderinc"
uniform vec3 own_light = vec3(0.0);
uniform float scale = 1.0;
uniform float crisp = 0.0;
uniform float raw = 0.0; // 1: Naturstein ohne Fugen
varying vec3 own;
varying vec3 stance;

void vertex() {
	own = VERTEX;
	stance = NORMAL;
}

vec3 worked(vec3 c, float near) {
	vec3 n = normalize(stance);
	float top = max(max(c.r, c.g), c.b);
	float low = min(min(c.r, c.g), c.b);
	vec3 side = abs(n.y) > 0.97 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n));
	vec3 q3 = own / scale;
	vec2 p = vec2(dot(q3, side), dot(q3, cross(n, side)));
	float mark = 1.0;
	if (raw > 1.5) {
		// Zelttuch: Bahnen mit Naht und weichen Falten
		float turn = atan(n.x, n.z) * 8.0 / 6.283;
		mark = 0.90 + 0.12 * sin(p.x * 5.0 + sin(p.y * 1.3)) + 0.05 * puff(p * 9.0);
		mark *= mix(0.72, 1.0, smoothstep(0.0, 0.05, abs(fract(turn) - 0.5)));
	} else if (raw > 0.5) {
		mark = 0.80 + 0.26 * puff(p * 2.3) + 0.14 * puff(p * 7.0);
		c = mix(c, vec3(0.40, 0.56, 0.26), smoothstep(0.45, 0.70, puff(own.xz * 1.7 + 4.0) + n.y * 0.25 - 0.12) * 0.75);
	} else if (top - low < 0.16) {
		// Quader in versetzten Reihen
		float row = floor(p.y / 0.55);
		float col = p.x / 1.1 + 0.5 * mod(row, 2.0);
		float gap = min(abs(fract(col) - 0.5) * -2.0 + 1.0, (0.5 - abs(fract(p.y / 0.55) - 0.5)) * 1.1);
		mark = mix(0.66, 1.0, smoothstep(0.02, 0.10, gap)) * (0.84 + 0.30 * rnd(vec2(floor(col), row)));
		mark *= 0.92 + 0.16 * puff(p * 5.0);
		if (n.y > 0.6 && top < 0.9) {
			c = mix(c, vec3(0.42, 0.58, 0.30) * (0.6 + 0.5 * top), smoothstep(0.50, 0.75, puff(own.xz * 1.1 + 4.0)) * 0.5);
		}
	} else if (c.r > c.g && c.g > c.b && top < 0.66 && c.g > 0.3 * c.r) {
		vec2 q = abs(n.y) > 0.6 ? p.yx : p;
		float plank = floor(q.x / 0.34);
		float seam = abs(fract(q.x / 0.34) - 0.5) * 2.0;
		mark = (0.88 + 0.22 * rnd(vec2(plank, 3.0))) * mix(1.0, 0.68, smoothstep(0.86, 0.96, seam));
		mark *= 0.88 + 0.22 * puff(vec2(q.x * 16.0, q.y * 1.4));
	} else if (n.y > 0.25 && n.y < 0.95) {
		float row = floor(p.y / 0.42);
		float in_row = fract(p.y / 0.42);
		float col = p.x / 0.5 + 0.5 * mod(row, 2.0);
		float gap = abs(fract(col) - 0.5) * 2.0;
		mark = 0.86 + 0.26 * rnd(vec2(floor(col), row));
		mark *= mix(0.66, 1.08, smoothstep(0.0, 0.35, in_row)) * mix(1.0, 0.76, smoothstep(0.86, 0.97, gap));
	} else {
		mark = 0.92 + 0.16 * puff(p * 4.0);
	}
	return c * mix(1.0, mark, near);
}

void fragment() {
	vec3 c = COLOR.rgb;
	float fine = max(fwidth(own.x), max(fwidth(own.y), fwidth(own.z))) / scale;
	c = worked(c, 1.0 - smoothstep(0.10, 0.28, fine));
#if LOOK == 4
	{
		float v = dot(c, vec3(0.3, 0.59, 0.11));
		c = mix(vec3(v), c, 0.55) * vec3(0.70, 0.64, 0.58);
		c *= 0.86 + 0.28 * floor(puff(vec2(own.x + own.z, own.y) * 0.8) * 5.0) / 5.0; // verwittert
	}
#endif
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	EMISSION = ALBEDO * own_light;
	ROUGHNESS = 1.0;
}
