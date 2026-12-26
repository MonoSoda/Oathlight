extends SceneTree
# Koepfe der Truppen fuer die Symbole im Alten Wald: Figuren aus dem Spiel, schmal wie dort, durchsichtiger Grund.
# godot --path oathlight -s <dieses Skript>, ZIEL = Ausgabeordner. Danach malen.py.
const SOLID := {"captain": "hero", "officer": "captain", "herald": "rider", "reviver": "reviver"}
const KINDS := ["archer", "captain", "cat", "dwarf", "engineer", "guard", "hare", "healer", "herald", "hunter", "officer", "reviver", "rider", "spear", "wolf",
	"merrowin", "odrun", "qarrith", "rauna", "sileth", "urshka", "vharoth", "ysmeth"]


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	root.size = Vector2i(384, 384)
	root.transparent_bg = true
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7a7466")
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	for l: Array in [[Vector3(-38, -46, 0), Color("ffdfae"), 1.25], [Vector3(-12, 150, 0), Color("7e9aa8"), 0.7]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_color = l[1]
		sun.light_energy = l[2]
		world.add_child(sun)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	world.add_child(cam)
	cam.make_current()
	var squad: GDScript = load("res://scripts/squad.gd")
	var crowns: GDScript = load("res://scripts/crowns.gd")
	squad.figure("guard")
	for kind: String in KINDS:
		var from: String = SOLID.get(kind, kind)
		var mesh: ArrayMesh = squad.figure("reviver") if from == "reviver" else load("res://figures/game/%s.res" % from)
		var plain := mesh.surface_get_arrays(0)
		var lean: Array = crowns.lanky(plain)
		if not lean.is_empty():
			plain = lean
		var neat := ArrayMesh.new()
		neat.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, plain)
		var top := 0.0
		for p: Vector3 in plain[Mesh.ARRAY_VERTEX]: # Scheitel, ohne Waffen neben dem Kopf
			if absf(p.x) < 0.22 and absf(p.z) < 0.3:
				top = maxf(top, p.y)
		var n := MeshInstance3D.new()
		n.mesh = neat
		n.material_override = mat
		n.rotation.y = 0.5
		world.add_child(n)
		var wide := 1.55 if kind not in ["rider", "herald"] else 2.3
		if kind in ["vharoth", "qarrith", "urshka"]:
			wide = 1.9
		cam.size = wide
		var eye := Vector3(0.0, top - wide * 0.40, 0)
		cam.position = eye + Vector3(0, 1.3, 8)
		cam.look_at(eye)
		for i in 4:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("ZIEL"), kind])
		n.free()
	quit()
