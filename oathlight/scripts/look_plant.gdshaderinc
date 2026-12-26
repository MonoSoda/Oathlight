// Baeume, Buesche, Schilf und Farn im Alten Wald, siehe look_sprite.gdshaderinc
#include "res://scripts/look_sprite.gdshaderinc"
global uniform float frost; // 1: Winter
varying flat vec4 card; // Bild, Schicht, gespiegelt, Sorte
varying flat float luck;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	at = root.xz;
	luck = toss(floor(root.xz * 4.0));
	card = vec4(cell_of(UV2.x, luck), NORMAL.x, step(0.5, fract(luck * 17.0)), UV2.x);
	float high = max(VERTEX.y - 0.5, 0.0) * length(MODEL_MATRIX[1].xyz);
	float blow = breeze(root.xz);
	float push = ((sin(TIME * 1.1 + root.x * 0.13 + root.z * 0.17) + 0.4 * sin(TIME * 2.5 + root.z + NORMAL.x)) * 0.022 * rich + blow * 0.10 * gust.x) * high;
	POSITION = card_at(VERTEX, NORMAL.x, MODEL_MATRIX, INV_VIEW_MATRIX, VIEW_MATRIX, PROJECTION_MATRIX, push);
	tall = VERTEX.y;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec4 dot_at = plant(UV, card.x, card.y, card.z);
	if (dot_at.a < 0.5 || COLOR.a < 0.05) {
		discard;
	}
	float wood = dot_at.g / dot_at.a;
	if (COLOR.a < 0.99 && card.w < 2.5 && wood < 0.5) {
		// Steht ein Trupp dahinter, fallen erst die vordere, dann die mittlere Laubschicht weg
		if (card.y > COLOR.a * 2.6 - 1.62) {
			discard;
		}
	}
	vec3 c = leaf_tone(dot_at.r / dot_at.a * mix(0.86, 1.10, fract(luck * 7.0)), wood, card.w, COLOR.rgb, frost, luck);
	c = veil(cinder(c), lit(at));
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ROUGHNESS = 1.0;
}
