shader_type canvas_item;

void fragment() {
	COLOR = vec4(0.03, 0.04, 0.10, (1.0 - texture(TEXTURE, UV).r) * 0.62);
}
