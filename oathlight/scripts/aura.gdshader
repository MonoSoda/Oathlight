shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, cull_disabled;
// Warmer Lichtkreis um eigene Doerfer: heller Saum am Zaun, der nach aussen weich auslaeuft.
uniform float rim; // Zaun, gemessen am ganzen Kreis
uniform float power;
global uniform float night;

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float edge = r < rim ? smoothstep(rim - 0.16, rim, r) : 1.0 - smoothstep(rim, 1.0, r);
	float line = 1.0 - smoothstep(0.0, 0.022, abs(r - rim));
	float inner = (1.0 - smoothstep(0.0, rim, r)) * 0.25;
	ALBEDO = (vec3(1.0, 0.72, 0.30) * (edge * edge * 0.42 + inner * 0.35) + vec3(1.0, 0.86, 0.5) * line * 0.35) * power * mix(0.75, 1.0, night);
}
