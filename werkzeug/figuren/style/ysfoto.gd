extends Node3D
# Figur -> Drehung, Blickhoehe, Bildhoehe, seitlicher Versatz
const SHOT := {odrun=[0.25,1.52,1.0,0.0],merrowin=[0.28,2.32,1.4,0.0],odrun_g=[0.35,0.95,2.3,0.0],merrowin_g=[0.35,1.35,3.4,0.0]}
func _ready() -> void:
	var out := "/tmp/claude-0/s/473829525900/scratchpad/art_tmp/"
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0,0,0,0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("a8b4e8"); e.ambient_light_energy = 0.55; we.environment = e; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, -38, 0); sun.light_energy = 0.95; sun.light_color = Color("fff0d8"); add_child(sun)
	var mat := StandardMaterial3D.new(); mat.vertex_color_use_as_albedo = true; mat.vertex_color_is_srgb = true; mat.roughness = 1.0; mat.metallic_specular = 0.0
	var cam := Camera3D.new(); add_child(cam); cam.make_current()
	get_viewport().transparent_bg = true
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(720, 720)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	for q: String in SHOT:
		var c: Array = SHOT[q]
		var n := MeshInstance3D.new(); n.mesh = load("res://style/game/%s.res" % q.split("_")[0]); n.material_override = mat; n.rotation.y = c[0]; add_child(n)
		cam.size = c[2]
		cam.position = Vector3(c[3], c[1] + 1.6, 8.0); cam.look_at(Vector3(c[3], c[1], 0.0))
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "px_%s.png" % q)
		n.queue_free()
	get_tree().quit()
