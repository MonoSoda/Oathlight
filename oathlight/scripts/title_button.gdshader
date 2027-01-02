shader_type canvas_item;
#include "res://scripts/look.gdshaderinc"
// Runenstein der Startseite: dunkler Stein mit Goldrand und geschliffenem Edelstein, aus Formeln und damit immer scharf.
uniform vec2 room = vec2(310.0, 46.0); // Knopf in Punkten
uniform float pad = 8.0; // Platz rundum fuer Schatten
uniform vec3 hue = vec3(0.8, 0.2, 0.2);
uniform float down = 0.0;
uniform float off = 0.0;
uniform float main = 0.0; // 1: der wichtigste Knopf
uniform float bare = 0.0; // 1: ohne Edelstein
uniform float seed = 0.0;
uniform float still = 0.0; // 1: fast ohne Adern und Funken, damit viele Knoepfe nebeneinander ruhig wirken
uniform float glass = 0.0; // so durchsichtig ist die Flaeche innerhalb des Rands, fuer grosse Tafeln
uniform float cut = 13.0; // abgeschraegte Ecken

float r1(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13 + p.y);
}
float nz(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(r1(i), r1(i + vec2(1, 0)), f.x), mix(r1(i + vec2(0, 1)), r1(i + vec2(1, 1)), f.x), f.y);
}
// Umriss in Punkten, innen negativ. p von der Mitte aus.
float body(vec2 p) {
	vec2 q = abs(p) - room * 0.5 + 1.0;
	return max(max(q.x, q.y), (q.x + q.y + cut) * 0.7071);
}
float crest(vec2 p) {
	vec2 q = abs(p - vec2((room.y - room.x) * 0.5 + 4.0, 0.0));
	return bare > 0.5 ? 99.0 : (q.x + q.y - room.y * 0.49) * 0.7071;
}
vec3 gold(float t) {
	// Spiegelt einen hellen Himmel und dunklen Boden
	vec3 c = mix(vec3(0.42, 0.22, 0.05), vec3(0.93, 0.64, 0.20), smoothstep(-0.9, 0.0, t));
	c = mix(c, vec3(1.0, 0.93, 0.62), smoothstep(0.05, 0.75, t));
	return mix(c, vec3(0.86, 0.56, 0.18), smoothstep(0.85, 1.0, t) * 0.5);
}
// Durchsichtige Mitte einer Tafel
float pane(vec2 p, float rim) {
	vec2 q = abs(p) - room * 0.5 + 1.0;
	return 1.0 - glass * smoothstep(-rim + 1.0, -rim - 1.0, max(max(q.x, q.y), (q.x + q.y + cut) * 0.7071));
}
vec4 over(vec4 a, vec3 c, float k) {
	return vec4(mix(a.rgb, c, k), max(a.a, k));
}

#if LOOK > 0
#include "res://scripts/look_button.gdshaderinc"
#else
void fragment() {
	vec2 full = room + 2.0 * pad;
	vec2 p = UV * full - full * 0.5;
	p.y -= down * 1.5;
	float aa = max(fwidth(p.y), 0.001);
	float d = body(p);
	float c = crest(p);
	vec2 e = vec2(0.6, 0.0);
	vec3 tone = mix(hue, vec3(dot(hue, vec3(0.3, 0.59, 0.11))) * 0.75, off * 0.85);
	tone = mix(tone, tone * 1.25 + 0.06, down);
	float lift = p.y / room.y; // -0.5 oben, 0.5 unten
	vec4 o = vec4(0.02, 0.01, 0.06, 0.55 * smoothstep(5.0, -3.0, body(p - vec2(0.0, 4.0))));
	vec2 light = normalize(vec2(-0.45, -0.9));
	float ld = dot(normalize(vec2(body(p + e.xy) - body(p - e.xy), body(p + e.yx) - body(p - e.yx)) + 0.0001), light) * (down > 0.5 ? -1.0 : 1.0);
	float lc = dot(normalize(vec2(crest(p + e.xy) - crest(p - e.xy), crest(p + e.yx) - crest(p - e.yx)) + 0.0001), light);
	float in_d = smoothstep(aa, -aa, d);
	// Stein mit leuchtenden Adern und Funken, im Morgenlicht warm getoent
	float vein = 1.0 - abs(nz(p * vec2(0.030, 0.075) + seed * 5.0) * 2.0 - 1.0);
	vein = smoothstep(0.90, 1.0, vein * 0.75 + 0.27 * nz(p * 0.3));
	vec3 dark = mix(vec3(0.17, 0.10, 0.22), vec3(0.08, 0.04, 0.13), smoothstep(-0.5, 0.5, lift));
	vec3 f = mix(dark, tone * 0.62, mix(0.34, 0.82, main));
	f *= 0.86 + 0.26 * nz(p * 0.16 + seed) + 0.10 * nz(p * 0.9);
	f += tone * (0.75 * exp(d * 0.17) + 0.22 * (1.0 - 0.8 * still) * vein * (0.8 + 0.2 * sin(TIME * 1.3 + p.x * 0.02)));
	f += vec3(1.0, 0.92, 0.75) * step(0.988, r1(floor(p * 0.9) + seed)) * (0.5 - 0.42 * still) * (0.6 + 0.4 * sin(TIME * 2.0 + p.x));
	f += 0.10 * smoothstep(-0.05, -0.45, lift);
	o = over(o, vec3(0.05, 0.02, 0.07), smoothstep(aa, -aa, d - 1.0));
	o = over(o, f, in_d);
	o = over(o, gold(ld), smoothstep(aa, -aa, abs(d + 2.2) - 1.5) * in_d);
	o = over(o, gold(-ld), smoothstep(aa, -aa, abs(d + 6.2) - 0.55) * in_d * 0.8);
	o = over(o, vec3(0.05, 0.02, 0.07), smoothstep(aa, -aa, c - 1.0) * in_d);
	o = over(o, gold(lc), smoothstep(aa, -aa, c) * in_d);
	// geschliffener Stein: vier Flaechen
	vec2 q = p - vec2((room.y - room.x) * 0.5 + 4.0, 0.0);
	float facet = abs(q.x) > abs(q.y) ? (q.x < 0.0 ? 0.95 : 0.55) : (q.y < 0.0 ? 1.25 : 0.42);
	vec3 gem = mix(tone * facet * 0.9 + 0.05, tone * 0.62, smoothstep(aa, -aa, abs(q.x) + abs(q.y) - room.y * 0.31));
	o = over(o, gem, smoothstep(aa, -aa, c + 2.6) * in_d);
	if (glass > 0.0) {
		o.a *= pane(p, 7.5);
		// Eine Goldraute mitten auf dem Rand oben und unten
		vec2 k = abs(vec2(p.x * 0.55, abs(p.y) - room.y * 0.5 + 4.0));
		float r = (k.x + k.y - 8.0) * 0.7071;
		o = over(o, vec3(0.05, 0.02, 0.07), smoothstep(aa, -aa, r - 1.2));
		o = over(o, gold(0.75 - 0.9 * step(0.0, p.x) + 0.1), smoothstep(aa, -aa, r));
		o = over(o, tone * 1.5 + 0.12, smoothstep(aa, -aa, r + 2.6));
	}
	COLOR = vec4(o.rgb, o.a * mix(1.0, 0.92, off) * COLOR.a);
}
#endif
