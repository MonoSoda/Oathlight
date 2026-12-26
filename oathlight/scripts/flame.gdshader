shader_type spatial;
render_mode unshaded, blend_premul_alpha, shadows_disabled, depth_draw_never, cull_disabled, fog_disabled;
// Feuer fuer Spiel, Weltkarte und Titelbild. Jede Zunge, jeder Funke ist eine Tafel, die sich zur Kamera dreht (flame.gd).
// Alles bewegt sich im Shader, der Prozessor hat damit nichts zu tun. Sparsam und Mittel bekommen weniger Zungen.
// VERTEX = Fusspunkt, NORMAL = Richtung, UV = Ecke, UV2 = Breite und Hoehe,
// COLOR: r = Zufall, g = Art (0 Zunge, 0.25 Schein, 0.5 Funke, 0.75 Rauch), b = ab welcher Grafikstufe (0, 0.5, 1)
#include "res://scripts/noise.gdshaderinc"
#include "res://scripts/stance.gdshaderinc"
uniform vec3 core = vec3(1.0, 0.90, 0.50);
uniform vec3 mid = vec3(1.0, 0.58, 0.10);
uniform vec3 rim = vec3(0.93, 0.24, 0.05);
uniform float clock = -1.0; // Spielzeit, steht in der Pause. Unter 0 gilt die echte Zeit
uniform float rank = -1.0; // eigene Grafikstufe (Titelbild), sonst die des Spiels
uniform float lean = 0.3; // so weit neigt sich die Flamme zur schraegen Kamera
uniform float ahead = 0.22; // so weit rueckt die Flamme vor den, der brennt
uniform vec2 joint = vec2(1.42, 1.704); // Schulter des Traegers
uniform int bearer = 0; // 0 steht fest, sonst am Schwert: 1 Spiel, 2 Titelbild, 3 Weltkarte
varying flat vec4 what;
varying flat float level;
varying flat float now;
varying flat float age;

void vertex() {
	what = COLOR;
	level = rank < 0.0 ? fancy : rank;
	now = clock < 0.0 ? TIME : clock;
	age = 0.0;
	vec3 foot = VERTEX;
	vec3 tip = VERTEX + NORMAL;
	if (bearer == 1) {
		foot = stance_of(foot, vec2(2.0, joint.x), vec2(0.0, joint.y), INSTANCE_CUSTOM, now);
		tip = stance_of(tip, vec2(2.0, joint.x), vec2(0.0, joint.y), INSTANCE_CUSTOM, now);
#if LOOK == 4
		foot = flat_of(foot, MODEL_MATRIX, INV_VIEW_MATRIX);
		tip = flat_of(tip, MODEL_MATRIX, INV_VIEW_MATRIX);
#endif
	} else if (bearer == 2) {
		foot = title_stance(foot, 1.42, INSTANCE_CUSTOM, now);
		tip = title_stance(tip, 1.42, INSTANCE_CUSTOM, now);
	} else if (bearer == 3) {
		foot = world_stance(foot, 1.42, INSTANCE_CUSTOM, now);
		tip = world_stance(tip, 1.42, INSTANCE_CUSTOM, now);
	}
	vec3 at = (MODEL_MATRIX * vec4(foot, 1.0)).xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	float tall = bearer > 0 ? size : length(MODEL_MATRIX[1].xyz);
	vec3 up = normalize((MODEL_MATRIX * vec4(tip, 1.0)).xyz - at);
	vec2 room = UV2 * vec2(size, tall);
	vec2 q = vec2(UV.x - 0.5, UV.y);
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - at);
	if (level < what.b * 2.0 - 0.1) {
		room = vec2(0.0);
	}
	if (what.g > 0.12) {
		// Schein, Funken und Rauch liegen flach vor der Kamera
		up = INV_VIEW_MATRIX[1].xyz;
		q.y -= 0.5;
		if (what.g > 0.37) {
			bool smoke = what.g > 0.62;
			float t = now * (smoke ? 0.28 : 0.75) + what.r * 7.0;
			age = fract(t);
			float luck = fract(sin(floor(t) * 12.9 + what.r * 78.2) * 437.5);
			at.y += room.y * age * (smoke ? 1.0 : 0.75 + 0.5 * luck);
			at.x += (luck - 0.5 + sin(age * 6.0 + what.r * 40.0) * 0.22 + 0.35 * age) * room.y * 0.38;
			at.z += (fract(luck * 7.3) - 0.5) * room.y * 0.28;
			room = vec2(room.x * (smoke ? 0.5 + 1.1 * age : 1.0 - 0.7 * age));
		}
	} else if (bearer == 0) {
		up = normalize(up + INV_VIEW_MATRIX[1].xyz * lean);
		at += to_eye * room.x * ahead;
	}
	if (bearer > 0 && joint.x > 2.0) {
		at += to_eye * 0.35 * size; // vor die breite Klinge der Glefe
	}
	vec3 side = normalize(cross(up, to_eye));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at + side * q.x * room.x + up * q.y * room.y, 1.0);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, UV.y);
#if LOOK == 1
	p = what.g < 0.12 ? (floor(p * vec2(4.0, 9.0)) + 0.5) / vec2(4.0, 9.0) : p; // Flammen aus Kloetzchen
#endif
	vec3 c = vec3(0.0);
	float a = 0.0;
	if (what.g < 0.12) {
		float t = now * 1.15 + what.r * 23.0;
		float n = puff(vec2(p.x * 1.7 + what.r * 31.0, p.y * 2.3 - t * 2.1));
		float fine = level > 0.5 ? puff(vec2(p.x * 4.1 - what.r * 17.0, p.y * 4.8 - t * 3.7)) : 0.5;
		if (level > 1.5) {
			fine = fine * 0.68 + 0.32 * puff(vec2(p.x * 9.0 + what.r * 5.0, p.y * 9.5 - t * 5.6));
		}
		// Unten bauchig, nach oben zu einer wehenden Spitze
		float x = p.x + (n - 0.5) * 0.95 * p.y + sin(t * 2.4 - p.y * 4.2) * 0.13 * p.y;
		float wide = 0.62 * sqrt(clamp(p.y * 4.5 + 0.10, 0.0, 1.0)) * pow(1.0 - p.y, 0.72);
		float f = wide - abs(x) + (fine - 0.5) * (0.16 + 0.62 * p.y) - smoothstep(0.55, 1.0, p.y) * 0.16;
		f *= smoothstep(1.0, 0.86, abs(p.x)) * smoothstep(1.0, 0.9, p.y);
		float heat = f * 1.75 - p.y * 0.50 + 0.12 + (fine - 0.5) * 0.25;
		c = mix(rim, mid, smoothstep(0.04, 0.44, heat));
		c = mix(c, core, smoothstep(0.52, 1.02, heat));
		a = smoothstep(0.015, 0.10, f);
		c *= a;
		a *= mix(0.92, 0.45, smoothstep(0.25, 0.95, p.y)); // die Spitzen leuchten durch
	} else if (what.g < 0.37) {
		float r = max(1.0 - length(vec2(p.x, UV.y * 2.0 - 1.0)), 0.0);
		c = mix(rim, mid, 0.45) * r * r * (0.30 + 0.05 * sin(now * 9.0 + what.r * 30.0) + 0.03 * sin(now * 23.0));
	} else {
		float r = max(1.0 - length(vec2(p.x, UV.y * 2.0 - 1.0)), 0.0);
		if (what.g < 0.62) {
			c = mix(core, rim, age) * smoothstep(0.0, 0.55, r) * (1.0 - age * age);
		} else {
			a = smoothstep(0.0, 0.7, r + (puff(p * 2.0 + vec2(what.r * 40.0, UV.y * 2.0 - now * 0.5)) - 0.5) * 0.7) * r * 0.75 * sin(age * PI) * 0.55;
			c = mix(mix(rim, mid, 0.3) * 0.7, vec3(0.17, 0.14, 0.17), smoothstep(0.0, 0.3, age)) * a;
		}
	}
#if LOOK == 2
	// Gemalte Flamme: drei glatte Farben, aussen ein dunkler Rand
	if (what.g < 0.12) {
		float hot = dot(c, vec3(0.3, 0.59, 0.11)) / max(a, 0.01);
		c = (hot > 0.72 ? vec3(1.0, 0.95, 0.72) : (hot > 0.50 ? vec3(1.0, 0.72, 0.26) : vec3(0.92, 0.36, 0.22))) * smoothstep(0.10, 0.45, a);
		a = smoothstep(0.02, 0.30, a) * 0.95;
	}
#elif LOOK >= 3
	c *= mix(vec3(1.25, 1.02, 0.80), vec3(1.9, 1.15, 0.7), step(0.12, what.g) * step(what.g, 0.37)); // kraeftiger Schein
#endif
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = a;
}
