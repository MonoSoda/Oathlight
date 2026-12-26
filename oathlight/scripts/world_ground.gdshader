shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Boden der Weltkarte im Stil der Kapitel: gemalte Flaechen, fliessende Laendergrenzen, Halme, Kiesel und Wege.
#include "res://scripts/noise.gdshaderinc"
uniform sampler2D tones : filter_linear, repeat_disable; // Grundfarbe der Laender
uniform sampler2D kinds : filter_linear, repeat_disable; // r Wiese, g Schnee, b Schatten, a Abstand zum Weg
uniform float reach = 52.0;
uniform float dot_size = 0.2;
varying vec3 own;

void vertex() {
	own = VERTEX;
}

void fragment() {
	vec2 q = (floor(own.xz / dot_size) + 0.5) * dot_size;
	vec2 warp = vec2(puff(q * 0.55), puff(q * 0.55 + 41.0)) - 0.5;
	vec2 grit = vec2(rnd(floor(q / dot_size)), rnd(floor(q / dot_size) + 9.0)) - 0.5;
	vec2 uv = (q + warp * 4.0 + grit * 1.6) / (2.0 * reach) + 0.5;
	vec3 c = texture(tones, uv).rgb;
	vec4 k = texture(kinds, uv);
	float road = texture(kinds, (q + warp * 1.1 + grit * 0.25) / (2.0 * reach) + 0.5).a * 10.0;
	float green = clamp(k.r, 0.0, 1.0);
	// Mulden und Kuppen
	float dale = puff(q * 0.16 + 310.0) * 0.6 + puff(q * 0.42 + 90.0) * 0.4;
	c *= mix(vec3(0.74, 0.86, 0.84), vec3(1.03, 1.02, 0.94), smoothstep(0.3, 0.7, dale));
	// Grasbueschel
	float tuft = puff(q * vec2(1.5, 1.1)) * 0.5 + puff(q * vec2(3.4, 2.2) + 11.0) * 0.5;
	c *= mix(1.0, 0.80 + 0.36 * smoothstep(0.28, 0.72, tuft), green);
	c = mix(c, c * vec3(1.10, 1.08, 0.74), green * smoothstep(0.58, 0.72, tuft) * 0.45);
	c *= 1.0 + (rnd(floor(q / dot_size) + 5.0) - 0.5) * 0.13 * (1.0 - k.g * 0.7);
	// Blueten
	float bud = step(0.986, rnd(floor(q / dot_size) + 70.0)) * step(0.5, puff(q * 0.3 + 200.0)) * green;
	c = mix(c, rnd(floor(q / dot_size) + 3.0) < 0.5 ? vec3(1.0, 0.94, 0.80) : vec3(1.0, 0.78, 0.30), bud * 0.9);
	// Vom Wind geriffelter Schnee
	float drift = puff(q * vec2(0.5, 1.7) + warp * 2.0) * 0.65 + puff(q * vec2(1.3, 3.2)) * 0.35;
	c = mix(c, mix(vec3(0.54, 0.64, 0.88), vec3(0.84, 0.88, 0.97), smoothstep(0.28, 0.68, drift)), k.g * 0.85);
	// Schattenland: gluehende Risse
	vec2 crack = stones(q * 0.42 + warp);
	float vein = (1.0 - smoothstep(0.02, 0.09, crack.x)) * smoothstep(0.55, 0.9, k.b) * smoothstep(0.42, 0.62, puff(q * 0.2 + 60.0));
	c *= mix(1.0, 0.80 + 0.35 * crack.y, k.b);
	// Weg mit Kieseln und dunklem Saum
	float on = 1.0 - smoothstep(0.62, 0.95, road);
	float rim = (1.0 - smoothstep(0.95, 1.5, road)) * (1.0 - on);
	vec2 peb = stones(q * 1.5);
	vec3 way = mix(vec3(0.72, 0.56, 0.34), vec3(0.90, 0.77, 0.52), smoothstep(0.02, 0.2, peb.x) * (0.55 + 0.45 * peb.y));
	way = mix(way, vec3(0.74, 0.72, 0.80), k.g * 0.6);
	way = mix(way, vec3(0.45, 0.34, 0.52), k.b * 0.8);
	c = mix(c, c * 0.72, rim);
	c = mix(c, way, on);
	// Strand: Sand, nasser Saum
	float shore = own.y + (puff(q * 0.8 + 20.0) - 0.5) * 0.7;
	vec3 sand = mix(vec3(0.90, 0.78, 0.54), vec3(0.80, 0.66, 0.44), puff(q * 2.4)) * mix(vec3(1.0), vec3(0.62, 0.50, 0.74), k.b);
	c = mix(c, sand, 1.0 - smoothstep(0.42, 0.62, shore));
	c = mix(c, c * vec3(0.62, 0.66, 0.74), 1.0 - smoothstep(-0.25, 0.02, shore));
	// Steile Stellen zeigen Fels
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float cliff = smoothstep(0.78, 0.62, n.y + (puff(q * 1.4) - 0.5) * 0.12);
	float band = floor((own.y + puff(q * 0.6) * 0.8) / 0.45);
	c = mix(c, mix(vec3(0.46, 0.42, 0.50), vec3(0.62, 0.57, 0.62), rnd(vec2(band, 4.0))) * mix(vec3(1.0), vec3(0.6, 0.45, 0.85), k.b), cliff * 0.85);
#if LOOK == 4
	{
		// Alter Wald: Erde mit Grasflecken, Laub und Moor je Land, ausgetretene Wege
		float v = dot(c, vec3(0.3, 0.59, 0.11));
		float soft = puff(q * 0.5 + 11.0);
		float some = puff(q * 1.3 + 70.0);
		vec3 soil = mix(vec3(0.225, 0.165, 0.130), vec3(0.310, 0.230, 0.170), floor((soft * 0.6 + some * 0.4) * 6.0) / 6.0);
		vec3 land = texture(tones, uv).rgb;
		float fall = smoothstep(0.02, 0.16, land.r - land.g) * green; // Herbstland
		vec3 low = mix(mix(vec3(0.125, 0.180, 0.110), vec3(0.235, 0.275, 0.135), soft), mix(vec3(0.270, 0.175, 0.090), vec3(0.400, 0.270, 0.125), soft), fall);
		float cover = smoothstep(0.34, 0.54, puff(q * 0.22 + 310.0) * 0.6 + some * 0.4);
		vec3 wild = mix(soil, low, floor((0.25 + 0.75 * cover) * 4.0 + some * 0.8) / 4.8);
		wild = mix(wild, mix(vec3(0.33, 0.38, 0.45), vec3(0.56, 0.61, 0.67), smoothstep(0.28, 0.68, drift)), k.g);
		wild = mix(wild, mix(vec3(0.090, 0.070, 0.115), vec3(0.195, 0.150, 0.225), some), k.b);
		wild = mix(wild, vec3(0.395, 0.305, 0.220) * (0.86 + 0.22 * peb.y), on);
		wild = mix(wild, wild * 0.70, rim);
		wild = mix(wild, vec3(0.300, 0.245, 0.175) * (0.85 + 0.3 * some), 1.0 - smoothstep(0.42, 0.62, shore));
		c = mix(wild, vec3(v) * vec3(0.58, 0.58, 0.54), cliff * 0.85);
	}
#else
	c = calm(c) * vec3(0.83, 0.82, 0.86);
#endif
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	EMISSION = vec3(0.95, 0.35, 1.0) * vein * (0.75 + 0.25 * sin(TIME * 1.6 + q.x)) * (1.0 - on);
	ROUGHNESS = 1.0;
}
