shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Wehende Fahne. UV.x = 0 am Mast (oder UV.y = 0 am Querholz bei hang = 1), Wappen und Borte werden gemalt.
uniform vec3 tint = vec3(0.16, 0.36, 0.75);
uniform vec3 trim = vec3(1.0, 0.80, 0.32);
uniform float horde = 0.0; // 1: Schaedel statt Eidflamme
uniform float hang = 0.0;
uniform float seed = 0.0;
uniform float aspect = 1.6; // Breite zu Hoehe
uniform vec3 own_light = vec3(0.0);
varying float fold;

void vertex() {
	float free = hang > 0.5 ? UV.y : UV.x;
	float t = TIME * (hang > 0.5 ? 1.7 : 3.4) + seed;
	float w = sin(free * 6.5 - t + UV.y * 0.8) + 0.45 * sin(free * 13.0 - t * 1.7 + UV.y * 2.0);
	VERTEX.z += w * 0.16 * free * (hang > 0.5 ? 0.8 : 1.0);
	VERTEX.y -= (1.0 - hang) * free * free * 0.22;
	fold = cos(free * 6.5 - t + UV.y * 0.8) * free;
}

void fragment() {
	vec3 c = tint;
	vec2 q = vec2((UV.x - 0.5) * aspect, UV.y - 0.5);
	vec2 b = vec2(0.5 * aspect, 0.5) - abs(q);
	// Schwalbenschwanz am freien Ende
	float free = hang > 0.5 ? 1.0 - UV.y : 1.0 - UV.x;
	float off = hang > 0.5 ? abs(UV.x - 0.5) : abs(UV.y - 0.5);
	if (free < 0.20 * (1.0 - off * 2.0)) {
		discard;
	}
	if (min(b.x, b.y) < 0.075 * min(1.0, aspect * 1.2) || free < 0.20 * (1.0 - off * 2.0) + 0.05) {
		c = trim;
	}
	q *= hang > 0.5 ? 2.0 / max(1.0, aspect) * vec2(1.0, 1.0) : vec2(2.0);
	if (hang > 0.5) {
		q *= 0.9;
		q.y += 0.35;
	}
	q.y = -q.y;
	if (horde > 0.5) {
		float skull = min(length(q * vec2(1.0, 1.15)) - 0.42, max(abs(q.x) - 0.22, abs(q.y + 0.42) - 0.2));
		float eyes = min(length(q - vec2(-0.17, -0.04)), length(q - vec2(0.17, -0.04))) - 0.11;
		c = skull < 0.0 && eyes > 0.0 ? vec3(0.95, 0.91, 0.80) : c;
	} else {
		// Eidflamme: Tropfen mit hellem Kern ueber einer Schale
		float a = length(vec2(q.x * (1.0 + max(q.y + 0.1, 0.0) * 2.1), (q.y + 0.1) * (q.y > -0.1 ? 0.62 : 1.0))) - 0.36;
		float in1 = length(vec2(q.x * (1.0 + max(q.y + 0.18, 0.0) * 2.6), (q.y + 0.18) * (q.y > -0.18 ? 0.70 : 1.0))) - 0.18;
		float cup = max(abs(q.x) - 0.44 - q.y * 0.3, abs(q.y + 0.56) - 0.07);
		float soft = max(fwidth(q.x) + fwidth(q.y), 0.001) * 0.6;
		c = mix(c, trim, smoothstep(soft, -soft, min(a, cup)));
		c = mix(c, vec3(1.0, 0.98, 0.86), smoothstep(soft, -soft, in1));
	}
	c *= 0.92 + 0.20 * fold;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = OUTPUT_IS_SRGB ? c : pow(c, vec3(2.2));
	EMISSION = ALBEDO * own_light;
	ROUGHNESS = 1.0;
}
