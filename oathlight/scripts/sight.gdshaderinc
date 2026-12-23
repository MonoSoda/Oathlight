// Dunkelheit ausserhalb der Sicht, kraeftigere Farben und die Nacht. Gilt fuer alles, was fest auf der Karte steht.
global uniform sampler2D sight_a : filter_linear, repeat_disable;
global uniform sampler2D sight_b : filter_linear, repeat_disable;
global uniform float sight_mix;
global uniform float night;

float lit(vec2 at) {
	vec2 uv = at / 256.0 + 0.5;
	return mix(texture(sight_a, uv).r, texture(sight_b, uv).r, sight_mix);
}

vec3 vivid(vec3 c) {
	return clamp(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.28), 0.0, 1.0);
}

vec3 veil(vec3 c, float light) {
	vec3 dim = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.5) * vec3(0.30, 0.34, 0.48);
	return mix(dim, c, light);
}
