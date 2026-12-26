shader_type canvas_item;
#include "res://scripts/look.gdshaderinc"
// Zeigt die Titelszene: Pixel-Stil, Leuchten um helle Stellen, Lichtstrahlen von der Sonne, ruhige Zone hinter dem Menue.
uniform sampler2D view : filter_linear, repeat_disable;
uniform float dots = 1.0;
uniform vec2 sun_at = vec2(0.6, 0.3); // Bildschirmort der Sonne
uniform vec3 ray_tint = vec3(1.0, 0.85, 0.55);
uniform float rays = 0.0;
uniform float bloom = 0.4;
uniform float quiet = 0.16;
uniform float edge = 0.34;
uniform float vivid = 1.10;

float glow_of(vec3 b) {
	return smoothstep(0.66, 1.0, max(max(b.r, b.g), b.b));
}

void fragment() {
	vec2 size = vec2(textureSize(view, 0));
	vec2 cell = floor(UV * size);
#if LOOK == 4
	float big = max(1.0, round(size.y / 400.0)); // grobe Bildpunkte wie im Spiel
	cell = (floor(cell / big) + 0.5) * big - 0.5;
#endif
	vec3 c = texture(view, (cell + 0.5) / size).rgb;
	ivec2 p = ivec2(cell) % 4;
	int a4 = p.x ^ p.y;
	float grid = float(((a4 & 1) << 3) | ((p.y & 1) << 2) | (a4 & 2) | ((p.y & 2) >> 1)) / 16.0;
	vec2 fit = vec2(size.y / size.x, 1.0);
	vec3 halo = vec3(0.0);
	int many = dots > 0.5 ? 14 : 26; // scharfe Fassung: mehr Proben statt Raster
	float jit = dots > 0.5 ? grid : 0.0;
	for (int i = 0; i < many && bloom > 0.0; i++) {
		float a = float(i) * 2.4 + jit * 1.2;
		vec3 b = texture(view, UV + vec2(cos(a), sin(a)) * fit * 0.050 * sqrt((float(i) + 0.5) / float(many))).rgb;
		halo += b * glow_of(b);
	}
	c = 1.0 - (1.0 - clamp(c, 0.0, 1.0)) * (1.0 - halo / float(many) * bloom);
	if (rays > 0.0) {
		float sum = 0.0;
		vec2 step_to = (sun_at - UV) * 0.80 / 16.0;
		vec2 q = UV + step_to * (dots > 0.5 ? grid : fract(52.98 * fract(dot(cell, vec2(0.0671, 0.00584)))));
		for (int i = 0; i < 16; i++) {
			vec3 b = texture(view, clamp(q, 0.002, 0.998)).rgb;
			sum += smoothstep(0.62, 0.95, dot(b, vec3(0.4, 0.45, 0.15)));
			q += step_to;
		}
		float far = length((UV - sun_at) / fit);
		c += ray_tint * rays * sum / 16.0 * smoothstep(1.5, 0.05, far) * (1.0 - 0.45 * c);
	}
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, vivid);
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.22);
#if LOOK == 1
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.16) * vec3(1.0, 1.03, 1.02);
#elif LOOK == 2
	{
		// Tusche an Farbgrenzen, glatte Lasuren, heller Papierton
		vec2 px = 1.6 / size;
		vec3 w = vec3(0.3, 0.59, 0.11);
		float here = dot(c, w);
		float a = dot(texture(view, UV + vec2(px.x, px.y)).rgb, w) - dot(texture(view, UV - vec2(px.x, px.y)).rgb, w);
		float b = dot(texture(view, UV + vec2(px.x, -px.y)).rgb, w) - dot(texture(view, UV + vec2(-px.x, px.y)).rgb, w);
		vec3 flat_c = c * (floor(here * 7.0 + 0.5) / 7.0) / max(here, 0.02);
		c = mix(c, flat_c, 0.70);
		c = mix(vec3(0.17, 0.13, 0.28), vec3(1.03, 1.0, 0.955), clamp(c * 1.10, 0.0, 1.0));
		c = mix(c, vec3(0.15, 0.11, 0.26), smoothstep(0.14, 0.36, length(vec2(a, b))) * (UV.y > 0.62 ? 0.40 : 0.70));
	}
#elif LOOK == 4
	{
		// Wie in den Kapiteln: erdige Toene, kuehle Schatten, wenige Farbstufen
		float v = dot(c, vec3(0.3, 0.59, 0.11));
		float strong = max(max(c.r, c.g), c.b) - min(min(c.r, c.g), c.b);
		c = mix(vec3(v), c, mix(0.55, 0.92, smoothstep(0.35, 0.65, strong)));
		c *= mix(vec3(0.62, 0.78, 0.92), vec3(0.98, 0.93, 0.82), smoothstep(0.08, 0.50, v));
		ivec2 grid = ivec2(floor(cell / big)) % 2;
		float top = max(max(c.r, c.g), c.b);
		float tone = sqrt(max(top, 0.0)) * 14.0 + ((float((grid.x ^ grid.y) * 2 + grid.y) + 0.5) / 4.0 - 0.5) * 0.75;
		c *= pow(floor(tone + 0.5) / 14.0, 2.0) / max(top, 0.001);
	}
#elif LOOK == 3
	{
		float grey = dot(c, vec3(0.3, 0.59, 0.11));
		float warm = smoothstep(0.16, 0.45, c.r - c.b) * smoothstep(0.55, 0.95, c.r);
		c = mix(mix(vec3(grey), c, 0.34) * vec3(0.72, 0.80, 0.88), c * vec3(1.06, 0.86, 0.66), warm);
		float drift = 0.5 + 0.5 * sin(UV.x * 7.0 + TIME * 0.13 + 2.0 * sin(UV.x * 3.0 - TIME * 0.05));
		c = mix(c, vec3(0.42, 0.48, 0.53), smoothstep(0.34, 0.0, abs(UV.y - 0.60 - 0.05 * drift)) * (0.20 + 0.18 * drift));
	}
#endif
	c *= 1.0 - quiet * smoothstep(0.46, 0.05, UV.x);
	vec2 v = UV - vec2(0.55, 0.5);
	c *= 1.0 - dot(v, v) * edge;
#if LOOK != 4
	c = mix(c, floor(c * 26.0 + 0.5 + (grid - 0.47) * 0.9) / 26.0, dots);
#endif
	COLOR = vec4(c, COLOR.a);
}
