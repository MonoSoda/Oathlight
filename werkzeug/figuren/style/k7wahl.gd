extends Node3D
## Stellt Figuren nebeneinander. Aufruf ueber W=urshka,urshka_b,...
func _ready() -> void:
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("cfd6e2"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("a8b4e8"); e.ambient_light_energy = 0.55; we.environment = e; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, -38, 0); sun.light_energy = 0.95; sun.light_color = Color("fff0d8"); add_child(sun)
	var mat := StandardMaterial3D.new(); mat.vertex_color_use_as_albedo = true; mat.vertex_color_is_srgb = true; mat.roughness = 1.0; mat.metallic_specular = 0.0
	var cam := Camera3D.new(); add_child(cam); cam.make_current()
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var names := OS.get_environment("W").split(",")
	get_window().size = Vector2i(520 * names.size(), 900)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 4.2
	cam.position = Vector3(0, 4.0, 12.0); cam.look_at(Vector3(0, 1.62, 0))
	var step := 4.2 * 520.0 / 900.0
	for i in names.size():
		var n := MeshInstance3D.new(); n.mesh = load("res://style/game/%s.res" % names[i]); n.material_override = mat; n.rotation.y = 0.45; n.position.x = (i - (names.size() - 1) / 2.0) * step; add_child(n)
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("S") + "/bilder/wahl.png")
	get_tree().quit()
