shader_type sky;
#include "res://scripts/look.gdshaderinc"
// Himmel des Titelbilds: Verlauf, Sonne oder Mond, gemalte Wolkentuerme, Sterne, Milchstrasse, Unheil ueber der dunklen Feste.
uniform vec3 c0; // Horizont
uniform vec3 c1;
uniform vec3 c2;
uniform vec3 c3; // Zenit
uniform float lift = 1.0; // groesser: der Verlauf liegt tiefer
uniform vec3 hi; // Wolken im Licht
uniform vec3 lo; // Wolken im Schatten
uniform vec3 orb;
uniform vec3 at;
uniform float disc = 0.045;
uniform float glare = 1.0;
uniform float stars = 0.0;
uniform float moon = 0.0; // 1: Mond mit Flecken statt Sonne
uniform float cover = 0.5; // wie viele Wolken
uniform float bank = 0.30; // so hoch reichen die Wolkentuerme
uniform vec3 omen_at = vec3(0.6, 0.05, -1.0);
uniform vec4 omen = vec4(0.0);
uniform float clock = 0.0;

float h(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13 + p.y);
}
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float puffs(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 5; i++) {
		// abs macht daraus runde Ballen
		v += a * (1.0 - abs(n(p) * 2.0 - 1.0));
		p = p * 2.07 + 7.3;
		a *= 0.5;
	}
	return v;
}
float heap(vec2 p, float y, float top) {
	float x = p.x + (n(p * vec2(1.1, 1.7)) - 0.5) * 1.3 + (n(p * 4.3) - 0.5) * 0.35; // sonst stehen gerade Kanten in der Luft
	float hill = n(vec2(x * 0.55, 3.0)) * 0.65 + n(vec2(x * 1.3, 9.0)) * 0.35;
	return puffs(p) * 0.62 + hill * 0.75 - 0.42 - max(y - top * 0.35, 0.0) / top * 0.72 - smoothstep(0.03, -0.01, y) * 0.2;
}
void sky() {
	vec3 e = normalize(EYEDIR);
	float y = clamp(e.y, 0.0, 1.0);
	vec3 m = normalize(at);
	float d = distance(e, m);
	float up = y * lift;
	vec3 c = mix(c0, c1, smoothstep(0.0, 0.14, up));
	c = mix(c, c2, smoothstep(0.08, 0.34, up));
	c = mix(c, c3, smoothstep(0.28, 0.75, up));
	if (stars > 0.0) {
		vec2 q = vec2(atan(e.x, -e.z), e.y);
		float way = exp(-pow((q.y - 0.42 + q.x * 0.42 + 0.05 * n(q * 5.0)) * 5.0, 2.0));
		float dust = puffs(q * 3.5 + 2.0);
		c += stars * way * (0.35 + 0.65 * smoothstep(0.35, 0.8, dust)) * vec3(0.20, 0.20, 0.42);
		c += stars * way * smoothstep(0.62, 0.9, dust) * vec3(0.30, 0.16, 0.30);
		for (int i = 0; i < 2; i++) {
			vec2 g = q * (i == 0 ? 60.0 : 130.0);
			vec2 cell = floor(g);
			vec2 off = vec2(h(cell + 1.0), h(cell + 5.0)) * 0.6 + 0.2;
			float lum = step((i == 0 ? 0.93 : 0.86) - way * 0.12, h(cell + 9.0));
			float r = length(fract(g) - off);
			float tw = 0.7 + 0.3 * sin(clock * (1.0 + 2.0 * h(cell)) + h(cell + 3.0) * 40.0);
			c += lum * smoothstep(i == 0 ? 0.13 : 0.22, 0.0, r) * tw * stars * smoothstep(0.03, 0.2, y) * mix(vec3(0.7, 0.85, 1.0), vec3(1.0, 0.86, 0.7), h(cell + 11.0)) * (i == 0 ? 1.6 : 0.8);
		}
	}
	// Unheil ueber der Feste
	float od = distance(e, normalize(omen_at));
	c = mix(c, omen.rgb, omen.a * smoothstep(0.75, 0.05, od));
	// Scheibe und Schein
	float face = smoothstep(disc, disc * 0.93, d);
	vec3 skin = orb;
	if (moon > 0.5) {
		vec2 q = (e.xy - m.xy) / disc;
		skin *= 0.80 + 0.26 * smoothstep(0.35, 0.65, n(q * 1.8 + 4.0)) - 0.12 * smoothstep(0.55, 0.7, n(q * 3.7 + 1.0));
		skin *= 1.0 - 0.35 * smoothstep(-0.2, 1.1, dot(q, vec2(0.6, -0.5)));
	}
	c = mix(c, skin, face);
	c += orb * glare * (0.42 * exp(-d * 7.0) + 0.24 * exp(-d * 2.2)) * (1.0 - face);
	// Hohe Schleierwolken
	if (y > 0.16) {
	vec2 u = e.xz / (y + 0.16);
	float veil = puffs(vec2(u.x * 0.55 + clock * 0.006, u.y * 1.7) + 0.7 * n(u * 0.8));
	c = mix(c, mix(hi, c1, 0.35), smoothstep(0.62 - cover * 0.10, 0.92, veil) * 0.62 * smoothstep(0.16, 0.40, y) * cover);
	}
	// Wolkentuerme in zwei Lagen: Licht kommt von der Sonne
	vec2 way2 = normalize(vec2(m.x - e.x, m.y - e.y + 0.12)) * 0.12;
	for (int i = 0; i < 2; i++) {
		float far = i == 0 ? 1.0 : 0.0;
		float top = bank * (i == 0 ? 1.0 : 0.62);
		if (e.y > top * (1.9 + max(cover - 0.5, 0.0) * 0.8)) {
			continue; // so hoch reicht kein Wolkenturm
		}
		vec2 p = vec2(atan(e.x, -e.z) * mix(2.6, 4.0, far) + clock * mix(0.007, 0.004, far) + far * 13.0, e.y * mix(5.0, 7.0, far) + far * 4.0);
		float a = heap(p, e.y, top) + (cover - 0.5) * 0.5;
		if (a > 0.0) {
			float b = heap(p + way2 * 1.6, e.y + way2.y * 0.2, top) + (cover - 0.5) * 0.5;
			float lit = clamp(0.5 + (a - b) * 3.2, 0.0, 1.0);
			lit = mix(floor(lit * 4.0 + 0.5) / 4.0, lit, 0.55); // wie mit breitem Pinsel
			vec3 t = mix(lo, hi, lit);
			t += orb * glare * 0.45 * exp(-d * 3.6) * (1.0 - smoothstep(0.0, 0.22, a)); // leuchtender Saum
			t = mix(t, mix(c0, c1, 0.4), mix(0.10, 0.42, far) + 0.35 * smoothstep(0.12, 0.0, y));
			t = mix(t, omen.rgb * 1.15, omen.a * 0.75 * smoothstep(0.70, 0.10, od));
			c = mix(c, t, smoothstep(0.0, 0.075, a));
		}
	}
#if LOOK == 4
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.62) * vec3(0.66, 0.64, 0.62); // bleierner Abend
#endif
	COLOR = pow(clamp(c, 0.0, 1.6), vec3(2.2));
}
