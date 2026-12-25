shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled, shadows_disabled;
// Halme und Blumen des Titelbilds, unten dunkel, an den Spitzen vom Licht getroffen.
#include "res://scripts/noise.gdshaderinc"
uniform float gust = 1.0;
varying vec2 at;
varying float tip;

void vertex() {
	tip = VERTEX.y;
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	at = root.xz;
	VERTEX *= smoothstep(132.0, 100.0, distance(root, CAMERA_POSITION_WORLD)); // in der Ferne wachsen die Halme sanft aus dem Boden
	float t = TIME * 1.5 + at.x * 0.23 + at.y * 0.17;
	float push = (sin(t) + 0.4 * sin(t * 2.7)) * 0.16 * VERTEX.y * gust;
	VERTEX.x += push;
	VERTEX.z += push * 0.5;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec3 c = COLOR.rgb * mix(0.62, 1.22, smoothstep(0.0, 0.5, tip)) * (0.88 + 0.24 * puff(at * 0.25));
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = 1.0; // nach den dunklen Raendern gezeichnet, sonst werden Halme schwarze Striche
	ROUGHNESS = 1.0;
}
