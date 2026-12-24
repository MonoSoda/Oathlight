shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// Dunkler Rand um alles, was sich vom Hintergrund abhebt: Figuren, Baeume, Haeuser, Felskanten.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float thick = 1.0;
global uniform float fancy;
uniform int taps = 0; // Richtungen fuer die Schatten in Ecken und am Fuss von Dingen
uniform float lines = 1.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float far_at(vec2 uv, mat4 inv) {
	vec4 v = inv * vec4(vec3(uv, texture(depth_tex, uv).r) * 2.0 - 1.0, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 px = thick / VIEWPORT_SIZE;
	float d = far_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	float l = far_at(SCREEN_UV - vec2(px.x, 0.0), INV_PROJECTION_MATRIX) - d;
	float r = far_at(SCREEN_UV + vec2(px.x, 0.0), INV_PROJECTION_MATRIX) - d;
	float u = far_at(SCREEN_UV - vec2(0.0, px.y), INV_PROJECTION_MATRIX) - d;
	float o = far_at(SCREEN_UV + vec2(0.0, px.y), INV_PROJECTION_MATRIX) - d;
	// Gleichmaessig geneigter Boden hebt sich in der Summe auf und bleibt frei
	float gap = max(min(max(l, r), l + r), min(max(u, o), u + o));
	ALBEDO = vec3(0.012, 0.008, 0.03);
	float edge = smoothstep(0.22, 0.5, gap) * mix(0.78, 0.52, step(0.5, fancy)) * lines;
	float dim = 0.0;
	if (taps > 0) {
		float wide = 1.5 * PROJECTION_MATRIX[1][1] * 0.5 / d; // anderthalb Meter in Bildhoehen
		vec2 fit = vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * wide;
		for (int i = 0; i < taps; i++) {
			float a = (float(i) + 0.25) * 3.14159 / float(taps);
			vec2 o = vec2(cos(a), sin(a)) * fit * ((i % 2) == 0 ? 1.0 : 0.55);
			float one = clamp(d - far_at(SCREEN_UV + o, INV_PROJECTION_MATRIX), -1.6, 1.6);
			float two = clamp(d - far_at(SCREEN_UV - o, INV_PROJECTION_MATRIX), -1.6, 1.6);
			// Auf schraegem Boden heben sich beide Seiten auf
			dim += smoothstep(0.12, 1.1, one + two);
		}
		dim = dim / float(taps) * 0.42;
	}
	ALPHA = 1.0 - (1.0 - edge) * (1.0 - dim);
}
