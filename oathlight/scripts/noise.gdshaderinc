// Gemeinsame Muster fuer die schoenen Grafikstufen (fancy: 0 = aus, 1 = Hoch, 2 = Ultra).
global uniform float fancy;
const vec3 SUN = vec3(-0.396, 0.766, 0.507); // Richtung zur Sonne, wie in daylight.gd

float rnd(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13 + p.y);
}

float puff(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rnd(i), rnd(i + vec2(1.0, 0.0)), f.x), mix(rnd(i + vec2(0.0, 1.0)), rnd(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Steine: x = Abstand zur Fuge, y = Zufallswert des Steins
vec2 stones(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = 9.0;
	float b = 9.0;
	float who = 0.0;
	for (int z = -1; z <= 1; z++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(z));
			vec2 q = i + o;
			float d = length(o + 0.15 + 0.7 * vec2(rnd(q), rnd(q + 31.7)) - f);
			if (d < a) {
				b = a;
				a = d;
				who = rnd(q + 7.3);
			} else if (d < b) {
				b = d;
			}
		}
	}
	return vec2(b - a, who);
}
