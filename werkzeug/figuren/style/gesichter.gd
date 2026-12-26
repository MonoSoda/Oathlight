extends Node3D
## Grosse Bilder fuer die Gespraeche. Aufruf ueber werkzeug/gesichter.sh, danach setzt gesichter.py den Hintergrund dahinter.
# Name -> Netz, Drehung, Blickhoehe, Bildhoehe, seitlicher Versatz, Farbe des Gegenlichts, Blick von oben (sonst 0.12)
const SHOT := {
	tarin = ["hero", 0.36, 2.15, 1.05, 0.02, "ff9a4a"], falk = ["rider", -0.45, 2.36, 0.86, 0.0, "ffd890", -0.22],
	soldat = ["guard_fein", -0.35, 1.68, 1.05, 0.0, "9ac8ff"], fennik = ["hare_fein", -0.4, 1.62, 1.0, 0.0, "ffe08a"],
	dagna = ["dwarf_fein", -0.5, 1.28, 1.15, 0.0, "ff9a4a", -0.1], pikk = ["pikk", 0.42, 1.36, 1.3, 0.0, "d8ff7a"],
	sileth = ["sileth", 0.36, 1.87, 0.98, 0.0, "bfffa0"], odrun = ["odrun", 0.34, 1.55, 1.1, 0.0, "ff9a40"],
	rauna = ["rauna", 0.36, 1.95, 0.92, 0.03, "a8e8ff"], rauna_beast = ["rauna_beast", 0.6, 2.2, 1.9, 0.2, "a8d8ff"],
	ysmeth = ["ysmeth", 0.36, 2.3, 1.35, 0.0, "c8a8ff"], merrowin = ["merrowin", 0.36, 2.32, 1.35, 0.0, "4af0dc"],
	urshka = ["urshka", 0.4, 2.35, 1.45, -0.05, "ff8a5a"], qarrith = ["qarrith", 0.36, 2.42, 1.45, 0.0, "ffb050"],
	vharoth = ["vharoth", 0.36, 2.95, 2.2, 0.0, "c090ff"], vharoth_frei = ["vharoth_frei", 0.36, 2.55, 1.35, 0.0, "ffd8a0"],
}

# Miene -> neigen, drehen, kippen
const POSE := {"": Vector3.ZERO, "froh": Vector3(-0.05, 0.05, 0.06), "zorn": Vector3(0.10, -0.06, 0.0), "trauer": Vector3(0.12, 0.10, -0.06), "staunt": Vector3(-0.09, 0.0, 0.0), "denkt": Vector3(0.0, 0.14, 0.09)}


func _lamp(turn: Vector3, energy: float, color: Color, dark := false) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.rotation_degrees = turn
	l.light_energy = energy
	l.light_color = color
	l.shadow_enabled = dark
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	l.directional_shadow_max_distance = 14.0
	l.shadow_bias = 0.05
	l.shadow_normal_bias = 1.6
	add_child(l)
	return l


var _back: DirectionalLight3D


func _stage() -> StandardMaterial3D:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("9aa6e0")
	e.ambient_light_energy = 0.42
	we.environment = e
	add_child(we)
	RenderingServer.directional_shadow_atlas_set_size(8192, false)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
	_lamp(Vector3(-34, -36, 0), 0.66, Color("fff0d8"), true)
	_lamp(Vector3(-8, 40, 0), 0.24, Color("a8c0ff"))
	_back = _lamp(Vector3(-28, 152, 0), 0.8, Color.WHITE)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.75
	mat.metallic_specular = 0.12
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	cam.fov = 14.0
	var view := get_viewport()
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_8X
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_window().size = Vector2i(1024, 1024)
	return mat


func _ready() -> void:
	var out := OS.get_environment("S") + "/bilder/"
	var mat := _stage()
	var cam := get_viewport().get_camera_3d()
	var view := get_viewport()
	var only := OS.get_environment("NUR")
	for q: String in SHOT:
		if only and q not in only.split(","):
			continue
		var c: Array = SHOT[q]
		_back.light_color = Color(c[5])
		var far: float = c[3] * 0.5 / tan(deg_to_rad(7.0))
		cam.position = Vector3(c[4], c[2] + far * (c[6] if c.size() > 6 else 0.12), far)
		cam.look_at(Vector3(c[4], c[2], 0.0))
		for mien: String in POSE:
			if mien != "" and q == "rauna_beast":
				continue
			var n := MeshInstance3D.new()
			var kind: String = c[0].trim_suffix("_fein")
			# Zutaten, die nur manche Maenner tragen: hier gilt der erste Mann
			n.mesh = _first(KTroops.bake(kind, kind != c[0], mien))
			n.material_override = mat
			# Haltung zur Miene: um die Brust drehen, damit der Kopf im Bild bleibt
			var p: Vector3 = POSE[mien]
			var turn := Basis(Vector3.UP, c[1] + p.y) * Basis(Vector3.RIGHT, p.x) * Basis(Vector3.BACK, p.z)
			var chest := Vector3(0, c[2] - c[3] * 0.4, 0)
			n.transform = Transform3D(turn, chest - turn * chest)
			add_child(n)
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			view.get_texture().get_image().save_png(out + "gross_%s%s.png" % [q, "_" + mien if mien else ""])
			n.queue_free()
	get_tree().quit()


## Wie wears() in mixed.gdshaderinc: je Los Auswahl 0
func _first(mesh: ArrayMesh) -> ArrayMesh:
	var arr := mesh.surface_get_arrays(0)
	var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var limbs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	for i in pts.size():
		var mark := int(255.5 - cols[i].a * 255.0)
		var pick := mark / 8 - 1
		if limbs[i].x > 8.5 or (pick >= 0 and mark < 160 and pick % 6 != 0 and pick % 6 != 4):
			pts[i] = Vector3.ZERO
		cols[i].a = 1.0
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_COLOR] = cols
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return made
