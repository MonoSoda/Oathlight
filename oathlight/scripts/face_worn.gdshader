shader_type canvas_item;
// Gespraechsbilder im Alten Wald: grobe Bildpunkte, wenige erdige Toene. Der Rahmen laeuft mit hindurch.
const float DOTS = 120.0;

void fragment() {
	bool pic = TEXTURE_PIXEL_SIZE.x < 0.1;
	vec2 cell = floor(UV * DOTS);
	vec3 c = pic ? textureLod(TEXTURE, (cell + 0.5) / DOTS, 1.6).rgb : COLOR.rgb;
	float grey = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(grey), c, 0.72) * vec3(1.10, 0.98, 0.84);
	if (pic) {
		// In Stufen gemalt, die Kanten der Stufen ausgefranst
		float grain = mod(cell.x + cell.y * 2.0, 4.0) / 4.0 - 0.375;
		c = floor(c * 13.0 + 0.5 + grain * 0.7) / 13.0;
		vec2 far = abs(UV - 0.5);
		c *= 1.0 - 0.25 * smoothstep(0.34, 0.5, max(far.x, far.y));
	}
	COLOR = vec4(c, COLOR.a);
}
