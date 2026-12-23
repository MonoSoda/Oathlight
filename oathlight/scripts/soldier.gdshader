shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// INSTANCE_CUSTOM: x = Versatz, y = Lauftempo 0..1, z = kaempft 0..1, w = geduckt 0..1
// UV.x: -1/1 = Bein, 2 = Waffenarm. UV.y = Hoehe des Gelenks.
void vertex() {
	float walk = INSTANCE_CUSTOM.y;
	float fight = INSTANCE_CUSTOM.z;
	float beat = TIME * 9.0 + INSTANCE_CUSTOM.x;
	float hit = sin(TIME * 7.0 + INSTANCE_CUSTOM.x * 9.0);
	float a = abs(UV.x) < 1.5 ? sin(beat) * walk * UV.x * 0.65 : fight * (1.0 + 0.55 * hit);
	float y = VERTEX.y - UV.y;
	float z = VERTEX.z;
	VERTEX.y = UV.y + y * cos(a) - z * sin(a);
	VERTEX.z = y * sin(a) + z * cos(a) + fight * max(hit, 0.0) * 0.3;
	VERTEX.y += abs(cos(beat)) * 0.06 * walk;
	VERTEX.y *= 1.0 - 0.28 * INSTANCE_CUSTOM.w;
	VERTEX.z += VERTEX.y * 0.18 * INSTANCE_CUSTOM.w;
	// Mischtrupps: Deckkraft 0.2, 0.4 oder 0.6 gehoert zu je einer Art, volle Deckkraft zu allen
	float tribe = 0.2 * (1.0 + floor(fract(INSTANCE_CUSTOM.x * 5.7) * 3.0));
	if (COLOR.a < 0.9 && abs(COLOR.a - tribe) > 0.1) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 1.0;
}