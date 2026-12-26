// Baeume der Pakete. Formen siehe crowns.gd und blocks.gd
#if LOOK == 4
global uniform float frost; // 1: Winter
#endif
#define LIGHT_AT (own.xy + own.zz)
#include "res://scripts/look_light.gdshaderinc"

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	if (COLOR.a < 0.05) {
		discard;
	}
	if (COLOR.a < 0.99 && bark < 0.5 && tall > 1.7) {
#if LOOK == 4
		// Steht ein Trupp dahinter, fallen ganze Laubbueschel weg, bis nur der Stamm bleibt. Kein Punktraster
		float left = (COLOR.a - 0.30) / 0.70;
		if (loose > 0.5 ? rnd(floor(cut / 3.0) + 9.0) > left : left < 0.6) {
			discard;
		}
#else
		// Steht ein Trupp dahinter, wird die Krone durchscheinend, wie in tree.gdshader
		ivec2 d = ivec2(FRAGCOORD.xy) % 4;
		int m = (d.x ^ d.y) * 4 + d.y;
		if ((float((m % 4) * 4 + m / 4) + 0.5) / 16.0 > COLOR.a) {
			discard;
		}
#endif
	}
#if LOOK == 4
	float inside = 1.0;
	if (loose > 0.5) {
		inside = clump(cut);
		if (inside < 0.0) {
			discard;
		}
	}
#else
	if (loose > 0.5) {
		// Bueschel aus dem Unterholz (foliage.gd)
		vec2 i = floor(cut);
		vec2 f = fract(cut) - 0.5;
		float a = rnd(i + 0.5) * 6.283;
		f = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * f;
		if (abs(f.x) > 0.27 * (1.0 - pow(abs(f.y) / 0.52, 1.8))) {
			discard;
		}
	}
#endif
	vec3 c = COLOR.rgb;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 p = abs(n.y) > 0.6 ? own.xz : vec2(own.x + own.z, own.y);
	float near = 1.0 - smoothstep(50.0, 100.0, -VERTEX.z);
#if LOOK == 1
	// Laubkloetze: grobe Blattmuster, oben hell
	vec2 d = floor(p / 0.17);
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.22);
	float leaf = rnd(d);
	c *= 1.0 + near * (leaf > 0.80 ? 0.16 : (leaf < 0.24 ? -0.20 : 0.0));
	c *= mix(0.66, 1.10, smoothstep(0.6, 4.2, tall)) * (n.y > 0.5 ? 1.08 : 1.0);
	c = veil(cinder(clamp(c, 0.0, 1.0)), lit(at));
#elif LOOK == 2
	if (bark < 0.5) {
		// Laub: drei Lasuren uebereinander, die Tupfen haben einen dunklen Rand
		c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.15) * 1.10;
		float dab = puff(p * 1.5) * 0.7 + puff(p * 4.1) * 0.3;
		float high = smoothstep(0.52, 0.58, dab + 0.16 * n.y);
		c *= mix(vec3(0.72, 0.80, 0.98), mix(vec3(1.02, 1.04, 1.06), vec3(1.12, 1.10, 0.90), smoothstep(0.1, 0.4, c.g - c.b)), high);
		c *= 1.0 - 0.22 * smoothstep(0.05, 0.01, abs(dab + 0.16 * n.y - 0.545)) * near;
		c = mix(c, vec3(1.0, 0.98, 0.90), smoothstep(0.70, 0.76, dab) * 0.45);
		c = mix(c, vec3(0.16, 0.22, 0.42), smoothstep(1.7, 0.6, tall) * 0.35);
	}
	c = veil(cinder(clamp(c, 0.0, 1.0)), lit(at));
#elif LOOK == 4
	// Laub aus vielen kleinen, gezeichneten Blattbuescheln: oben warm und hell, innen fast schwarz
	float grey = dot(c, vec3(0.3, 0.59, 0.11));
	if (bark > 0.5) {
		c = mix(vec3(0.135, 0.095, 0.080), vec3(0.290, 0.205, 0.150), floor(puff(p * vec2(6.0, 0.9)) * 5.0) / 5.0);
		c *= tall < 0.7 ? 0.72 : 1.0;
	} else {
		bool rust = c.b > c.g || c.r > c.g * 1.12; // bunte Kronen werden herbstlich
		bool pine = !rust && c.b > c.r * 1.25;
		vec3 deep = rust ? vec3(0.140, 0.070, 0.045) : (pine ? vec3(0.045, 0.080, 0.075) : vec3(0.060, 0.085, 0.045));
		vec3 high = rust ? vec3(0.640, 0.390, 0.150) : (pine ? vec3(0.260, 0.400, 0.310) : vec3(0.400, 0.430, 0.185));
		// Jede Karte ist ein Laubbueschel mit gelapptem Rand: oben hell, zum Rand dunkel. Ruhige Flaechen statt Einzelpunkte
		vec2 i = loose > 0.5 ? floor(cut / 3.0) : floor(p / 0.9);
		float mass = puff(own.xz * 0.35 + own.y * 0.8);
		float v = 0.02 + grey * 1.45 + (rnd(i + 3.0) - 0.5) * 0.34 + (mass - 0.5) * 0.5 - 0.10 * n.x;
		v += loose > 0.5 ? (rnd(floor(cut * 1.67) + 5.0) - 0.5) * 0.20 + (0.5 - fract(cut.y / 3.0)) * 0.42 - 0.26 * (1.0 - smoothstep(0.02, 0.12, inside)) : -0.10;
		v *= mix(0.70, 1.0, smoothstep(0.8, 3.0, tall));
		v = floor(clamp(v, 0.0, 1.0) * 5.0 + 0.5) / 5.0;
		c = mix(deep, high, v) ;
		if (frost > 0.5) { // verschneite Kronen
			c = mix(vec3(0.20, 0.25, 0.30), vec3(0.66, 0.71, 0.77), v);
		}
		NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.7));
	}
	c = veil(cinder(clamp(c, 0.0, 1.0)), lit(at));
#else
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.42);
	c *= bark > 0.5 ? vec3(0.62, 0.62, 0.66) : vec3(0.86, 0.92, 0.90);
	c *= 0.70 + 0.55 * puff(p * vec2(4.6, 2.0));
	c *= mix(0.45, 1.10, smoothstep(0.6, 4.4, tall));
	// Dunst haengt zwischen den Staemmen
	c = mix(c, vec3(0.40, 0.45, 0.49), smoothstep(1.6, 0.0, tall) * 0.40);
	c = veil(cinder(c), lit(at));
	wet = 0.0;
#endif
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ROUGHNESS = 1.0;
}
