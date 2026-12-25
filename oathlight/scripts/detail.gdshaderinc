// Feinere Truppen: Kettenglieder und Gravur auf Metall, Falten im Stoff, Maserung in Holz und Leder,
// Schatten an Fuessen und Unterseiten. Grundfarben bleiben. Weit weg blendet das Muster aus, damit nichts flimmert.
float speck(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Unten und an Unterseiten dunkler
float settled(vec3 own, vec3 n) {
	return mix(0.74, 1.0, smoothstep(0.0, 0.6, own.y)) * mix(0.80, 1.06, smoothstep(-0.5, 0.6, n.y));
}

vec3 finer(vec3 c, vec3 own, vec3 n) {
	float near = 1.0 - smoothstep(0.022, 0.055, max(fwidth(own.x), max(fwidth(own.y), fwidth(own.z))));
	float shade = settled(own, n);
	vec3 g = floor(own / 0.032);
	float top = max(max(c.r, c.g), c.b);
	float low = min(min(c.r, c.g), c.b);
	float side = abs(n.x) > abs(n.z) ? g.z : g.x;
	float mark = 1.0;
	if (c.b >= c.r + 0.015 && top - low < 0.16 && top > 0.4) {
		// Stahl: gravierte Linie, schraeger Glanz und kleine Kerben
		float sheen = mod(side + g.y, 11.0);
		float row = mod(g.y, 7.0);
		mark = row < 1.0 ? 0.84 : (sheen < 2.0 ? 1.13 : (sheen > 8.0 ? 0.93 : 1.0));
	} else if (c.r > 0.72 && c.g > 0.5 && c.b < 0.32) {
		// Gold: versetzte Schuppen
		float row = floor(g.y / 3.0);
		float bead = mod(side + mod(row, 2.0) * 2.0, 4.0);
		mark = mod(g.y, 3.0) < 1.0 && bead < 2.0 ? 0.80 : (mod(g.y, 3.0) > 1.5 && bead > 2.5 ? 1.12 : 1.0);
	} else if (c.r > c.g && c.g > c.b && top < 0.68 && c.g > 0.25 * c.r) {
		// Holz und Leder: Maserung laengs
		mark = 0.86 + 0.24 * speck(vec2(side, floor(g.y / 7.0)));
	} else if (!(c.b < 0.2 && ((c.r > 0.65 && c.g < 0.36) || c.g > 0.65)) && (top - low > 0.32 || low > 0.68) && !(c.r > 0.75 && c.g > 0.5 && c.b > 0.36 && c.r - c.b > 0.2)) {
		// Stoff: weiche Falten, unten staerker, mit Naht
		float fold = sin(atan(own.x, own.z + 0.001) * 9.0 + sin(own.y * 3.0) * 0.6);
		mark = 1.0 - 0.13 * step(0.35, fold) + 0.08 * step(fold, -0.55);
		mark *= mod(g.x + g.y + g.z, 2.0) < 1.0 ? 0.975 : 1.02;
	}
	return clamp(c * shade * mix(1.0, mark, near), 0.0, 1.0);
}
