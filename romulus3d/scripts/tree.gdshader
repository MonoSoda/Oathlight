shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// Baeume ueber eigenen Trupps werden schmal und niedrig, damit man die Soldaten sieht.
uniform vec4 spots[8]; // x, y, z, Radius

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float squeeze = 0.0;
	for (int i = 0; i < 8; i++) {
		if (spots[i].w > 0.0) {
			squeeze = max(squeeze, 1.0 - smoothstep(spots[i].w * 0.7, spots[i].w, distance(root.xz, spots[i].xz)));
		}
	}
	VERTEX.xz *= mix(1.0, 0.45, squeeze);
	VERTEX.y *= mix(1.0, 0.6, squeeze);
}

void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 1.0;
}