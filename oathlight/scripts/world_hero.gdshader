shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Tarin auf der Weltkarte: geht auf der Reise, steht sonst lebendig da und hebt ab und zu das Schwert.
// UV wie in soldier.gdshader. INSTANCE_CUSTOM: y = geht, z = Schwert erhoben, w = Flamme lodert.
#include "res://scripts/look.gdshaderinc"
#include "res://scripts/detail.gdshaderinc"
#include "res://scripts/mixed.gdshaderinc"
global uniform float fancy;
uniform float clock;
varying vec3 own;
varying vec3 stance;
varying float flesh; // Haut und Haar: glatt, sonst haelt finer() sie fuer Holz

void vertex() {
	own = VERTEX;
	stance = NORMAL;
	flesh = is_flesh(mark_of(COLOR.a)) ? 1.0 : 0.0;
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
	if (UV.x > 8.5) {
		VERTEX = vec3(0.0); // die alten, festen Zungen am Schwert: Dort brennt jetzt flame.gdshader
	}
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (fancy > 0.5) {
		c = (flesh > 0.5 ? c * settled(own, normalize(stance)) : finer(c, own, normalize(stance))) * 1.05;
	}
	c *= 0.9;
	if (!FRONT_FACING) { // Innenseite von Kragen, Aermeln, Helmen und Umhaengen
		c *= 0.62;
	}
#if LOOK == 4
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.68) * vec3(0.84, 0.78, 0.71);
#endif
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = (ALBEDO * 0.45 + vec3(0.05)) * rim;
	ROUGHNESS = 1.0;
}
