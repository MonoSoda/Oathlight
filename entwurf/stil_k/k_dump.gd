extends SceneTree
const SIZE := {guard = 1.0, archer = 1.09, goblin = 0.95, hare = 0.96, wolf = 1.06, dwarf = 0.9, captain = 1.5, cat = 0.97, darkelf = 1.08, orc = 1.2, undead = 1.0, imp = 0.88, wolf_beast = 1.4, ogre = 2.15}
func _init() -> void:
	var dir := "/tmp/claude-0/s/473829525900/scratchpad/dec/"
	if "bake" in OS.get_cmdline_user_args():
		for kind: String in SIZE:
			if not FileAccess.file_exists(dir + kind + ".out"):
				continue
			var d: Array = JSON.parse_string(FileAccess.get_file_as_string(dir + kind + ".out"))
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			var c := PackedColorArray()
			var u := PackedVector2Array()
			for q: Array in d:
				v.append(Vector3(q[0], q[1], q[2]))
				n.append(Vector3(q[3], q[4], q[5]).normalized())
				c.append(Color(q[6], q[7], q[8]))
				u.append(Vector2(q[9], q[10]))
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = n
			arr[Mesh.ARRAY_COLOR] = c
			arr[Mesh.ARRAY_TEX_UV] = u
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			ResourceSaver.save(mesh, "res://style/game/%s.res" % kind)
			print("STAT ", kind, " ", v.size() / 3, " ", mesh.get_aabb())
		quit()
		return
	var st: Variant = load("res://style/style_k.gd").new()
	st.figure_detail = 0.5
	for kind: String in SIZE:
		var k := StyleKit.new()
		st.soldier(k, kind)
		var s: float = SIZE[kind]
		var out := []
		# Teile mit eigener Lage tragen eine verschobene Gelenkhoehe: alle auf die Hoehe des Gliedes setzen
		var joint := {}
		for q in k.uv:
			if q.x != 0.0 and absf(q.x) <= 2.0 or q.x > 3.5:
				var g := 2 if q.x >= 2.0 else 1
				joint[g] = minf(joint.get(g, 99.0), q.y)
		for i in k.v.size():
			var p := k.v[i] * s
			var uv := k.uv[i]
			if uv.x > 2.5:
				uv.x = 2.0 if uv.x > 3.5 else 0.0
			if uv.x != 0.0:
				uv.y = joint[2 if uv.x == 2.0 else 1]
			out.append([p.x, p.y, p.z, k.n[i].x, k.n[i].y, k.n[i].z, k.c[i].r, k.c[i].g, k.c[i].b, uv.x, uv.y * s, k.c[i].a])
		var f := FileAccess.open(dir + kind + ".json", FileAccess.WRITE)
		f.store_string(JSON.stringify(out))
	quit()
