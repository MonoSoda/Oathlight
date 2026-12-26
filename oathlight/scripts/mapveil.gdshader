shader_type canvas_item;
#include "res://scripts/look.gdshaderinc"

void fragment() {
#if LOOK == 2
	COLOR = vec4(0.62, 0.60, 0.66, (1.0 - texture(TEXTURE, UV).r) * 0.72);
#elif LOOK >= 3
	COLOR = vec4(0.07, 0.085, 0.10, 0.34 + (1.0 - texture(TEXTURE, UV).r) * 0.44);
#else
	COLOR = vec4(0.03, 0.04, 0.10, (1.0 - texture(TEXTURE, UV).r) * 0.62);
#endif
}
