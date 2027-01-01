shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, world_vertex_coords;
// Sparsam: weicher Schattenfleck unter jedem Soldaten statt eines echten Schattens. Er faellt immer von der Sonne weg.
global uniform float night;

void vertex() {
	float wide = length(MODEL_MATRIX[1].xyz) * UV2.x; // in UV2.x steht, wie breit: Reiter und Kroeten brauchen mehr
	vec3 root = MODEL_MATRIX[3].xyz;
	vec2 away = normalize(vec2(0.396, -0.507));
	vec2 p = away * (UV.x + 0.35) + vec2(-away.y, away.x) * UV.y * 0.55;
	VERTEX = root + vec3(p.x * wide, 0.12, p.y * wide);
}

void fragment() {
	ALBEDO = vec3(0.02, 0.03, 0.07);
	ALPHA = (1.0 - smoothstep(0.35, 1.0, length(UV))) * mix(0.55, 0.32, night);
}
