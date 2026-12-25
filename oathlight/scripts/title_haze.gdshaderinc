// Dunst des Titelbilds. Ueber dem verdorbenen Land um die dunkle Feste ist er violett und dunkel statt hell.
uniform vec2 doom = vec2(150.0, -225.0); // Mitte des verdorbenen Landes
uniform float foul = 0.0; // 1: verdorben, 0: befreit
uniform vec3 haze : source_color = vec3(1.0, 0.8, 0.6);
uniform vec3 gloom : source_color = vec3(0.25, 0.13, 0.36);
uniform float thick = 0.003;

// Abstand zur Feste. Nach hinten reicht das verdorbene Land weiter, bis ueber die Berge.
float waste(vec2 p) {
	vec2 o = p - doom;
	o.y *= o.y < 0.0 ? 0.55 : 1.0;
	return length(o);
}

vec4 dim(vec2 p, float far) {
	float on = foul * smoothstep(175.0, 95.0, waste(p));
	return vec4(mix(haze, gloom, on), (1.0 - exp(-far * thick)) * mix(1.0, 0.85, on));
}
