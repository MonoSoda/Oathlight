// Haeuser, Mauern, Holz und Fels der Pakete. at, own und stance kommen aus paint.gdshader
#define LIGHT_AT (own.xy + own.zz)
#include "res://scripts/look_light.gdshaderinc"

#if LOOK == 4
global uniform sampler2D plants : filter_nearest_mipmap, repeat_disable; // gemalte Blaetter, siehe look_sprite.gdshaderinc
#endif

#if LOOK == 4
global uniform sampler2D troop_map : filter_linear, repeat_disable; // 1 = hier steht ein Trupp im Freien (terrain.gd)
#endif

void fragment() {
	vec3 c = COLOR.rgb;
	vec3 n = normalize(stance);
	float fine = max(fwidth(own.x), max(fwidth(own.y), fwidth(own.z)));
	float near = 1.0 - smoothstep(0.07, 0.20, fine);
	float top = max(max(c.r, c.g), c.b);
	float low = min(min(c.r, c.g), c.b);
	bool gray = top - low < 0.13;
	bool timber = !gray && c.r > c.g && c.g > c.b && top < 0.66 && c.g > 0.3 * c.r;
	bool leaf = !gray && c.g > c.r && c.g > c.b * 0.9; // Laub und Moos
	vec3 side = abs(n.y) > 0.97 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n));
	vec2 p = vec2(dot(own, side), dot(own, cross(n, side)));
	bool drift = frost > 0.5 && n.y > 0.25; // Schnee auf dem Dach
	float heap = drift ? puff(own.xz * 0.9 + 7.0) : 0.0;
#if LOOK == 1
	// Grobe Tupfen auf jedem Klotz, Steine und Bretter als Rechtecke. Kraeftige, warme Toene
	vec2 d = floor(p / 0.2);
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, gray ? 1.0 : 1.25);
	float mark = 0.97 + 0.06 * floor(rnd(d) * 3.0) / 2.0;
	if (gray) {
		c *= vec3(0.98, 0.97, 1.04);
		float row = floor(d.y / 3.0);
		vec2 in_stone = vec2(mod(d.x + 3.0 * mod(row, 2.0), 6.0), mod(d.y, 3.0));
		mark *= (0.92 + 0.14 * rnd(vec2(floor((d.x + 3.0 * mod(row, 2.0)) / 6.0), row))) * (in_stone.x < 1.0 || in_stone.y < 1.0 ? 0.80 : 1.0);
	} else if (timber) {
		vec2 b = abs(n.y) > 0.6 ? d.yx : d;
		mark *= (0.90 + 0.20 * rnd(vec2(floor(b.x / 2.0), 3.0))) * (mod(b.x, 2.0) < 1.0 ? 0.88 : 1.0);
	} else if (leaf) {
		mark *= rnd(d + 3.0) > 0.78 ? 1.15 : (rnd(d + 3.0) < 0.22 ? 0.82 : 1.0);
	} else {
		mark *= mod(d.y, 3.0) < 1.0 ? 0.86 : (mod(d.x + floor(d.y / 3.0) * 2.0, 4.0) < 1.0 ? 0.93 : 1.0);
	}
	if (drift && puff(floor(own.xz / 0.4) * 0.4 * 0.9 + 7.0) > 0.36) {
		c = vec3(0.86, 0.92, 1.0);
		mark = 0.96 + 0.06 * rnd(d);
	}
	if (mason > 0.5 && gray) {
		vec2 b = floor(p / vec2(1.6, 0.8) + vec2(0.5 * mod(floor(p.y / 0.8), 2.0), 0.0));
		mark *= 0.82 + 0.30 * floor(rnd(b) * 3.0) / 2.0; // Burg: grosse Quader
	}
	c = clamp(c * mix(1.0, mark, near), 0.0, 1.0);
	c = veil(c, lit(at));
#elif LOOK == 2
	// Flaechige Lasur, unten satter, Fugen und Schindeln nur angedeutet mit Tusche
	c = mix(c, vec3(1.0, 0.95, 0.88), gray ? 0.22 : 0.12);
	c = gray ? c * vec3(1.02, 0.97, 1.06) : mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.22);
	float wash = puff(p * vec2(0.8, 1.1) + n.xz * 7.0);
	float bristle = puff(p * vec2(1.2, 9.0));
	c *= mix(vec3(0.80, 0.78, 0.92), vec3(1.06, 1.04, 0.98), smoothstep(0.40, 0.52, wash));
	c = mix(c, vec3(1.0, 0.98, 0.94), smoothstep(0.70, 0.84, bristle) * 0.35);
	if (drift) {
		c = mix(c, mix(vec3(0.72, 0.78, 0.96), vec3(0.97, 0.97, 1.0), smoothstep(0.46, 0.54, heap)), smoothstep(0.30, 0.38, heap));
	}
	vec2 cell_size = gray ? (mason > 0.5 ? vec2(1.7, 0.8) : vec2(0.95, 0.52)) : (timber ? vec2(0.42, 40.0) : vec2(0.62, 0.46));
	vec2 b = timber && abs(n.y) > 0.6 ? p.yx : p;
	float row = floor(b.y / cell_size.y);
	vec2 s = vec2(b.x / cell_size.x + 0.5 * mod(row, 2.0), b.y / cell_size.y) + (vec2(puff(p * 1.9), puff(p * 1.9 + 9.0)) - 0.5) * 0.22;
	vec2 f = abs(fract(s) - 0.5) * 2.0;
	float some = step(0.42, rnd(floor(s) + 5.0));
	float line = max(smoothstep(0.88, 0.97, f.x), timber ? 0.0 : smoothstep(0.84, 0.95, f.y)) * some * (leaf ? 0.0 : 1.0);
	c = mix(c, vec3(0.24, 0.17, 0.30), line * 0.48 * near);
	if (leaf) {
		float dab = puff(p * 0.7) * 0.7 + puff(p * 2.3) * 0.3 + 0.12 * n.y;
		c *= mix(vec3(0.76, 0.82, 0.98), vec3(1.14, 1.12, 0.92), smoothstep(0.50, 0.56, dab)) * (1.0 - 0.22 * smoothstep(0.05, 0.01, abs(dab - 0.53)));
	}
	c = veil(vivid(c), lit(at));
#elif LOOK == 4
	// Bruchstein mit Moos, dunkles Holz, Reet: wenige Toene, klare Fugen
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.55) * vec3(0.80, 0.74, 0.68);
	float mark = 1.0;
	float moss = puff(p * 0.8 + n.xz * 5.0);
	if (gray) {
		// Quader in Lagen: jeder Stein anders breit, oben und links eine helle Kante, unten eine dunkle Fuge, dazu Risse
		vec2 block = mason > 0.5 ? vec2(1.7, 0.8) : vec2(0.95, 0.52);
		float row = floor(p.y / block.y);
		float col = p.x / block.x + rnd(vec2(row, 1.0));
		float who = rnd(vec2(floor(col * 0.5), row + 7.0));
		float split = 0.35 + 0.30 * who; // zwei Nachbarn teilen sich den Platz ungleich
		float part = fract(col * 0.5);
		vec2 f = vec2(part < split ? part / split : (part - split) / (1.0 - split), fract(p.y / block.y));
		float luck = rnd(vec2(floor(col * 0.5) * 2.0 + step(split, part), row));
		float grit = puff(p * 5.0 + luck * 9.0);
		mark = 0.80 + 0.26 * floor(luck * 4.0) / 3.0 + (grit > 0.62 ? 0.08 : (grit < 0.36 ? -0.10 : 0.0));
		mark *= f.y < 0.13 || f.x < 0.06 ? 0.40 : (f.y > 0.84 ? 1.24 : (f.x < 0.14 ? 1.10 : (f.y < 0.26 || f.x > 0.92 ? 0.78 : 1.0)));
		mark *= luck > 0.66 && abs(f.x - 0.35 - 0.3 * f.y - 0.18 * puff(vec2(f.y * 6.0, luck * 20.0))) < 0.035 ? 0.55 : 1.0;
		c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.5) * vec3(1.16, 1.10, 0.95);
		c *= mix(0.62, 1.0, smoothstep(0.0, 2.2, own.y)); // zum Boden hin dunkler
		c = mix(c, vec3(0.20, 0.30, 0.15), step(0.72, moss) * 0.7 * (1.0 - max(frost, max(ash, salt))));
	} else if (timber) {
		vec2 b = abs(n.y) > 0.6 ? p.yx : p;
		float plank = floor(b.x / 0.34);
		mark = (0.62 + 0.46 * floor(rnd(vec2(plank, 3.0 + floor(b.y / 1.9 + 3.0 * rnd(vec2(plank, 8.0))))) * 4.0) / 3.0) * (fract(b.x / 0.34) < 0.14 ? 0.55 : 1.0) * (puff(vec2(b.x * 9.0, b.y * 1.1)) > 0.58 ? 0.84 : 1.0);
		c *= vec3(0.86, 0.76, 0.68);
	} else if (leaf) {
		// Laubdaecher aus denselben Blattbuescheln wie die Baeume
		vec2 a = own.xz / 0.90;
		// Grosse Kronen oeffnen sich bueschelweise dort, wo dahinter ein Trupp steht
		vec3 ray = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz);
		vec2 behind = at + ray.xz / max(-ray.y, 0.2) * max(own.y, 0.0);
		if (own.y > 0.9 && texture(troop_map, behind / 403.2 + 0.5).r > 0.30 + 0.35 * puff(at * 1.6 + own.y)) {
			discard;
		}
		float inside = 1.0;
		if (cut.x > 50.0) {
			a = cut / 3.0;
			inside = clump(cut);
			if (inside < 0.0) {
				discard;
			}
		}
		float who = rnd(floor(a));
		// Blaetter aus dem gemalten Baum: ein Ausschnitt der Krone je Bueschel
		vec2 crop = vec2(0.36, 0.17) + fract(cut.x > 50.0 ? a : p / 1.5) * vec2(0.28, 0.24);
		vec4 dab = texture(plants, vec2((3.0 + floor(who * 2.99) + crop.x) / 12.0, (1.0 + crop.y) / 3.0));
		float leafy = dab.a > 0.5 && dab.g < 0.5 ? dab.r / dab.a : 0.12;
		float v = 0.62 * leafy + 0.30 * n.y + (moss - 0.5) * 0.45 + (cut.x > 50.0 ? 0.18 : 0.02) - 0.10 * (1.0 - smoothstep(0.02, 0.12, inside));
		c = mix(mix(vec3(0.040, 0.082, 0.062), vec3(0.155, 0.255, 0.115), clamp(v * 2.0, 0.0, 1.0)), vec3(0.560, 0.545, 0.270), clamp(v * 2.0 - 1.0, 0.0, 1.0));
	} else if (n.y > 0.25 && n.y < 0.95) {
		float row = floor(p.y / 0.42);
		float who = rnd(vec2(floor(p.x / 0.5 + 0.5 * mod(row, 2.0)), row));
		mark = (0.66 + 0.28 * who) * (fract(p.y / 0.42) < 0.24 ? 0.58 : 1.0);
		c = mix(c * vec3(0.86, 0.78, 0.74), vec3(0.28, 0.33, 0.17), step(0.62, moss) * 0.75 * (1.0 - max(frost, max(ash, salt))));
	} else {
		mark = 0.84 + 0.12 * step(0.5, moss);
	}
	c = min(c, vec3(0.60, 0.55, 0.47)); // Putz und Fahnen strahlen nicht ueber
	c *= mix(0.80, mark, near) * (own.y < 0.45 ? 0.72 : 1.0);
	if (drift && heap > 0.44) {
		c = heap > 0.60 ? vec3(0.50, 0.55, 0.62) : vec3(0.40, 0.45, 0.53);
	}
	if (COLOR.r > 0.84 && COLOR.g > 0.66 && COLOR.b < 0.56 && own.y > 2.0) {
		c = vec3(1.0, 0.66, 0.26);
		EMISSION = c * 1.2 * lit(at);
	}
	c = veil(c, lit(at));
#else
	// Nasser Stein, dunkles Holz, moosige und schadhafte Daecher
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.60);
	float grime = puff(p * 0.9 + n.xz * 5.0);
	float streak = puff(vec2(p.x * 5.0, p.y * 0.55 + 7.0));
	float mark = 1.0;
	wet = 0.0;
	if (gray) {
		// Grob behauene Quader in Lagen
		vec2 block = mason > 0.5 ? vec2(1.7, 0.8) : vec2(0.86, 0.48);
		float row = floor(p.y / block.y);
		float col = p.x / block.x + rnd(vec2(row, 1.0));
		vec2 f = vec2(abs(fract(col) - 0.5) * 2.0, abs(fract(p.y / block.y) - 0.5) * 2.0);
		float who = rnd(vec2(floor(col), row));
		mark = (0.70 + 0.34 * who) * mix(1.0, 0.42, max(smoothstep(0.80, 0.96, f.x), smoothstep(0.68, 0.92, f.y)));
		c *= vec3(0.70, 0.75, 0.80);
		wet = who * 0.8;
	} else if (timber) {
		vec2 b = abs(n.y) > 0.6 ? p.yx : p;
		float plank = floor(b.x / 0.30);
		mark = (0.62 + 0.36 * rnd(vec2(plank, 3.0))) * mix(1.0, 0.45, smoothstep(0.82, 0.96, abs(fract(b.x / 0.30) - 0.5) * 2.0));
		mark *= 0.80 + 0.36 * puff(vec2(b.x * 14.0, b.y * 1.2));
		c *= vec3(0.66, 0.66, 0.70);
	} else if (leaf) {
		mark = 0.42 + 0.75 * puff(p * vec2(2.2, 1.5)) * (0.5 + puff(p * 6.0));
		c *= vec3(0.62, 0.68, 0.62);
	} else if (n.y > 0.25 && n.y < 0.95) {
		float row = floor(p.y / 0.36);
		float in_row = fract(p.y / 0.36);
		float col = p.x / 0.44 + 0.5 * mod(row, 2.0);
		float who = rnd(vec2(floor(col), row));
		mark = (0.58 + 0.40 * who) * mix(0.45, 1.05, smoothstep(0.0, 0.30, in_row)) * mix(1.0, 0.55, smoothstep(0.84, 0.97, abs(fract(col) - 0.5) * 2.0));
		mark *= who > 0.93 ? 0.45 : 1.0;
		c = mix(c * vec3(0.74, 0.74, 0.80), vec3(0.24, 0.31, 0.19), smoothstep(0.52, 0.70, grime) * 0.7);
		wet = who * 0.7;
	} else {
		c *= vec3(0.80, 0.80, 0.84);
		mark = 0.80 + 0.28 * streak;
	}
	c *= mix(0.80, mark, near) * (0.70 + 0.42 * streak) * mix(0.66, 1.0, smoothstep(0.0, 1.3, own.y));
	if (drift) {
		c = mix(c, mix(vec3(0.42, 0.48, 0.56), vec3(0.74, 0.79, 0.85), heap), smoothstep(0.38, 0.50, heap));
		wet *= 0.3;
	}
	wet *= near * lit(at);
	if (COLOR.r > 0.84 && COLOR.g > 0.66 && COLOR.b < 0.56 && own.y > 2.0) {
		// Laternen und Feuerkoerbe brennen immer
		c = mix(vec3(1.0, 0.46, 0.12), vec3(1.0, 0.86, 0.46), puff(p * 3.0 + TIME * 0.7));
		EMISSION = c * 0.9 * lit(at);
	}
	c = veil(c, lit(at));
#endif
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ROUGHNESS = 1.0;
}
