shader_type spatial;
#include "res://scripts/look.gdshaderinc"
#if LOOK == 4
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled;
#else
render_mode diffuse_lambert, specular_disabled, cull_disabled;
#endif
#include "res://scripts/sight.gdshaderinc"
#include "res://scripts/noise.gdshaderinc"
#include "res://scripts/gust.gdshaderinc"
global uniform float rich;
varying vec2 at;
varying float tall;
varying vec3 own;
varying float bark;
varying float loose;
varying vec2 cut;

#if LOOK == 4
#include "res://scripts/look_plant.gdshaderinc"
#else
void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	tall = VERTEX.y;
	own = VERTEX + vec3(root.x, 0.0, root.z) * 3.0;
	bark = UV.x;
	loose = UV.y;
	cut = UV2;
#if LOOK == 0
	if (bark < 0.5) {
		// Steht ein Trupp dahinter, zieht sich die Krone zu einem kleinen Schopf am Stamm zusammen. Kein Punktmuster
		VERTEX = mix(vec3(0.0, 1.75, 0.0), VERTEX, mix(0.30, 1.0, smoothstep(0.30, 1.0, COLOR.a)));
	}
#endif
	float t = TIME * 1.1 + root.x * 0.13 + root.z * 0.17;
	VERTEX.x += (sin(t) + 0.4 * sin(t * 2.3)) * 0.022 * max(VERTEX.y - 0.8, 0.0) * rich;
	float blow = breeze(root.xz);
	float high = max(own.y - 0.8, 0.0);
	VERTEX += lean(MODEL_MATRIX, blow * high * (0.115 + 0.04 * sin(TIME * 5.3 + root.x + root.z)));
	// Einzelne Blaetter zittern
	VERTEX.y += sin(TIME * 3.1 + VERTEX.x * 7.0 + root.z) * 0.02 * UV.y * step(0.5, fancy);
}

#if LOOK > 0
#include "res://scripts/look_tree.gdshaderinc"
#else
void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL; // Blaetter und Kronen sind von beiden Seiten gleich beleuchtet
	}
	if (COLOR.a < 0.05) {
		discard;
	}
	vec3 c = COLOR.rgb;
	float vein = 1.0;
	if (loose > 0.5) {
		// Drei mal drei Blaetter je Karte, jedes anders gedreht, spitz an beiden Enden
		vec2 i = floor(cut);
		vec2 f = fract(cut) - 0.5;
		float a = rnd(i + 0.5) * 6.283;
		f = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * f;
		float wide = 0.27 * (1.0 - pow(abs(f.y) / 0.52, 1.8));
		if (abs(f.x) > wide) {
			discard;
		}
		vein = (0.95 + 0.10 * rnd(i + 4.0)) * (0.98 + 0.12 * f.y);
	}
	c *= vein;
	// Unten dunkler, oben von der Sonne aufgehellt
	c *= mix(1.0, mix(0.70, 1.13, loose > 1.5 || abs(loose - 0.4) < 0.05 ? 0.95 : smoothstep(0.9, 4.0, tall)), rich);
	vec3 shine = vec3(0.0);
	if (fancy > 0.5 && bark < 0.5) {
		// Laub: Buescheln aus hellen und dunklen Tupfen, die Sonnenseite warm, der Schatten kuehl
		vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec2 p = abs(n.y) > 0.6 ? own.xz : vec2(own.x + own.z, own.y);
		float near = 1.0 - smoothstep(45.0, 95.0, -VERTEX.z);
		vec2 leaf = floor(p / 0.13);
		float clump = puff(p * 1.7);
		float sun = dot(n, SUN);
		c *= 0.84 + 0.18 * smoothstep(0.25, 0.75, clump);
		c *= 1.0 + (rnd(leaf) - 0.5) * 0.10 * near;
		c *= mix(vec3(0.80, 0.92, 1.06), vec3(1.02, 0.98, 0.84), smoothstep(-0.3, 0.8, sun));
		// Licht scheint durch den Rand der Krone
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
		shine = c * vec3(0.30, 0.34, 0.14) * rim * smoothstep(-0.2, 0.7, sun) * (1.0 - night) * lit(at);
		if (fancy > 1.5) {
			float shade = overcast(at) * (1.0 - night);
			c *= mix(vec3(1.10, 1.05, 0.92), vec3(0.62, 0.68, 0.80), shade);
			shine *= mix(2.6, 0.5, shade);
		}
	}
	c = veil(cinder(vivid(c)), lit(at));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	EMISSION = shine;
	ROUGHNESS = 1.0;
}
#endif
#endif
