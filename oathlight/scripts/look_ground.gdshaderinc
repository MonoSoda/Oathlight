// Boden der Pakete. Karten und Hilfen kommen aus ground.gdshader
#define LIGHT_AT at
#include "res://scripts/look_light.gdshaderinc"

vec2 path_at(vec2 p) {
	float cells = size / cell;
	return texture(ways, ((p / size + 0.5) * cells + 0.5) / (cells + 1.0)).rg * 10.0;
}

#if LOOK == 1
// Kloetzchenwelt: jedes Feld eine Platte mit heller und dunkler Kante, darauf grobe Tupfen. Waende zeigen bunte Lagen
void fragment() {
	vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float near = 1.0 - smoothstep(70.0, 130.0, -VERTEX.z);
	vec2 inside = at - n.xz * 0.1;
	vec2 tile = floor(inside / cell);
	vec2 q = (tile + 0.5) * cell;
	float luck = rnd(tile + 3.0);
	vec3 g = texture(ground_map, q / size + 0.5).rgb;
	float green = snow ? 0.0 : smoothstep(0.02, 0.10, g.g - g.r);
	float dale = puff(q * 0.055 + 310.0) + (luck - 0.5) * 0.10;
	vec3 turf = dale < 0.40 ? vec3(0.20, 0.56, 0.49) : (dale < 0.58 ? vec3(0.32, 0.67, 0.45) : vec3(0.56, 0.76, 0.38));
	g = mix(g, turf, green * 0.72);
	bool on_way = path_at(q).x < 3.3 && tall > -0.3;
	float grove = step(0.5, texture(wood, q / size + 0.5).r);
	vec2 dots = floor(inside / 0.2);
	vec2 m = mod(dots, 8.0);
	float speckle = (floor(rnd(dots) * 3.0) - 1.0) * near;
	if (n.y > 0.5) {
		vec2 crop = texture(crops, q / size + 0.5).rg;
		if (crop.r > 0.5) {
			// Acker: Reihen aus Erde und Stoppeln
			float row = mod(dots.y, 4.0);
			g = row < 2.0 ? vec3(0.50, 0.34, 0.27) : (crop.g > 0.5 ? vec3(0.62, 0.43, 0.31) : vec3(0.88, 0.70, 0.36));
			g = snow ? mix(g, vec3(0.84, 0.90, 0.98), row < 2.0 ? 0.35 : 0.8) : g;
			green = 0.0;
		} else if (paved && tall > 0.4 && max(max(g.r, g.g), g.b) - min(min(g.r, g.g), g.b) < 0.11) {
			// Burghof: grosse Steinplatten
			vec2 slab = floor(inside / 0.8);
			g = mix(vec3(0.55, 0.54, 0.64), vec3(0.70, 0.67, 0.72), floor(rnd(slab + 5.0) * 3.0) / 2.0);
			g *= 1.0 - 0.18 * max(step(2.5, mod(dots.x, 4.0)), step(2.5, mod(dots.y, 4.0)));
		}
		g *= 0.95 + 0.09 * mod(tile.x + tile.y, 2.0) + speckle * 0.022;
		if (on_way) {
			// Wege: vier Pflasterplatten je Feld
			vec2 slab = floor(inside / 0.8);
			float s = rnd(slab + 11.0);
			g = s < 0.34 ? vec3(0.90, 0.72, 0.50) : (s < 0.7 ? vec3(0.84, 0.64, 0.44) : vec3(0.95, 0.80, 0.60));
			g = snow ? mix(g, vec3(0.62, 0.62, 0.70), 0.75) : g;
			vec2 e = mod(dots, 4.0);
			g *= 1.0 + speckle * 0.03 - 0.17 * max(step(2.5, e.x), step(2.5, e.y));
			g *= 1.0 + 0.10 * (1.0 - step(0.5, min(e.x, e.y)));
		} else if (grove > 0.5) {
			// Waldboden: dunkle Platten mit Laubtupfen, die Kante ist genau die Grenze des Verstecks
			g = snow ? vec3(0.48, 0.58, 0.72) : mix(vec3(0.09, 0.30, 0.30), vec3(0.13, 0.37, 0.29), mod(tile.x + tile.y, 2.0));
			g = mix(g, vec3(0.80, 0.50, 0.20), step(0.95, rnd(dots + 5.0)) * 0.75);
		} else if (tall > -0.2) {
			// Halme und Blueten als kleine Muster
			vec2 k = m - floor(vec2(rnd(tile + 7.0), rnd(tile + 9.0)) * 5.0);
			if (green > 0.5 && luck > 0.45 && luck < 0.90) {
				float blade = (k.y == 0.0 && (k.x == 0.0 || k.x == 2.0)) || (k.y == 1.0 && k.x >= 0.0 && k.x <= 2.0 && k.x != 1.0) || (k.y == 2.0 && k.x == 1.0) ? 1.0 : 0.0;
				g *= 1.0 - 0.20 * blade;
			} else if (green > 0.5 && luck >= 0.90) {
				vec2 c = abs(k - 1.0);
				vec3 petal = rnd(tile + 21.0) < 0.5 ? vec3(1.0, 0.96, 0.86) : (rnd(tile + 21.0) < 0.75 ? vec3(1.0, 0.62, 0.66) : vec3(0.70, 0.66, 1.0));
				g = mix(g, petal, c.x + c.y == 1.0 ? 1.0 : 0.0);
				g = mix(g, vec3(1.0, 0.80, 0.24), c.x + c.y == 0.0 ? 1.0 : 0.0);
			}
		}
		if (tall < -0.2) {
			// Grund unter Wasser und Strand
			g = mix(vec3(0.93, 0.83, 0.58), vec3(0.82, 0.68, 0.48), step(0.5, rnd(floor(inside / 0.4)))) * (tall < -0.75 ? 0.72 : 1.0);
		}
		vec2 f = fract(inside / cell);
		float rim = step(f.x, 0.05) + step(f.y, 0.05) - 1.4 * max(step(0.95, f.x), step(0.95, f.y));
		g *= 1.0 + rim * 0.10 * near;
	} else {
		// Wand: Kloetze in versetzten Reihen, jede Lage eine eigene Farbe
		float row = floor(tall / 0.4 + 0.25 + 0.01);
		float along = (abs(n.x) > 0.5 ? inside.y : inside.x) / 0.8 + 0.5 * mod(row, 2.0);
		float pick = mod(row, 6.0);
		vec3 r = pick < 1.0 ? vec3(0.56, 0.45, 0.53) : (pick < 2.0 ? vec3(0.78, 0.55, 0.42) : (pick < 3.0 ? vec3(0.90, 0.72, 0.50) : (pick < 4.0 ? vec3(0.66, 0.50, 0.50) : (pick < 5.0 ? vec3(0.84, 0.62, 0.45) : vec3(0.48, 0.44, 0.56)))));
		r *= 0.90 + 0.18 * rnd(vec2(floor(along), row));
		vec2 f = vec2(fract(along), fract(tall / 0.4 + 0.25 + 0.01));
		r *= 1.0 + 0.16 * step(0.76, f.y) - 0.18 * max(step(f.y, 0.2), step(0.9, f.x)) * near;
		g = tall < -0.65 ? vec3(0.62, 0.56, 0.46) : mix(r, vec3(0.80, 0.86, 0.96), snow ? 0.45 : 0.0);
		// Oberste Lage: der Rand der Platte
		float lip = floor(level_at(q) / 0.4 + 0.5) * 0.4 - 0.1;
		if (tall > lip - 0.16 && tall > -0.3) {
			g = (on_way ? vec3(0.80, 0.62, 0.42) : (grove > 0.5 ? vec3(0.10, 0.31, 0.28) : (snow ? vec3(0.84, 0.90, 0.98) : turf))) * 0.94;
		}
	}
	// Eckige Wolken ziehen in Rucken ueber das Land
	g *= 1.0 - 0.13 * overcast(q) * rich * (1.0 - night);
	if (salt > 0.5) {
		g = on_way ? g * vec3(0.80, 0.78, 0.82) : mix(vec3(0.90, 0.86, 0.86), vec3(1.0, 0.95, 0.93), mod(tile.x + tile.y, 2.0));
	}
	vec3 c = veil(salt > 0.5 ? g * 0.94 : cinder(g), lit(q));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ROUGHNESS = 1.0;
}
#elif LOOK == 2
const vec3 INK = vec3(0.17, 0.14, 0.30);

// Ein Tuschestrich von a nach b, zum Ende hin duenner
float pen(vec2 p, vec2 a, vec2 b, float wide) {
	vec2 w = b - a;
	float t = clamp(dot(p - a, w) / dot(w, w), 0.0, 1.0);
	return smoothstep(wide * (1.25 - t), wide * 0.3 * (1.25 - t), length(p - a - w * t));
}

// Bilderbuch: Lasuren in wenigen Toenen mit dunklem Farbrand, breite Pinselzuege, ein paar Striche Tusche
void fragment() {
	float near = rich > 0.5 ? 1.0 - smoothstep(55.0, 110.0, -VERTEX.z) : 0.0; // auf Sparsam ohne kleine Zeichen
	vec2 warp = vec2(puff(at * 0.42), puff(at * 0.42 + 41.0)) - 0.5;
	vec2 q = at + warp * 2.6;
	vec3 g = texture(ground_map, q / size + 0.5).rgb;
	float green = snow ? 0.0 : smoothstep(0.02, 0.10, g.g - g.r);
	// Pinselzuege in zwei Richtungen, jede Gegend eine
	float turn = smoothstep(0.44, 0.56, puff(at * 0.09 + 5.0));
	vec2 st = vec2(at.x * 0.92 + at.y * 0.39, at.y * 0.92 - at.x * 0.39);
	vec2 sw = vec2(at.x * 0.80 - at.y * 0.60, at.y * 0.80 + at.x * 0.60);
	float brush = mix(puff(sw * vec2(0.42, 3.1) + warp), puff(st * vec2(0.42, 3.1) + warp), turn);
	st = turn > 0.5 ? st : sw;
	float bristle = puff(st * vec2(0.9, 9.0));
	// Lasur: Stufen eines weichen Feldes, am Rand jeder Stufe sammelt sich die Farbe
	float field = (puff(q * 0.085 + 310.0) * 0.62 + puff(q * 0.21 + 90.0) * 0.38 + (brush - 0.5) * 0.07) * 6.0;
	float step_at = fract(field);
	float tone = (floor(field) + smoothstep(0.0, 0.10, step_at)) / 6.0;
	vec3 turf = mix(vec3(0.33, 0.62, 0.55), vec3(0.62, 0.78, 0.50), smoothstep(0.25, 0.52, tone));
	turf = mix(turf, vec3(0.90, 0.80, 0.42), smoothstep(0.52, 0.80, tone));
	g = mix(mix(vec3(dot(g, vec3(0.3, 0.59, 0.11))), g, 0.9) * 1.12, turf, green * 0.75);
	if (snow) {
		g = mix(vec3(0.66, 0.73, 0.90), vec3(0.86, 0.88, 0.93), smoothstep(0.3, 0.6, tone));
	}
	g *= 1.0 - 0.13 * smoothstep(0.86, 0.99, step_at);
	g *= 0.91 + 0.17 * brush;
	// Trockener Pinsel: das Papier bleibt stehen
	g = mix(g, vec3(0.98, 0.96, 0.92), smoothstep(0.66, 0.80, bristle) * smoothstep(0.50, 0.72, brush) * 0.42);
	vec2 crop = texture(crops, (at + warp * 1.2) / size + 0.5).rg;
	float field_in = smoothstep(0.44, 0.52, crop.r);
	if (field_in > 0.01) {
		// Acker: ein breiter Pinselstrich je Furche
		float lane = fract((at.y + warp.x * 0.8) / 1.12);
		vec3 bed = mix(crop.g > 0.5 ? vec3(0.72, 0.52, 0.38) : vec3(0.88, 0.70, 0.36), vec3(0.50, 0.32, 0.32), smoothstep(0.62, 0.74, lane) * smoothstep(1.0, 0.92, lane));
		bed *= 0.92 + 0.16 * puff(at * vec2(0.5, 5.0));
		g = mix(g, snow ? mix(bed, vec3(0.84, 0.88, 0.95), 0.62) : bed, field_in);
		green *= 1.0 - field_in;
	}
	if (paved && tall > 0.4) {
		// Burghof: Platten, mit der Feder umrissen
		float dull = 1.0 - smoothstep(0.07, 0.15, max(max(g.r, g.g), g.b) - min(min(g.r, g.g), g.b));
		if (dull > 0.01) {
			vec2 s = near > 0.01 ? stones(at * 0.55) : stones_far(at * 0.55);
			vec3 flag = mix(vec3(0.62, 0.58, 0.70), vec3(0.80, 0.74, 0.72), s.y) * (0.94 + 0.10 * brush);
			g = mix(g, mix(vec3(0.38, 0.32, 0.46), flag, smoothstep(0.02, 0.09, s.x)), dull);
		}
	}
	// Weg: helle, warme Lasur mit Bleistiftrand
	vec2 path = path_at(at + warp * 1.4);
	float dry = smoothstep(-0.35, -0.05, tall);
	float rough = path.x + (puff(at * 0.8 + 3.0) - 0.5) * 1.0;
	float on = dry * smoothstep(3.75, 3.45, rough);
	vec3 sand = mix(vec3(0.74, 0.62, 0.45), vec3(0.88, 0.76, 0.56), smoothstep(0.35, 0.65, brush)) * (0.93 + 0.12 * bristle);
	sand = snow ? mix(sand, vec3(0.70, 0.70, 0.80), 0.7) : sand;
	g = mix(g, sand, on);
	float edge = dry * smoothstep(0.34, 0.10, abs(rough - 3.6)) * smoothstep(0.30, 0.55, puff(at * 0.7 + 50.0));
	g = mix(g, vec3(0.62, 0.44, 0.40), edge * 0.62);
	// Tusche: Grasbueschel und Punkte, in lockeren Gruppen
	vec2 box = floor(at / 1.5);
	vec2 p = (fract(at / 1.5) - 0.5) * 1.5 - (vec2(rnd(box + 2.0), rnd(box + 6.0)) - 0.5) * 0.7;
	float who = rnd(box + 9.0);
	if (near > 0.01 && on < 0.3 && green > 0.4 && who < 0.34) {
		float line = pen(p, vec2(0.0, 0.18), vec2(-0.20, -0.22), 0.05) + pen(p, vec2(0.05, 0.18), vec2(0.04, -0.34), 0.05) + pen(p, vec2(0.10, 0.18), vec2(0.30, -0.18), 0.05);
		g = mix(g, vec3(0.16, 0.32, 0.36), min(line, 1.0) * near * 0.75);
	} else if (near > 0.01 && on < 0.1 && green > 0.4 && who > 0.90) {
		// Blueten: runde Farbtupfer
		vec3 petal = who > 0.967 ? vec3(0.98, 0.98, 0.94) : (who > 0.933 ? vec3(0.96, 0.52, 0.52) : vec3(0.98, 0.78, 0.36));
		float r = min(min(length(p), length(p - vec2(0.34, 0.16))), length(p + vec2(0.26, -0.30)));
		g = mix(g, petal, smoothstep(0.17, 0.12, r + (bristle - 0.5) * 0.08));
	}
	// Fels: kuehle Lasur mit Schraffur den Hang hinab
	vec2 e = vec2(cell * 0.6, 0.0);
	float steep = length(vec2(level_at(at - e.xy) - level_at(at + e.xy), level_at(at - e.yx) - level_at(at + e.yx)) / (2.0 * e.x));
	float rock = smoothstep(0.66, 0.92, steep + (puff(at * 1.1 + 70.0) - 0.5) * 0.4);
	if (rock > 0.01) {
		vec3 r = mix(vec3(0.56, 0.52, 0.70), vec3(0.93, 0.84, 0.80), smoothstep(0.35, 0.60, puff(vec2((at.x + at.y) * 0.30, tall * 1.3))));
		float lane = (at.x * 0.86 + at.y * 0.5) * 2.1 + puff(at * 0.9) * 1.6;
		float hatch = smoothstep(0.80, 0.94, abs(fract(lane) - 0.5) * 2.0) * step(0.35, rnd(vec2(floor(lane + 0.5), floor(tall * 0.7 + puff(at * 0.6) * 2.0))));
		g = mix(g, mix(r, INK, hatch * 0.62 * near), rock);
	}
	// Ufer: feuchtes Papier
	float shore = 1.0 - smoothstep(-0.32, 0.0, tall + (puff(at * 0.8 + 30.0) - 0.5) * 0.35);
	g = mix(g, mix(vec3(0.98, 0.90, 0.74), vec3(0.72, 0.80, 0.84), smoothstep(-0.35, -0.9, tall)), shore * 0.9);
	if (salt > 0.5 && rock < 0.5) {
		g = mix(mix(vec3(0.94, 0.86, 0.88), vec3(1.0, 0.98, 0.96), smoothstep(0.3, 0.6, tone)) * (0.94 + 0.1 * brush), sand * 0.86, on);
	}
	// Waldboden: tiefe, kuehle Lasur, scharf begrenzt
	float trees = texture(wood, at / size + 0.5).r + (puff(at * 1.1) - 0.5) * 0.25;
	vec3 leaf = snow ? vec3(0.56, 0.62, 0.80) : mix(vec3(0.13, 0.32, 0.42), vec3(0.24, 0.46, 0.44), smoothstep(0.35, 0.65, brush));
	g = mix(g, leaf, smoothstep(0.42, 0.48, trees) * 0.92);
	g = mix(g, vec3(0.10, 0.18, 0.32), smoothstep(0.09, 0.02, abs(trees - 0.45)) * 0.5);
	vec3 c = veil(cinder(g), lit(at));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.6 * (1.0 - rock)));
	ROUGHNESS = 1.0;
}
#elif LOOK == 4
// Alter Wald: ruhige dunkle Erde, darauf Grasflecken aus gezeichneten Buescheln. Mit Absicht billig zu rechnen
#define DOT (1.52 * pixel_dot) // 0.16 auf Stufe 3 des Reglers

// Ein Bueschel je Feld: Halme verschieden hoch, unten dunkel, Spitzen hell. x = Deckung, y = Hoehe am Halm, z = Zufall
vec3 tuft_at(vec2 p, float wide, float luck) {
	vec2 g = p / vec2(wide, wide * 0.62);
	g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 i = floor(g);
	float who = rnd(i + luck);
	vec2 f = (g - i) * vec2(wide, wide * 0.62);
	float col = floor((f.x - wide * (0.10 + 0.25 * who)) / DOT);
	float many = 3.0 + floor(who * 4.0);
	float high = DOT * (1.0 + floor(rnd(vec2(col, who * 91.0)) * 3.6));
	float y = wide * 0.55 - f.y; // oben im Bild ist -z
	float on = step(0.0, col) * step(col, many) * step(0.0, y) * step(y, high);
	return vec3(on, y / max(high, 0.01), who);
}

void fragment() {
	vec2 q = (floor(at / DOT) + 0.5) * DOT;
	float soft = puff(q * 0.30 + 11.0);
	float big = puff(q * 0.085 + 310.0);
	float mid = puff(q * 0.9 + 70.0);
	float seed = rnd(floor(at / DOT));
	vec3 map = texture(ground_map, (q + (soft - 0.5) * 2.5) / size + 0.5).rgb;
	float green = snow ? 0.0 : smoothstep(0.02, 0.09, map.g - map.r);
	// Erde: zwei nahe Brauntoene, kaum Muster
	vec3 soil = mix(vec3(0.195, 0.168, 0.142), vec3(0.262, 0.226, 0.186), floor((soft * 0.6 + mid * 0.4) * 7.0) / 7.0);
	if (snow) {
		soil = mix(vec3(0.285, 0.330, 0.400), vec3(0.420, 0.470, 0.535), floor((soft * 0.5 + mid * 0.5) * 7.0) / 7.0);
	}
	// Erde lebt von kleinen Dellen: dunkle Mulde, darueber eine helle Kante
	float dent = puff(q * 1.15 + 31.0) * 0.7 + puff(q * 3.1 + 7.0) * 0.3;
	vec2 above = q + vec2(0.20, 0.20);
	float dent_up = puff(above * 1.15 + 31.0) * 0.7 + puff(above * 3.1 + 7.0) * 0.3;
	soil *= 1.0 + clamp(floor((dent - dent_up) * 13.0 + 0.5) * 0.05, -0.10, 0.10);
	soil *= dent < 0.34 ? 0.88 : 1.0;
	vec2 path = path_at(q);
	float fringe = puff(q * vec2(3.4, 1.5) + 5.0); // ausgefranste Raender, wie mit Halmen gezeichnet
	float rough = path.x + (soft - 0.5) * 2.4;
	float dry = step(-0.2, tall);
	float way = dry * floor((1.0 - smoothstep(2.9, 4.1, rough + (fringe - 0.5) * 2.4)) * 3.0 + 0.5) / 3.0;
	float grown = big * 0.62 + mid * 0.16 + soft * 0.22 + (fringe - 0.5) * 0.10 + 0.03;
	float cover = green * (1.0 - way) * floor(smoothstep(0.375, 0.425, grown) * 3.0 + 0.5) / 3.0;
	// Wiese: viele kurze Pinselstriche in vier nahen Gruentoenen, grosse helle und dunkle Flecken
	float stroke = puff(q * vec2(2.2, 5.2)) * 0.55 + puff(q * vec2(5.5, 2.6) + 23.0) * 0.45;
	float shade = floor(clamp(stroke * 0.75 + (soft - 0.5) * 0.9 + 0.12, 0.0, 0.999) * 5.0) / 4.0;
	vec3 low = mix(vec3(0.082, 0.178, 0.128), vec3(0.185, 0.305, 0.150), shade);
	low = mix(low, low * vec3(1.35, 1.12, 0.80), floor(smoothstep(0.50, 0.70, big) * 3.0) / 3.0 * 0.6);
	low *= grown < 0.44 ? 0.80 : 1.0; // dunkler Saum zur Erde hin
	vec3 g = mix(soil, low, cover);
	// Bueschel in zwei Groessen, am Fleckenrand lockerer
	if (green > 0.4 && dry > 0.5) {
		vec3 a = tuft_at(q, 0.96, 0.0);
		vec3 b = tuft_at(q + vec2(0.48, 0.36), 0.72, 17.0);
		vec3 tip = mix(vec3(0.36, 0.42, 0.18), vec3(0.52, 0.52, 0.25), smoothstep(0.40, 0.66, big));
		tip = mix(tip, low * 1.25, smoothstep(0.10, 0.17, fwidth(at.x) + fwidth(at.y) * 0.5)); // von weit oben eine ruhige Flaeche
		if (b.x > 0.5 && b.z < cover * 0.07) {
			g = mix(low * 0.95, tip * 0.72, b.y);
		}
		if (a.x > 0.5 && a.z < cover * 0.09) {
			g = mix(low, tip, a.y);
		}
	}
	// Pfade: ausgetretene, etwas hellere Erde mit flachen Steinplatten
	if (way > 0.02) {
		vec3 worn = snow ? vec3(0.40, 0.37, 0.36) : vec3(0.290, 0.248, 0.202);
		worn *= (0.92 + 0.16 * floor(mid * 4.0) / 3.0) * (1.0 + clamp(floor((dent - dent_up) * 13.0 + 0.5) * 0.05, -0.10, 0.10));
		if (paved || big > 0.46) {
			// Unregelmaessige Platten, in Erde versunken: nur manche schauen heraus
			vec2 s = stones(q * 0.95);
			float who = s.y;
			float slab = step(paved ? 0.10 : 0.70, who) * step(0.11, s.x) * step(rough, paved ? 3.4 : 2.2);
			vec3 rock = mix(vec3(0.285, 0.275, 0.240), vec3(0.385, 0.365, 0.310), fract(who * 9.0)) * (s.x > 0.30 ? 1.06 : 0.86) * (0.92 + 0.16 * floor(fringe * 4.0) / 3.0) * (abs(fract(who * 5.0 + (q.x + q.y * 0.6) * 0.42) - 0.5) < 0.03 ? 0.66 : 1.0);
			worn = mix(worn * (paved ? 0.72 : 1.0), rock, slab);
		}
		g = mix(g, worn, way);
	}
	vec2 crop = texture(crops, (q + (mid - 0.5) * 1.2) / size + 0.5).rg;
	if (crop.r > 0.5) {
		float furrow = sin(q.y * 5.6);
		vec3 bed = mix(vec3(0.150, 0.110, 0.090), crop.g > 0.5 ? vec3(0.265, 0.190, 0.140) : vec3(0.350, 0.260, 0.150), smoothstep(-0.2, 0.7, furrow));
		g = snow ? mix(bed, vec3(0.55, 0.60, 0.66), 0.5) : bed * (0.94 + 0.12 * step(0.6, seed));
	}
	float cliff = up + (mid - 0.5) * 0.10;
	if (cliff < 0.76) {
		// Grobe Bloecke: helle Oberkante, dunkle Fugen, Moos auf den Absaetzen
		float turn = (at.x - at.y) * 0.62 + (soft - 0.5) * 1.1;
		float lay = tall * 0.95 + (mid - 0.5) * 0.5;
		float row = floor(lay);
		float col = turn + rnd(vec2(row, 2.0)) * 3.0;
		vec2 f = vec2(fract(col), fract(lay));
		float who = rnd(vec2(floor(col), row));
		g = mix(vec3(0.200, 0.205, 0.200), vec3(0.330, 0.320, 0.290), who);
		g *= f.y > 0.80 ? 1.42 : (f.y > 0.55 ? 1.10 : (f.y < 0.12 || f.x < 0.07 ? 0.42 : 0.82));
		g = !snow && f.y > 0.66 && soft > 0.52 ? vec3(0.215, 0.265, 0.130) * (0.8 + 0.5 * f.y) : g;
		g = snow && f.y > 0.66 ? vec3(0.62, 0.67, 0.73) : g;
	}
	float shore = tall + (soft - 0.5) * 0.4;
	if (shore < 0.02) {
		// Flache Mulden sind feuchte Erde wie ringsum, erst naeher am Wasser wird daraus heller Sand
		vec3 bank = mix(soil * vec3(0.98, 0.90, 0.82), vec3(0.290, 0.235, 0.165) * (0.92 + 0.16 * floor(mid * 4.0) / 3.0), floor(smoothstep(-0.12, -0.42, shore) * 3.0 + 0.5) / 3.0);
		bank = mix(vec3(0.115, 0.130, 0.125), bank, smoothstep(-0.75, -0.40, shore));
		vec2 grit = stones(q * 1.7);
		g = grit.y > 0.90 && grit.x > 0.16 ? bank * 1.28 : bank;
	}
	if (salt > 0.5) {
		g = mix(vec3(0.345, 0.310, 0.300), vec3(0.455, 0.415, 0.390), floor((mid * 0.5 + soft * 0.5) * 6.0) / 6.0) * mix(1.0, 0.78, way);
	}
	// Unter den Baeumen: fast schwarzes Laub, einzelne rostrote Blaetter
	float trees = smoothstep(0.30, 0.55, texture(wood, q / size + 0.5).r + (mid - 0.5) * 0.35);
	vec3 litter = snow ? vec3(0.26, 0.31, 0.37) : mix(vec3(0.075, 0.095, 0.080), vec3(0.130, 0.125, 0.085), mid);
	litter = !snow && rnd(floor(at / vec2(0.48, 0.32))) > 0.975 ? vec3(0.24, 0.145, 0.085) : litter;
	g = mix(g, litter, trees * 0.92);
	if (fancy > 1.5) {
		// Ultra: Sonne faellt durch das Laubdach, die Flecken wandern langsam
		float leaves = puff(q * 0.26 + vec2(TIME * 0.050, TIME * 0.022)) * 0.6 + puff(q * 0.61 - vec2(TIME * 0.035, 0.0)) * 0.4;
		float spots = floor(smoothstep(0.44, 0.64, leaves) * 6.0 + 0.5) / 6.0;
		g *= mix(mix(vec3(0.84, 0.85, 0.90), vec3(1.26, 1.18, 0.98), spots), mix(vec3(0.84, 0.88, 1.0), vec3(1.10, 1.14, 1.24), spots), night);
	}
	vec3 c = veil(cinder(g), lit(at));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ROUGHNESS = 1.0;
	if (up > 0.7) {
		NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, smoothstep(0.70, 0.90, up))); // Dreiecke im Gelaende verschwinden
	}
}
#else
// Duestere Sage: totes Gras, Schlamm und Pfuetzen, nasses Pflaster, blanke Felsplatten
void fragment() {
	float near = 1.0 - smoothstep(50.0, 105.0, -VERTEX.z);
	vec2 q = (floor(at / 0.07) + 0.5) * 0.07;
	vec2 warp = vec2(puff(q * 0.6), puff(q * 0.6 + 41.0)) - 0.5;
	vec3 g = texture(ground_map, (q + warp * 3.0) / size + 0.5).rgb;
	float flat_part = smoothstep(0.75, 0.95, up);
	float green = snow ? 0.0 : smoothstep(0.02, 0.10, g.g - g.r);
	float tuft = puff(q * vec2(3.0, 1.7)) * 0.5 + puff(q * vec2(8.5, 3.9) + 11.0) * 0.5;
	float big = puff(q * 0.10 + 310.0) * 0.62 + puff(q * 0.31 + 90.0) * 0.38;
	g = mix(vec3(dot(g, vec3(0.3, 0.59, 0.11))), g, 0.35) * vec3(0.78, 0.80, 0.80);
	// Fahles Gras, dazwischen Moos und schwarze Erde
	vec3 grass = mix(vec3(0.25, 0.31, 0.24), vec3(0.54, 0.51, 0.36), smoothstep(0.30, 0.72, tuft * 0.55 + big * 0.45));
	g = mix(g, grass, green * 0.88);
	float mud = smoothstep(0.53, 0.64, 1.0 - big + (tuft - 0.5) * 0.35) * (snow ? 0.25 : 1.0);
	g = mix(g, vec3(0.19, 0.175, 0.17) * (0.85 + 0.35 * tuft), mud * 0.85);
	wet = mud * 0.35;
	vec3 bend = vec3((tuft - 0.5) * 0.5, 1.0, (warp.y) * 0.7);
	vec2 crop = texture(crops, (q + warp * 1.6) / size + 0.5).rg;
	float field = smoothstep(0.42, 0.60, crop.r);
	if (field > 0.01) {
		// Acker: schwarze Erde, in den Furchen steht Wasser
		float furrow = 0.5 + 0.5 * sin((q.y + warp.x * 0.4) * 5.6);
		vec3 bed = mix(vec3(0.13, 0.12, 0.12), crop.g > 0.5 ? vec3(0.27, 0.23, 0.20) : vec3(0.42, 0.36, 0.25), smoothstep(0.35, 0.85, furrow + (tuft - 0.5) * 0.5));
		bed = mix(bed, vec3(0.30, 0.36, 0.41), smoothstep(0.12, 0.04, furrow) * (snow ? 0.0 : 0.8));
		g = mix(g, snow ? mix(bed, vec3(0.66, 0.72, 0.80), 0.55 * furrow) : bed, field);
		wet = mix(wet, 0.5, field);
	}
	// Felsplatten, die aus dem Boden schauen
	float dull = paved && tall > 0.4 ? 1.0 - smoothstep(0.07, 0.15, max(max(g.r, g.g), g.b) - min(min(g.r, g.g), g.b)) : 0.0;
	float bare = (1.0 - field) * smoothstep(0.66, 0.74, puff(q * 0.19 + warp + 150.0) + (tuft - 0.5) * 0.10);
	vec2 path = path_at(at);
	float dry = smoothstep(-0.35, -0.05, tall);
	float rough = path.x + warp.x * 1.8 + (tuft - 0.5) * 0.8;
	float on = dry * smoothstep(3.7, 3.0, rough);
	float cliff = 1.0 - smoothstep(0.62, 0.86, up + (tuft - 0.5) * 0.12);
	bare = max(bare, dull);
	float stone = max(max(bare * (1.0 - on), cliff), on);
	if (stone > 0.01) {
		vec2 p = cliff > 0.5 ? vec2((at.x - at.y) * 0.62, tall * 0.95) : q * mix(paved ? 0.62 : 0.46, 1.15, step(0.5, on));
		vec2 s = near > 0.01 ? stones(p + warp * 0.35) : stones_far(p);
		vec3 r = mix(vec3(0.25, 0.27, 0.30), vec3(0.47, 0.49, 0.51), s.y * 0.75 + 0.25 * tuft);
		r = mix(r, vec3(0.44, 0.40, 0.36) * (0.75 + 0.45 * s.y), on * 0.75);
		float joint = smoothstep(0.03, 0.15, s.x);
		r *= mix(0.40, 1.0, joint);
		r = mix(r, vec3(0.24, 0.30, 0.20), smoothstep(0.56, 0.72, puff(q * 0.8 + 33.0)) * 0.55 * (1.0 - on)); // Moos
		r = snow ? mix(r, vec3(0.70, 0.76, 0.84), 0.35 * (1.0 - cliff)) : r;
		g = mix(g, r, stone);
		wet = mix(wet, (0.35 + 0.65 * s.y) * joint, stone);
		bend.xz = mix(bend.xz, (vec2(s.y, fract(s.y * 7.0)) - 0.5) * 0.42, stone);
	}
	// Pfuetzen spiegeln den bleiernen Himmel, Tropfen ziehen Kreise
	float trees = texture(wood, at / size + 0.5).r + (tuft - 0.5) * 0.30;
	float pool = smoothstep(0.70, 0.725, puff(q * 0.37 + warp * 0.9 + 70.0) + 0.02 * on + (tuft - 0.5) * 0.05) * flat_part * dry * (1.0 - field) * (snow ? 0.0 : 1.0) * (1.0 - smoothstep(0.3, 0.45, trees));
	if (pool > 0.01) {
		vec2 spot = floor(at / 0.9);
		float age = fract(TIME * 0.7 + rnd(spot));
		float ring = length(fract(at / 0.9) - 0.5) * 0.9;
		float ripple = rich < 0.5 ? 0.0 : smoothstep(0.05, 0.0, abs(ring - age * 0.40)) * (1.0 - age) * near;
		vec3 sky = mix(vec3(0.17, 0.21, 0.26), vec3(0.48, 0.56, 0.62), puff(at * vec2(0.35, 1.1) + TIME * 0.04)) + ripple * 0.22;
		g = mix(g, sky, pool * 0.86);
		wet = mix(wet, 1.0, pool);
		bend.xz *= 1.0 - pool * 0.8;
	}
	float shore = 1.0 - smoothstep(-0.30, 0.04, tall + warp.x * 0.35);
	g = mix(g, mix(vec3(0.30, 0.29, 0.28), vec3(0.42, 0.41, 0.39), rnd(floor(at / 0.21))) * mix(0.6, 1.0, smoothstep(-0.7, -0.3, tall)), shore * 0.92);
	if (salt > 0.5) {
		g = mix(vec3(0.52, 0.52, 0.55), vec3(0.72, 0.71, 0.72), tuft) * mix(1.0, 0.72, on);
	}
	vec3 leaf = snow ? vec3(0.40, 0.46, 0.54) : mix(vec3(0.09, 0.12, 0.12), vec3(0.23, 0.21, 0.15), tuft);
	float dark = smoothstep(0.40, 0.50, trees);
	g = mix(g, leaf, dark * 0.9);
	wet *= 1.0 - dark;
	vec3 c = veil(cinder(g), lit(at));
	wet *= lit(at);
	if (up > 0.55) {
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(bend), 0.0)).xyz);
	}
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ROUGHNESS = 1.0;
}
#endif
