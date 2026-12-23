shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, cull_disabled;
#include "res://scripts/sight.gdshaderinc"

// Lichtschein am Boden, nur nachts
void vertex() {
	if (night < 0.02) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float a = max(1.0 - r, 0.0);
	ALBEDO = COLOR.rgb * a * a * night * 0.55 * (0.9 + 0.1 * sin(TIME * 1.7 + COLOR.r * 20.0));
}
