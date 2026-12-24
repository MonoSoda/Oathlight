shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, cull_disabled, fog_disabled;
// Runder Lichtschein oder, mit beam = 1, eine Lichtsaeule
uniform vec4 tint = vec4(1.0, 0.6, 0.2, 0.4);
uniform float beam = 0.0;

void vertex() {
	vec3 pos = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 side = beam > 0.5 ? normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z)) : INV_VIEW_MATRIX[0].xyz;
	vec3 up = beam > 0.5 ? vec3(0.0, 1.0, 0.0) : INV_VIEW_MATRIX[1].xyz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pos + side * VERTEX.x * s + up * VERTEX.y * s, 1.0);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float a = max(1.0 - length(q), 0.0);
	a *= a;
	if (beam > 0.5) {
		a = pow(max(1.0 - abs(q.x) * (1.0 + 0.6 * UV.y), 0.0), 2.0) * smoothstep(0.0, 0.6, UV.y) * (0.85 + 0.15 * sin(UV.y * 30.0 + TIME * 3.0));
	}
	ALBEDO = tint.rgb * a * tint.a;
}
