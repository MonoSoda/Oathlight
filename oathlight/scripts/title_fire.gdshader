shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled, fog_disabled;
// Gemalte Flamme auf einer Tafel, die sich zur Kamera dreht. Vier Farbstufen, nach oben zuengelnd.
#include "res://scripts/noise.gdshaderinc"
uniform vec3 core = vec3(1.0, 0.97, 0.72);
uniform vec3 mid = vec3(1.0, 0.72, 0.20);
uniform vec3 rim = vec3(0.98, 0.33, 0.08);
uniform float seed = 0.0;

void vertex() {
	// Nur um die Hochachse drehen
	vec3 pos = MODEL_MATRIX[3].xyz;
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 w = pos + side * VERTEX.x * s + vec3(0.0, VERTEX.y * length(MODEL_MATRIX[1].xyz), 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float t = TIME * 1.35 + seed * 11.0;
	float wob = (puff(vec2(p.x * 1.6 + seed, p.y * 2.2 - t * 1.5)) - 0.5) * 0.30 * p.y;
	float x = p.x + wob + sin(t * 1.7 + p.y * 3.0) * 0.04 * p.y;
	float tongues = puff(vec2(p.x * 3.4 + seed * 3.0, p.y * 2.6 - t * 2.3)) * 0.65 + puff(vec2(p.x * 7.0, p.y * 5.0 - t * 3.4)) * 0.35;
	// Unten bauchig, oben mehrere Zungen
	float belly = 1.0 - abs(x) * mix(1.25, 1.75, p.y) - p.y * 0.86;
	float body = belly + 0.20 * sin(x * 9.0 + seed * 5.0 + sin(t * 1.3) * 1.2) * smoothstep(0.15, 0.7, p.y);
	float v = body + (tongues - 0.5) * mix(0.35, 1.05, p.y) - smoothstep(0.08, 0.0, p.y) * 0.5 - smoothstep(0.62, 1.0, p.y) * 0.75;
	if (v < 0.10) {
		discard;
	}
	vec3 c = v > 0.62 ? core : (v > 0.40 ? mix(mid, core, 0.45) : (v > 0.24 ? mid : rim));
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ALPHA = smoothstep(0.10, 0.15, v);
}
