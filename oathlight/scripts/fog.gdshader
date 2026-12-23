shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;

varying float layer;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float puff(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	layer = UV2.x;
}

void fragment() {
	vec2 at = UV * 6.0 + vec2(TIME * 0.05, TIME * 0.03) * (layer + 1.0) + layer * 7.3;
	float cloud = puff(at) * 0.65 + puff(at * 2.3) * 0.35;
	float rim = 1.0 - smoothstep(0.5, 1.0, length(UV * 2.0 - 1.0) + (cloud - 0.5) * 0.35);
	vec3 pale = vec3(0.90, 0.95, 0.97);
	ALBEDO = OUTPUT_IS_SRGB ? pale : pow(pale, vec3(2.2));
	ALPHA = rim * mix(0.16, 0.5, cloud);
}
