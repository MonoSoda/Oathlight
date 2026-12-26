shader_type spatial;
// Schlichte Baeume, die nur Schatten werfen. Sie bewegen sich wie die sichtbaren (tree.gdshader).
#include "res://scripts/gust.gdshaderinc"
global uniform float rich;

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float high = max(VERTEX.y - 0.8, 0.0);
	float t = TIME * 1.1 + root.x * 0.13 + root.z * 0.17;
	VERTEX.x += (sin(t) + 0.4 * sin(t * 2.3)) * 0.022 * high * rich;
	VERTEX += lean(MODEL_MATRIX, breeze(root.xz) * high * (0.115 + 0.04 * sin(TIME * 5.3 + root.x + root.z)));
	// Etwas schmaler als die Krone, sonst wirft sie Flecken auf sich selbst
	VERTEX.xz *= mix(1.0, 0.66, smoothstep(0.9, 1.3, VERTEX.y));
	VERTEX.y -= 0.45 * smoothstep(1.2, 1.8, VERTEX.y) + 0.8 * smoothstep(3.2, 4.6, VERTEX.y);
	VERTEX = mix(vec3(0.0, 1.75, 0.0), VERTEX, VERTEX.y < 0.9 ? 1.0 : mix(0.30, 1.0, smoothstep(0.30, 1.0, COLOR.a)));
	VERTEX *= step(0.05, COLOR.a); // in Kamerafahrten ausgeblendet
}
