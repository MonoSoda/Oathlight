shader_type canvas_item;
// Helle Stellen, stark verkleinert und weich. Das grosse Bild liest sie mit einem einzigen Zugriff.
uniform sampler2D view : filter_linear, repeat_disable;

void fragment() {
	vec2 fit = vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 1.0);
	vec3 halo = vec3(0.0);
	for (int i = 0; i < 16; i++) {
		float a = float(i) * 2.4;
		vec3 b = texture(view, UV + vec2(cos(a), sin(a)) * fit * 0.034 * sqrt((float(i) + 0.5) / 16.0)).rgb;
		float top = max(max(b.r, b.g), b.b);
		halo += b * smoothstep(0.62, 1.0, top) * mix(0.35, 1.0, smoothstep(0.02, 0.25, top - min(min(b.r, b.g), b.b)));
	}
	COLOR = vec4(halo / 16.0, 1.0);
}
