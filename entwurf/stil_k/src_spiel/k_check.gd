extends Node3D
## Pruefbilder. -- --out <Ordner> [--mode near,far,phone,line,dark,back,icons] [--only a,b]
const N := {rider = 14, captain = 1, ogre = 1, wolf_beast = 6, imp = 24, guard = 24, dwarf = 24, undead = 24, goblin = 24, wolf = 18, orc = 18}
## Brustbild: Mitte y, Ausschnitt, Drehung, Mitte x
const ICON := {guard = [1.45, 1.5, 0.35, 0.05], dwarf = [1.2, 1.35, 0.35, -0.1], archer = [1.75, 1.5, 0.25, 0.15], hare = [1.8, 1.65, 0.4, -0.05], wolf = [1.6, 1.4, 0.85, 0.1], cat = [1.45, 1.15, 0.5, 0.05], rider = [2.0, 2.1, 0.75, 0.15], captain = [2.6, 2.2, 0.45], healer = [1.9, 1.5, 0.35, -0.15],
	engineer = [1.6, 1.4, 0.35, -0.1], frost = [2.0, 1.65, 0.35, -0.05], wolf_beast = [2.0, 2.0, 0.6, 0.1]}
const GAP := 1.25
var mat := ShaderMaterial.new()
var cam := Camera3D.new()
var root := Node3D.new()


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	mat.shader = load("res://style/soldier_check.gdshader")
	mat.set_shader_parameter("clock", 0.17)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("a9bfc4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b8c8dc")
	env.ambient_light_energy = 0.38
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("fff0d2")
	sun.rotation_degrees = Vector3(-48, -38, 0)
	sun.light_energy = 0.82
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 130.0
	add_child(sun)
	add_child(cam)
	add_child(root)
	cam.near = 1.0
	cam.make_current()
	var ground := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(300, 300)
	ground.mesh = pl
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("58783c")
	gm.roughness = 1.0
	gm.metallic_specular = 0.0
	ground.material_override = gm
	add_child(ground)
	var only: PackedStringArray = a[a.find("--only") + 1].split(",") if "--only" in a else PackedStringArray(KGame.KINDS)
	for mode in (a[a.find("--mode") + 1] if "--mode" in a else "near,far,phone,line").split(","):
		for c in root.get_children():
			c.free()
		ground.visible = mode != "icons"
		get_viewport().transparent_bg = mode == "icons"
		match mode:
			"near", "far", "phone", "phonefar":
				get_window().size = Vector2i(930, 378) if mode.begins_with("phone") else Vector2i(1860, 756)
				field(only, 0, 0)
				if mode.ends_with("far"):
					field(only, 36, 3)
				game_cam(80.0 if mode.ends_with("far") else 46.0, Vector3(0, 0, 14.0 if mode.ends_with("far") else 0.0))
				await shot(out + "/check_%s.png" % mode)
			"icons":
				get_window().size = Vector2i(480, 480)
				for q in only:
					for c in root.get_children():
						c.free()
					var f: Array = ICON.get(q, [1.55, 1.25, 0.45])
					one(q, [[Vector2.ZERO, f[2], Color(0, 0, 0, 0)]])
					cam.projection = Camera3D.PROJECTION_ORTHOGONAL
					cam.size = f[1]
					cam.rotation = Vector3(-0.12, 0, 0)
					cam.position = cam.basis.z * 30 + Vector3(f[3] if f.size() > 3 else 0.0, f[0], 0)
					await shot(out + "/icon_%s.png" % q)
			"line":
				# Reihe 1 Ruhe, 2 von hinten, 3 Lauf, 4 Angriff
				get_window().size = Vector2i(200 * mini(only.size(), 9) , 1000)
				for part in ceili(only.size() / 9.0):
					for c in root.get_children():
						c.free()
					var set_ := only.slice(part * 9, part * 9 + 9)
					for row in 4:
						for i in set_.size():
							var d: Color = [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.04, 1, 0, 0), Color(0.1, 0, 1, 0)][row]
							var q := one(set_[i], [[Vector2(0, 0), [0.45, PI + 0.45, 0.45, 0.45][row], d]], (0.5 if set_[i] == "ogre" else (0.72 if set_[i] in ["captain", "wolf_beast", "rider"] else 1.0)))
							q.position = Vector3((i - (set_.size() - 1) / 2.0) * 2.5, 0, (row - 1.5) * 4.0)
					cam.projection = Camera3D.PROJECTION_ORTHOGONAL
					cam.size = 13.2
					cam.rotation = Vector3(-0.75, 0, 0)
					cam.position = cam.basis.z * 50 + Vector3(0, 0.9, 0)
					await shot(out + "/line%d.png" % part)
				cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	get_tree().quit()


func shot(path: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func game_cam(dist: float, target: Vector3) -> void:
	cam.fov = 38
	var pitch := deg_to_rad(lerpf(46.0, 62.0, inverse_lerp(14.0, 95.0, dist)))
	cam.position = target + Vector3(0, sin(pitch), cos(pitch)) * dist
	cam.rotation = Vector3(-pitch, 0, 0)


func field(kinds: PackedStringArray, z: float, turn: int) -> void:
	var at := {}
	var rows := [[], [], []]
	var i := 0
	for q in kinds:
		rows[i % 3].append(q)
		i += 1
	for r in 3:
		for j in rows[r].size():
			var q: String = rows[r][j]
			squad(q, Vector2((j - (rows[r].size() - 1) / 2.0) * 11.0, (r - 1) * 11.0 + z), [0.35, 2.7, -0.5, 3.5, 0.9, 0.0][(j * 2 + r + turn) % 6])


func squad(kind: String, pos: Vector2, yaw: float) -> void:
	var men: int = N.get(kind, 16)
	var cols := 5 if kind == "rider" else (3 if kind == "wolf_beast" else (6 if men == 18 else mini(men, 8)))
	var gap := GAP * (1.45 if kind == "rider" else (1.6 if kind == "wolf_beast" else 1.0))
	var list := []
	var rows := ceili(float(men) / cols)
	seed(3)
	for i in men:
		var row := i / cols
		var in_row := cols if row < rows - 1 else men - row * cols
		var across := (i % cols - (in_row - 1) / 2.0) * gap
		var back := (row - (rows - 1) / 2.0) * gap * (1.45 if kind == "rider" else 1.15)
		var fwd := Vector2(sin(yaw), cos(yaw))
		list.append([Vector2(fwd.y, -fwd.x) * across - fwd * back, yaw, Color(randf() * 0.9, 0, 0, 0)])
	one(kind, list).position = Vector3(pos.x, 0, pos.y)


func one(kind: String, list: Array, scale_ := 1.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = KGame.build(kind, mat)
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, list[i][1]).scaled(Vector3.ONE * scale_), Vector3(list[i][0].x, 0, list[i][0].y)))
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, list[i][2])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	root.add_child(n)
	return n
