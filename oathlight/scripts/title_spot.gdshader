shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;
// Weicher Schatten unter einem fernen Baum, ohne ihn schweben die Baeume ueber der Wiese
uniform vec4 tint = vec4(0.06, 0.09, 0.12, 0.5);

void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = tint.a * smoothstep(1.0, 0.25, length(UV * 2.0 - 1.0));
}
