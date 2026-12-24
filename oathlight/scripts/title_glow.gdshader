shader_type canvas_item;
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
	c *= 1.0 - quiet * smoothstep(0.46, 0.05, UV.x);
	vec2 v = UV - vec2(0.55, 0.5);
	c *= 1.0 - dot(v, v) * edge;
	c = mix(c, floor(c * 26.0 + 0.5 + (grid - 0.47) * 0.9) / 26.0, dots);
	COLOR = vec4(c, COLOR.a);
}
