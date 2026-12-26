shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Gemalte Dinge auf der Weltkarte. UV.x: 0 schlicht, 1 Mauerwerk, 2 Fels, 3 Laub, 4 Nadeln, 5 Dach, 6 Wolke. UV.y: Hoehe ueber dem Boden.
#include "res://scripts/noise.gdshaderinc"
uniform float sway = 0.05;
uniform float haze = 1.0; // unter 1 im Punktraster durchscheinend
varying vec3 own;
varying float what;
varying float up;

void vertex() {
	own = VERTEX;
	what = UV.x;
	up = UV.y;
	if (UV.x > 2.5 && UV.x < 4.5) {
		float t = TIME * 1.2 + VERTEX.x * 0.3 + VERTEX.z * 0.4;
		VERTEX.x += sin(t) * sway * UV.y;
	}
}

void fragment() {
	if (haze < 1.0) {
		ivec2 d = ivec2(FRAGCOORD.xy) % 4;
		int m = (d.x ^ d.y) * 4 + d.y;
		if ((float((m % 4) * 4 + m / 4) + 0.5) / 16.0 > haze) {
			discard;
		}
	}
	vec3 c = COLOR.rgb;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float a = abs(n.y) > 0.8 ? own.z : own.y;
	vec2 p = vec2(abs(n.x) > abs(n.z) ? own.z : own.x, a);
	int k = int(what + 0.5);
	float sun = dot(n, SUN);
	if (k == 1) {
		float row = floor(p.y / 0.42);
		vec2 s = vec2(p.x / 0.62 + 0.5 * mod(row, 2.0), p.y / 0.42);
		vec2 f = abs(fract(s) - 0.5) * 2.0;
		c *= 0.86 + 0.26 * rnd(vec2(floor(s.x), row));
		c *= mix(1.0, 0.66, max(smoothstep(0.74, 0.92, f.x), smoothstep(0.62, 0.86, f.y)));
		c = mix(c, vec3(0.36, 0.52, 0.30), smoothstep(0.62, 0.78, puff(own.xz * 1.6 + own.y * 0.9)) * 0.45 * (1.0 - smoothstep(0.4, 2.4, up)));
	} else if (k == 2) {
		float lay = own.y + puff(own.xz * 0.5) * 1.6;
		c *= 0.80 + 0.36 * rnd(vec2(floor(lay / 0.55), 2.0));
		c *= 0.84 + 0.30 * puff(vec2(p.x * 1.9, p.y * 0.6) + 8.0);
		c *= mix(vec3(0.72, 0.76, 1.0), vec3(1.10, 1.04, 0.94), smoothstep(-0.2, 0.7, sun));
	} else if (k == 3 || k == 4) {
		vec2 l = k == 3 ? floor(vec2(own.x + own.z * 0.6, own.y + own.z * 0.3) / 0.17) : floor(vec2(own.x + own.z, own.y * 1.6) / 0.17);
		c *= 0.76 + 0.40 * smoothstep(0.28, 0.72, puff(vec2(own.x + own.z, own.y * 1.2) * 2.1));
		c *= 0.90 + 0.22 * rnd(l);
		c *= mix(vec3(0.66, 0.80, 0.98), vec3(1.16, 1.08, 0.82), smoothstep(-0.3, 0.8, sun));
		c *= mix(0.66, 1.06, smoothstep(0.3, 2.0, up));
	} else if (k == 5) {
		float row = floor(own.y / 0.28);
		c *= 0.84 + 0.30 * rnd(vec2(floor(p.x / 0.36 + 0.5 * mod(row, 2.0)), row));
		c *= mix(0.68, 1.06, smoothstep(0.0, 0.4, fract(own.y / 0.28)));
	} else if (k == 6) {
		c *= mix(vec3(0.74, 0.79, 0.98), vec3(1.03, 1.02, 1.0), smoothstep(-0.25, 0.45, n.y + (puff(own.xz * 0.9) - 0.5) * 0.3));
	}
#if LOOK == 4
	{
		// Verwitterter Stein, dunkle Schindeln, bemooster Fels
		float v = dot(c, vec3(0.3, 0.59, 0.11));
		float keep = k == 0 ? 0.62 : (k == 5 ? 0.50 : 0.30);
		c = mix(vec3(v), c, keep) * (k == 5 ? vec3(0.62, 0.52, 0.46) : (k == 6 ? vec3(0.34, 0.36, 0.40) : vec3(0.60, 0.59, 0.55)));
		if (k == 2 && up > -0.5) {
			c = mix(c, vec3(0.170, 0.205, 0.105), smoothstep(0.50, 0.62, puff(own.xz * 0.7 + own.y * 0.5)) * smoothstep(0.1, 0.6, n.y) * 0.8 * (1.0 - smoothstep(0.62, 0.80, v)));
		}
	}
#else
	c = calm(c) * vec3(0.94, 0.94, 0.96);
#endif
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	EMISSION = k == 6 ? ALBEDO * 0.35 : vec3(0.0);
	ROUGHNESS = 1.0;
}
