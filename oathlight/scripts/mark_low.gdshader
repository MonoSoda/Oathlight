shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Wie mark.gdshader, aber verdeckt von allem, was davorsteht: die kleinen Ringe unter ausgewaehlten Leuten
#include "res://scripts/mark.gdshaderinc"

void fragment() {
	if (!drawn()) {
		discard;
	}
	ALBEDO = tint.rgb;
}
