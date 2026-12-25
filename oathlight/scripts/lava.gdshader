shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "res://scripts/sight.gdshaderinc"
#include "res://scripts/noise.gdshaderinc"
// Lava in einer Rinne: gluehend und fliessend oder erkaltet und schwarz. UV.y = Meter ab der Quelle.
uniform float heat = 1.0;
uniform float front = 9999.0; // so weit ist frische Lava schon gelaufen
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float rim = abs(UV.x * 2.0 - 1.0);
	float run = UV.y * 0.32 - TIME * 0.42;
	float slow = puff(vec2(UV.x * 5.0 + 0.6 * sin(UV.y * 0.11), run));
	float quick = puff(vec2(UV.x * 9.0 + 17.0, run * 2.1 + 5.0));
	float fire = slow * 0.65 + quick * 0.35;
	// Dunkle Schollen treiben auf der Glut, zum Rand hin werden sie dichter
	float crust = smoothstep(0.46, 0.60, fire + rim * rim * 0.26);
	vec3 hot = mix(vec3(1.0, 0.86, 0.30), vec3(1.0, 0.42, 0.06), smoothstep(0.22, 0.46, fire));
	hot = mix(hot, vec3(0.50, 0.09, 0.05), crust * 0.9);
	hot += vec3(0.10, 0.05, 0.0) * sin(TIME * 1.6 + UV.y * 0.2);
	// Erkaltet: schwarze Platten mit hellen Kanten, in den Fugen ein Rest Glut
	vec2 plate = stones(at * 0.42);
	vec3 cold = mix(vec3(0.17, 0.14, 0.17), vec3(0.27, 0.23, 0.26), plate.y);
	float gap = 1.0 - smoothstep(0.03, 0.11, plate.x);
	cold = mix(cold, vec3(0.08, 0.05, 0.07), gap);
	cold += vec3(0.9, 0.22, 0.04) * gap * (0.12 + 0.88 * heat) * (0.7 + 0.3 * sin(TIME * 1.3 + plate.y * 20.0));
	float here = heat * smoothstep(front + 1.5, front - 2.5, UV.y);
	vec3 c = mix(cold, hot, smoothstep(0.0, 0.8, here));
	c = veil(c, max(lit(at), 0.45 * here));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
