extends SceneTree
## Zwischenschritt fuer die Fernfassung der Trupps, aufgerufen von fern.sh:
## raus <Ordner>: Netze als JSON, rein <Ordner>: vereinfachte Netze als name_fern.res nach oathlight/figures/game
const KINDS := ["guard", "spear", "hunter", "dwarf", "archer", "hare", "wolf", "wolf_beast", "cat", "rider", "engineer", "goblin", "slinger", "toad", "orc", "undead", "imp", "darkelf"]


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for kind: String in KINDS:
		var file := "%s/%s.json" % [a[1], kind]
		if a[0] == "raus":
			var arr := (load("res://style/game/%s.res" % kind) as ArrayMesh).surface_get_arrays(0)
			var out := {"v": [], "n": [], "c": [], "u": [], "i": Array(arr[Mesh.ARRAY_INDEX])}
			for i in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
				var p: Vector3 = arr[Mesh.ARRAY_VERTEX][i]
				var n: Vector3 = arr[Mesh.ARRAY_NORMAL][i]
				var c: Color = arr[Mesh.ARRAY_COLOR][i]
				var u: Vector2 = arr[Mesh.ARRAY_TEX_UV][i]
				out["v"].append([p.x, p.y, p.z])
				out["n"].append([n.x, n.y, n.z])
				out["c"].append([c.r, c.g, c.b, c.a])
				out["u"].append([u.x, u.y])
			FileAccess.open(file, FileAccess.WRITE).store_string(JSON.stringify(out, "", false, true))
		else:
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file.replace(".json", "_fern.json")))
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in d["v"].size():
				st.set_normal(Vector3(d["n"][i][0], d["n"][i][1], d["n"][i][2]))
				st.set_color(Color(d["c"][i][0], d["c"][i][1], d["c"][i][2], d["c"][i][3]))
				st.set_uv(Vector2(d["u"][i][0], d["u"][i][1]))
				st.add_vertex(Vector3(d["v"][i][0], d["v"][i][1], d["v"][i][2]))
			st.index()
			ResourceSaver.save(st.commit(), "%s/%s_fern.res" % [a[2], kind])
	quit()
