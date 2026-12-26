shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Baeume und Buesche des Titelbilds. INSTANCE_CUSTOM = Laubfarbe, w = 0..1 Leuchten.
// UV.x = 1 heisst Rinde, UV.y = 1 loses Blatt mit UV2 als Schnittmuster.
#include "res://scripts/noise.gdshaderinc"
#include "res://scripts/title_haze.gdshaderinc"
uniform vec3 sun = vec3(0.0, 0.5, -1.0);
uniform vec3 back = vec3(0.35, 0.34, 0.14); // Gegenlicht im Laub
uniform float power = 1.0;
uniform float crisp = 0.0;
uniform float glow = 0.0; // Laub im Schatten bleibt farbig
varying vec2 foot;
varying float tall;
varying vec3 own;
varying vec4 tint;
varying float bark;
varying float loose;
varying vec2 cut;

#if LOOK == 4
// Alter Wald: gemalte Pflanzen wie im Spiel, dazu das Gegenlicht des Abends
#include "res://scripts/look_sprite.gdshaderinc"
varying flat vec4 card;
varying flat float luck;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	foot = root.xz;
	luck = toss(floor(root.xz * 4.0));
	card = vec4(cell_of(UV2.x, luck), NORMAL.x, step(0.5, fract(luck * 17.0)), UV2.x);
	tint = INSTANCE_CUSTOM;
	float push = (sin(TIME * 1.1 + root.x * 0.13 + root.z * 0.17) + 0.4 * sin(TIME * 2.5 + root.z)) * 0.024 * max(VERTEX.y - 0.6, 0.0) * power * length(MODEL_MATRIX[1].xyz);
	own = (VIEW_MATRIX * vec4(root, 1.0)).xyz;
	POSITION = card_at(VERTEX, NORMAL.x, MODEL_MATRIX, INV_VIEW_MATRIX, VIEW_MATRIX, PROJECTION_MATRIX, push);
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec4 dot_at = plant(UV, card.x, card.y, card.z);
	if (dot_at.a < 0.5) {
		discard;
	}
	float wood = dot_at.g / dot_at.a;
	float v = dot_at.r / dot_at.a;
	bool white = min(min(tint.r, tint.g), tint.b) > 0.84 && tint.b > tint.r; // Schneeland
	vec3 c = leaf_tone(v, wood, card.w, tint.rgb, white ? 1.0 : 0.0, luck);
	c = wood < 0.5 && tint.b > tint.g && !white ? mix(vec3(0.075, 0.055, 0.095), vec3(0.330, 0.260, 0.390), v) : c; // verdorbenes Land
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	vec3 w = normalize((INV_VIEW_MATRIX * vec4(own, 0.0)).xyz);
	EMISSION = wood < 0.5 ? c * tint.w + c * back * 0.6 * smoothstep(0.2, 0.9, dot(w, sun)) * v + ALBEDO * glow : vec3(0.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	FOG = dim(foot, length(own));
	ROUGHNESS = 1.0;
}
#else
void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	foot = root.xz;
	tall = VERTEX.y;
	own = VERTEX + vec3(root.x, 0.0, root.z) * 3.0;
	bark = UV.x;
	loose = UV.y;
	cut = UV2;
	tint = bark > 0.5 ? vec4(1.0, 1.0, 1.0, 0.0) : INSTANCE_CUSTOM;
	float t = TIME * 1.1 + root.x * 0.13 + root.z * 0.17;
	VERTEX.x += (sin(t) + 0.4 * sin(t * 2.3)) * 0.024 * max(VERTEX.y - 0.6, 0.0) * power;
	VERTEX.y += sin(TIME * 3.1 + VERTEX.x * 7.0 + root.z) * 0.025 * UV.y;
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 c = COLOR.rgb * tint.rgb;
	if (loose > 0.5) {
		vec2 i = floor(cut);
		vec2 f = fract(cut) - 0.5;
		float a = rnd(i + 0.5) * 6.283;
		f = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * f;
		if (abs(f.x) > 0.27 * (1.0 - pow(abs(f.y) / 0.52, 1.8))) {
			discard;
		}
		c *= (0.95 + 0.10 * rnd(i + 4.0)) * (0.98 + 0.12 * f.y);
	}
	c *= mix(0.62, 1.14, loose > 1.5 ? 0.9 : smoothstep(0.7, 4.0, tall));
	vec3 shine = c * tint.w;
	if (bark < 0.5) {
		vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec2 p = abs(n.y) > 0.6 ? own.xz : vec2(own.x + own.z, own.y);
		float near = 1.0 - smoothstep(25.0, 70.0, -VERTEX.z);
		c *= 0.82 + 0.24 * smoothstep(0.25, 0.75, puff(p * 1.9));
		c *= crisp > 0.5 ? (near > 0.0 ? 0.88 + 0.26 * puff(p * 11.0) * near + 0.12 * (1.0 - near) : 1.0) : 1.0 + (rnd(floor(p / 0.10)) - 0.5) * 0.16 * near;
		c *= mix(vec3(0.78, 0.90, 1.08), vec3(1.06, 1.0, 0.84), smoothstep(-0.4, 0.8, dot(n, sun)));
		vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.6);
		shine += c * back * (rim * 1.3 + 0.35 * smoothstep(0.2, 0.9, dot(-v, sun)));
	}
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	EMISSION = shine + (bark < 0.5 ? ALBEDO * glow : vec3(0.0));
	FOG = dim(foot, length(VERTEX));
	ROUGHNESS = 1.0;
}
#endif
