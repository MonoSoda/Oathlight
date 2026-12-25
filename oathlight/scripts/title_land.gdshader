shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Boden des Titelbilds. COLOR = Wiese, UV.x = Abstand zum Weg in Metern, UV.y = Fels 0..1.
#include "res://scripts/noise.gdshaderinc"
uniform vec3 road = vec3(0.80, 0.68, 0.46);
uniform vec3 stone = vec3(0.56, 0.52, 0.60);
uniform vec3 cap = vec3(0.93, 0.94, 1.0);
uniform float snow = 30.0; // ab dieser Hoehe
uniform float cobble = 0.0;
uniform float crisp = 0.0; // weiche Uebergaenge statt Kaestchen
varying vec3 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	vec2 p = spot.xz;
	float d = -VERTEX.z;
	float near = 1.0 - smoothstep(14.0, 60.0, d);
	vec3 c = COLOR.rgb;
	// Wiese: grosse Wolken aus hellen und satten Gruentoenen, nie braun
	float big = puff(p * 0.09) * 0.6 + puff(p * 0.31 + 5.0) * 0.4;
	c *= 0.80 + 0.40 * big;
	c = mix(c, c * vec3(1.22, 1.08, 0.74), smoothstep(0.50, 0.80, puff(p * 0.17 + 9.0)) * 0.7);
	// Mittlere Entfernung: Grasbueschel und Flecken, sonst liegt dort eine glatte Flaeche
	float mid = 1.0 - smoothstep(70.0, 190.0, d);
	c *= 1.0 + ((puff(p * 1.5 + 3.0) - 0.5) * 0.34 + (puff(p * vec2(3.6, 3.0)) - 0.5) * 0.30 * (1.0 - smoothstep(40.0, 110.0, d))) * mid;
	c = mix(c, c * vec3(0.70, 0.82, 0.66), smoothstep(0.62, 0.74, puff(p * 0.8 + 21.0)) * 0.7 * mid);
	c = mix(c, c * vec3(0.80, 0.84, 0.90), smoothstep(16.0, 42.0, d) * (1.0 - smoothstep(0.35, 0.65, 1.0 - COLOR.a))); // hinten satter statt grell
	// Aecker mit Furchen und Hecken
	float farm = smoothstep(0.35, 0.65, 1.0 - COLOR.a);
	if (farm > 0.0) {
		vec2 q = vec2(p.x * 0.92 + p.y * 0.39, p.y * 0.92 - p.x * 0.39);
		q += (puff(p * 0.2) - 0.5) * 1.6;
		vec2 lot = floor(q / vec2(9.0, 6.5));
		vec2 in_lot = fract(q / vec2(9.0, 6.5));
		float who = rnd(lot + 3.0);
		vec3 crop = who < 0.34 ? vec3(0.86, 0.68, 0.30) : (who < 0.58 ? vec3(0.47, 0.62, 0.25) : (who < 0.80 ? vec3(0.52, 0.38, 0.26) : vec3(0.70, 0.72, 0.32)));
		float rows = rnd(lot + 8.0) < 0.5 ? q.x : q.y;
		crop *= 1.0 + sin(rows * 7.0) * 0.16 * (1.0 - smoothstep(45.0, 110.0, d));
		crop *= 0.88 + 0.24 * puff(p * 1.9);
		vec2 rim = min(in_lot, 1.0 - in_lot) * vec2(9.0, 6.5);
		float hedge = smoothstep(0.65, 0.35, min(rim.x, rim.y) + (puff(p * 1.7) - 0.5) * 0.5);
		crop = mix(crop, vec3(0.24, 0.40, 0.20) * (0.8 + 0.5 * puff(p * 3.0)), hedge);
		c = mix(c, crop, farm);
	}
	vec2 cell = floor(vec2(p.x / 0.11, p.y / 0.26));
	float grit = crisp > 0.5 ? (puff(p * vec2(9.0, 5.0)) - 0.5) * 1.1 : rnd(cell) - 0.5;
	c *= 1.0 + grit * 0.24 * near;
	// Fels: kantig, mit Baendern
	float hard = smoothstep(0.36, 0.56, UV.y + (puff(p * 0.9) - 0.5) * 0.34);
	if (hard > 0.0) {
		vec3 flat_n = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
		flat_n = dot(flat_n, VIEW) < 0.0 ? -flat_n : flat_n;
		NORMAL = normalize(mix(NORMAL, flat_n, hard * 0.65));
		vec2 w = vec2(spot.x * 0.8 + spot.z * 0.6, spot.y); // an der Wand entlang
		float band = puff(vec2(spot.y * 1.1 + puff(p * 0.2) * 3.0, 2.0));
		float grow = 1.0 + smoothstep(40.0, 160.0, d) * 3.0;
		vec2 st = stones(w * vec2(0.42, 0.26) / grow + puff(w * 0.5 / grow) * 0.5);
		vec3 r = stone * (0.74 + 0.30 * band) * mix(0.62, 1.06, smoothstep(0.02, 0.22, st.x)) * (0.84 + 0.30 * st.y) * (0.88 + 0.24 * puff(w * 2.4));
		r = mix(r, c * 0.8, smoothstep(0.60, 0.80, puff(w * vec2(0.55, 0.22) + 6.0)) * 0.55 * (1.0 - smoothstep(20.0, 60.0, spot.y)));
		r = mix(r, cap, smoothstep(snow, snow + 5.0, spot.y + (puff(p * 0.35) - 0.5) * 12.0));
		c = mix(c, r, hard);
	}
	c = mix(c, cap * (0.86 + 0.18 * puff(p * 0.3)), smoothstep(snow + 7.0, snow + 17.0, spot.y + (puff(p * 0.22) - 0.5) * 14.0) * smoothstep(0.9, 0.5, UV.y * 0.6)); // Schnee auf den Gipfeln
	// Weg mit ausgefranstem Rand
	float edge = UV.x + (puff(p * 1.3) - 0.5) * 1.5 + grit * 0.5 * near;
	float on = smoothstep(0.35, -0.15, edge);
	if (on > 0.0) {
		vec3 s = road * (0.86 + 0.22 * puff(p * 0.8)) * (1.0 + (crisp > 0.5 ? (puff(p * 7.0) - 0.5) * 0.30 : (rnd(floor(p / 0.17)) - 0.5) * 0.14) * near);
		if (cobble > 0.5) {
			vec2 q = stones(p * 1.15);
			s = road * mix(0.55, 1.0, smoothstep(0.03, 0.14, q.x)) * (0.82 + 0.34 * q.y);
		}
		s *= mix(0.82, 1.0, smoothstep(-0.1, -1.2, edge));
		c = mix(c, s, on);
	}
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ROUGHNESS = 1.0;
}
