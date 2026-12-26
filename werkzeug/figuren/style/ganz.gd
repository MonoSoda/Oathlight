extends "res://style/gesichter.gd"
## Ganze Figuren freigestellt fuer die GitHub-Seite: ganz_<Name>.png nach $S/bilder
const FULL := ["hero_blaze", "sileth", "odrun", "rauna", "guard_fein", "spear_fein", "hunter_fein", "rider_fein", "healer_fein", "engineer_fein", "archer_fein", "dwarf_fein", "wolf_fein", "cat_fein", "hare_fein", "captain_fein", "goblin_fein", "orc_fein", "undead_fein", "imp_fein", "darkelf_fein", "ogre_fein", "ysmeth", "merrowin", "urshka", "qarrith", "vharoth"]


func _ready() -> void:
	var out := OS.get_environment("S") + "/bilder/"
	var mat := _stage()
	var cam := get_viewport().get_camera_3d()
	# NUR=name fotografiert nur diese eine Figur
	var only := OS.get_environment("NUR")
	for q: String in [only] if only else FULL:
		var n := MeshInstance3D.new()
		n.mesh = _first(load("res://style/game/%s.res" % q) as ArrayMesh)
		n.material_override = mat
		n.rotation.y = 0.5 + float(OS.get_environment("DREH")) # DREH=3.1 zeigt den Ruecken
		add_child(n)
		_back.light_color = Color("ffd8a0")
		# Ausschnitt genau um die Figur
		var low := Vector2(INF, INF)
		var high := -low
		for p: Vector3 in (n.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p != Vector3.ZERO:
				var w := n.basis * p
				low = low.min(Vector2(w.x, w.y))
				high = high.max(Vector2(w.x, w.y))
		var mid := (low + high) / 2.0
		var far := maxf(high.x - low.x, high.y - low.y) * 0.56 / tan(deg_to_rad(7.0))
		cam.position = Vector3(mid.x, mid.y + far * 0.14, far)
		cam.look_at(Vector3(mid.x, mid.y, 0.0))
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "ganz_%s.png" % q.trim_suffix("_fein"))
		n.queue_free()
	get_tree().quit()
