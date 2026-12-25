shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, cull_disabled;
// Roter Schein der Lava auf beiden Ufern
uniform float heat = 1.0;
uniform float front = 9999.0;

void fragment() {
	float rim = 1.0 - abs(UV.x * 2.0 - 1.0);
	float here = heat * smoothstep(front + 1.5, front - 2.5, UV.y);
	ALBEDO = vec3(1.0, 0.30, 0.06) * rim * rim * here * (0.34 + 0.05 * sin(TIME * 1.4 + UV.y * 0.15));
}
