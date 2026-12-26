// Wasser der Pakete
#define LIGHT_AT spot.xz
#include "res://scripts/look_light.gdshaderinc"

void fragment() {
	vec2 at = fold(spot.xz);
#if LOOK == 1
	// Platten aus Wasser: drei Tiefen, einzelne Felder blinken auf, am Ufer weisse Kloetze
	vec2 tile = floor(at / 0.8);
	vec2 q = (tile + 0.5) * 0.8;
	float shore = texture(bed, q / 403.2 + 0.5).r;
	float beat = floor(TIME * 2.0) * 0.5;
	float roll = sin(q.x * 0.55 + q.y * 0.9 - beat * 1.5) + sin(q.x * 0.9 - q.y * 0.35 + beat);
	vec3 c = shore < 0.30 ? vec3(0.09, 0.42, 0.72) : (shore < 0.68 ? vec3(0.12, 0.52, 0.76) : vec3(0.22, 0.66, 0.78));
	c *= 0.97 + 0.05 * mod(tile.x + tile.y, 2.0);
	c += step(1.15, roll) * vec3(0.10, 0.12, 0.10);
	float blink = step(0.985, rnd(tile + floor(TIME * 1.3 + rnd(tile + 4.0)) * 3.0));
	c = mix(c, vec3(0.90, 0.98, 1.0), blink * 0.8);
	float foam = step(0.90, shore + 0.05 * step(0.5, fract(rnd(tile) + TIME * 0.35)));
	c = mix(c, vec3(0.94, 0.99, 1.0), foam * 0.9);
	vec2 f = fract(at / 0.8);
	c *= 1.0 + 0.10 * max(step(f.x, 0.08), step(f.y, 0.08)) - 0.08 * max(step(0.92, f.x), step(0.92, f.y));
	c = mix(c, c * vec3(0.62, 0.66, 1.0), night * 0.6);
	c = veil(c, lit(q));
	ALPHA = 0.90;
#elif LOOK == 2
	// Nasse Lasur: Stufen von hell nach satt, breite Wellenzuege, Wellenboegen aus Tusche, weisser Papiersaum
	vec2 warp = vec2(puff(at * 0.35 + TIME * 0.05), puff(at * 0.35 + 40.0 - TIME * 0.04)) - 0.5;
	float shore = texture(bed, (at + warp * 2.4) / 403.2 + 0.5).r;
	float brush = puff(vec2(at.x * 0.35 + warp.x * 2.0, at.y * 2.3 + TIME * 0.10));
	float deep = shore + (brush - 0.5) * 0.30;
	vec3 c = mix(vec3(0.17, 0.42, 0.66), vec3(0.32, 0.62, 0.78), smoothstep(0.34, 0.40, deep));
	c = mix(c, vec3(0.55, 0.80, 0.84), smoothstep(0.70, 0.76, deep));
	c *= 0.95 + 0.10 * brush;
	c = mix(c, vec3(0.97, 0.98, 0.96), smoothstep(0.66, 0.74, brush) * smoothstep(0.50, 0.7, puff(at * 0.16 + 8.0)) * 0.55);
	// Wellenboegen, versetzt in Reihen
	vec2 g = at / vec2(2.9, 1.7) + vec2(TIME * 0.05, 0.0);
	g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 i = floor(g);
	vec2 f = fract(g) - vec2(0.5, 0.25);
	float arc = abs(length(f * vec2(1.0, 0.75)) - 0.24);
	c = mix(c, vec3(0.13, 0.24, 0.50), smoothstep(0.035, 0.012, arc) * step(0.0, f.y) * step(0.62, rnd(i + 3.0)) * 0.62);
	float rim = smoothstep(0.88, 0.91, shore + (brush - 0.5) * 0.10);
	c = mix(c, vec3(0.99, 0.98, 0.95), rim * 0.9);
	c = mix(c, vec3(0.16, 0.30, 0.54), smoothstep(0.022, 0.006, abs(shore + (brush - 0.5) * 0.10 - 0.86)) * 0.55);
	c = mix(c, c * vec3(0.62, 0.62, 0.95), night * 0.6);
	c = veil(c, lit(at));
	ALPHA = 0.94;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
#elif LOOK == 4
	// Dunkler Waldsee: fast schwarz, zum Ufer gruenlich, wenige kurze Lichtstriche
	vec2 q = (floor(at / 0.12) + 0.5) * 0.12;
	float wave = puff(q * vec2(0.55, 2.4) + vec2(TIME * 0.10, -TIME * 0.05));
	float shore = texture(bed, q / 403.2 + 0.5).r + (wave - 0.5) * 0.08;
	vec3 c = mix(vec3(0.050, 0.095, 0.115), vec3(0.130, 0.205, 0.180), floor(smoothstep(0.25, 0.95, shore) * 5.0) / 5.0);
	c *= 0.94 + 0.14 * step(0.54, wave);
	float glint = step(0.695, wave) * step(0.52, puff(q * 0.16 + 8.0 + TIME * 0.03));
	c = mix(c, vec3(0.40, 0.50, 0.46), glint * 0.8);
	if (fancy > 1.5) { // Ultra: Das Ufer spiegelt sich in zitternden Streifen, dazu warmes Licht auf den Wellen
		float sway = puff(vec2(q.x * 0.9 + 0.5 * sin(q.y * 5.0 + TIME * 1.4), q.y * 0.16));
		c = mix(c, vec3(0.135, 0.200, 0.140), smoothstep(0.50, 0.64, sway) * smoothstep(0.15, 0.75, shore) * 0.75);
		float gold = step(0.815, puff(q * vec2(0.8, 3.6) + vec2(-TIME * 0.22, TIME * 0.16)));
		c = mix(c, mix(vec3(0.74, 0.60, 0.40), vec3(0.50, 0.60, 0.80), night), gold * 0.6);
	}
	c = shore > 0.93 ? mix(c, vec3(0.44, 0.46, 0.38), 0.6) : c;
	float shoal = ford_at(q);
	if (shoal > 0.35) {
		vec3 sand = floor(ford_bed(q, vec3(0.56, 0.47, 0.32), vec3(0.32, 0.27, 0.19)) * 14.0 + 0.5) / 14.0;
		float run = puff(vec2(dot(q - ford.xy, ford.zw) * 0.5, dot(q - ford.xy, vec2(-ford.w, ford.z)) * 2.6 - TIME * 1.6));
		sand = mix(sand, vec3(0.62, 0.66, 0.56), step(0.70, run) * 0.7);
		c = shoal > 0.55 ? mix(sand, c, 0.12) : mix(sand, c, 0.55);
	}
	c = mix(c, c * vec3(0.62, 0.70, 1.0), night * 0.6);
	c = veil(c, lit(at));
	ALPHA = 0.94;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
#else
	// Schwarzes Wasser: zieht in langen Schlieren, spiegelt bleiernen Himmel, Dunst liegt darauf
	float shore = texture(bed, at / 403.2 + 0.5).r;
	float h = puff(at * vec2(0.30, 0.9) + vec2(TIME * 0.05, -TIME * 0.12)) * 0.6 + puff(at * vec2(0.9, 2.6) + vec2(-TIME * 0.1, -TIME * 0.25)) * 0.4;
	vec3 c = mix(vec3(0.045, 0.075, 0.09), vec3(0.15, 0.20, 0.20), smoothstep(0.35, 1.0, shore));
	c = mix(c, vec3(0.36, 0.43, 0.48), smoothstep(0.52, 0.70, h) * 0.55);
	c += vec3(0.22, 0.24, 0.24) * smoothstep(0.022, 0.0, abs(h - 0.60)) * 0.6;
	vec2 drop = floor(at / 1.1);
	float age = fract(TIME * 0.8 + rnd(drop));
	c += 0.20 * smoothstep(0.05, 0.0, abs(length(fract(at / 1.1) - 0.5) * 1.1 - age * 0.5)) * (1.0 - age) * step(0.4, rnd(drop + 5.0));
	c = mix(c, vec3(0.52, 0.55, 0.53), smoothstep(0.88, 0.97, shore + (h - 0.5) * 0.14) * 0.55);
	float mist = smoothstep(0.42, 0.75, puff(at * 0.06 + vec2(TIME * 0.05, TIME * 0.02))) * 0.42;
	c = mix(c, vec3(0.50, 0.56, 0.60), mist * (1.0 - 0.5 * night));
	c = veil(c, lit(at));
	ALPHA = 0.95;
	wet = 0.5 * lit(at);
	NORMAL = normalize((VIEW_MATRIX * vec4((h - 0.5) * 0.5, 1.0, (h - 0.5) * 0.3, 0.0)).xyz);
#endif
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
