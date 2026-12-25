// Kleine Unterschiede zwischen den Maennern eines Trupps. Alles haengt am Versatz des Mannes (custom.x),
// deshalb rechnen Figur, Schatten und Umriss gleich und es kostet keinen eigenen Zeichenaufruf.
// COLOR.a der Netze traegt ein Kennzeichen, 1.0 = keines: Nummer = Faerbung + 8 * Auswahl, siehe mark() in k_troops.gd.
const int STILL = 160; // ab hier: Haut und Fell der Helden, glatt und ohne Unterschiede

int mark_of(float a) {
	return int(255.5 - a * 255.0);
}

float luck(float who, float lot) {
	return fract(sin(who * 91.7 + lot * 37.3) * 4375.85);
}

// Traegt dieser Mann das Teil? Auswahl 1..18: drei Lose zu je vier Vierteln und zwei Haelften.
bool wears(int mark, float who) {
	int pick = mark / 8 - 1;
	if (pick < 0 || mark >= STILL) {
		return true;
	}
	int mine = int(luck(who, float(pick / 6) + 1.0) * 3.999);
	int want = pick % 6;
	return want < 4 ? mine == want : (mine / 2) == want - 4;
}

bool is_flesh(int mark) {
	int tone = mark % 8;
	return tone == 1 || tone == 2 || tone > 4 || mark >= STILL;
}

// Haut, Haar, Tuch und Metall jedes Mannes ein wenig anders. Die Leitfarbe bleibt.
vec3 own_tone(vec3 c, int mark, float who) {
	int tone = mark % 8;
	if (tone == 0 || mark >= STILL) {
		return c;
	}
	float t = luck(who, float(tone) + 5.0);
	if (tone == 1) { // Haut der Menschen
		return c * mix(vec3(1.05, 1.04, 1.03), vec3(0.62, 0.52, 0.46), t * t);
	}
	if (tone == 2) { // Haar: blond, rot, braun, schwarz, grau
		return c * (t < 0.2 ? vec3(1.0) : (t < 0.4 ? vec3(0.80, 0.52, 0.40) : (t < 0.65 ? vec3(0.52, 0.42, 0.36) : (t < 0.85 ? vec3(0.24, 0.23, 0.28) : vec3(0.84, 0.98, 1.40)))));
	}
	if (tone == 3) { // Tuch: ausgeblichen bis satt
		return c * mix(0.80, 1.06, t);
	}
	if (tone == 4) { // Metall: blank bis stumpf
		return c * mix(vec3(0.80, 0.80, 0.83), vec3(1.04), t);
	}
	if (tone == 6) { // Fell: wie gemalt, dunkel, warm, hell
		return min(c * (t < 0.35 ? vec3(1.0) : (t < 0.57 ? vec3(0.80, 0.78, 0.80) : (t < 0.8 ? vec3(1.12, 0.98, 0.80) : vec3(1.26, 1.24, 1.22)))), vec3(1.0));
	}
	if (tone == 7) { // glattes Tuch und Leder ohne Muster
		return c * mix(0.84, 1.05, t);
	}
	return min(c * (t < 0.5 ? mix(vec3(0.76, 0.66, 1.05), vec3(1.0), t * 2.0) : mix(vec3(1.0), vec3(1.0, 1.28, 1.25), t * 2.0 - 1.0)), vec3(1.0)); // Haut der Horde
}
