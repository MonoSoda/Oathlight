shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// Dunkler Rand um alles, was sich vom Hintergrund abhebt: Figuren, Baeume, Haeuser, Felskanten.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

uniform float power = 0.75;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float far_at(vec2 uv, mat4 inv) {
	vec4 v = inv * vec4(vec3(uv, texture(depth_tex, uv).r) * 2.0 - 1.0, 1.0);
	return -v.z / v.w;
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float d = far_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	float l = far_at(SCREEN_UV - vec2(px.x, 0.0), INV_PROJECTION_MATRIX) - d;
	float r = far_at(SCREEN_UV + vec2(px.x, 0.0), INV_PROJECTION_MATRIX) - d;
	float u = far_at(SCREEN_UV - vec2(0.0, px.y), INV_PROJECTION_MATRIX) - d;
	float o = far_at(SCREEN_UV + vec2(0.0, px.y), INV_PROJECTION_MATRIX) - d;
	// Gleichmaessig geneigter Boden hebt sich in der Summe auf und bleibt frei
	float gap = max(min(max(l, r), l + r), min(max(u, o), u + o));
	ALBEDO = vec3(0.012, 0.008, 0.03);
	float t = max(0.25, d * 0.035);
	ALPHA = smoothstep(t, t * 1.8, gap) * power * (1.0 - smoothstep(60.0, 190.0, d));
}
