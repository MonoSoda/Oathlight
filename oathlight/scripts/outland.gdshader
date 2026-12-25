shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
// Dunst hinter dem Kartenrand, dieselbe Farbe wie der Hintergrund in daylight.gd.
global uniform float night;

void fragment() {
	vec3 c = mix(vec3(0.169, 0.212, 0.251), vec3(0.098, 0.086, 0.212), night);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = COLOR.a;
}
