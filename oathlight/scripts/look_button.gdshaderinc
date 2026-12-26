// Knoepfe und Regler der Pakete: 1 Bauklotz, 2 gemaltes Schild, 3 geschmiedete Eisenplatte, 4 altes Brett
void fragment() {
	vec2 full = room + 2.0 * pad;
	vec2 p = UV * full - full * 0.5;
	p.y -= down * 1.5;
	float aa = max(fwidth(p.y), 0.001);
	vec3 tone = mix(hue, vec3(dot(hue, vec3(0.3, 0.59, 0.11))) * 0.75, off * 0.85);
	tone = mix(tone, tone * 1.25 + 0.06, down);
	float lift = p.y / room.y;
	vec2 half_room = room * 0.5;
	vec2 gem = p - vec2((room.y - room.x) * 0.5 + 4.0, 0.0);
	vec4 o = vec4(0.0);
#if LOOK == 1
	// Klotz mit Stufenecken, heller Oberkante, dickem Sockel und groben Tupfen
	vec2 q = abs(p) - half_room + 1.0;
	float d = max(max(q.x, q.y), min(max(q.x + 9.0, q.y + 4.5), max(q.x + 4.5, q.y + 9.0)));
	vec2 qs = abs(p - vec2(0.0, 5.0)) - half_room + 1.0;
	o.a = 0.45 * smoothstep(aa, -aa, max(max(qs.x, qs.y), min(max(qs.x + 9.0, qs.y + 4.5), max(qs.x + 4.5, qs.y + 9.0))));
	vec3 face = mix(vec3(0.13, 0.24, 0.34), tone * vec3(0.80, 0.78, 0.82), 0.62 + 0.30 * main);
	vec2 dots = floor(p / 4.5);
	face *= 0.96 + 0.08 * floor(r1(dots + floor(seed * 7.0)) * 3.0) / 2.0;
	o = over(o, vec3(0.05, 0.11, 0.17), smoothstep(aa, -aa, d));
	float in_d = smoothstep(aa, -aa, d + 2.6);
	o = over(o, face, in_d);
	float high = step(p.y, -half_room.y + 8.0);
	float base = step(half_room.y - 10.0, p.y);
	o = over(o, mix(face, vec3(1.0), 0.42), in_d * high * (1.0 - down));
	o = over(o, face * 0.55, in_d * base * (1.0 - down));
	if (bare < 0.5) {
		// Platz fuer das Zeichen: ein kleiner, eingelassener Klotz
		vec2 g = abs(gem) - room.y * 0.33;
		float b = max(g.x, g.y);
		o = over(o, face * 0.45, smoothstep(aa, -aa, b));
		o = over(o, tone * 1.05 + 0.04, smoothstep(aa, -aa, b + 2.5));
	}
#elif LOOK == 2
	// Mit breitem Pinsel gemalt: Streifen laufen aus, eine Tuschelinie laeuft nicht ganz genau darum
	float shake = (nz(p * 0.055 + seed) - 0.5) * 5.0;
	vec2 q = abs(p) - half_room + 11.0;
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - 9.0;
	float hair = nz(vec2(p.x * 0.012 + seed, p.y * 0.55));
	float ends = smoothstep(half_room.x - 18.0, half_room.x, abs(p.x)) * (hair - 0.28) * 17.0;
	float body_d = d + max(ends, 0.0) + shake * 0.35;
	float in_d = smoothstep(aa * 1.5, -aa * 1.5, body_d);
	vec3 paint = mix(tone * vec3(0.52, 0.50, 0.62), tone * vec3(0.78, 0.74, 0.80), smoothstep(0.35, 0.62, hair));
	paint = mix(paint, vec3(0.22, 0.20, 0.40), 0.30 * (1.0 - main));
	paint *= 1.0 - 0.22 * smoothstep(-6.0, -1.0, body_d); // Farbe sammelt sich am Rand
	paint = mix(paint, vec3(1.0, 0.97, 0.90), smoothstep(0.80, 0.93, nz(vec2(p.x * 0.03 - seed, p.y * 0.85))) * 0.20);
	o = over(o, vec3(0.99, 0.97, 0.93), smoothstep(aa, -aa, d - 3.0 + shake * 0.5) * 0.94);
	o = over(o, paint, in_d);
	float press = 0.5 + 0.9 * nz(p * 0.05 + 9.0);
	o = over(o, vec3(0.15, 0.11, 0.26), smoothstep(aa, -aa, abs(d - 1.2 + shake * 0.55) - press) * 0.95);
	if (bare < 0.5) {
		float b = length(gem) - room.y * 0.38 + shake * 0.35;
		o = over(o, vec3(0.99, 0.95, 0.86), smoothstep(aa, -aa, b));
		o = over(o, mix(tone, vec3(1.0), 0.34) * (0.92 + 0.16 * hair), smoothstep(aa, -aa, b + 3.0));
		o = over(o, vec3(0.15, 0.11, 0.26), smoothstep(aa, -aa, abs(b) - press * 0.6) * 0.9);
	}
#elif LOOK == 4
	// Altes Brett aus groben Bildpunkten, Eisen an den Enden, der Name steht in warmem Licht
	p = (floor(p / 3.0) + 0.5) * 3.0;
	gem = p - vec2((room.y - room.x) * 0.5 + 4.0, 0.0);
	vec2 q = abs(p) - half_room + 1.0;
	float d = max(max(q.x, q.y), min(max(q.x + 6.0, q.y + 3.0), max(q.x + 3.0, q.y + 6.0)));
	o.a = 0.55 * step(max(q.x, abs(p.y - 5.0) - half_room.y), 1.0);
	o = over(o, vec3(0.035, 0.035, 0.045), step(d, 0.0));
	float plank = floor((p.y + half_room.y) / max(room.y / 3.0, 1.0));
	float grain_line = nz(vec2(p.x * 0.035 + plank * 7.0 + seed, floor(p.y / 3.0) * 1.7));
	vec3 wood = mix(vec3(0.17, 0.13, 0.10), vec3(0.29, 0.22, 0.15), floor(grain_line * 4.0) / 3.0);
	wood = mix(wood, tone * 0.52, 0.18 + 0.34 * main);
	wood *= fract((p.y + half_room.y) / max(room.y / 3.0, 1.0)) < 0.13 ? 0.55 : 1.0;
	o = over(o, wood, step(d, -3.0));
	o = over(o, wood * 1.7 + 0.03, step(d, -3.0) * step(p.y, -half_room.y + 6.0) * (1.0 - down));
	o = over(o, wood * 0.5, step(d, -3.0) * step(half_room.y - 7.0, p.y));
	float band = step(half_room.x - 21.0, abs(p.x)) * step(abs(p.x), half_room.x - 9.0) * step(d, -3.0) * step(0.0, bare + step(0.0, p.x) - 0.5);
	o = over(o, vec3(0.30, 0.32, 0.33) * (p.y < -half_room.y * 0.4 ? 1.35 : 0.85), band);
	o = over(o, vec3(0.62, 0.63, 0.58), band * step(abs(abs(p.y) - half_room.y * 0.5), 2.0) * step(abs(abs(p.x) - half_room.x + 15.0), 2.0));
	if (bare < 0.5) {
		vec2 g = abs(gem) - room.y * 0.31;
		float b = max(max(g.x, g.y), g.x + g.y + 6.0);
		o = over(o, vec3(0.04, 0.04, 0.05), step(b, 0.0));
		o = over(o, tone * (gem.y < 0.0 ? 0.78 : 0.56), step(b, -3.0));
	}
#else
	// Eisen: gehaemmert, kantig, mit Nieten. Nur ein Spalt Glut traegt die Farbe
	vec2 q = abs(p) - half_room + 1.0;
	float d = max(max(q.x, q.y), (q.x + q.y + 9.0) * 0.7071);
	o = vec4(0.0, 0.0, 0.0, 0.7 * smoothstep(7.0, -3.0, d - 3.0));
	float dent = nz(p * 0.11 + seed * 3.0);
	float slope = dent - nz((p + vec2(1.4, 1.8)) * 0.11 + seed * 3.0);
	vec3 iron = mix(vec3(0.17, 0.185, 0.205), vec3(0.075, 0.08, 0.095), smoothstep(-0.5, 0.5, lift));
	iron = iron * (0.86 + 0.28 * dent) + slope * 0.22 + 0.04 * (nz(p * vec2(0.06, 0.9)) - 0.5);
	iron = mix(iron, tone * 0.22 + 0.03, 0.22 + 0.42 * main);
	float in_d = smoothstep(aa, -aa, d);
	o = over(o, vec3(0.02, 0.022, 0.028), in_d);
	o = over(o, iron, smoothstep(aa, -aa, d + 2.0));
	float bevel = smoothstep(aa, -aa, abs(d + 3.0) - 0.9);
	o = over(o, mix(vec3(0.52, 0.56, 0.60), vec3(0.10, 0.11, 0.13), smoothstep(-0.45, 0.45, lift) * (1.0 - down)) * (0.8 + 0.4 * dent), bevel);
	// Glut im Spalt unten
	float slit = abs(p.y - half_room.y + 8.5);
	float run = smoothstep(half_room.x - 12.0, half_room.x - 34.0, abs(p.x));
	float heat = 0.75 + 0.25 * nz(vec2(p.x * 0.07 - TIME * 0.8, seed));
	o.rgb += tone * (exp(-slit * 0.34) * 0.55 + exp(-slit * 0.10) * 0.16) * run * heat * in_d * (1.0 + 0.8 * down) * (1.0 - 0.7 * off);
	o = over(o, mix(tone, vec3(1.0, 0.92, 0.75), 0.45) * heat, smoothstep(aa, -aa, slit - 0.9) * run * (1.0 - 0.8 * off));
	// Nieten
	vec2 rivet = abs(p) - half_room + 10.0;
	float b = length(rivet) - 2.6;
	o = over(o, vec3(0.03), smoothstep(aa, -aa, b - 1.0) * step(bare, 0.5 + step(p.x, 9999.0)));
	o = over(o, mix(vec3(0.50, 0.53, 0.56), vec3(0.14, 0.15, 0.17), smoothstep(-2.0, 2.0, p.y - sign(p.y) * (half_room.y - 10.0))), smoothstep(aa, -aa, b));
	if (bare < 0.5) {
		float c = length(gem) - room.y * 0.37;
		o = over(o, vec3(0.02), smoothstep(aa, -aa, c - 1.0));
		o = over(o, mix(vec3(0.46, 0.49, 0.53), vec3(0.12, 0.13, 0.15), smoothstep(-0.4, 0.4, lift)), smoothstep(aa, -aa, c));
		o = over(o, tone * (0.30 + 0.40 * smoothstep(0.5, -0.4, lift)), smoothstep(aa, -aa, c + 3.0));
	}
#endif
	COLOR = vec4(o.rgb, o.a * mix(1.0, 0.92, off) * COLOR.a);
}
