shader_type spatial;
#include "res://scripts/look.gdshaderinc"
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// Dunst hinter dem Kartenrand, dieselbe Farbe wie der Hintergrund in daylight.gd.
global uniform float night;

void fragment() {
	vec3 c = mix(vec3(0.169, 0.212, 0.251), vec3(0.098, 0.086, 0.212), night);
#if LOOK == 1
	c = vec3(0.141, 0.275, 0.361); // dieselben Farben wie "edge" in looks.gd
#elif LOOK == 2
	c = vec3(0.725, 0.706, 0.714);
#elif LOOK == 4
	c = vec3(0.055, 0.090, 0.090);
#elif LOOK == 3
	c = vec3(0.071, 0.090, 0.110);
#endif
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = COLOR.a;
}
