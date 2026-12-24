shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "res://scripts/sight.gdshaderinc"
// Im Pixel-Stil kommt die Bodenfarbe aus einer Karte: weiche, unregelmaessige Raender statt Dreiecke, dazu Halme.
global uniform float pixel_style;
global uniform float pixel_dot;
global uniform float rich;
uniform sampler2D ground_map : filter_linear, repeat_disable;
uniform sampler2D wood : filter_linear, repeat_disable; // 1 = Wald, hier ist man versteckt
uniform sampler2D ways : filter_linear, repeat_disable; // Abstand zum naechsten Weg, 1 = 10 Meter
uniform float size;
uniform float cell;
uniform bool snow;
uniform bool paved; // Burg: Wege ohne Fahrspuren
varying vec2 at;
varying float up;
varying float tall;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at = w.xz;
	tall = w.y;
	up = NORMAL.y;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13 + p.y);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec3 c = vivid(COLOR.rgb);
	if (pixel_style > 0.5) {
		float near = 1.0 - smoothstep(38.0, 80.0, -VERTEX.z);
		vec2 dot_at = floor(at / pixel_dot);
		vec2 q = (dot_at + 0.5) * pixel_dot;
		if (up > 0.9) {
			vec2 warp = vec2(cloud(q * 0.7), cloud(q * 0.7 + 41.0)) - 0.5;
			vec2 grit = vec2(hash(dot_at), hash(dot_at + 17.0)) - 0.5;
			vec3 g = texture(ground_map, (q + (warp * 1.9 + grit * 0.8) * cell) / size + 0.5).rgb;
			g = mix(vec3(dot(g, vec3(0.3, 0.59, 0.11))), g, 1.08);
			g *= 0.93 + 0.14 * cloud(q * 0.33 + 9.0);
			// Wege: breit und hell mit weichem Rand, Fahrspuren und dunklem Saum. In der Furt enden sie.
			float cells = size / cell;
			float way = texture(ways, ((q / size + 0.5) * cells + 0.5) / (cells + 1.0)).r * 10.0;
			float rough = way + (cloud(q * 0.55 + 3.0) - 0.5) * 1.1 + grit.x * 0.35;
			float dry = smoothstep(-0.35, -0.05, tall);
			vec3 sand = snow ? mix(vec3(0.60, 0.55, 0.52), vec3(0.68, 0.65, 0.64), cloud(q * 0.9 + 21.0)) : mix(vec3(0.83, 0.71, 0.49), vec3(0.75, 0.62, 0.41), cloud(q * 0.9 + 21.0));
			sand *= 1.0 - (paved ? 0.0 : 0.12) * smoothstep(0.5, 0.1, abs(way - 1.3 + grit.y * 0.2)) * smoothstep(0.35, 0.6, cloud(q * 0.21 + 60.0));
			g *= 1.0 - 0.16 * dry * (1.0 - smoothstep(3.7, 4.4, rough));
			g = mix(g, sand, dry * (1.0 - smoothstep(3.3, 3.6, rough)));
			// Halme: zwei Punkte hoch, in lockeren Bueschen
			float green = snow ? 0.25 : smoothstep(0.02, 0.10, g.g - g.r);
			float bush = smoothstep(0.45, 0.75, cloud(q * 0.5 + 77.0));
			float blade = step(0.90 - bush * 0.12, hash(vec2(dot_at.x, floor(dot_at.y * 0.5))));
			g *= 1.0 - blade * 0.17 * green * near;
			g *= 1.0 + (hash(dot_at + 5.0) - 0.5) * 0.10 * near;
			c = g;
			NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.65));
		} else {
			// Fels: senkrechte Risse und waagerechte Baender
			float crack = cloud(vec2((at.x + at.y) * 1.6, tall * 0.35));
			float band = cloud(vec2((at.x - at.y) * 0.3, tall * 2.2) + 13.0);
			c = COLOR.rgb * (0.78 + 0.30 * crack + 0.16 * band);
		}
	}
	if (pixel_style > 0.5 && !paved) {
		// Ufer: Sand und Kies nach der Hoehe statt kantiger Dreiecke
		vec2 s = floor(at / 0.24);
		float shore = 1.0 - smoothstep(-0.30, 0.02, tall + (cloud(at * 0.8 + 30.0) - 0.5) * 0.35);
		vec3 pebble = mix(vec3(0.70, 0.62, 0.46), vec3(0.52, 0.49, 0.47), smoothstep(0.35, 0.7, cloud(s * 0.55)));
		pebble *= 0.88 + 0.24 * hash(s);
		c = mix(c, snow ? mix(pebble, vec3(0.75, 0.80, 0.88), 0.45) : pebble, shore * 0.95);
	}
	// Dunkler Waldboden mit klarem Rand, damit man sieht, wo das Versteck beginnt
	float trees = texture(wood, at / size + 0.5).r + (cloud(at * 1.3) - 0.5) * 0.25;
	vec3 leaf = snow ? vec3(0.50, 0.58, 0.68) : mix(vec3(0.13, 0.27, 0.20), vec3(0.24, 0.31, 0.17), cloud(at * 0.9 + 5.0));
	leaf *= 0.88 + 0.24 * hash(floor(at / 0.21));
	c = mix(c, leaf, smoothstep(0.40, 0.52, trees) * 0.88);
	if (rich > 0.1) {
		// Grosse Farbfelder und langsam ziehende Wolkenschatten
		float field = cloud(at * 0.045 + 3.0);
		c *= mix(vec3(1.0), mix(vec3(0.90, 0.98, 1.0), vec3(1.05, 1.02, 0.92), field), rich * (snow ? 0.4 : 1.0));
		float sky = cloud(at * 0.021 + vec2(TIME * 0.018, TIME * 0.011)) * 0.65 + cloud(at * 0.052 + vec2(TIME * 0.03, 0.0)) * 0.35;
		c *= 1.0 - smoothstep(0.52, 0.72, sky) * 0.17 * rich * (1.0 - night);
	}
	c = veil(c, lit(at));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ROUGHNESS = 1.0;
}
