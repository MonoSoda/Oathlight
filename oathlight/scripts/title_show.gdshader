shader_type canvas_item;
// Zeigt die lebendige Titelszene im selben Pixel-Stil wie die gemalten Bilder.
uniform sampler2D view : filter_nearest, repeat_disable;
uniform float dots = 1.0;

void fragment() {
	vec3 c = texture(view, UV).rgb;
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.12);
	ivec2 p = ivec2(floor(UV * vec2(textureSize(view, 0)))) % 4;
	int a = p.x ^ p.y;
	float grid = float(((a & 1) << 3) | ((p.y & 1) << 2) | (a & 2) | ((p.y & 2) >> 1)) / 16.0 - 0.47;
	c = mix(c, floor(c * 22.0 + 0.5 + grid * 0.9) / 22.0, dots);
	COLOR = vec4(c, COLOR.a);
}
