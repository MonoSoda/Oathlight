shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;

uniform float clock;
uniform vec3 eyes[16]; // eigene Trupps: x, z, 1 = belegt
varying float ink;

// INSTANCE_CUSTOM: x = Zeitpunkt, y = 1 bei Spuren der Horde
void vertex() {
	ink = 1.0 - clamp((clock - INSTANCE_CUSTOM.x) / 20.0, 0.0, 1.0);
	if (INSTANCE_CUSTOM.y > 0.5) {
		// Feindliche Spuren sieht man nur in der Naehe eigener Trupps
		vec2 p = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz;
		float seen = 0.0;
		for (int i = 0; i < 16; i++) {
			seen = max(seen, eyes[i].z * (1.0 - smoothstep(28.0, 32.0, distance(p, eyes[i].xy))));
		}
		ink *= seen;
	}
	if (ink < 0.01) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	vec3 tone = vec3(0.33, 0.43, 0.60);
	ALBEDO = OUTPUT_IS_SRGB ? tone : pow(tone, vec3(2.2));
	ALPHA = min(ink * 1.6, 1.0) * 0.8;
}
