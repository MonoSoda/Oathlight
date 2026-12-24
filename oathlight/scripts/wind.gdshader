shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Baeume und Gras im Wind. UV.y ist die Hoehe ueber dem Boden.
uniform float power = 0.03;

void vertex() {
	float t = TIME * 1.3 + VERTEX.x * 0.21 + VERTEX.z * 0.17;
	float push = (sin(t) + 0.45 * sin(t * 2.3 + 1.7)) * power * UV.y;
	VERTEX.x += push;
	VERTEX.z += push * 0.4;
}

void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 1.0;
}
