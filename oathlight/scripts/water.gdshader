shader_type spatial;
render_mode diffuse_lambert, specular_disabled, shadows_disabled;
#include "res://scripts/sight.gdshaderinc"
#include "res://scripts/noise.gdshaderinc"
global uniform float rich;
uniform sampler2D bed : filter_linear, repeat_disable; // 0 = tief, 1 = Ufer
uniform vec4 ford = vec4(9999.0, 9999.0, 1.0, 0.0); // Mitte der Furt und Richtung des Weges
varying vec3 spot;

// Furt: heller Kies dicht unter dem Wasser, die Stroemung kraeuselt sich darueber
float ford_at(vec2 p) {
	vec2 d = p - ford.xy;
	float side = abs(dot(d, vec2(-ford.w, ford.z)));
	return (1.0 - smoothstep(4.0, 5.6, side + (puff(p * 0.7) - 0.5) * 1.6)) * (1.0 - smoothstep(12.0, 17.0, abs(dot(d, ford.zw))));
}

vec3 ford_bed(vec2 p, vec3 light_, vec3 dark_) {
	vec2 s = stones(p * 1.15);
	vec3 c = mix(dark_, light_, 0.35 + 0.65 * puff(p * 0.9));
	c = mix(c, mix(dark_, light_, 0.55 + 0.75 * s.y) , smoothstep(0.08, 0.2, s.x) * step(0.45, s.y));
	return c * (0.80 + 0.20 * smoothstep(0.02, 0.12, s.x));
}

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float swell(vec2 p) {
	return puff(p * 0.55 + vec2(TIME * 0.22, -TIME * 0.31)) + 0.6 * puff(p * 1.3 + vec2(-TIME * 0.35, -TIME * 0.42)) + 0.3 * puff(p * 3.1 + vec2(TIME * 0.5, -TIME * 0.8));
}

#if LOOK > 0
#include "res://scripts/look_water.gdshaderinc"
#else
void fragment() {
	vec2 at = fold(spot.xz);
	float ripple = sin(at.x * 1.3 + TIME * 0.8) * sin(at.y * 1.1 - TIME * 0.6) * sin((at.x + at.y) * 0.45 + TIME * 0.3);
	vec3 c = vec3(0.08, 0.62, 0.74) + smoothstep(0.55, 0.9, ripple) * mix(vec3(0.16), vec3(0.35, 0.5, 0.75), night);
	float thick = 0.78;
	if (fancy > 0.5) {
		// Klares Wasser: am Ufer durchsichtig, in der Tiefe satt, mit Wellen, Himmel und Sonnenglitzern
		float shore = texture(bed, at / 403.2 + 0.5).r;
		float h = swell(at);
		vec2 lean = vec2(h - swell(at + vec2(0.18, 0.0)), h - swell(at + vec2(0.0, 0.18)));
		vec3 n = normalize(vec3(lean.x * 1.5, 1.0, lean.y * 1.5));
		vec3 to_eye = normalize(CAMERA_POSITION_WORLD - spot);
		float depth = smoothstep(-0.05, 1.0, shore + (h - 0.95) * 0.16);
		c = mix(vec3(0.03, 0.27, 0.52), vec3(0.13, 0.66, 0.72), depth);
		c *= 0.86 + 0.30 * smoothstep(0.55, 1.35, h);
		float skin = pow(1.0 - clamp(dot(n, to_eye), 0.0, 1.0), 2.0);
		vec3 sky = mix(vec3(0.62, 0.86, 0.98), vec3(0.36, 0.34, 0.72), night);
		c = mix(c, sky, clamp(skin * 1.1, 0.0, 0.55));
		// Feine Wellenkaemme
		float crest = smoothstep(0.030, 0.0, abs(h - 1.12)) + 0.6 * smoothstep(0.022, 0.0, abs(h - 0.86));
		c += crest * mix(vec3(0.10, 0.13, 0.13), vec3(0.10, 0.14, 0.22), night) * (0.4 + 0.6 * puff(at * 0.13));
		float glint = pow(max(dot(n, normalize(SUN + to_eye)), 0.0), 220.0);
		if (fancy > 1.5) {
			// Ultra: Wolken spiegeln sich, und die Sonne streut Funken ueber die Wellen
			c = mix(c, vec3(0.93, 0.96, 1.0), smoothstep(0.50, 0.75, puff(at * 0.05 + lean * 1.5 + vec2(TIME * 0.02, 0.0))) * 0.30 * (1.0 - night));
			glint = max(glint, smoothstep(0.80, 0.95, puff(at * 5.0 + TIME * 0.9)) * smoothstep(0.55, 0.8, puff(at * 4.0 - TIME * 0.7)));
		}
		c += smoothstep(0.35, 0.8, glint) * mix(vec3(0.75, 0.70, 0.55), vec3(0.4, 0.45, 0.7), night);
		// Schaum: ein fester Saum und Linien, die an Land laufen
		float edge = shore + (puff(at * 1.4 + vec2(TIME * 0.12, 0.0)) - 0.5) * 0.12;
		float lace = smoothstep(0.35, 0.65, puff(at * 3.4 - vec2(TIME * 0.3, TIME * 0.2)));
		float foam = smoothstep(0.87, 0.95, edge) * mix(0.55, 1.0, lace);
		float line = fract(edge * 5.5 - TIME * 0.16);
		foam = max(foam, smoothstep(0.10, 0.0, abs(line - 0.5)) * smoothstep(0.62, 0.84, edge) * lace * 0.65);
		foam *= 1.0 - smoothstep(1.0, 1.1, edge);
		c = mix(c, vec3(0.93, 0.99, 0.98), foam * 0.85);
		thick = clamp(mix(0.94, 0.50, depth) + foam * 0.45 + skin * 0.2, 0.0, 1.0);
	} else if (rich > 0.1) {
		float shore = texture(bed, at / 403.2 + 0.5).r;
		vec3 deep = mix(vec3(0.03, 0.36, 0.60), vec3(0.16, 0.74, 0.76), smoothstep(0.25, 0.95, shore));
		// Stroemung: lange, schmale Glanzlichter
		float run = sin(at.x * 2.1 + sin(at.y * 0.35 + TIME * 0.5) * 1.6) * sin(at.y * 0.55 - TIME * 1.1 + sin(at.x * 0.8));
		c = mix(c, deep + smoothstep(0.72, 0.95, run) * mix(vec3(0.20), vec3(0.30, 0.42, 0.6), night), rich);
		// Schaum am Ufer
		float edge = shore + 0.05 * sin(at.x * 1.7 + TIME * 0.9) + 0.05 * sin(at.y * 1.9 - TIME * 0.7);
		float foam = smoothstep(0.86, 0.94, edge) * (1.0 - smoothstep(1.0, 1.1, edge));
		c = mix(c, vec3(0.88, 0.97, 0.96), foam * 0.75 * rich);
		thick = mix(0.90, 0.66, smoothstep(0.3, 0.95, shore)) + foam * 0.2;
	}
	float shoal = ford_at(at);
	if (shoal > 0.01) {
		vec3 sand = mix(ford_bed(at, vec3(0.86, 0.78, 0.58), vec3(0.58, 0.55, 0.42)), vec3(0.40, 0.76, 0.76), 0.22);
		float run = sin(dot(at - ford.xy, vec2(-ford.w, ford.z)) * 2.2 - TIME * 2.4 + 3.0 * puff(at * 0.6));
		sand += smoothstep(0.86, 0.99, run) * step(0.5, puff(at * 1.7 + TIME * 0.2)) * 0.22;
		sand = mix(sand, sand * vec3(0.55, 0.62, 1.0), night * 0.6);
		c = mix(c, sand, shoal * 0.9);
		thick = mix(thick, 0.94, shoal);
	}
	c = veil(c, lit(at));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = thick;
}
#endif
