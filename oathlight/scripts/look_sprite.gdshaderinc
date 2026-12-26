// Alter Wald: Pflanzen als gemalte Bilder (art/wald/pflanzen.png, Entwurf in entwurf/wald_bilder). Je drei Schichten stehen
// hintereinander. Weil die Kamera schraeg darauf schaut, verschieben sie sich leicht: Aus der Naehe wirkt das Bild raeumlich.
// NORMAL.x = Schicht (-1 hinten, 0, 1 vorn), UV = Ecke im Bild, UV2.x = Sorte
global uniform sampler2D plants : filter_nearest_mipmap, repeat_disable;
const float CELLS = 12.0;

float toss(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Welches Bild: Tannen 0-1, Waldbaeume 2, 3, 5, Einzelbaeume 4, 2, Buesche 6-7, Schilf 8-9, Farn 10, Halme 11
float cell_of(float sort, float luck) {
	if (sort < 0.5) return luck < 0.6 ? 0.0 : 1.0;
	if (sort < 1.5) return luck < 0.4 ? 2.0 : (luck < 0.75 ? 3.0 : 5.0);
	if (sort < 2.5) return luck < 0.6 ? 4.0 : 2.0;
	if (sort < 3.5) return luck < 0.55 ? 6.0 : 7.0;
	if (sort < 4.5) return luck < 0.5 ? 8.0 : 9.0;
	return sort < 5.5 ? 10.0 : 11.0;
}

// Ecke der Tafel. Gezeichnet wird sie flach zum Bild, damit nichts schraeg steht. Verdeckt wird sie aber, als stuende sie aufrecht am Ort
vec4 card_at(vec3 v, float layer, mat4 model, mat4 camera, mat4 view, mat4 lens, float push) {
	vec3 root = model[3].xyz;
	vec2 to = normalize(camera[2].xz + vec2(0.0, 0.0001));
	float wide = length(model[0].xyz);
	float high = length(model[1].xyz);
	float up = clamp(1.0 / max(sqrt(1.0 - camera[2].y * camera[2].y), 0.1), 1.0, 1.8);
	root += vec3(to.x * 0.67, 0.74, to.y * 0.67) * layer * 0.34 * min(1.0, max(v.y, 0.0) * 0.6) * wide;
	float across = v.x * wide + push;
	vec4 seen = lens * (view * vec4(root, 1.0) + vec4(across, v.y * high, 0.0, 0.0));
	vec4 true_at = lens * view * vec4(root + vec3(to.y, 0.0, -to.x) * across + vec3(0.0, v.y * high * up, 0.0), 1.0);
	seen.z = true_at.z / true_at.w * seen.w;
	return seen;
}

vec4 plant(vec2 uv, float cell, float layer, float flip) {
	uv.x = flip > 0.5 ? 1.0 - uv.x : uv.x;
	return texture(plants, vec2((cell + uv.x) / CELLS, (layer + 1.0 + uv.y) / 3.0));
}

// Farbleiter: dunkles Blaugruen, sattes Gruen, oben gelbliches Oliv
vec3 ladder(float v, vec3 a, vec3 b, vec3 c, vec3 d, vec3 e) {
	v = clamp(v, 0.0, 1.0) * 4.0;
	return v < 1.0 ? mix(a, b, v) : (v < 2.0 ? mix(b, c, v - 1.0) : (v < 3.0 ? mix(c, d, v - 2.0) : mix(d, e, v - 3.0)));
}

// hue: Farbe der Landschaft. Sie entscheidet nur ueber die Familie: Wald, Tanne, Herbst, Schnee
vec3 leaf_tone(float v, float wood, float sort, vec3 hue, float cold, float luck) {
	if (wood > 0.5) {
		return ladder(v, vec3(0.075, 0.048, 0.045), vec3(0.160, 0.098, 0.078), vec3(0.255, 0.165, 0.120), vec3(0.375, 0.262, 0.185), vec3(0.500, 0.380, 0.270));
	}
	if (cold > 0.5) {
		return ladder(v, vec3(0.110, 0.150, 0.180), vec3(0.200, 0.260, 0.300), vec3(0.360, 0.430, 0.480), vec3(0.580, 0.640, 0.700), vec3(0.780, 0.830, 0.880));
	}
	if (sort > 0.5 && sort < 2.5 && (hue.b > hue.g || hue.r > hue.g * 1.12) && luck > 0.45) {
		return ladder(v, vec3(0.090, 0.050, 0.040), vec3(0.200, 0.098, 0.060), vec3(0.360, 0.190, 0.085), vec3(0.540, 0.325, 0.130), vec3(0.720, 0.530, 0.250));
	}
	if (sort < 0.5) {
		return ladder(v, vec3(0.035, 0.080, 0.080), vec3(0.065, 0.150, 0.130), vec3(0.125, 0.245, 0.185), vec3(0.235, 0.365, 0.245), vec3(0.420, 0.510, 0.330));
	}
	if (sort > 3.5 && sort != 5.0) { // Schilf und Halme
		return ladder(v, vec3(0.070, 0.140, 0.090), vec3(0.150, 0.240, 0.120), vec3(0.290, 0.360, 0.165), vec3(0.460, 0.490, 0.230), vec3(0.650, 0.640, 0.340));
	}
	return ladder(v, vec3(0.040, 0.082, 0.062), vec3(0.080, 0.165, 0.098), vec3(0.155, 0.255, 0.115), vec3(0.310, 0.370, 0.155), vec3(0.590, 0.570, 0.290));
}
