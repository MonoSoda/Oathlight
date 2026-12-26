shader_type spatial;
#include "res://scripts/look.gdshaderinc"
#if LOOK == 1 || LOOK == 2
render_mode unshaded, blend_mix, shadows_disabled, depth_draw_never, cull_disabled; // auf hellem Boden ginge Licht unter
#else
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, cull_disabled;
#endif
// Warmer Lichtkreis um eigene Doerfer: heller Saum am Zaun, der nach aussen weich auslaeuft.
uniform float rim; // Zaun, gemessen am ganzen Kreis
uniform float power;
global uniform float night;

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float edge = r < rim ? smoothstep(rim - 0.16, rim, r) : 1.0 - smoothstep(rim, 1.0, r);
	float line = 1.0 - smoothstep(0.0, 0.022, abs(r - rim));
#if LOOK == 1
	r = floor(r * 60.0 + 0.5) / 60.0;
	ALBEDO = pow(vec3(1.0, 0.62, 0.10), vec3(OUTPUT_IS_SRGB ? 1.0 : 2.2));
	ALPHA = clamp((1.0 - step(0.012, abs(r - rim))) * 0.85 + edge * edge * 0.16, 0.0, 1.0) * power;
#elif LOOK == 2
	ALBEDO = pow(vec3(0.86, 0.50, 0.14), vec3(OUTPUT_IS_SRGB ? 1.0 : 2.2));
	ALPHA = clamp(line * (0.62 + 0.3 * sin(atan(UV.y - 0.5, UV.x - 0.5) * 23.0)) + edge * edge * 0.24, 0.0, 1.0) * power;
#else
	float inner = (1.0 - smoothstep(0.0, rim, r)) * 0.25;
	// Nachts tiefer und oranger: Auf hellen Wegen wuerde der Schein sonst zu Weiss
	vec3 warm = mix(vec3(1.0, 0.72, 0.30), vec3(1.0, 0.46, 0.13), night);
	float wide = edge * edge * mix(0.24, 0.17, night) + inner * mix(0.26, 0.20, night);
	ALBEDO = (warm * wide + mix(vec3(1.0, 0.86, 0.5), vec3(1.0, 0.62, 0.24), night) * line * mix(0.24, 0.20, night)) * power;
#endif
}
