shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled, fog_disabled;
// Nebelbank: ziehende Schwaden mit weichem Rand
#include "res://scripts/noise.gdshaderinc"
uniform vec4 tint = vec4(1.0, 0.9, 0.8, 0.5);
uniform float seed = 0.0;
uniform float drift = 0.05;

void fragment() {
	vec2 p = vec2(UV.x * 7.0 + seed * 9.0 - TIME * drift, UV.y * 2.4);
	float v = puff(p) * 0.6 + puff(p * 2.3 + 4.0) * 0.4;
	float soft = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x) * smoothstep(0.0, 0.65, UV.y) * smoothstep(1.0, 0.72, UV.y);
	ALBEDO = OUTPUT_IS_SRGB ? tint.rgb : pow(tint.rgb, vec3(2.2));
	ALPHA = tint.a * soft * smoothstep(0.18, 0.78, v);
	ALPHA *= smoothstep(6.0, 34.0, -VERTEX.z); // die Kamera fliegt hindurch
}
