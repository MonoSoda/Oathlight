shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "res://scripts/sight.gdshaderinc"
#include "res://scripts/noise.gdshaderinc"
global uniform float rich;
varying vec2 at;
varying float tall;
varying vec3 own;
varying float bark;
varying float loose;
varying vec2 cut;

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	tall = VERTEX.y;
	own = VERTEX + vec3(root.x, 0.0, root.z) * 3.0;
	bark = UV.x;
	loose = UV.y;
	cut = UV2;
	float t = TIME * 1.1 + root.x * 0.13 + root.z * 0.17;
	VERTEX.x += (sin(t) + 0.4 * sin(t * 2.3)) * 0.022 * max(VERTEX.y - 0.8, 0.0) * rich;
	// Einzelne Blaetter zittern
	VERTEX.y += sin(TIME * 3.1 + VERTEX.x * 7.0 + root.z) * 0.02 * UV.y * step(0.5, fancy);
}

void fragment() {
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
		vein = (0.86 + 0.30 * rnd(i + 4.0)) * mix(0.80, 1.06, smoothstep(0.0, 0.07, abs(f.x))) * (0.92 + 0.22 * f.y);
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
		vec2 leaf = floor(p / vec2(0.09, 0.07));
		float clump = puff(p * 2.1) * 0.65 + puff(p * 5.0) * 0.35;
		float sun = dot(n, SUN);
		c *= 0.70 + 0.38 * smoothstep(0.25, 0.75, clump);
		c *= 1.0 + (rnd(leaf) - 0.5) * 0.30 * near;
		c *= mix(vec3(0.80, 0.92, 1.06), vec3(1.02, 0.98, 0.84), smoothstep(-0.3, 0.8, sun));
		// Licht scheint durch den Rand der Krone
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
		shine = c * vec3(0.30, 0.34, 0.14) * rim * smoothstep(-0.2, 0.7, sun) * (1.0 - night) * lit(at);
	}
	c = veil(vivid(c), lit(at));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	EMISSION = shine;
	ROUGHNESS = 1.0;
}
