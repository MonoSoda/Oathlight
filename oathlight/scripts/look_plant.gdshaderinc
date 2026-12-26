// Baeume, Buesche, Schilf und Farn im Alten Wald, siehe look_sprite.gdshaderinc
#include "res://scripts/look_sprite.gdshaderinc"
global uniform float frost; // 1: Winter
varying flat vec4 card; // Bild, Schicht, gespiegelt, Sorte
varying flat float luck;
global uniform sampler2D troop_map : filter_linear, repeat_disable; // 1 = hier steht ein Trupp im Freien (terrain.gd)
varying flat float shown; // 1 deckend, sonst durchscheinend

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	at = root.xz;
	luck = toss(floor(root.xz * 4.0));
	card = vec4(cell_of(UV2.x, luck), NORMAL.x, step(0.5, fract(luck * 17.0)), UV2.x);
	float high = max(VERTEX.y - 0.5, 0.0) * length(MODEL_MATRIX[1].xyz);
	float blow = breeze(root.xz);
	float push = ((sin(TIME * 1.1 + root.x * 0.13 + root.z * 0.17) + 0.4 * sin(TIME * 2.5 + root.z + NORMAL.x)) * 0.022 * rich + blow * 0.10 * gust.x) * high;
	POSITION = card_at(VERTEX, NORMAL.x, MODEL_MATRIX, INV_VIEW_MATRIX, VIEW_MATRIX, PROJECTION_MATRIX, push);
	// Was dahinter steht, liegt noerdlich vom Fuss, je hoeher die Pflanze, desto weiter
	float far = length(MODEL_MATRIX[1].xyz) * (UV2.x < 0.5 ? 7.4 : (UV2.x < 2.5 ? 6.4 : 2.4));
	float hid = 0.0;
	for (int i = 0; i < 5; i++) {
		hid = max(hid, texture(troop_map, (root.xz - vec2(0.0, 0.4 + far * float(i) / 4.0)) / 403.2 + 0.5).r);
	}
	shown = 1.0 - smoothstep(0.05, 0.75, hid);
#ifdef GHOST
	if (shown > 0.99 || COLOR.a < 0.05) {
#else
	if (shown <= 0.99 || COLOR.a < 0.05) {
#endif
		POSITION = vec4(2.0, 2.0, 2.0, 1.0); // zeichnet die andere Fassung (tree.gdshader oder tree_ghost.gdshader)
	}
	tall = VERTEX.y;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec4 dot_at = plant(UV, card.x, card.y, card.z);
	if (dot_at.a < 0.5) {
		discard;
	}
	float wood = dot_at.g / dot_at.a;
	vec3 c = leaf_tone(dot_at.r / dot_at.a * mix(0.86, 1.10, fract(luck * 7.0)), wood, card.w, COLOR.rgb, frost, luck);
	c = veil(cinder(c), lit(at));
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	ROUGHNESS = 1.0;
#ifdef GHOST
	ALPHA = mix(wood > 0.5 ? 0.50 : 0.30, 1.0, shown);
#endif
}
