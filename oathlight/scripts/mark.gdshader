shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_test_disabled, blend_mix;
#include "res://scripts/mark.gdshaderinc"

void fragment() {
	if (!drawn()) {
		discard;
	}
	ALBEDO = tint.rgb;
	ALPHA = tint.a * (0.88 + 0.12 * sin(TIME * 2.0));
}
