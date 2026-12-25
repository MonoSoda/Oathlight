shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, cull_disabled;
#include "res://scripts/sight.gdshaderinc"

// Lichtschein am Boden, nur nachts
#if LOOK == 3
#define DUSK max(night, 0.62) // hier leuchten Feuer auch am Tag
#define WARMTH mix(0.80, 0.50, night)
#else
#define DUSK night
#define WARMTH 0.34
#endif
void vertex() {
	if (DUSK < 0.02) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float a = max(1.0 - r, 0.0);
	// Der grosse warme Schein im Dorf bleibt schwaecher als Kristalle und Pilze
	float warm = step(COLOR.b, COLOR.r - 0.4);
	ALBEDO = COLOR.rgb * mix(vec3(1.0), vec3(1.0, 0.8, 0.55), warm) * a * a * DUSK * mix(0.55, WARMTH, warm) * (0.9 + 0.1 * sin(TIME * 1.7 + COLOR.r * 20.0));
}
