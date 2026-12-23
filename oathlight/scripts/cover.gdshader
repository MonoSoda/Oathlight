shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled, blend_mix;
// Jeder Bildpunkt wird nur einmal eingefaerbt, sonst wuerden sich Arme und Schilde abzeichnen.
stencil_mode read, write, compare_not_equal, 1;

uniform vec4 tint;
uniform bool fade_in; // mit dem Ducken einblenden
varying float strength;

// INSTANCE_CUSTOM: x = Versatz, y = Lauftempo 0..1, z = kaempft 0..1, w = geduckt 0..1
// UV.x: -1/1 = Bein, 2 = Waffenarm. UV.y = Hoehe des Gelenks.
void vertex() {
	strength = fade_in ? INSTANCE_CUSTOM.w : 1.0;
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
	ALBEDO = OUTPUT_IS_SRGB ? tint.rgb : pow(tint.rgb, vec3(2.2));
	ALPHA = tint.a * strength;
}
