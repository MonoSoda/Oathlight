shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
#include "res://scripts/look.gdshaderinc"
// Dunkler Rand um alles, was sich vom Hintergrund abhebt: Figuren, Baeume, Haeuser, Felskanten.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float thick = 1.0;
#if LOOK == 0
global uniform float fancy;
#endif
uniform int taps = 0; // Richtungen fuer die Schatten in Ecken und am Fuss von Dingen
uniform float lines = 1.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float far_at(vec2 uv, vec4 k) {
	float z = textureLod(depth_tex, uv, 0.0).r * 2.0 - 1.0;
	return -(k.x * z + k.y) / (k.z * z + k.w);
}

#if LOOK > 0
#include "res://scripts/look_edge.gdshaderinc"
#else
void fragment() {
	vec4 k = vec4(INV_PROJECTION_MATRIX[2].z, INV_PROJECTION_MATRIX[3].z, INV_PROJECTION_MATRIX[2].w, INV_PROJECTION_MATRIX[3].w);
	vec2 px = thick / VIEWPORT_SIZE;
	float d = far_at(SCREEN_UV, k);
	float l = far_at(SCREEN_UV - vec2(px.x, 0.0), k) - d;
	float r = far_at(SCREEN_UV + vec2(px.x, 0.0), k) - d;
	float u = far_at(SCREEN_UV - vec2(0.0, px.y), k) - d;
	float o = far_at(SCREEN_UV + vec2(0.0, px.y), k) - d;
	// Gleichmaessig geneigter Boden hebt sich in der Summe auf und bleibt frei
	float gap = max(min(max(l, r), l + r), min(max(u, o), u + o));
	ALBEDO = vec3(0.012, 0.008, 0.03);
	float edge = smoothstep(0.22, 0.5, gap) * mix(0.78, 0.52, step(0.5, fancy)) * lines;
	float dim = 0.0;
	if (taps > 0) {
		float wide = 1.1 * PROJECTION_MATRIX[1][1] * 0.5 / d; // gut ein Meter in Bildhoehen
		vec2 fit = vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * wide;
		// Jeder Punkt tastet etwas anders gedreht, sonst stehen Kopien von Stangen und Bannern im Kreis
		float turn = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		for (int i = 0; i < taps; i++) {
			float a = (float(i) + turn) * 3.14159 / float(taps);
			vec2 o = vec2(cos(a), sin(a)) * fit * mix(0.5, 1.0, fract(turn * 7.0 + float(i) * 0.618));
			float one = d - far_at(SCREEN_UV + o, k);
			float two = d - far_at(SCREEN_UV - o, k);
			// Was weit vor dem Boden steht, beruehrt ihn nicht und dunkelt ihn auch nicht ab.
			// Auf schraegem Boden heben sich beide Seiten auf
			float touch = (1.0 - smoothstep(0.9, 1.7, abs(one))) * (1.0 - smoothstep(0.9, 1.7, abs(two)));
			dim += smoothstep(0.05, 1.0, one + two) * touch;
		}
		dim = dim / float(taps) * 0.36;
	}
	ALPHA = 1.0 - (1.0 - edge) * (1.0 - dim);
}
#endif
