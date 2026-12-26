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
		var mesh := KTroops.bake(kind, job[2])
		ResourceSaver.save(mesh, "res://style/game/%s.res" % job[1])
		print("STAT %s Dreiecke %d Punkte %d %s" % [job[1], mesh.surface_get_array_index_len(0) / 3, mesh.surface_get_array_len(0), mesh.get_aabb()])
	quit()
