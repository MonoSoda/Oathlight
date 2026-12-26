shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled, blend_mix;
// Jeder Bildpunkt wird nur einmal eingefaerbt, sonst wuerden sich Arme und Schilde abzeichnen.
stencil_mode read, write, compare_not_equal, 1;
#include "res://scripts/look.gdshaderinc"
#include "res://scripts/stance.gdshaderinc"
#include "res://scripts/mixed.gdshaderinc"

uniform vec4 tint;
uniform bool fade_in; // mit dem Ducken einblenden
varying float strength;

uniform float clock; // Spielzeit, steht in der Pause

void vertex() {
	strength = fade_in ? INSTANCE_CUSTOM.w : 1.0;
#if LOOK == 4
	VERTEX = UV.x > 8.5 || !wears(mark_of(COLOR.a), INSTANCE_CUSTOM.x) ? vec3(0.0) : stance_of(VERTEX, UV, UV2, INSTANCE_CUSTOM, beat_of(clock));
	VERTEX = flat_of(VERTEX, MODEL_MATRIX, INV_VIEW_MATRIX);
#else
	VERTEX = UV.x > 8.5 || !wears(mark_of(COLOR.a), INSTANCE_CUSTOM.x) ? vec3(0.0) : stance_of(VERTEX, UV, UV2, INSTANCE_CUSTOM, clock);
#endif
}

void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? tint.rgb : pow(tint.rgb, vec3(2.2));
#if LOOK == 4
	ALPHA = tint.a * strength * 0.6;
#else
	ALPHA = tint.a * strength;
#endif
}
