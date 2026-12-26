shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Figuren des Titelbilds. INSTANCE_CUSTOM: x = Versatz, y = frei, z = Waffe heben, w = wehender Umhang.
#include "res://scripts/look.gdshaderinc"
#include "res://scripts/detail.gdshaderinc"
#include "res://scripts/mixed.gdshaderinc"
#include "res://scripts/stance.gdshaderinc"
uniform float film = 0.0; // 1: gehen, kaempfen und Gesten wie im Spiel (Prolog)
uniform vec3 sun = vec3(0.0, 0.5, -1.0); // Richtung zum Licht
uniform vec3 rim_tint = vec3(1.0, 0.8, 0.5);
uniform float rim_power = 0.5;
uniform vec3 own_light = vec3(0.0); // hebt die Farben im Dunkeln
uniform float crisp = 0.0; // feine, glatte Stoffe und spiegelndes Metall statt Pixelmuster
varying vec3 own;
varying vec3 stance;

void vertex() {
	own = VERTEX;
	stance = NORMAL;
	if (film > 0.5) {
		VERTEX = stance_of(VERTEX, UV, UV2, INSTANCE_CUSTOM, TIME);
	} else {
		float fight = INSTANCE_CUSTOM.z;
		float a = abs(UV.x) < 1.5 ? 0.0 : fight * (1.0 + 0.12 * sin(TIME * 1.7 + INSTANCE_CUSTOM.x * 9.0));
		float y = VERTEX.y - UV.y;
		float z = VERTEX.z;
		VERTEX.y = UV.y + y * cos(a) - z * sin(a);
		VERTEX.z = y * sin(a) + z * cos(a);
		// Atmen
		VERTEX.y *= 1.0 + 0.012 * sin(TIME * 1.9 + INSTANCE_CUSTOM.x * 3.0);
		// Gewicht verlagern, die Fuesse bleiben stehen
		VERTEX.x += max(VERTEX.y, 0.0) * 0.018 * sin(TIME * 0.7 + INSTANCE_CUSTOM.x * 5.0);
		// Umhang im Wind
		float cape = INSTANCE_CUSTOM.w * smoothstep(-0.12, -0.55, own.z) * clamp(1.9 - own.y, 0.0, 1.9);
		VERTEX.x += cape * (0.16 + 0.10 * sin(TIME * 1.9 + own.y * 2.2));
		VERTEX.z -= cape * (0.14 + 0.10 * sin(TIME * 1.5 + own.x * 2.6 + own.y));
	}
	int mark = mark_of(COLOR.a);
	COLOR.rgb = own_tone(COLOR.rgb, mark, INSTANCE_CUSTOM.x);
	if (UV.x > 8.5 || !wears(mark, INSTANCE_CUSTOM.x)) {
		VERTEX = vec3(0.0); // die alten, festen Zungen am Schwert: Dort brennt jetzt flame.gdshader
	}
}

float soft_n(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 o = vec2(0.0, 1.0);
	vec4 a = vec4(speck(i.xy + i.z * 17.3), speck(i.xy + o.yx + i.z * 17.3), speck(i.xy + o.xy + i.z * 17.3), speck(i.xy + o.yy + i.z * 17.3));
	i.z += 1.0;
	vec4 b = vec4(speck(i.xy + i.z * 17.3), speck(i.xy + o.yx + i.z * 17.3), speck(i.xy + o.xy + i.z * 17.3), speck(i.xy + o.yy + i.z * 17.3));
	a = mix(a, b, f.z);
	return mix(mix(a.x, a.y, f.x), mix(a.z, a.w, f.x), f.y);
}

// Farbe, Glanz (w) fuer die scharfe Darstellung
vec4 silk(vec3 c, vec3 n, vec3 r) {
	float near = 1.0 - smoothstep(0.010, 0.040, max(fwidth(own.x), max(fwidth(own.y), fwidth(own.z))));
	float top = max(max(c.r, c.g), c.b);
	float low = min(min(c.r, c.g), c.b);
	float shade = mix(0.66, 1.0, smoothstep(0.0, 0.7, own.y)) * mix(0.72, 1.05, smoothstep(-0.7, 0.5, n.y));
	float gloss = 0.0;
	if ((c.b >= c.r + 0.012 && top - low < 0.18 && top > 0.36) || (c.r > 0.72 && c.g > 0.5 && c.b < 0.34)) {
		// Metall: spiegelt hellen Himmel, dunklen Horizont und Wiese
		float up = r.y + (soft_n(own * vec3(9.0, 40.0, 9.0)) - 0.5) * 0.12 * near;
		float sky = smoothstep(-0.05, 0.75, up);
		float horizon = smoothstep(0.45, 0.0, abs(up + 0.10));
		c = c * (0.80 + 0.36 * sky - 0.24 * horizon) + vec3(0.05, 0.07, 0.11) * sky;
		c *= 0.94 + 0.10 * soft_n(own * 26.0);
		float line = abs(fract(own.y * 4.5) - 0.5);
		c *= mix(1.0, 0.80, smoothstep(0.035, 0.015, line) * near);
		gloss = 0.9;
	} else if (c.r > c.g && c.g > c.b && top < 0.68 && c.g > 0.25 * c.r) {
		// Leder, Holz und Fell
		c *= 0.80 + 0.22 * soft_n(own * vec3(34.0, 9.0, 34.0)) + 0.16 * soft_n(own * 60.0) * near;
		gloss = 0.10;
	} else {
		// Stoff: lange weiche Falten, feines Gewebe
		float a = atan(own.x, own.z + 0.001);
		float fold = sin(a * 9.0 + sin(own.y * 2.6) * 0.8) * 0.6 + sin(a * 17.0 + own.y * 1.7) * 0.4;
		c *= 0.95 + 0.11 * fold * smoothstep(2.2, 0.4, own.y);
		c *= 0.97 + 0.06 * soft_n(own * vec3(90.0, 90.0, 90.0)) * near;
		gloss = 0.04;
	}
	return vec4(clamp(c * shade, 0.0, 1.0), gloss);
}

void fragment() {
	vec3 vv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 nn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec4 fine_c = crisp > 0.5 ? silk(COLOR.rgb, normalize(stance), reflect(-vv, nn)) : vec4(0.0);
	vec3 c = crisp > 0.5 ? fine_c.rgb : finer(COLOR.rgb, own, normalize(stance)) * 0.92;
	if (!FRONT_FACING) { // Innenseite von Kragen, Aermeln, Helmen und Umhaengen
		c *= 0.62;
	}
#if LOOK == 4
	{
		float top = max(max(c.r, c.g), c.b);
		float iron = 1.0 - smoothstep(0.10, 0.22, top - min(min(c.r, c.g), c.b));
		c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.66);
		c *= mix(vec3(0.86, 0.80, 0.72), vec3(0.66, 0.64, 0.62), iron * smoothstep(0.45, 0.85, top));
	}
#endif
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	// Lichtkante auf der Seite der Sonne
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0) * smoothstep(-0.25, 0.6, dot(n, sun));
	EMISSION = (ALBEDO * 1.2 + 0.10) * rim_tint * rim * rim_power + ALBEDO * own_light;
	float bare = 1.0 - smoothstep(0.10, 0.2, max(max(c.r, c.g), c.b) - min(min(c.r, c.g), c.b));
	float hot = max(dot(n, normalize(sun + v)), 0.0);
	EMISSION += crisp > 0.5 ? rim_tint * (pow(hot, 60.0) * 0.9 + pow(hot, 12.0) * 0.18) * fine_c.w : rim_tint * pow(hot, 18.0) * bare * 0.5;
	ROUGHNESS = 1.0;
}
