shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "res://scripts/gust.gdshaderinc"
#include "res://scripts/sight.gdshaderinc"
// Im Pixel-Stil kommt die Bodenfarbe aus einer Karte: weiche, unregelmaessige Raender statt Dreiecke, dazu Halme.
#include "res://scripts/noise.gdshaderinc"
global uniform float pixel_style;
global uniform float pixel_dot;
global uniform float rich;
uniform sampler2D ground_map : filter_linear, repeat_disable;
uniform sampler2D wood : filter_linear, repeat_disable; // 1 = Wald, hier ist man versteckt
uniform sampler2D ways : filter_linear, repeat_disable; // Abstand zum naechsten Weg, 1 = 10 Meter
uniform sampler2D relief : filter_linear, repeat_disable; // Hoehe, fuer weiche Haenge
uniform float size;
uniform float cell;
uniform bool snow;
uniform sampler2D crops : filter_linear, repeat_disable; // 1 = Feld, dazu welche Frucht
uniform bool paved; // Burg: Wege ohne Fahrspuren
varying vec2 at;
varying float up;
varying float tall;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Draussen nicht den Felswall spiegeln, sondern das Land dahinter
	at = fold(w.xz + sign(w.xz) * 12.0 * step(vec2(201.65), abs(w.xz)));
	tall = w.y;
	up = NORMAL.y;
}

float level_at(vec2 p) {
	float cells = size / cell;
	return texture(relief, ((p / size + 0.5) * cells + 0.5) / (cells + 1.0)).r;
}

// Hoch und Ultra: weiche Haenge statt Dreiecke, Grasbueschel, Kiesel, Fels mit Baendern und Lichtspiel unter Wasser
vec3 painted(vec2 q, vec2 grit, float near, out vec3 bump) {
	vec2 e = vec2(cell * 0.6, 0.0);
	vec2 slope = vec2(level_at(q - e.xy) - level_at(q + e.xy), level_at(q - e.yx) - level_at(q + e.yx)) / (2.0 * e.x);
	float steep = length(slope);
	float wave = puff(q * 0.9);
	vec2 warp = vec2(puff(q * 0.7), puff(q * 0.7 + 41.0)) - 0.5;
	vec3 g = texture(ground_map, (q + (warp * 2.4 + grit * 0.5) * cell) / size + 0.5).rgb;
	g = mix(vec3(dot(g, vec3(0.3, 0.59, 0.11))), g, 1.12);
	float green = snow ? 0.0 : smoothstep(0.02, 0.10, g.g - g.r);
	// Wiese: dunkle Bueschel und sonnige Spitzen, dazwischen Klee und winzige Blueten
	float tuft = puff(q * vec2(2.6, 1.9)) * 0.45 + puff(q * vec2(8.0, 4.6) + 11.0) * 0.55;
	float soft = puff(q * 0.33 + 9.0);
	g *= 0.88 + 0.20 * soft;
	g *= mix(1.0, 0.86 + 0.26 * smoothstep(0.25, 0.75, tuft), green * (0.45 + 0.55 * near));
	g = mix(g, g * vec3(1.16, 1.08, 0.70), green * smoothstep(0.55, 0.8, tuft) * 0.5);
	if (near > 0.01 && green > 0.01) {
		// Einzelne Halme: schmale, versetzte Striche mit heller Spitze
		float lane = floor(q.x / 0.085);
		float run = q.y / 0.42 + rnd(vec2(lane, 2.0)) * 9.0;
		float one = rnd(vec2(lane, floor(run)));
		float along = fract(run);
		float blade = step(0.35, one) * smoothstep(0.0, 0.12, along) * (1.0 - smoothstep(0.75, 1.0, along));
		g *= 1.0 + green * near * (blade * mix(0.17, -0.13, along) * (0.6 + 0.8 * one) - 0.03);
	}
	// Grosse Flaechen: satte Mulden und sonnige Kuppen. Erde gibt es nur auf Wegen
	float dale = puff(q * 0.075 + 310.0) * 0.6 + puff(q * 0.19 + 90.0) * 0.4;
	g = mix(g, g * vec3(0.66, 0.84, 0.72), green * smoothstep(0.52, 0.34, dale) * 0.75);
	g = mix(g, g * vec3(1.10, 1.08, 0.80), green * smoothstep(0.56, 0.74, dale) * 0.7);
	float clover = smoothstep(0.62, 0.70, puff(q * 0.42 + 120.0)) * green;
	g = mix(g, g * vec3(0.72, 0.98, 0.86), clover * 0.6);
	vec2 bud = floor(q / 0.10);
	float petal = step(0.988, rnd(bud)) * step(0.55, puff(q * 0.24 + 200.0)) * green * near;
	g = mix(g, rnd(bud + 3.0) < 0.5 ? vec3(0.98, 0.95, 0.86) : (rnd(bud + 8.0) < 0.5 ? vec3(1.0, 0.82, 0.32) : vec3(0.88, 0.66, 0.96)), petal * 0.85);
	if (snow) {
		// Vom Wind geriffelter Schnee mit blauen Mulden
		float drift = puff(q * vec2(0.45, 1.5) + warp * 1.5) * 0.65 + puff(q * vec2(1.6, 4.0)) * 0.35;
		g *= mix(vec3(0.70, 0.77, 0.90), vec3(0.90, 0.92, 0.95), smoothstep(0.25, 0.75, drift));
		g += step(0.988, rnd(bud)) * 0.12 * near;
	}
	// Acker: Furchen mit Stoppeln, am Rand ausgefranst
	vec2 crop = texture(crops, (q + warp * 1.6) / size + 0.5).rg;
	float field = smoothstep(0.42, 0.62, crop.r);
	if (field > 0.01) {
		float furrow = 0.5 + 0.5 * sin((q.y + (puff(q * vec2(0.25, 0.8)) - 0.5) * 0.5) * 5.6);
		vec3 earth = mix(vec3(0.40, 0.27, 0.17), vec3(0.52, 0.37, 0.23), puff(q * 3.0));
		vec3 straw = mix(vec3(0.72, 0.55, 0.24), vec3(0.86, 0.70, 0.34), puff(q * vec2(9.0, 2.0)));
		vec3 bed = mix(earth, straw, smoothstep(0.45, 0.85, furrow + (grit.x + grit.y) * 0.35) * (crop.g > 0.5 ? 0.25 : 0.85));
		bed = mix(bed, earth * 0.72, smoothstep(0.30, 0.02, furrow) * 0.8);
		g = mix(g, snow ? mix(bed, vec3(0.80, 0.86, 0.94), 0.45 + 0.4 * furrow) : bed, field);
	}
	bump = vec3(slope.x, 1.0, slope.y);
	bump.xz += (vec2(puff(q * 0.16 + 20.0), puff(q * 0.16 + 60.0)) - 0.5) * 0.7;
	bump.xz += (vec2(tuft - 0.5, wave - 0.5)) * 0.35 * near;
	// Weg: festgetretene Erde mit Kieseln, Spuren und ausgefranstem Rand
	float cells = size / cell;
	vec2 path = texture(ways, ((q / size + 0.5) * cells + 0.5) / (cells + 1.0)).rg * 10.0;
	float way = path.y;
	float rough = path.x + (puff(q * 0.55 + 3.0) - 0.5) * 1.2 + (puff(q * 2.4) - 0.5) * 0.7 + grit.x * 0.2;
	float dry = smoothstep(-0.35, -0.05, tall);
	float on_way = paved ? dry * (1.0 - smoothstep(3.2, 3.7, rough)) : dry * smoothstep(0.22, 0.78, 1.0 - smoothstep(2.4, 4.6, rough) + (puff(q * 3.1 + 11.0) - 0.5) * 0.55);
	if (paved && tall > 0.4) {
		// Hof und Wehrgaenge: unregelmaessige Platten mit Gras in den Fugen
		float dull = 1.0 - smoothstep(0.07, 0.15, max(max(g.r, g.g), g.b) - min(min(g.r, g.g), g.b));
		if (dull > 0.01) {
			vec2 s = near > 0.01 ? stones(q * 0.62) : stones_far(q * 0.62);
			vec3 flag = mix(vec3(0.60, 0.57, 0.53), vec3(0.50, 0.50, 0.53), s.y) * (0.86 + 0.30 * fract(s.y * 7.0)) * (0.90 + 0.2 * puff(q * 3.0));
			vec3 seam = mix(vec3(0.34, 0.33, 0.30), vec3(0.32, 0.46, 0.20), smoothstep(0.42, 0.6, puff(q * 0.22 + 33.0)));
			g = mix(g, mix(seam, flag, smoothstep(0.05, 0.15, s.x)), dull * 0.92);
		}
	}
	if (paved) {
		g *= 1.0 - 0.22 * dry * (1.0 - smoothstep(3.6, 4.7, rough));
	} else if (!snow) {
		// Trockenes Gras als Saum
		g = mix(g, g * vec3(1.30, 1.02, 0.72), 0.75 * dry * green * (1.0 - smoothstep(4.0, 7.0, rough + (puff(q * 0.9 + 130.0) - 0.5) * 3.0)));
	}
	if (on_way > 0.01) {
		vec3 sand = snow ? mix(vec3(0.60, 0.55, 0.52), vec3(0.70, 0.67, 0.66), wave) : mix(vec3(0.77, 0.64, 0.43), vec3(0.65, 0.52, 0.34), wave);
		sand *= 0.90 + 0.18 * puff(q * 4.5);
		{
			// Kiesel bleiben auch von weit oben sichtbar, dort nur einfacher gerechnet
			vec2 s = near > 0.01 ? stones(q * 2.3) : stones_far(q * 2.3);
			float seen = mix(0.75, 1.0, near);
			float pebble = smoothstep(0.10, 0.22, s.x) * step(0.72, s.y);
			sand = mix(sand, mix(sand, vec3(0.72, 0.68, 0.62), 0.7) * (0.80 + 0.35 * s.y), pebble * seen);
			sand *= 1.0 - 0.20 * smoothstep(0.0, 0.10, s.x) * (1.0 - smoothstep(0.10, 0.22, s.x)) * step(0.72, s.y) * seen;
		}
		sand *= 1.0 - (paved ? 0.0 : 0.20) * smoothstep(0.6, 0.1, abs(way - 1.3 + (puff(q * 1.1) - 0.5) * 0.5)) * smoothstep(0.30, 0.6, puff(q * 0.21 + 60.0));
		g = mix(g, sand, on_way);
	}
	// Fels: Schichten und Risse, oben waechst das Gras darueber
	float rock = smoothstep(0.62, 1.0, steep + (puff(q * 1.3 + 70.0) - 0.5) * 0.5);
	if (rock > 0.01) {
		float band = puff(vec2((q.x + q.y) * 0.35, tall * 2.6));
		vec2 s = stones(vec2((q.x - q.y) * 0.8, tall * 1.1 + (q.x + q.y) * 0.12));
		vec3 r = mix(vec3(0.44, 0.40, 0.42), vec3(0.66, 0.60, 0.56), band);
		r *= mix(0.62, 1.0, smoothstep(0.02, 0.16, s.x)) * (0.86 + 0.26 * s.y);
		if (snow) {
			r = mix(r, vec3(0.80, 0.86, 0.95), 0.35);
		}
		g = mix(g, r, rock);
		bump.xz *= 1.0 - 0.4 * rock;
	}
	return g;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13 + p.y);
}

float cloud(vec2 p) {
	return puff(p);
}

#if LOOK > 0
#include "res://scripts/look_ground.gdshaderinc"
#else
void fragment() {
	vec3 c = vivid(COLOR.rgb);
	bool fine = fancy > 0.5;
	if (fine) {
		float near = 1.0 - smoothstep(45.0, 100.0, -VERTEX.z);
		float grain = pixel_dot * 0.6;
		vec2 dot_at = floor(at / grain);
		vec2 q = (dot_at + 0.5) * grain;
		vec2 grit = vec2(hash(dot_at), hash(dot_at + 17.0)) - 0.5;
		vec3 bump;
		c = painted(q, grit, near, bump);
		c *= 1.0 + grit.x * 0.09 * near;
		if (up > 0.55) {
			NORMAL = normalize((VIEW_MATRIX * vec4(normalize(bump * vec3(0.8, 1.0, 0.8)), 0.0)).xyz);
		}
	} else if (pixel_style > 0.5) {
		float near = 1.0 - smoothstep(38.0, 80.0, -VERTEX.z);
		vec2 dot_at = floor(at / pixel_dot);
		vec2 q = (dot_at + 0.5) * pixel_dot;
		if (up > 0.9) {
			vec2 warp = vec2(cloud(q * 0.7), cloud(q * 0.7 + 41.0)) - 0.5;
			vec2 grit = vec2(hash(dot_at), hash(dot_at + 17.0)) - 0.5;
			vec3 g = texture(ground_map, (q + (warp * 1.9 + grit * 0.8) * cell) / size + 0.5).rgb;
			g = mix(vec3(dot(g, vec3(0.3, 0.59, 0.11))), g, 1.08);
			g *= 0.93 + 0.14 * cloud(q * 0.33 + 9.0);
			// Wege: breit und hell mit weichem Rand, Fahrspuren und dunklem Saum. In der Furt enden sie.
			float cells = size / cell;
			vec2 path = texture(ways, ((q / size + 0.5) * cells + 0.5) / (cells + 1.0)).rg * 10.0;
			float way = path.y;
			float rough = path.x + (cloud(q * 0.55 + 3.0) - 0.5) * 1.1 + grit.x * 0.35;
			float dry = smoothstep(-0.35, -0.05, tall);
			vec3 sand = snow ? mix(vec3(0.60, 0.55, 0.52), vec3(0.68, 0.65, 0.64), cloud(q * 0.9 + 21.0)) : mix(vec3(0.83, 0.71, 0.49), vec3(0.75, 0.62, 0.41), cloud(q * 0.9 + 21.0));
			sand *= 1.0 - (paved ? 0.0 : 0.12) * smoothstep(0.5, 0.1, abs(way - 1.3 + grit.y * 0.2)) * smoothstep(0.35, 0.6, cloud(q * 0.21 + 60.0));
			if (paved) {
				g *= 1.0 - 0.16 * dry * (1.0 - smoothstep(3.7, 4.4, rough));
				g = mix(g, sand, dry * (1.0 - smoothstep(3.3, 3.6, rough)));
			} else {
				g = mix(g, g * vec3(1.22, 1.03, 0.76), (snow ? 0.0 : 0.8) * dry * (1.0 - smoothstep(4.0, 6.5, rough)));
				g = mix(g, sand, dry * smoothstep(0.25, 0.75, 1.0 - smoothstep(2.6, 4.4, rough) + grit.y * 0.7));
			}
			// Halme: zwei Punkte hoch, in lockeren Bueschen
			float green = snow ? 0.25 : smoothstep(0.02, 0.10, g.g - g.r);
			float bush = smoothstep(0.45, 0.75, cloud(q * 0.5 + 77.0));
			float blade = step(0.90 - bush * 0.12, hash(vec2(dot_at.x, floor(dot_at.y * 0.5))));
			g *= 1.0 - blade * 0.17 * green * near;
			g *= 1.0 + (hash(dot_at + 5.0) - 0.5) * 0.10 * near;
			c = g;
			NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.65));
		} else {
			// Fels: senkrechte Risse und waagerechte Baender
			float crack = cloud(vec2((at.x + at.y) * 1.6, tall * 0.35));
			float band = cloud(vec2((at.x - at.y) * 0.3, tall * 2.2) + 13.0);
			c = COLOR.rgb * (0.78 + 0.30 * crack + 0.16 * band);
		}
	}
	if (pixel_style > 0.5 && !paved) {
		// Ufer: Sand und Kies nach der Hoehe statt kantiger Dreiecke
		float shore = 1.0 - smoothstep(-0.30, 0.02, tall + (cloud(at * 0.8 + 30.0) - 0.5) * 0.35);
		if (shore > 0.005) {
			vec2 s = floor(at / 0.24);
			vec3 pebble = mix(vec3(0.70, 0.62, 0.46), vec3(0.52, 0.49, 0.47), smoothstep(0.35, 0.7, cloud(s * 0.55)));
			pebble *= 0.88 + 0.24 * hash(s);
			if (fine) {
				// Runde Kiesel im Sand, am Wasser nass und dunkel, darunter tanzendes Licht
				vec2 k = stones(at * 2.1);
				vec3 beach = mix(vec3(0.80, 0.71, 0.52), vec3(0.70, 0.60, 0.43), cloud(at * 1.7));
				float big = step(0.45, k.y + (cloud(at * 0.6) - 0.5) * 0.8);
				pebble = mix(beach, mix(vec3(0.56, 0.54, 0.54), vec3(0.76, 0.70, 0.62), fract(k.y * 7.0)), big * smoothstep(0.06, 0.16, k.x));
				pebble *= 1.0 - 0.28 * big * (1.0 - smoothstep(0.0, 0.14, k.x));
				pebble *= mix(0.62, 1.0, smoothstep(-0.62, -0.30, tall));
				vec2 sway = vec2(puff(at * 0.9 + TIME * 0.35), puff(at * 0.9 + 50.0 - TIME * 0.3)) * 1.5;
				float net = pow(1.0 - smoothstep(0.0, 0.42, stones(at * 0.85 + sway).x), 3.0) * smoothstep(0.25, 0.7, puff(at * 0.3 + TIME * 0.05));
				pebble += net * vec3(0.26, 0.32, 0.26) * (1.0 - smoothstep(-0.85, -0.6, tall)) * (1.0 - night * 0.7);
			}
			c = mix(c, snow ? mix(pebble, vec3(0.75, 0.80, 0.88), 0.45) : pebble, shore * 0.95);
		}
	}
	if (salt > 0.5) {
		// Salzkruste: helle Platten mit aufgeworfenen Raendern, dazwischen flache Pfuetzen, in denen der Himmel steht
		vec2 s = floor(at / 0.12) * 0.12;
		vec2 bend = (vec2(puff(s * 0.5), puff(s * 0.5 + 40.0)) - 0.5) * 1.6;
		vec2 plate = stones((s + bend) * 0.34);
		vec3 crust = mix(vec3(0.90, 0.86, 0.84), vec3(0.98, 0.92, 0.90), plate.y) * (0.90 + 0.14 * puff(s * 0.7));
		crust = mix(crust, vec3(0.95, 0.80, 0.79), 0.35 * smoothstep(0.45, 0.75, puff(s * 0.05 + 12.0)));
		float ridge = 1.0 - smoothstep(0.02, 0.13, plate.x);
		crust = mix(crust, vec3(1.0, 0.99, 0.97), ridge * 0.9);
		crust *= 1.0 - 0.17 * smoothstep(0.10, 0.17, plate.x) * (1.0 - smoothstep(0.17, 0.32, plate.x));
		float pool = smoothstep(0.57, 0.66, puff(s * 0.085 + 70.0) + (puff(s * 0.6) - 0.5) * 0.10) * (1.0 - ridge * 0.6);
		vec2 way2 = texture(ways, ((at / size + 0.5) * (size / cell) + 0.5) / (size / cell + 1.0)).rg * 10.0;
		float off = smoothstep(2.6, 5.0, way2.x + (puff(s * 0.9) - 0.5) * 1.6);
		vec3 sky = mix(vec3(0.46, 0.55, 0.70), vec3(0.66, 0.72, 0.82), puff(s * vec2(0.25, 0.9) + TIME * 0.05));
		crust = mix(crust, sky, pool * 0.72 * off);
		// Wege: grauer, zertretener Salzmatsch
		vec2 clod = stones(s * 1.5);
		vec3 mud = mix(vec3(0.60, 0.53, 0.51), vec3(0.72, 0.65, 0.63), puff(s * 0.5 + 8.0)) * (0.95 + 0.08 * puff(at * 3.1));
		mud = mix(mud, vec3(0.88, 0.83, 0.81) * (0.86 + 0.2 * clod.y), step(0.62, clod.y) * smoothstep(0.10, 0.20, clod.x) * 0.75); // Salzbrocken
		crust = mix(mud, crust, off);
		c = mix(c, crust, smoothstep(0.60, 0.85, up));
	}
	// Dunkler Waldboden mit klarem Rand, damit man sieht, wo das Versteck beginnt
	float trees = texture(wood, at / size + 0.5).r + (cloud(at * 1.3) - 0.5) * 0.25;
	vec3 leaf = snow ? vec3(0.50, 0.58, 0.68) : mix(vec3(0.13, 0.27, 0.20), vec3(0.24, 0.31, 0.17), cloud(at * 0.9 + 5.0));
	leaf *= 0.88 + 0.24 * hash(floor(at / (fine ? 0.12 : 0.21)));
	if (fine && !snow) {
		leaf = mix(leaf, vec3(0.46, 0.34, 0.16), step(0.86, hash(floor(at / 0.17) + 9.0)) * 0.6); // gefallenes Laub
	}
	c = mix(c, leaf, smoothstep(0.40, 0.52, trees) * 0.88);
	if (rich > 0.1) {
		// Grosse Farbfelder und langsam ziehende Wolkenschatten
		float field = cloud(at * 0.045 + 3.0);
		c *= mix(vec3(1.0), mix(vec3(0.90, 0.98, 1.0), vec3(1.05, 1.02, 0.92), field), rich * (snow ? 0.4 : 1.0));
		float shade = overcast(at) * rich * (1.0 - night);
		c *= fancy > 1.5 ? mix(vec3(1.07, 1.04, 0.96), vec3(0.62, 0.68, 0.80), shade) : vec3(1.0 - shade * 0.17);
	}
	// Eine Boee zieht als heller Schimmer ueber die Wiesen
	c *= 1.0 + 0.10 * breeze(at) * smoothstep(0.0, 0.08, c.g - c.r);
	c = veil(salt > 0.5 ? c * 0.94 : cinder(c), lit(at));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ROUGHNESS = 1.0;
}
#endif
