shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Boden des Titelbilds. COLOR = Wiese, UV.x = Abstand zum Weg in Metern, UV.y = Fels 0..1.
#include "res://scripts/noise.gdshaderinc"
uniform vec3 road = vec3(0.80, 0.68, 0.46);
uniform vec3 stone = vec3(0.56, 0.52, 0.60);
uniform vec3 cap = vec3(0.93, 0.94, 1.0);
uniform float snow = 30.0; // ab dieser Hoehe
uniform float cobble = 0.0;
#include "res://scripts/title_haze.gdshaderinc"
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
	float mid = 1.0 - smoothstep(70.0, 190.0, d);
	float close = 1.0 - smoothstep(22.0, 70.0, d);
#if LOOK == 4
	// Alter Wald: braune Erde, darauf dunkle Grasflecken, wie im Spiel (look_ground.gdshaderinc)
	vec2 r4 = (floor(p / 0.16) + 0.5) * 0.16;
	float soft = puff(r4 * 0.30 + 11.0);
	float big = puff(r4 * 0.085 + 310.0);
	float some = puff(r4 * 0.9 + 70.0);
	float tuft = some;
	vec3 soil = mix(vec3(0.225, 0.165, 0.130), vec3(0.310, 0.230, 0.170), floor((soft * 0.6 + some * 0.4) * 7.0) / 7.0);
	float cover = smoothstep(0.30, 0.50, big * 0.6 + some * 0.4 + 0.04);
	vec3 low = mix(vec3(0.120, 0.170, 0.110), vec3(0.215, 0.255, 0.130), smoothstep(0.35, 0.65, soft));
	c = mix(soil, low, floor(cover * 4.0 + some * 0.8) / 4.8);
	vec2 blade = floor(p / vec2(0.16, 0.34));
	c = mix(c, vec3(0.33, 0.35, 0.18), step(0.80, rnd(blade)) * step(0.3, cover) * close * 0.55);
#else
	// Wiese: grosse Wolken aus hellen und satten Gruentoenen, nie braun
	float big = puff(p * 0.09) * 0.6 + puff(p * 0.31 + 5.0) * 0.4;
	c *= 0.80 + 0.40 * big;
	c = mix(c, c * vec3(1.22, 1.08, 0.74), smoothstep(0.50, 0.80, puff(p * 0.17 + 9.0)) * 0.7);
	// Wiese wie im Spiel (ground.gdshader): Bueschel, einzelne Halme, Klee, Blueten, satte Mulden und sonnige Kuppen
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.92) * vec3(0.72, 0.84, 0.84);
	float tuft = puff(p * vec2(2.6, 1.9)) * 0.45 + puff(p * vec2(8.0, 4.6) + 11.0) * 0.55;
	c *= mix(1.0, 0.74 + 0.48 * smoothstep(0.25, 0.75, tuft), 0.45 * mid + 0.55 * close);
	c = mix(c, c * vec3(1.18, 1.08, 0.70), smoothstep(0.55, 0.8, tuft) * 0.5 * mid);
	float dale = puff(p * 0.075 + 310.0) * 0.6 + puff(p * 0.19 + 90.0) * 0.4;
	c = mix(c, c * vec3(0.62, 0.80, 0.70), smoothstep(0.54, 0.34, dale) * 0.8);
	c = mix(c, c * vec3(1.14, 1.08, 0.80), smoothstep(0.56, 0.74, dale) * 0.7);
	c = mix(c, c * vec3(0.64, 0.92, 0.80), smoothstep(0.58, 0.68, puff(p * 0.42 + 120.0)) * 0.7 * mid);
	c = mix(c, vec3(0.50, 0.40, 0.25) * (0.8 + 0.4 * puff(p * 5.0)), smoothstep(0.66, 0.78, puff(p * 0.36 + 60.0) + (tuft - 0.5) * 0.25) * 0.55 * mid); // ein wenig nackte Erde
	if (close > 0.01) {
		vec2 q = floor(p / 0.035) * 0.035;
		q.x += (puff(p * 1.4) - 0.5) * 0.7 + q.y * 0.18; // Halme stehen nicht in Reih und Glied
		float lane = floor(q.x / 0.06);
		float run = q.y / (0.30 + 0.35 * rnd(vec2(lane, 5.0))) + rnd(vec2(lane, 2.0)) * 9.0;
		float one = rnd(vec2(lane, floor(run)));
		float along = fract(run);
		float straw = step(0.30, one) * smoothstep(0.0, 0.12, along) * (1.0 - smoothstep(0.75, 1.0, along));
		c *= 1.0 + close * (straw * mix(0.17, -0.13, along) * (0.6 + 0.8 * one) - 0.03);
		vec2 bud = floor(p / 0.11);
		float petal = step(0.987, rnd(bud)) * step(0.52, puff(p * 0.24 + 200.0)) * close;
		c = mix(c, rnd(bud + 3.0) < 0.5 ? vec3(0.98, 0.95, 0.86) : (rnd(bud + 8.0) < 0.5 ? vec3(1.0, 0.82, 0.32) : vec3(0.88, 0.66, 0.96)), petal * 0.85);
	}
#endif
	// Verdorbenes Land wie auf der Weltkarte: dunkles Violett, Asche und gluehende Adern
	float blight = 0.0;
	if (foul > 0.0 && waste(p) < 205.0) {
		blight = foul * smoothstep(158.0, 96.0, waste(p) + (puff(p * 0.045 + 20.0) - 0.5) * 70.0 + (puff(p * 0.21) - 0.5) * 16.0);
		vec3 ash = mix(vec3(0.17, 0.12, 0.23), vec3(0.31, 0.22, 0.38), puff(p * 0.23) * 0.6 + tuft * 0.4);
		c = mix(c, ash, blight * 0.94);
	}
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
#if LOOK == 4
		crop = mix(vec3(dot(crop, vec3(0.3, 0.59, 0.11))), crop, 0.62) * vec3(0.66, 0.60, 0.54);
#endif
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
		// Zwei feste Groessen, dazwischen wird ueberblendet. Wuechse das Muster stufenlos mit der Entfernung,
		// floesse der Fels bei jeder Kamerafahrt wie Wasser.
		float wide = smoothstep(60.0, 110.0, d);
		vec2 st = vec2(0.0);
		if (wide < 1.0) {
			st = stones(w * vec2(0.42, 0.26) + puff(w * 0.5) * 0.5) * (1.0 - wide);
		}
		if (wide > 0.0) {
			st += stones(w * vec2(0.12, 0.074) + puff(w * 0.14) * 0.5) * wide;
		}
		vec3 r = mix(stone, vec3(0.27, 0.20, 0.36), blight) * (0.74 + 0.30 * band) * mix(0.62, 1.06, smoothstep(0.02, 0.22, st.x)) * (0.84 + 0.30 * st.y) * (0.88 + 0.24 * puff(w * 2.4));
		r = mix(r, c * 0.8, smoothstep(0.60, 0.80, puff(w * vec2(0.55, 0.22) + 6.0)) * 0.55 * (1.0 - smoothstep(20.0, 60.0, spot.y)));
		r = mix(r, mix(cap, vec3(0.45, 0.38, 0.56), blight), smoothstep(snow, snow + 5.0, spot.y + (puff(p * 0.35) - 0.5) * 12.0));
#if LOOK == 4
		r = mix(vec3(dot(r, vec3(0.3, 0.59, 0.11))), r, 0.45) * vec3(0.60, 0.61, 0.58);
#endif
		c = mix(c, r, hard);
	}
	c = mix(c, mix(cap, vec3(0.45, 0.38, 0.56), blight) * (0.86 + 0.18 * puff(p * 0.3)), smoothstep(snow + 7.0, snow + 17.0, spot.y + (puff(p * 0.22) - 0.5) * 14.0) * smoothstep(0.9, 0.5, UV.y * 0.6)); // Schnee auf den Gipfeln
	// Weg mit ausgefranstem Rand
	float edge = UV.x + (puff(p * 1.3) - 0.5) * 1.5 + grit * 0.5 * near;
	float on = smoothstep(0.35, -0.15, edge);
	if (on > 0.0) {
		vec3 s = road * (0.86 + 0.22 * puff(p * 0.8)) * (1.0 + (crisp > 0.5 ? (puff(p * 7.0) - 0.5) * 0.30 : (rnd(floor(p / 0.17)) - 0.5) * 0.14) * near);
		if (cobble > 0.5) {
			vec2 q = stones(p * 1.15);
			s = road * mix(0.55, 1.0, smoothstep(0.03, 0.14, q.x)) * (0.82 + 0.34 * q.y);
		}
		if (cobble <= 0.5 && close > 0.01) {
			// Festgetretene Erde mit Kieseln
			vec2 k = stones(p * 2.3);
			float pebble = smoothstep(0.10, 0.22, k.x) * step(0.62, k.y);
			s = mix(s, mix(s, vec3(0.72, 0.68, 0.62), 0.7) * (0.80 + 0.35 * k.y), pebble * close);
			s *= 1.0 - 0.24 * smoothstep(0.0, 0.10, k.x) * (1.0 - smoothstep(0.10, 0.22, k.x)) * step(0.62, k.y) * close;
		}
		s *= mix(0.82, 1.0, smoothstep(-0.1, -1.2, edge));
#if LOOK == 4
		s *= vec3(0.50, 0.44, 0.40);
#endif
		c = mix(c, s, on);
	}
#if LOOK == 0
	c = calm(c);
#endif
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	if (blight > 0.0) {
		float vein = 1.0 - abs(puff(p * 0.085 + puff(p * 0.3) * 0.5) * 2.0 - 1.0);
		EMISSION = vec3(0.62, 0.20, 0.95) * smoothstep(0.955, 0.995, vein) * smoothstep(0.5, 1.0, blight) * (1.0 - hard) * 0.75;
	}
	FOG = dim(p, length(VERTEX));
	ROUGHNESS = 1.0;
}
