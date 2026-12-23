class_name StylePreview
extends Node3D
## Stilprobe: gleiche Szene in zehn Stilen.
## godot --path . --resolution 1280x720 res://style/preview.tscn -- --style A --out <Ordner> [--bench]

const WATER := -0.75
const VILLAGE := Vector2(13, -10)
const FENCE := 9.6
const TREE := Vector2(-19, -13.5)
const RUIN := Vector2(-1.5, -14)
const CAMP := Vector2(17, 5)
const ROAD := [Vector2(13, -9), Vector2(8.2, -2), Vector2(3, 6), Vector2(4.5, 14), Vector2(10, 32)]

var st: StyleBase
var noise := FastNoiseLite.new()
var stats := {}
var _cam := Camera3D.new()
var _crystal_at: Array = []


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var id: String = a[a.find("--style") + 1] if "--style" in a else "A"
	st = load("res://style/style_%s.gd" % id.to_lower()).new()
	st.world = self
	var sky: String = a[a.find("--weather") + 1] if "--weather" in a else ""
	if sky:
		st.call("set_weather", sky)
	noise.seed = 4
	noise.frequency = 0.06
	get_window().size = Vector2i(1280, 720)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	st.light(self)
	_ground()
	_water()
	_village()
	_nature()
	_troops()
	if st.has_method("apply_weather"):
		_lamps()
		st.call("apply_weather", self)
	_cam.fov = 35.0
	_cam.far = 200.0
	add_child(_cam)
	_cam.make_current()
	var shots := {"overview": [Vector3(0, 26, 38), Vector3(0, 0, -3.2)], "troops": [Vector3(-0.6, 6.2, 22.5), Vector3(-0.2, 0.9, 5.6)]}
	for s: String in shots:
		_cam.look_at_from_position(shots[s][0], shots[s][1])
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if "--out" in a:
			get_viewport().get_texture().get_image().save_png(a[a.find("--out") + 1].path_join(("%s_%s.png" % [id, s]) if not sky else ("%s_%s%s.png" % [id, sky, "" if s == "overview" else "_troops"])))
		var vp := get_viewport().get_viewport_rid()
		var info := []
		for t in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
			for w in [RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME]:
				info.append(RenderingServer.viewport_get_render_info(vp, t, w))
		stats[s] = "draw %d tris %d, Schatten draw %d tris %d" % info
		if "--bench" in a:
			var t := Time.get_ticks_usec()
			for i in 12:
				await RenderingServer.frame_post_draw
			stats[s] += ", %.0f ms/Bild (Software)" % ((Time.get_ticks_usec() - t) / 12000.0)
	for k: String in stats:
		print("STAT ", id, " ", k, ": ", stats[k])
	get_tree().quit()


# ---------- Gelaende, fuer alle Stile gleich ----------

func river(p: Vector2) -> float:
	return (p - Vector2(-14, 11.5)).dot(Vector2(-0.57, 0.82)) + sin(p.x * 0.23) * 0.9


func road(p: Vector2) -> float:
	var d := 99.0
	for i in ROAD.size() - 1:
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, ROAD[i], ROAD[i + 1])))
	return d + noise.get_noise_2d(p.x * 3, p.y * 3) * 0.5


func height(p: Vector2) -> float:
	var h := noise.get_noise_2d(p.x, p.y) * 0.9
	h *= smoothstep(11.0, 17.0, p.distance_to(VILLAGE)) * smoothstep(9.0, 16.0, p.distance_to(Vector2(1, 6)))
	var q := (p - Vector2(-20, -17)) / Vector2(13.5, 11)
	var r := q.length() + noise.get_noise_2d(p.x * 1.6 + 50, p.y * 1.6) * 0.16
	var w := smoothstep(0.42, 0.16, absf(angle_difference(q.angle(), 0.28)))
	h += 5.6 * smoothstep(1.0 + w * 0.42, 0.86 - w * 0.08, r)
	h += 9.0 * smoothstep(-30.0, -62.0, p.y) * (0.75 + 0.5 * noise.get_noise_2d(p.x * 0.7, 9.0))
	h += 5.0 * smoothstep(30.0, 55.0, p.x)
	h = lerpf(h, -2.4, smoothstep(5.6, 3.0, absf(river(p))))
	return st.shape(h, p)


func on(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, height(p) + up, p.y)


func normal(p: Vector2, e := 0.35) -> Vector3:
	return Vector3(height(p - Vector2(e, 0)) - height(p + Vector2(e, 0)), 2 * e, height(p - Vector2(0, e)) - height(p + Vector2(0, e))).normalized()


func put_mesh(mesh: Mesh, shadow := true) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func many(mesh: Mesh, at: Array, customs: Array = [], tints: Array = [], shadow := true) -> void:
	if at.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = not customs.is_empty()
	mm.use_colors = not tints.is_empty()
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
		if customs:
			mm.set_instance_custom_data(i, customs[i])
		if tints:
			mm.set_instance_color(i, tints[i])
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _ground() -> void:
	var cell: float = st.cell
	var nx := int(130 / cell)
	var nz := int(96 / cell)
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var cols := PackedColorArray()
	for z in nz + 1:
		for x in nx + 1:
			var p := Vector2(-65 + x * cell, -64 + z * cell)
			if st.jitter > 0.0:
				p += Vector2(sin(x * 91.7 + z * 13.1), cos(x * 37.3 + z * 71.9)) * st.jitter * cell
			var q := on(p)
			pts.append(q)
			nrm.append(normal(p))
			if not st.faceted_ground:
				cols.append(st.ground(p, q.y, nrm[-1].y))
	var k := [PackedVector3Array(), PackedVector3Array(), PackedColorArray()]
	for z in nz:
		for x in nx:
			var a := z * (nx + 1) + x
			var b := a + 1
			var c := a + nx + 2
			var d := a + nx + 1
			for t: Array in ([[a, b, c], [a, c, d]] if (x + z) % 2 else [[a, b, d], [b, c, d]]):
				var g := (pts[t[2]] - pts[t[0]]).cross(pts[t[1]] - pts[t[0]]).normalized()
				var mid := (pts[t[0]] + pts[t[1]] + pts[t[2]]) / 3.0
				var fc: Color = st.ground(Vector2(mid.x, mid.z), mid.y, g.y) if st.faceted_ground else Color.WHITE
				for j: int in t:
					k[0].append(pts[j])
					k[1].append(g if st.faceted_ground else nrm[j])
					k[2].append(fc if st.faceted_ground else cols[j])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = k[0]
	arr[Mesh.ARRAY_NORMAL] = k[1]
	arr[Mesh.ARRAY_COLOR] = k[2]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, st.ground_material())
	put_mesh(mesh)


func _water() -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var pts := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	for z in range(-50, 32):
		for x in range(-65, 30):
			if absf(river(Vector2(x, z))) > 8.0:
				continue
			for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var p := Vector2(x, z) + q
				pts.append(Vector3(p.x, WATER, p.y))
				cols.append(Color(clampf((WATER - height(p)) / 1.65, 0, 1), 0, 0))
				uvs.append(Vector2(p.dot(Vector2(0.82, 0.57)), river(p)))
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	var nn := PackedVector3Array()
	nn.resize(pts.size())
	nn.fill(Vector3.UP)
	arr[Mesh.ARRAY_NORMAL] = nn
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, st.water_material())
	put_mesh(mesh, false)


func _village() -> void:
	var k := st.kit()
	var put := func(off: Vector2, yaw: float, f: Callable) -> void:
		k.xf = Transform3D(Basis(Vector3.UP, yaw), on(VILLAGE + off))
		f.call(k)
		k.xf = Transform3D()
	put.call(Vector2(-1.6, -4.4), 0.12, st.longhouse)
	put.call(Vector2(5.2, -1.8), -0.75, st.hut.bind(1.0))
	put.call(Vector2(4.4, 4.0), -0.5, st.hut.bind(0.82))
	put.call(Vector2(-6.4, -0.6), 0.6, st.tower)
	put.call(Vector2(0.4, 1.2), 0.3, st.well)
	put.call(Vector2(-0.2, 6.6), 0.0, st.hay)
	put.call(Vector2(1.4, 7.0), 0.0, st.hay)
	put.call(Vector2(-2.6, 1.4), 0.2, st.pole.bind(true))
	# Zaun mit offenem Tor zum Weg
	var gate := (ROAD[1] - VILLAGE).angle()
	var gap := 0.21
	var count := int((TAU - 2 * gap) * FENCE / st.post_gap)
	var ring := []
	for i in count + 1:
		ring.append(on(VILLAGE + Vector2.from_angle(gate + gap + (TAU - 2 * gap) * i / count) * FENCE))
	st.fence(k, ring)
	for s: float in [-1.0, 1.0]:
		k.xf = Transform3D(Basis(Vector3.UP, -gate + PI / 2.0), on(VILLAGE + Vector2.from_angle(gate + gap * s) * FENCE))
		st.gatepost(k)
		k.xf = Transform3D()
	put_mesh(k.build(st.material(false), st.outline(false)))
	print("STAT Dorf Dreiecke ", k.tris())


func _nature() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var kinds: Array[Mesh] = st.trees()
	var spots := []
	for i in kinds.size():
		spots.append([])
	var used: Array[Vector2] = []
	for i in 9000:
		var p := Vector2(rng.randf_range(-62, 62), rng.randf_range(-62, 20))
		var r1 := rng.randf()
		var r2 := rng.randf()
		var wood := p.y < -25 - 3 * sin(p.x * 0.2) or p.x > 27 + sin(p.y * 0.4) * 2 or p.distance_to(Vector2(29, 8)) < 5.0
		wood = wood or p.distance_to(Vector2(-22, -20)) < 8.0 or (river(p) > 7.5 and r1 < 0.3)
		if not wood or p.distance_to(VILLAGE) < FENCE + 3.0 or road(p) < 4.0 or absf(river(p)) < 7.0 or p.distance_to(TREE) < 6.0 or p.distance_to(RUIN) < 5.0 or p.distance_to(CAMP) < 7.0 or normal(p, 1.0).y < 0.8:
			continue
		if used.any(func(u: Vector2) -> bool: return u.distance_squared_to(p) < st.tree_gap * st.tree_gap):
			continue
		used.append(p)
		var s := 0.8 + 0.45 * r2
		var kind := int(clampf(noise.get_noise_2d(p.x * 1.5, p.y * 1.5 + 90) * 1.6 + 0.5 + (r1 - 0.5) * 0.7, 0, 0.999) * kinds.size())
		var yaw := r1 * TAU if st.tree_spin else (r1 - 0.5) * 0.9
		spots[kind].append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(s, s * (0.9 + 0.2 * r1), s)), on(p, -0.08)))
	print("STAT Baeume ", used.size(), " Dreiecke je Baum ", kinds.map(func(m: Mesh) -> int: return m.surface_get_array_len(0) / 3))
	for i in kinds.size():
		many(kinds[i], spots[i], [], spots[i].map(func(t: Transform3D) -> Color:
			var g := 0.86 + 0.2 * fposmod(sin(t.origin.x * 7.7) * 91.3, 1.0)
			return Color(g * (0.94 + 0.12 * fposmod(t.origin.z * 3.3, 1.0)), g, g)))
	st.scatter(rng)
	_wonders(rng)


## Leuchtbaum, Schwebefelsen, Kristalle, Ruine, Pilze und das feindliche Lager
func _wonders(rng: RandomNumberGenerator) -> void:
	var k := st.kit()
	var put := func(p: Vector2, up: float, yaw: float, s: float, f: Callable) -> void:
		k.xf = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), on(p, up))
		f.call(k)
		k.xf = Transform3D()
	put.call(TREE, 0.0, 0.0, 0.84, st.great_tree)
	put.call(RUIN, 0.0, 0.25, 1.0, st.ruin)
	put.call(CAMP + Vector2(-1.2, -1.6), 0.0, -0.5, 1.0, st.totem)
	put.call(CAMP + Vector2(1.6, 1.6), 0.0, -0.6, 1.05, st.tent)
	put.call(CAMP + Vector2(-2.3, 2.6), 0.0, 0.0, 1.0, st.brazier)
	put.call(Vector2(-21.5, 3.6), 5.6, 0.4, 0.9, st.isle)
	put.call(Vector2(-17.6, 6.4), 4.4, 1.4, 0.5, st.isle)
	put.call(Vector2(1.0, -25.0), 6.0, 0.4, 1.25, st.isle)
	put.call(Vector2(5.2, -23.0), 5.2, 2.0, 0.6, st.isle)
	put.call(Vector2(27.0, -15.0), 6.5, 1.0, 1.1, st.isle)
	put_mesh(k.build(st.material(false), st.outline(false)))
	print("STAT Wunder Dreiecke ", k.tris())
	for e: Array in [[st.crystals, 26, 0.75, 1.25], [st.mushrooms, 24, 0.8, 1.35], [st.fern, 46, 0.7, 1.1]]:
		var at := []
		var tries := 0
		while at.size() < e[1] and tries < 3000:
			tries += 1
			var p := Vector2(rng.randf_range(-28, 28), rng.randf_range(-24, 17))
			if road(p) < 3.0 or absf(river(p)) < 5.3 or p.distance_to(VILLAGE) < FENCE + 1.4 or normal(p, 0.8).y < 0.9 or p.distance_to(CAMP + Vector2(1, 1)) < 6.6 or p.distance_to(TREE) < 3.2 or p.distance_to(RUIN) < 3.2:
				continue
			if Rect2(-14, -4.5, 27, 16.5).has_point(p):
				continue
			if absf(p.x - 2) < 9.0 and p.y > 6.0:
				continue
			var s := rng.randf_range(e[2], e[3])
			at.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), on(p, -0.03)))
		var m := st.kit()
		e[0].call(m)
		if e[0] == Callable(st, "crystals"):
			_crystal_at = at.map(func(t: Transform3D) -> Vector3: return t.origin)
		many(m.build(st.material(false), st.outline(false)), at)
	# Schwebende Funken
	var spark := st.kit()
	spark.ball(Vector3.ZERO, Vector3.ONE * 0.075, st.glow(st.P.lamp), 5, 3)
	var dots := []
	for i in 90:
		var c: Vector2 = [TREE, RUIN, Vector2(-22, 6)][i % 3]
		var p := c + Vector2(rng.randfn(), rng.randfn()) * 3.6
		dots.append(Transform3D(Basis(), Vector3(p.x, maxf(height(p), WATER) + rng.randf_range(0.8, 5.0), p.y)))
	many(spark.build(st.material(false)), dots, [], [], false)


## Lichtquellen der Szene fuer Stile mit Witterung
func _lamps() -> void:
	var warm := Color("ffb85a")
	var cold := Color("58d8f0")
	st.call("add_lamp", on(TREE, 4.0), 9.0, Color("ffc070"))
	st.call("add_lamp", on(RUIN + Vector2(0, 1.4), 2.0), 5.5, cold)
	st.call("add_lamp", on(VILLAGE + Vector2(-1.4, 0.2), 2.0), 6.5, warm)
	st.call("add_lamp", on(VILLAGE + Vector2(4.0, 1.4), 1.6), 5.0, warm)
	st.call("add_lamp", on(VILLAGE + Vector2(-6.0, 1.6), 3.2), 5.5, warm)
	st.call("add_lamp", on(VILLAGE + (ROAD[1] - VILLAGE).normalized() * (FENCE + 0.6), 2.4), 6.5, warm)
	st.call("add_lamp", on(CAMP + Vector2(-2.3, 2.6), 1.8), 7.0, Color("ff7038"))
	var near := _crystal_at.duplicate()
	near.sort_custom(func(p: Vector3, q: Vector3) -> bool: return p.distance_to(Vector3(0, 0, 3)) < q.distance_to(Vector3(0, 0, 3)))
	for p: Vector3 in near.slice(0, 9):
		st.call("add_lamp", p + Vector3(0, 0.8, 0), 4.5, cold)


func _troops() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var good := Vector2(0.62, 0.65)
	var evil := Vector2(-0.62, 0.68)
	var plan := [
		["human", Vector2(-3.2, 5.4), good, 5, 3, 1.2, 0.05],
		["dwarf", Vector2(-8.9, 4.4), good, 4, 2, 1.25, 0.07],
		["elf", Vector2(-9.6, -1.0), good, 7, 2, 1.2, 0.1],
		["commander", Vector2(-0.4, 9.2), Vector2(0.3, 0.9), 1, 1, 1.0, 0.0],
		["goblin", Vector2(5.0, 8.0), evil, 6, 3, 0.98, 0.2],
		["darkelf", Vector2(9.0, 4.2), evil, 4, 2, 1.35, 0.08],
		["ogre", Vector2(6.0, 1.6), evil, 1, 1, 1.0, 0.0],
	]
	if st.has_method("plan"):
		plan = st.call("plan")
	for u: Array in plan:
		var k := st.kit()
		st.soldier(k, u[0])
		print("STAT Soldat ", u[0], " Dreiecke ", k.tris())
		var mesh := k.build(st.material(true), st.outline(true), st.man_size * st.size_of(u[0]))
		var f: Vector2 = u[2].normalized()
		var side := Vector2(f.y, -f.x)
		var at := []
		var cus := []
		var tints := []
		for row: int in u[4]:
			for col: int in u[3]:
				var p: Vector2 = u[1] + side * (col - (u[3] - 1) / 2.0) * u[5] - f * row * u[5] * 1.12
				p += Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * u[6]
				var yaw: float = atan2(f.x, f.y) + rng.randf_range(-1, 1) * (0.06 + u[6])
				var s := rng.randf_range(0.96, 1.04)
				at.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), on(p)))
				cus.append(Color(rng.randf() * 6.0, 0, 0, 0))
				var g := rng.randf_range(0.88, 1.06)
				tints.append(Color(g, g * rng.randf_range(0.97, 1.0), g * rng.randf_range(0.94, 1.0)))
		many(mesh, at, cus, tints)
	for b: Array in [[Vector2(-0.4, 3.4), true, 0.6], [Vector2(10.0, 7.6), false, -0.5]]:
		var k := st.kit()
		k.xf = Transform3D(Basis(Vector3.UP, b[2]), on(b[0]))
		st.pole(k, b[1])
		put_mesh(k.build(st.material(false), st.outline(false)))
