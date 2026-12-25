shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// Rauchsaeule: steigt auf, wird breiter und zieht mit dem Wind nach rechts. Unten glimmt das Feuer hinein.
#include "res://scripts/noise.gdshaderinc"
uniform vec4 tint : source_color = vec4(0.16, 0.13, 0.17, 0.9);
uniform vec3 ember = vec3(1.0, 0.42, 0.12);
uniform float seed = 0.0;
uniform float lean = 0.35;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float h = 1.0 - UV.y;
	float x = UV.x - 0.28 - lean * pow(h, 1.5);
	float t = TIME * 0.11;
	x += (puff(vec2(seed, h * 5.0 - t * 5.0)) - 0.5) * 0.12 * h;
	float wide = mix(0.045, 0.24, pow(h, 0.8));
	vec2 p = vec2(x * 7.0 + seed, h * 7.0 - t * 7.0);
	float n = puff(p) * 0.55 + puff(p * 2.3 + 5.0) * 0.30 + puff(p * 5.1) * 0.15;
	float body = smoothstep(wide * 1.25, wide * 0.25, abs(x) + (n - 0.5) * wide * 1.5);
	vec3 c = tint.rgb * (0.65 + 0.8 * smoothstep(0.35, 0.7, puff(p * 1.3 + vec2(0.35, -0.3)) + x / wide * -0.2));
	c = mix(c, ember, smoothstep(0.20, 0.0, h) * 0.75);
	ALPHA = body * tint.a * smoothstep(1.0, 0.55, h) * smoothstep(0.0, 0.02, h);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA *= smoothstep(4.0, 24.0, -VERTEX.z); // die Kamera fliegt hindurch
}
