shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// INSTANCE_CUSTOM.x = Versatz im Schritt, INSTANCE_CUSTOM.y = Lauftempo 0..1
void vertex() {
	float walk = INSTANCE_CUSTOM.y;
	float beat = TIME * 9.0 + INSTANCE_CUSTOM.x;
	float a = sin(beat) * walk * UV.x * 0.65;
	float y = VERTEX.y - UV.y;
	float z = VERTEX.z;
	VERTEX.y = UV.y + y * cos(a) - z * sin(a);
	VERTEX.z = y * sin(a) + z * cos(a);
	VERTEX.y += abs(cos(beat)) * 0.06 * walk;
}

void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 1.0;
}