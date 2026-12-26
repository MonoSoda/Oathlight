shader_type canvas_item;
#include "res://scripts/look.gdshaderinc"
// Weltkarte mit harten Pixeln, abgestuften Farben und einem Hauch Leuchten, wie in den Kapiteln.
void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
#if LOOK == 4
	px *= max(1.0, round(1.0 / px.y / 400.0)); // grobe Bildpunkte wie im Spiel
#endif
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
#if LOOK == 1
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.16) * vec3(1.0, 1.03, 1.02);
#elif LOOK == 2
	{
		// Tusche an Farbgrenzen, glatte Lasuren, heller Papierton
		vec2 px = 1.6 / (1.0 / px);
		vec3 w = vec3(0.3, 0.59, 0.11);
		float here = dot(c, w);
		float a = dot(texture(TEXTURE, UV + vec2(px.x, px.y)).rgb, w) - dot(texture(TEXTURE, UV - vec2(px.x, px.y)).rgb, w);
		float b = dot(texture(TEXTURE, UV + vec2(px.x, -px.y)).rgb, w) - dot(texture(TEXTURE, UV + vec2(-px.x, px.y)).rgb, w);
		vec3 flat_c = c * (floor(here * 7.0 + 0.5) / 7.0) / max(here, 0.02);
		c = mix(c, flat_c, 0.70);
		c = mix(vec3(0.17, 0.13, 0.28), vec3(1.03, 1.0, 0.955), clamp(c * 1.10, 0.0, 1.0));
		c = mix(c, vec3(0.15, 0.11, 0.26), smoothstep(0.14, 0.36, length(vec2(a, b))) * (UV.y > 0.62 ? 0.40 : 0.70));
	}
#elif LOOK == 4
	{
		// Wie in den Kapiteln: erdige Toene, kuehle Schatten, wenige Farbstufen
		float v = dot(c, vec3(0.3, 0.59, 0.11));
		float strong = max(max(c.r, c.g), c.b) - min(min(c.r, c.g), c.b);
		c = mix(vec3(v), c, mix(0.55, 0.92, smoothstep(0.35, 0.65, strong)));
		c *= mix(vec3(0.62, 0.78, 0.92), vec3(0.98, 0.93, 0.82), smoothstep(0.08, 0.50, v));
		ivec2 grid = ivec2(floor(UV / px)) % 2;
		float top = max(max(c.r, c.g), c.b);
		float tone = sqrt(max(top, 0.0)) * 14.0 + ((float((grid.x ^ grid.y) * 2 + grid.y) + 0.5) / 4.0 - 0.5) * 0.75;
		c *= pow(floor(tone + 0.5) / 14.0, 2.0) / max(top, 0.001);
	}
#elif LOOK == 3
	{
		float grey = dot(c, vec3(0.3, 0.59, 0.11));
		float warm = smoothstep(0.16, 0.45, c.r - c.b) * smoothstep(0.55, 0.95, c.r);
		c = mix(mix(vec3(grey), c, 0.34) * vec3(0.72, 0.80, 0.88), c * vec3(1.06, 0.86, 0.66), warm);
		float drift = 0.5 + 0.5 * sin(UV.x * 7.0 + TIME * 0.13 + 2.0 * sin(UV.x * 3.0 - TIME * 0.05));
		c = mix(c, vec3(0.42, 0.48, 0.53), smoothstep(0.34, 0.0, abs(UV.y - 0.60 - 0.05 * drift)) * (0.20 + 0.18 * drift));
	}
#endif
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.98);
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.25);
	COLOR = vec4(c, 1.0);
}
