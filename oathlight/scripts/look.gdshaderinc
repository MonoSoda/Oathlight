// Aussehen: 0 Original, 1 Kloetzchenwelt, 2 Bilderbuch, 3 Duestere Sage, 4 Alter Wald. Looks setzt LOOK vor dem Uebersetzen.
#ifndef LOOK
#define LOOK 0
#endif

#ifndef CALM
#define CALM
// Original: kraeftiges Gruen und Tuerkis etwas zurueckgenommen, warme Farben und blaues Wasser bleiben
vec3 calm(vec3 c) {
	float much = smoothstep(0.02, 0.28, c.g - c.r) * (1.0 - smoothstep(0.04, 0.18, c.b - c.g));
	return mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))) * vec3(0.96, 0.98, 0.88), 0.34 * much) * (1.0 - 0.10 * much);
}
#endif
