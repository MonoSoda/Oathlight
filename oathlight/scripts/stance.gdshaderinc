// Haltung der Figuren. Die Figur und das Feuer an ihrem Schwert rechnen damit gleich.
// custom: x = Versatz, y = Lauftempo 0..1, z = kaempft 0..1, w = geduckt 0..1
// uv.x: -1/1 = Bein, 2 = Waffenarm. uv.y = Hoehe des Gelenks.
vec3 stance_of(vec3 v, vec2 uv, vec4 custom, float t) {
	float walk = custom.y;
	float fight = custom.z;
	float beat = t * 9.0 + custom.x;
	float hit = sin(t * 7.0 + custom.x * 9.0);
	float a = abs(uv.x) < 1.5 ? sin(beat) * walk * uv.x * 0.65 : fight * (1.0 + 0.55 * hit);
	// Wer ruhig steht, regt sich ab und zu, jeder fuer sich: umschauen, Waffe heben, Gewicht verlagern, wippen
	float calm = (1.0 - walk) * (1.0 - fight) * (1.0 - custom.w);
	float spin = 0.0;
	float sway = 0.0;
	float hop = 0.0;
	if (calm > 0.5) {
		float turn = t * 0.10 + fract(custom.x * 7.313) * 5.0;
		float part = fract(turn) / 0.32; // von zehn Sekunden gut drei
		if (part < 1.0) {
			float pick = fract(sin(floor(turn) * 12.9 + custom.x * 78.2) * 43758.5);
			float g = smoothstep(0.0, 0.2, part) * (1.0 - smoothstep(0.8, 1.0, part));
			if (pick < 0.34) {
				spin = sin(part * 6.283) * 0.6 * g;
			} else if (pick < 0.58) {
				a -= step(1.5, abs(uv.x)) * g * (0.42 + 0.10 * sin(part * 25.0));
			} else if (pick < 0.82) {
				sway = sin(part * 6.283) * 0.075 * g;
			} else if (pick < 0.92) {
				hop = abs(sin(part * 12.566)) * 0.10 * g;
			}
		}
	}
	float y = v.y - uv.y;
	float z = v.z;
	v.y = uv.y + y * cos(a) - z * sin(a);
	v.z = y * sin(a) + z * cos(a) + fight * max(hit, 0.0) * 0.3;
	v.y += abs(cos(beat)) * 0.06 * walk + hop;
	v.x += max(v.y, 0.0) * sway;
	v.xz = vec2(v.x * cos(spin) + v.z * sin(spin), v.z * cos(spin) - v.x * sin(spin)); // die ganze Figur, sonst verbiegen sich Schilde
	v.y *= 1.0 - 0.28 * custom.w;
	v.z += v.y * 0.18 * custom.w;
	return v;
}

vec3 swing_arm(vec3 v, float joint, float a) {
	return vec3(v.x, joint + (v.y - joint) * cos(a) - v.z * sin(a), (v.y - joint) * sin(a) + v.z * cos(a));
}

// Schwertarm auf dem Titelbild, wie in title_body.gdshader
vec3 title_stance(vec3 v, float joint, vec4 custom, float t) {
	v = swing_arm(v, joint, custom.z * (1.0 + 0.12 * sin(t * 1.7 + custom.x * 9.0)));
	v.y *= 1.0 + 0.012 * sin(t * 1.9 + custom.x * 3.0);
	v.x += max(v.y, 0.0) * 0.018 * sin(t * 0.7 + custom.x * 5.0);
	return v;
}

// Schwertarm auf der Weltkarte, wie in world_hero.gdshader
vec3 world_stance(vec3 v, float joint, vec4 custom, float t) {
	v = swing_arm(v, joint, custom.z * -0.8 + 0.06 * sin(t * 1.7));
	v.y += abs(cos(t * 10.0)) * 0.10 * custom.y;
	v.y *= 1.0 + 0.022 * sin(t * 2.1) * (1.0 - custom.y);
	v.x += max(v.y, 0.0) * 0.045 * sin(t * 0.9) * (1.0 - custom.y);
	return v;
}

#if LOOK == 4
// Alter Wald: Figuren wie gemalte Bilder. Acht Blickrichtungen, flach zur Kamera gedrueckt und gegen die Verkuerzung gestreckt.
// Je naeher die Kamera, desto mehr Tiefe bekommt die Figur wieder.
vec3 flat_of(vec3 v, mat4 model, mat4 camera) {
	float size = length(model[0].xyz);
	vec3 root = model[3].xyz;
	float far = smoothstep(16.0, 46.0, distance(camera[3].xyz, root));
	vec3 ahead = model[2].xyz / size;
	float yaw = atan(ahead.x, ahead.z);
	float part = 0.7853982;
	float turn = (floor(yaw / part + 0.5) * part - yaw) * far;
	v.xz = vec2(v.x * cos(turn) + v.z * sin(turn), v.z * cos(turn) - v.x * sin(turn));
	vec3 w = mat3(model) * v * mix(1.06, 1.20, far); // von weitem etwas groesser, sonst bleibt nur ein Pixelhaufen
	vec2 to = normalize(camera[2].xz + vec2(0.0, 0.0001));
	float deep = dot(w.xz, to);
	w.xz -= to * deep * mix(0.25, 0.78, far);
	w.y *= mix(1.04, 1.26, far);
	vec3 a = model[0].xyz / dot(model[0].xyz, model[0].xyz);
	vec3 b = model[1].xyz / dot(model[1].xyz, model[1].xyz);
	vec3 c = model[2].xyz / dot(model[2].xyz, model[2].xyz);
	return vec3(dot(a, w), dot(b, w), dot(c, w));
}

// Bewegung in Einzelbildern, zwoelf je Sekunde
float beat_of(float t) {
	return floor(t * 12.0) / 12.0;
}
#endif
