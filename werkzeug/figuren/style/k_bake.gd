extends SceneTree
## Backt alle Spielfiguren nach style/game/, die aus KTroops.FINE zusaetzlich als name_fein. Aufruf: --headless -s res://style/k_bake.gd [-- guard,orc]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var only: PackedStringArray = a[0].split(",") if a.size() else PackedStringArray(KTroops.SIZE.keys())
	var jobs := []
	for kind in only:
		jobs.append([kind, kind, false])
		if kind in KTroops.FINE:
			jobs.append([kind, kind + "_fein", true])
	for job: Array in jobs:
		var kind: String = job[0]
		var k := StyleKit.new()
		var maker := KTroops.new(k)
		maker.fine = job[2]
		maker.build(kind)
		var s: float = KTroops.SIZE[kind]
		var low := INF
		for p in k.v:
			low = minf(low, p.y)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in k.v.size():
			st.set_normal(k.n[i])
			st.set_color(k.c[i])
			st.set_uv(Vector2(k.uv[i].x, (k.uv[i].y - low) * s if k.uv[i].x != 0.0 else 0.0))
			st.add_vertex((k.v[i] - Vector3(0, low, 0)) * s)
		st.index()
		var mesh := st.commit()
		ResourceSaver.save(mesh, "res://style/game/%s.res" % job[1])
		print("STAT %s Dreiecke %d Punkte %d %s" % [job[1], k.tris(), mesh.surface_get_array_len(0), mesh.get_aabb()])
	quit()
