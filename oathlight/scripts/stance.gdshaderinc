// Haltung der Figuren. Die Figur und das Feuer an ihrem Schwert rechnen damit gleich.
// custom: x = Versatz, y = Lauftempo 0..1, z = kaempft 0..1, w = geduckt 0..1
// uv.x: -1/1 = Bein, 2 = Waffenarm. uv.y = Hoehe des Gelenks.
// Hauptfiguren: custom.x ab 8 = Geste und wie weit sie ausgefuehrt ist, custom.y = 2 * Figur + Lauftempo (squad.gd, STARS).
// uv2 (nur an ihren Netzen): x = Teil (1 Kopf, 2 linker Arm, 3 Umhang, 4 fest), y = Schulterhoehe.
void spun(inout vec2 p, float a) {
	p = vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
}

float chance(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// Hinschauen und verweilen: -1..1, rascher Wechsel, dann Ruhe
float gaze(float t, float lot) {
	float k = floor(t);
	return mix(chance(k + lot), chance(k + 1.0 + lot), smoothstep(0.0, 0.24, fract(t))) * 2.0 - 1.0;
}

vec3 star_of(vec3 v, vec2 uv, vec2 uv2, vec4 custom, float t) {
	float S = uv2.y;
	int part = int(uv2.x + 0.5);
	if (part == 4) {
		return v;
	}
	int who = int(custom.y * 0.5);
	float walk = custom.y - float(who) * 2.0;
	int act = int(custom.x) - 8;
	float g = smoothstep(0.0, 1.0, fract(custom.x) / 0.96);
	float fight = custom.z;
	float calm = (1.0 - min(walk, 1.0)) * (1.0 - fight);
	float lot = float(who) * 7.31;
	float hip = S * 0.6;
	// Gemuet: wie rasch der Blick wandert, wie weit, wie sehr das Gewicht wechselt, wie tief der Atem geht
	vec4 kind = vec4(0.22, 0.42, 1.0, 1.0); // Tarin
	if (who == 1) kind = vec4(0.16, 0.50, 0.7, 0.7); // Sileth
	else if (who == 2) kind = vec4(0.20, 0.35, 1.3, 1.4); // Odrun
	else if (who == 3) kind = vec4(0.42, 0.60, 0.9, 1.2); // Rauna
	else if (who == 4) kind = vec4(0.36, 0.45, 0.9, 1.0); // Pikk
	else if (who == 5) kind = vec4(0.13, 0.32, 1.2, 0.7); // Ysmeth
	else if (who == 6) kind = vec4(0.10, 0.18, 0.2, 0.0); // Merrowin atmet nicht
	else if (who == 7) kind = vec4(0.12, 0.28, 1.2, 1.6); // Urshka
	else if (who == 8) kind = vec4(0.32, 0.42, 1.4, 0.9); // Qarrith
	else if (who == 9) kind = vec4(0.07, 0.24, 0.2, 1.2); // Vharoth
	else if (who == 10) kind = vec4(0.10, 0.22, 0.4, 1.3); // Vharoth ohne Helm
	else if (who == 11) kind = vec4(0.40, 0.40, 0.8, 2.0); // Rauna als Wolf
	else if (who == 12) kind = vec4(0.12, 0.10, 0.4, 1.0); // Tarin liest
	else if (who == 13) kind = vec4(0.10, 0.40, 0.0, 1.0); // Tarin sitzt
	float breath = sin(t * 1.7 + lot) * kind.w;
	float turn = gaze(t * kind.x, lot) * kind.y * calm; // Kopf drehen
	float nod = 0.05 * gaze(t * kind.x * 0.8, lot + 40.0) * calm - 0.012 * breath; // + = nach unten
	float roll = 0.05 * gaze(t * kind.x * 0.6, lot + 80.0) * calm;
	float side = (smoothstep(-0.35, 0.35, sin(t * 0.33 + lot)) * 2.0 - 1.0) * kind.z * calm; // Standbein
	float twist = turn * 0.28;
	float lean = 0.0;
	float hop = 0.0;
	float right = -0.03 * breath * calm; // Waffenarm, - = hoch
	float left = -0.05 * breath * calm;
	float out_right = 0.0; // Arme zur Seite
	float out_left = 0.03 * breath * calm;
	if (who == 12) {
		nod += 0.22 + 0.05 * sin(t * 0.8);
	}
	// Gesten
	float beat = gaze(t * 1.15, lot + 9.0);
	float beat2 = gaze(t * 0.9 + 0.5, lot + 23.0);
	if (act == 1) { // reden
		nod += g * (0.05 * sin(t * 4.3) + 0.09 * beat);
		roll += g * 0.07 * beat2;
		turn += g * 0.14 * beat2;
		twist += g * 0.12 * beat;
		lean += g * 0.04;
		left -= g * (0.42 + 0.34 * beat);
		out_left += g * (0.20 + 0.20 * beat2);
		right -= g * 0.08 * (1.0 + beat2);
	} else if (act == 2) { // zornig
		nod += g * (0.06 + 0.10 * beat);
		lean += g * (0.16 + 0.03 * sin(t * 5.0));
		twist += g * 0.14 * beat;
		left -= g * (0.75 + 0.28 * sin(t * 5.6));
		out_left += g * 0.12;
		right -= g * (0.30 + 0.14 * beat2);
	} else if (act == 3) { // lachen
		float shake = sin(t * 15.0);
		nod -= g * (0.24 + 0.03 * shake);
		lean -= g * (0.09 - 0.02 * shake);
		hop += g * 0.012 * S * shake;
		left -= g * 0.35;
		out_left += g * (0.22 + 0.03 * shake);
	} else if (act == 4) { // traurig
		nod += g * (0.36 + 0.04 * sin(t * 0.9));
		turn = mix(turn, 0.10 * sin(t * 0.7), g);
		roll += g * 0.07;
		lean += g * 0.09;
		left += g * 0.10;
		right += g * 0.06;
	} else if (act == 5) { // erschrecken, staunen
		nod -= g * 0.12;
		lean -= g * 0.13;
		turn *= 1.0 - g;
		left -= g * 0.55;
		out_left += g * 0.45;
		out_right += g * 0.22;
	} else if (act == 6) { // nachdenken, Hand zum Kinn
		roll += g * 0.16;
		nod += g * 0.08;
		turn += g * 0.24 * sin(t * 0.55);
		left -= g * 1.25;
		out_left -= g * 0.30;
	} else if (act == 7) { // rufen, Waffe hoch
		nod -= g * 0.16;
		lean -= g * 0.05;
		twist += g * 0.20;
		right -= g * (0.95 + 0.06 * sin(t * 3.0));
		out_right += g * 0.18;
		left += g * 0.25;
		out_left += g * 0.25;
	} else if (act == 8) { // verbeugen
		nod += g * 0.30;
		lean += g * 0.55;
		out_left += g * 0.75;
		left += g * 0.30;
	} else if (act == 9 || act == 10) { // zuhoeren: zum Sprecher schauen
		float way = act == 9 ? 1.0 : -1.0;
		turn = turn * (1.0 - 0.75 * g) + way * g * 0.85;
		twist += way * g * 0.32;
		nod += g * 0.06 * max(sin(t * 1.3 + lot), 0.0);
	}
	// Gehen und Kaempfen
	float step_at = t * 9.0;
	float hit = sin(t * 7.0 + lot);
	twist += 0.16 * sin(step_at) * walk + fight * 0.26 * hit;
	left += 0.42 * sin(step_at) * walk - fight * 0.45;
	lean += 0.07 * walk + 0.12 * fight;
	float beside = v.y; // Hoehe vor allen Bewegungen
	// Beine
	if (abs(uv.x) > 0.1 && abs(uv.x) < 1.5) {
		float a = sin(step_at) * walk * uv.x * 0.65;
		float y = v.y - uv.y;
		v.y = uv.y + y * cos(a) - v.z * sin(a);
		v.z = y * sin(a) + v.z * cos(a);
	}
	bool stiff = part == 2 || uv.x > 1.5;
	if (uv.x > 1.5) { // Waffenarm
		float a = right + fight * (1.0 + 0.55 * hit);
		v.y -= S;
		v.x += S * 0.2;
		spun(v.yz, a);
		spun(v.xy, -out_right);
		v.z += fight * max(hit, 0.0) * 0.3;
		v.x -= S * 0.2;
		v.y += S;
	} else if (part == 2) {
		v.y -= S;
		v.x -= S * 0.2;
		spun(v.yz, left);
		spun(v.xy, out_left);
		v.x += S * 0.2;
		v.y += S;
	} else if (part == 1) { // Kopf: was tief herabhaengt, bleibt auf den Schultern liegen
		float w = smoothstep(S * 0.72, S * 1.10, beside);
		v.y -= S * 1.09;
		spun(v.xy, roll * w);
		spun(v.yz, nod * w);
		spun(v.zx, turn * w);
		v.y += S * 1.09;
		v.z += sin(t * 1.1 + lot) * 0.02 * (1.0 - w);
	} else if (part == 3) { // Umhang
		float d = clamp((S - beside) / S, 0.0, 1.0);
		v.z -= d * d * (0.05 + 0.05 * sin(t * 1.25 + v.x * 2.5 + lot) + 0.34 * walk + 0.05 * walk * sin(t * 11.0 + v.x * 4.0));
		v.x += d * d * 0.05 * sin(t * 0.9 + beside * 2.0 + lot);
	}
	// Oberkoerper ueber der Huefte
	float w = stiff ? 1.0 : smoothstep(hip * 0.85, S * 0.95, beside);
	if (w > 0.0) {
		float chest = 1.0 + 0.010 * breath * (stiff || part == 1 ? 0.0 : 1.0) * w;
		v.xz *= chest;
		v.y += 0.007 * S * breath * w;
		v.y -= hip;
		spun(v.xy, side * 0.045 * w);
		spun(v.yz, lean * w);
		spun(v.zx, twist * w);
		v.y += hip;
	}
	// Gewicht auf ein Bein: Die Huefte wandert, die Fuesse bleiben stehen
	v.x += side * 0.035 * S * (stiff ? 1.0 : smoothstep(0.0, hip, beside));
	v.y += (abs(cos(step_at)) * 0.05 * walk + hop) * (abs(uv.x) > 0.1 && abs(uv.x) < 1.5 ? 0.6 : 1.0);
	v.y *= 1.0 - 0.28 * custom.w;
	v.z += v.y * 0.18 * custom.w;
	return v;
}

vec3 stance_of(vec3 v, vec2 uv, vec2 uv2, vec4 custom, float t) {
	if (custom.x > 7.5) {
		return star_of(v, uv, uv2, custom, t);
	}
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
	if (calm > 0.5 && custom.x > -0.5) { // Fahrzeuge (unter null) stehen still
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
