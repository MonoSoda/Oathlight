shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Tarin auf der Weltkarte: geht auf der Reise, steht sonst lebendig da und hebt ab und zu das Schwert.
// UV wie in soldier.gdshader. INSTANCE_CUSTOM: y = geht, z = Schwert erhoben, w = Flamme lodert.
#include "res://scripts/detail.gdshaderinc"
global uniform float fancy;
uniform float clock;
varying vec3 own;
varying vec3 stance;
varying float blaze;
varying float flare;

void vertex() {
	own = VERTEX;
	stance = NORMAL;
	flare = INSTANCE_CUSTOM.w;
	blaze = step(8.5, UV.x);
	if (blaze > 0.5) {
		vec3 lick = vec3(sin(clock * 11.0 + VERTEX.y * 5.0), sin(clock * 13.0 + VERTEX.y * 7.0), cos(clock * 9.0 + VERTEX.y * 6.0));
		VERTEX += lick * vec3(0.07, 0.09, 0.07) * smoothstep(1.6, 2.6, VERTEX.y) * (1.0 + 1.6 * INSTANCE_CUSTOM.w);
	}
	float walk = INSTANCE_CUSTOM.y;
	float beat = clock * 10.0;
	float a = abs(UV.x) < 1.5 ? sin(beat) * walk * UV.x * 0.75 : INSTANCE_CUSTOM.z * -0.8 + 0.06 * sin(clock * 1.7);
	float y = VERTEX.y - UV.y;
	float z = VERTEX.z;
	VERTEX.y = UV.y + y * cos(a) - z * sin(a);
	VERTEX.z = y * sin(a) + z * cos(a);
	VERTEX.y += abs(cos(beat)) * 0.10 * walk;
	// Atmen und Gewicht verlagern, die Fuesse bleiben stehen
	VERTEX.y *= 1.0 + 0.022 * sin(clock * 2.1) * (1.0 - walk);
	VERTEX.x += max(VERTEX.y, 0.0) * 0.045 * sin(clock * 0.9) * (1.0 - walk);
	// Umhang im Wind
	float cape = smoothstep(-0.12, -0.55, own.z) * clamp(1.9 - own.y, 0.0, 1.9);
	VERTEX.x += cape * (0.10 + 0.16 * sin(clock * 2.6 + own.y * 2.2));
	VERTEX.z -= cape * (0.16 + 0.12 * sin(clock * 2.1 + own.x * 2.6 + own.y) + 0.25 * walk);
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (fancy > 0.5 && blaze < 0.5) {
		c = finer(c, own, normalize(stance)) * 1.05;
	}
	c *= 0.9;
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = (ALBEDO * 0.45 + vec3(0.05)) * rim;
	if (blaze > 0.5) {
		ALBEDO *= 0.35;
		EMISSION = (OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2))) * (1.05 + 0.7 * flare + 0.15 * sin(clock * 17.0 + own.y * 4.0));
	}
	ROUGHNESS = 1.0;
}
