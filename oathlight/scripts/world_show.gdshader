shader_type canvas_item;
// Weltkarte mit harten Pixeln, abgestuften Farben und einem Hauch Leuchten, wie in den Kapiteln.
void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 at = (floor(UV / px) + 0.5) * px;
	vec3 c = texture(TEXTURE, at).rgb;
	float v = max(max(c.r, c.g), c.b);
	c *= (floor(v * 22.0 + 0.5) / 22.0) / max(v, 0.001);
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7854;
		vec3 b = texture(TEXTURE, at + vec2(cos(a), sin(a)) * px * ((i % 2) == 0 ? 2.0 : 4.0)).rgb;
		glow += b * smoothstep(0.88, 1.0, max(max(b.r, b.g), b.b));
	}
	c += glow * 0.015;
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.98);
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.25);
	COLOR = vec4(c, 1.0);
}
