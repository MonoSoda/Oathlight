extends SceneTree
## Backt alle Spielfiguren nach style/game/. Aufruf: --headless -s res://style/k_bake.gd [-- guard,orc]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var only: PackedStringArray = a[0].split(",") if a.size() else PackedStringArray(KTroops.SIZE.keys())
	for kind in only:
		var k := StyleKit.new()
		KTroops.new(k).build(kind)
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
		ResourceSaver.save(mesh, "res://style/game/%s.res" % kind)
		print("STAT %s Dreiecke %d Punkte %d %s" % [kind, k.tris(), mesh.surface_get_array_len(0), mesh.get_aabb()])
	quit()
