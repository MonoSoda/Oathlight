// Licht der Pakete. Vorher LIGHT_AT festlegen: ein Ort in Metern, an dem das Papierkorn haengt.
#if LOOK == 2
// Bilderbuch: nur zwei Toene. Der Schatten ist eine violette Lasur, durch die das Papier kruemelig hindurchscheint
void light() {
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float grain = textureLod(grain_map, LIGHT_AT * 0.055, 0.0).r;
	float lit_part = smoothstep(0.20, 0.34, d + (grain - 0.5) * 0.10);
	vec3 wash = mix(vec3(0.09, 0.06, 0.20), vec3(0.36, 0.32, 0.46), smoothstep(0.62, 0.86, grain));
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * mix(wash, vec3(0.70), lit_part);
}
#elif LOOK == 4
// Alter Wald: vier weiche Lichtstufen, der Schatten bleibt braun und lesbar
void light() {
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	d = 0.10 + 0.72 * floor(d * 3.6 + 0.5) / 3.6;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * d;
}
#elif LOOK == 3
// Duestere Sage: tiefes, kaltes Licht, nasse Flaechen glaenzen gegen die Sonne
varying float wet;
void light() {
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * d;
	if (wet > 0.01) {
		float hot = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
		SPECULAR_LIGHT += LIGHT_COLOR / PI * ATTENUATION * wet * (pow(hot, 18.0) * 0.22 + pow(hot, 90.0) * 0.55);
	}
}
#endif
