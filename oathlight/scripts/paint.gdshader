shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "res://scripts/sight.gdshaderinc"
#include "res://scripts/noise.gdshaderinc"
global uniform float frost; // 1: Winter
uniform float mason = 0.0; // 1: grosse Quader fuer die Burg
varying vec2 at;
varying vec3 own;
varying vec3 stance;
#if LOOK == 4
varying vec2 cut; // Blattbueschel, siehe Crowns.tufted
#endif

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	own = VERTEX;
	stance = NORMAL;
#if LOOK == 4
	cut = UV;
#endif
}

// Maserung im Holz, Fugen im Stein, Schindeln auf Daechern. Grundfarben bleiben.
vec3 worked(vec3 c, float near, float kind) {
	vec3 n = normalize(stance);
	float top = max(max(c.r, c.g), c.b);
	float low = min(min(c.r, c.g), c.b);
	// Laufrichtung der Flaeche: quer und den Hang hinab
	vec3 side = abs(n.y) > 0.97 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n));
	vec2 p = vec2(dot(own, side), dot(own, cross(n, side)));
	float mark = 1.0;
	if (kind < 0.6) {
		// Laub: weiche Bueschel, unten im Schatten
		mark = (0.70 + 0.50 * puff(own.xz * 2.6 + own.y * 1.9)) * (0.80 + 0.35 * puff(p * 7.0)) * mix(0.82, 1.08, smoothstep(-0.4, 0.7, n.y));
		return c * mix(1.0, mark, near);
	}
	if (frost > 0.5 && n.y > 0.25) {
		// Winter: Schneedecke mit weichen Wehen, am Rand schauen die Schindeln hervor
		float row = fract(p.y / 0.30);
		vec3 bare = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))), 0.3) * 0.62 * mix(0.75, 1.05, smoothstep(0.0, 0.4, row));
		float heap = puff(own.xz * 0.9 + 7.0) * 0.6 + puff(own.xz * 2.7) * 0.4;
		vec3 white = mix(vec3(0.74, 0.81, 0.92), vec3(0.93, 0.95, 0.98), smoothstep(0.25, 0.7, heap));
		return mix(c, mix(bare, white, smoothstep(0.30, 0.40, heap)), max(near, 0.6));
	}
	if (mason > 0.5 && top - low < 0.13) {
		// Quader in versetzten Reihen, unten verwittert, oben bemoost
		float row = floor(p.y / 0.8);
		float wide = 1.7 + 0.5 * rnd(vec2(row, 5.0));
		float col = p.x / wide + 0.5 * mod(row, 2.0);
		float gap = min((0.5 - abs(fract(col) - 0.5)) * wide, (0.5 - abs(fract(p.y / 0.8) - 0.5)) * 0.8);
		float who = rnd(vec2(floor(col), row));
		mark = mix(0.60, 1.0, smoothstep(0.03, 0.12, gap)) * (0.84 + 0.30 * who);
		mark *= 1.0 + 0.10 * (1.0 - smoothstep(0.10, 0.22, gap)) * smoothstep(0.06, 0.12, gap);
		mark *= 0.92 + 0.16 * puff(p * 5.0);
		c = mix(c, c * vec3(1.10, 1.02, 0.90), step(0.72, who));
		if (n.y > 0.6 && top < 0.9) {
			c = mix(c, vec3(0.42, 0.58, 0.30) * (0.6 + 0.5 * top), smoothstep(0.52, 0.75, puff(own.xz * 0.9 + 4.0)) * 0.45);
		} else {
			c = mix(c, c * vec3(0.72, 0.80, 0.66), smoothstep(2.6, 0.4, own.y + 1.6 * puff(own.xz * 0.6 + own.y)) * 0.6);
		}
	} else if (top - low < 0.13) {
		// Stein und Putz
		vec2 s = stones(p * 1.5);
		mark = mix(0.70, 1.0, smoothstep(0.02, 0.12, s.x)) * (0.88 + 0.24 * s.y);
		mark *= 0.92 + 0.16 * puff(p * 7.0);
		if (n.y > 0.6 && top < 0.9) {
			// Moos, auf Schnee, Asche und Salz passt es nicht
			float grown = smoothstep(0.50, 0.75, puff(own.xz * 1.1 + 4.0)) * (1.0 - max(frost, max(ash, salt)));
			c = mix(c, vec3(0.42, 0.58, 0.30) * (0.6 + 0.5 * top), grown * 0.45);
		}
	} else if (c.r > c.g && c.g > c.b && top < 0.66 && c.g > 0.3 * c.r) {
		// Holz: Bretter mit Maserung
		vec2 q = abs(n.y) > 0.6 ? p.yx : p;
		float plank = floor(q.x / 0.34);
		float seam = abs(fract(q.x / 0.34) - 0.5) * 2.0;
		mark = (0.88 + 0.22 * rnd(vec2(plank, 3.0))) * mix(1.0, 0.68, smoothstep(0.86, 0.96, seam));
		mark *= 0.88 + 0.22 * puff(vec2(q.x * 16.0, q.y * 1.4));
	} else if (n.y > 0.25 && n.y < 0.95) {
		// Dach: versetzte Schindeln mit Schattenkante
		float row = floor(p.y / 0.30);
		float in_row = fract(p.y / 0.30);
		float col = p.x / 0.36 + 0.5 * mod(row, 2.0);
		float gap = abs(fract(col) - 0.5) * 2.0;
		mark = 0.86 + 0.26 * rnd(vec2(floor(col), row));
		mark *= mix(0.66, 1.08, smoothstep(0.0, 0.35, in_row)) * mix(1.0, 0.76, smoothstep(0.86, 0.97, gap));
	} else {
		mark = 0.92 + 0.16 * puff(p * 4.0);
	}
	return c * mix(1.0, mark, near);
}

#if LOOK > 0
#include "res://scripts/look_paint.gdshaderinc"
#else
void fragment() {
	vec3 c = COLOR.rgb;
	if (fancy > 0.5) {
		// Weit weg blendet das Muster aus, damit nichts flimmert
		float fine = max(fwidth(own.x), max(fwidth(own.y), fwidth(own.z)));
		c = worked(c, 1.0 - smoothstep(0.07 + 0.10 * mason, 0.20 + 0.25 * mason, fine), COLOR.a);
	}
	c = veil(vivid(c), lit(at));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ROUGHNESS = 1.0;
}
#endif
