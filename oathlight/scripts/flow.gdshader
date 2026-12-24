shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
// Fluss, Meer und Wasserfaelle: helle Streifen wandern in eine Richtung.
uniform vec3 way = vec3(0.0, 0.0, 1.0);
uniform float speed = 3.0;
uniform float stripe = 0.8;
uniform float shine = 0.16;
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 w = normalize(way);
	float along = dot(at, w) * stripe - TIME * speed * stripe;
	float across = dot(at, vec3(w.z, w.x, w.y));
	float wave = sin(along + 0.9 * sin(across * 1.3 + TIME * 0.6)) * sin(along * 0.43 + across * 1.9);
	vec3 c = COLOR.rgb * (1.0 + shine * smoothstep(0.25, 0.75, wave) * 2.0 - shine * 0.3);
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
}
