extends Node3D
## Truppenportraits im Stil K. Aufruf: res://style/portrait.tscn -- --out <Ordner> [--only guard,ogre] [--yaw 0.5]

const LIGHT := ["hare", "archer", "guard", "captain", "dwarf", "cat", "wolf", "wolf_beast"]
const DARK := ["imp", "goblin", "goblin_hood", "goblin_pot", "undead", "darkelf", "orc", "ogre"]

var st: Variant
var _cam := Camera3D.new()
var _shown: Array[Node3D] = []


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	st = load("res://style/style_k.gd").new()
	var out: String = a[a.find("--out") + 1]
	var yaw := float(a[a.find("--yaw") + 1]) if "--yaw" in a else 0.5
	st.L.bg = Color("cfdbe4")
	st.L.fog = 0.0
	st.L.rot = Vector3(-42, -42, 0)
	st.light(self)
	for c in get_children():
		if c is DirectionalLight3D:
			c.directional_shadow_max_distance = 40.0
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	_stage()
	add_child(_cam)
	_cam.make_current()
	var only: PackedStringArray = a[a.find("--only") + 1].split(",") if "--only" in a else PackedStringArray(LIGHT + DARK + ["lineup_light", "lineup_dark"])
	for n in only:
		for s in _shown:
			s.queue_free()
		_shown.clear()
		st.figure_detail = 0.6 if n.begins_with("lineup") or "--field" in a else 1.0
		if n.begins_with("lineup"):
			get_window().size = Vector2i(1600, 700)
			var x := 0.0
			for q: String in (LIGHT if n.ends_with("light") else DARK):
				var w := _add(q, 0.32, Vector3.ZERO)
				_shown[-1].position.x = x - w.position.x
				x += w.size.x + 0.12
			_frame(0.0, 12.0, 0.12)
		else:
			get_window().size = Vector2i(900, 900)
			_add(n, yaw, Vector3.ZERO)
			_frame(0.0, 22.0, 0.17)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(n + ".png"))
	get_tree().quit()


## Boden mit weicher Hohlkehle
func _stage() -> void:
	var k := StyleKit.new()
	var c := Color("a3acb4")
	var prof := [Vector2(60, 0), Vector2(-9, 0), Vector2(-12, 0.5), Vector2(-14.5, 2.2), Vector2(-16, 5), Vector2(-16.5, 60)]
	for i in prof.size() - 1:
		var p: Vector2 = prof[i]
		var q: Vector2 = prof[i + 1]
		var n := Vector3(0, 1, 0)
		k.quad(Vector3(-80, p.y, p.x), Vector3(80, p.y, p.x), Vector3(80, q.y, q.x), Vector3(-80, q.y, q.x), n, c)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.0
	var node := MeshInstance3D.new()
	node.mesh = k.build(m)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _add(kind: String, yaw: float, at: Vector3) -> AABB:
	var k := StyleKit.new()
	st.soldier(k, kind)
	var size: float = st.man_size * st.size_of(kind)
	var node := MeshInstance3D.new()
	node.mesh = k.build(st.material(true), null, size)
	node.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	add_child(node)
	_shown.append(node)
	var box := AABB(node.basis * k.v[0], Vector3.ZERO)
	for p in k.v:
		box = box.expand(node.basis * p)
	print("STAT ", kind, " Dreiecke ", k.tris(), " Hoehe %.2f" % box.end.y)
	return box


## Kamera so setzen, dass alles ins Bild passt
func _frame(turn: float, fov: float, down: float) -> void:
	var pts := PackedVector3Array()
	for n: MeshInstance3D in _shown:
		for p in (n.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			pts.append(n.transform * p)
	_cam.fov = fov
	var b := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -down)
	var inv := b.inverse()
	var ty := tan(deg_to_rad(fov / 2)) * 0.93
	var tx := ty * float(get_window().size.x) / get_window().size.y
	var l := -INF
	var r := -INF
	var u := -INF
	var d := -INF
	for p in pts:
		var q := inv * p
		r = maxf(r, q.x + q.z * tx)
		l = maxf(l, -q.x + q.z * tx)
		u = maxf(u, q.y + q.z * ty)
		d = maxf(d, -q.y + q.z * ty)
	var z := maxf((r + l) / (2 * tx), (u + d) / (2 * ty))
	_cam.transform = Transform3D(b, b * Vector3((r - l) / 2, (u - d) / 2, z))
