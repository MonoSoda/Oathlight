extends SceneTree
## Malvorlagen fuer den Prolog: Figuren und Tuerme aus dem Spiel, einzeln, mit durchsichtigem Grund.
## Aufruf mit --fixed-fps 10: vorlagen.gd -- <Liste.json> <Ordner>. Weiter geht es in malen.py.
## Je Eintrag: name, kind (Figur, "turm" oder "burg"), turn, geste, much, kampf, umhang, eye, to, fov, size, sun, licht, frames
const Film := preload("res://scripts/prologue_film.gd")

class Stage extends Film:
	func _h(_x: float, _z: float) -> float:
		return 0.0


func _initialize() -> void:
	_go.call_deferred()


func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	RenderingServer.global_shader_parameter_set("plants", load("res://art/wald/pflanzen.png"))
	for one: Dictionary in list:
		var s := Stage.new()
		root.add_child(s)
		s.level = 3
		s.crisp = false
		s.transparent_bg = true
		s.size = Vector2i(one["size"][0], one["size"][1])
		s.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		s._where = 0
		s._root = Node3D.new()
		s.add_child(s._root)
		var kind: String = one["kind"]
		var walls := 1.0
		if kind == "turm":
			var kit := MeshKit.new()
			var lit := MeshKit.new()
			OathTower.build(kit, lit, Vector3.ZERO, 1.0, TitleScene.STONE)
			s._add(kit, s._built)
			if one.get("an", true):
				s._add(lit, s._bright)
		elif kind == "burg":
			var skin: ShaderMaterial = s._shader("title_built")
			skin.set_shader_parameter("scale", 1.6)
			for i in DarkKeep.COUNT:
				if i not in one.get("teile", range(DarkKeep.COUNT)).map(func(x: float) -> int: return int(x)):
					continue
				var kit := MeshKit.new()
				var lit := MeshKit.new()
				DarkKeep.part(i, kit, lit, Vector3.ZERO, 1.0, Color("75639c"), Color("4a2c74"), Color("d870ff"))
				if not kit._v.is_empty(): s._add(kit, skin)
				if not lit._v.is_empty(): s._add(lit, s._bright)
		else:
			s._people("er", kind, one.get("wo", [[0.0, 0.0, 0.0, 1.0]]))
			if s._cast["er"].has("blade"):
				s._cast["er"]["blade"].visible = false
			if one.get("steif", false): # Umhang im Wind, Waffe hoch
				s._act.set_shader_parameter("film", 0.0)
				var mm: MultiMesh = s._cast["er"]["mm"]
				for i in mm.instance_count:
					mm.set_instance_custom_data(i, Color(float(i) * 1.7, 0.0, one.get("kampf", 0.0), one.get("umhang", 0.0)))
			else:
				s._pose("er", Vector2.ZERO, one.get("gang", 0.0), one.get("kampf", 0.0), int(one.get("geste", 0)), one.get("much", 1.0))
		var sun := _v(one.get("sun", [0.6, 0.6, 0.6])).normalized()
		var tint := Color(one.get("tint", "ffd0a0"))
		var lamp := DirectionalLight3D.new()
		lamp.basis = Basis.looking_at(-sun)
		lamp.light_color = tint
		lamp.light_energy = one.get("kraft", 1.1)
		lamp.shadow_enabled = true
		lamp.directional_shadow_max_distance = 60.0
		s._root.add_child(lamp)
		for one_mat: ShaderMaterial in [s._act, s._body]:
			one_mat.set_shader_parameter("sun", sun)
			one_mat.set_shader_parameter("rim_tint", Vector3(tint.r, tint.g, tint.b))
			one_mat.set_shader_parameter("rim_power", one.get("rand", 1.0))
			one_mat.set_shader_parameter("crisp", float(one.get("glatt", false)))
		if one.has("feuer"): # Licht der Klinge
			var f := OmniLight3D.new()
			f.position = _v(one["feuer"])
			f.light_color = Color(one.get("feuerton", "ffa040"))
			f.light_energy = one.get("feuerkraft", 3.0)
			f.omni_range = 6.0 * one.get("weit", 1.0)
			s._root.add_child(f)
		var air := Environment.new()
		air.background_mode = Environment.BG_COLOR
		air.background_color = Color(0, 0, 0, 0)
		air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		air.ambient_light_color = Color(one.get("schatten", "5a5a9a"))
		air.ambient_light_energy = one.get("grund", 0.7)
		var cam := Camera3D.new()
		cam.environment = air
		cam.fov = one["fov"]
		s._root.add_child(cam)
		cam.look_at_from_position(_v(one["eye"]), _v(one["to"]))
		cam.make_current()
		for i in 4:
			await process_frame
		var frames := int(one.get("frames", 1))
		for i in frames:
			await RenderingServer.frame_post_draw
			s.get_texture().get_image().save_png("%s/%s_%d.png" % [a[1], one["name"], i])
			await process_frame
		if one.has("punkte"):
			var out := []
			for p: Array in one["punkte"]:
				var q := cam.unproject_position(_v(p))
				out.append([q.x, q.y])
			print("PUNKTE ", one["name"], " ", out)
		s.queue_free()
		await process_frame
	print("FERTIG")
	quit()
