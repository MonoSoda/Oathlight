// Umrisse der Pakete: 1 klare, farbige Kante, 2 Tuschelinie mit Schwung, 3 schwarzer Rand und Bodennebel
#include "res://scripts/noise.gdshaderinc"
#if LOOK == 3
global uniform float night;
global uniform float rich;
#endif

void fragment() {
	vec4 k = vec4(INV_PROJECTION_MATRIX[2].z, INV_PROJECTION_MATRIX[3].z, INV_PROJECTION_MATRIX[2].w, INV_PROJECTION_MATRIX[3].w);
	vec2 px = thick / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
#if LOOK == 2
	// Die Hand zittert ein wenig, und die Feder drueckt mal staerker, mal schwaecher
	vec2 way = FRAGCOORD.xy / (thick * 26.0);
	float press = textureLod(grain_map, way * 0.06, 0.0).r;
	px *= mix(0.9, 2.1, press);
#endif
	float d = far_at(uv, k);
	float l = far_at(uv - vec2(px.x, 0.0), k) - d;
	float r = far_at(uv + vec2(px.x, 0.0), k) - d;
	float u = far_at(uv - vec2(0.0, px.y), k) - d;
	float o = far_at(uv + vec2(0.0, px.y), k) - d;
	float gap = max(min(max(l, r), l + r), min(max(u, o), u + o));
#if LOOK == 1
	ALBEDO = vec3(0.05, 0.13, 0.20);
	ALPHA = smoothstep(0.25, 0.5, gap) * 0.62 * lines;
#elif LOOK == 2
	ALBEDO = vec3(0.13, 0.09, 0.24);
	ALPHA = smoothstep(0.16, 0.34, gap) * mix(0.62, 0.96, press) * lines;
#elif LOOK == 4
	ALBEDO = vec3(0.050, 0.035, 0.035); // braunschwarz und nur halb deckend, kein harter Comicrand
	ALPHA = step(0.45, gap) * 0.55 * lines;
#else
	float edge = smoothstep(0.22, 0.5, gap) * 0.62 * lines;
	// Nebel nach der Hoehe des Ortes, den man an dieser Stelle sieht
	vec3 eye = vec3((SCREEN_UV * 2.0 - 1.0) * vec2(INV_PROJECTION_MATRIX[0].x, INV_PROJECTION_MATRIX[1].y), -1.0) * d;
	vec3 at = (INV_VIEW_MATRIX * vec4(eye, 1.0)).xyz;
	float bank = puff(at.xz * 0.032 + vec2(TIME * 0.035, TIME * 0.012));
	bank = rich > 0.5 ? bank * 0.65 + puff(at.xz * 0.085 - vec2(TIME * 0.03, 0.0)) * 0.35 : bank;
	float mist = smoothstep(0.42, 0.70, bank) * smoothstep(3.0, 0.0, at.y) * 0.56;
	mist = max(mist, smoothstep(1.30, 2.1, d / max(INV_VIEW_MATRIX[3].y, 1.0)) * 0.70); // hinten wird es dichter
	vec3 haze = mix(vec3(0.47, 0.53, 0.57), vec3(0.20, 0.23, 0.34), night);
	mist *= 1.0 - edge;
	ALPHA = 1.0 - (1.0 - edge) * (1.0 - mist);
	ALBEDO = haze * mist / max(ALPHA, 0.001);
#endif
}
