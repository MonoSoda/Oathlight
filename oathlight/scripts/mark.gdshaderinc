// Zeichen am Boden im Alten Wald: duenne, unterbrochene Kreise wie mit Kreide und Glut gezogen
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 band = vec2(1.0, 0.1); // Halbmesser und halbe Breite des Strichs
uniform float cuts = 4.0; // so viele Boegen
uniform float gap = 0.2; // Anteil der Luecken
varying vec3 own;

void vertex() {
	own = VERTEX;
}

bool drawn() {
	float r = length(own.xz);
	float a = atan(own.z, own.x) / 6.28318 + 1.0;
	float part = abs(fract(a * cuts) - 0.5) * 2.0; // 0 Mitte des Bogens, 1 Luecke
	bool arc = part < 1.0 - gap && abs(r - band.x) < band.y * (1.0 - 0.45 * smoothstep(0.5, 1.0, part / (1.0 - gap)));
	return arc || r > band.x + band.y * 3.2; // Spitzen ausserhalb bleiben stehen
}
