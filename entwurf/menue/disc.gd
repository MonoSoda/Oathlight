extends Node3D
## Feldzugskarte als kleine 3D-Insel
var noise := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
const FLAT: Array[Vector2] = [Vector2(0.09, 0.80), Vector2(0.23, 0.62), Vector2(0.17, 0.30), Vector2(0.36, 0.22), Vector2(0.45, 0.50), Vector2(0.43, 0.84), Vector2(0.62, 0.80), Vector2(0.70, 0.50), Vector2(0.86, 0.27)]
var SPOTS: Array[Vector2] = [] # Weltpunkte
var MODE := "d"
var K := 1 # 1 All, 2 nah, 3 weites Land
const ZONES := [0, 0, 1, 2, 2, 3, 3, 3, 4]
var fires: Array[Node3D] = []
func w(s: Vector2) -> Vector2: return s
func near_spot(x: float, z: float) -> int:
	var best := 0
	for i in 9:
		if SPOTS[i].distance_to(Vector2(x, z)) < SPOTS[best].distance_to(Vector2(x, z)): best = i
	return best
func lay() -> void:
	for i in 9:
		match MODE:
			"a": SPOTS.append(Vector2((FLAT[i].x - 0.5) * 116.0, (FLAT[i].y - 0.5) * 62.0))
			"b": SPOTS.append(Vector2([-10, 9, -8, 11, -9, 8, -10, 7, 0][i], 62 - i * 16.0))
			"c": SPOTS.append([Vector2(-11, 7), Vector2(1, -8), Vector2(12, 6), Vector2(61, 5), Vector2(80, -5), Vector2(131, 5), Vector2(149, -5), Vector2(209, 0), Vector2(280, -2)][i])
			"d": SPOTS.append(Vector2.from_angle(PI / 2 - i * 1.02) * [37, 36, 34.5, 32, 29, 25, 20.5, 14, 0][i])

func h(x: float, z: float) -> float:
	var n := noise.get_noise_2d(x, z) * 0.16
	var edge := 0.0
	match MODE:
		"a": edge = maxf(absf(x) / 67.0, absf(z) / 39.0) + n
		"b": edge = maxf(absf(x) / 33.0, absf(z + 2.0) / 84.0) + n * 1.6
		"c": edge = Vector2(fposmod(x + 35.0, 70.0) - 35.0, z * 1.25).length() / 26.0 + n * 1.3
		"d": edge = Vector2(x, z).length() / 47.0 + n * 0.8
	var y := lerpf(1.2 + noise.get_noise_2d(x * 1.4 + 50.0, z * 1.4) * 1.6, -3.0, smoothstep(0.86, 1.0, edge))
	if K == 3:
		y = maxf(y, lerpf(-3.0, 1.4 + noise.get_noise_2d(x * 1.4, z * 1.4) * 1.8, smoothstep(53.0, 60.0, Vector2(x, z).length() + n * 60.0)))
	if MODE == "d": y += 13.0 * smoothstep(33.0, 4.0, Vector2(x, z).length())
	if MODE in ["a", "b"]:
		var r := absf(x - (-26.0 + 5.0 * sin(z * 0.13))) if MODE == "a" else absf(z - (22.0 + 4.0 * sin(x * 0.13)))
		y = lerpf(-1.6, y, smoothstep(1.1, 2.6, r))
	var k := near_spot(x, z)
	var base: float = 1.2 + (13.0 * smoothstep(33.0, 4.0, SPOTS[k].length()) if MODE == "d" else 0.0)
	return lerpf(base, y, smoothstep(3.0, 6.0, SPOTS[k].distance_to(Vector2(x, z))))
func zone(x: float, z: float) -> int:
	if MODE == "c": return clampi(int(floor((x + 35.0) / 70.0)), 0, 4)
	if MODE == "b": return ZONES[near_spot(noise.get_noise_2d(x * 2.0, z * 2.0) * 4.0, z + noise.get_noise_2d(x * 2.0 + 90.0, z * 2.0) * 9.0)]
	if MODE == "d": return ZONES[near_spot(x + noise.get_noise_2d(x * 2.0, z * 2.0 + 30.0) * 8.0, z + noise.get_noise_2d(x * 2.0 + 90.0, z * 2.0) * 8.0)]
	var q := x + noise.get_noise_2d(x * 2.0, z * 2.0 + 30.0) * 9.0
	var u := z + noise.get_noise_2d(x * 2.0 + 90.0, z * 2.0) * 7.0
	if q > 33.0: return 4
	if q > 5.0: return 3
	if u < -8.0 and q > -31.0: return 2
	if u > 13.0 and q > -18.0: return 1
	return 0
func _ready() -> void:
	K = int(OS.get_cmdline_user_args()[1])
	lay()
	var span: Rect2 = {"a": Rect2(-78, -46, 156, 92), "b": Rect2(-38, -90, 76, 174), "c": Rect2(-32, -27, 344, 54), "d": Rect2(-52, -52, 104, 104) if K < 3 else Rect2(-125, -125, 250, 250)}[MODE]
	noise.seed = 4; noise.frequency = 0.035; rng.seed = 3
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true; paint.vertex_color_is_srgb = true; paint.roughness = 1.0; paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var glow := paint.duplicate() as StandardMaterial3D
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var kit := MeshKit.new()
	var fire := MeshKit.new()
	var ground: Array = [[Color("6fae52"), Color("86bd58")], [Color("5b8a68"), Color("6b9a62")], [Color("e6eefb"), Color("d2dff4")], [Color("b89a4a"), Color("a3a04c")], [Color("4b3a66"), Color("574372")]]
	var st := 1.0
	for iz in range(int(span.position.y), int(span.end.y)):
		for ix in range(int(span.position.x), int(span.end.x)):
			var p: Array = []
			for d: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				p.append(Vector3((ix + d.x) * st, h((ix + d.x) * st, (iz + d.y) * st), (iz + d.y) * st))
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				var g: Array = ground[zone(ix, iz)]
				if K < 3 and Vector2(ix, iz).length() > 48.5: continue
				var y: float = (p[t[0]].y + p[t[1]].y + p[t[2]].y) / 3.0
				var c: Color = g[0].lerp(g[1], clampf(noise.get_noise_2d(ix * 5.0, iz * 5.0) + 0.5, 0, 1))
				if y < 0.35: c = Color("e6cf94") if zone(ix, iz) != 4 else Color("6a5878")
				kit.tri(p[t[0]], p[t[1]], p[t[2]], c)
	if K == 3:
		var sea := PlaneMesh.new()
		sea.size = Vector2(1400, 900)
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color("235f9c"); sm.roughness = 1.0
		sea.material = sm
		var sn := MeshInstance3D.new()
		sn.mesh = sea; sn.position.y = -0.3
		add_child(sn)
	else:
		# Schwebende Scheibe: Wasser, Fels darunter, Wasserfaelle, kleine Inseln
		kit.cone(Vector3(0, -0.8, 0), 51, 51.5, 1.0, 56, Color("2f7fc4"))
		kit.cone(Vector3(0, -6.3, 0), 40, 51, 10.0, 30, Color("6a5a86"))
		kit.cone(Vector3(0, -17.0, 0), 20, 40, 12.0, 22, Color("54467a"))
		kit.cone(Vector3(0, -31.0, 0), 0.5, 20, 17.0, 14, Color("40346a"))
		for i in 34:
			var a := i * TAU / 34.0 + rng.randf_range(-0.07, 0.07)
			var d := rng.randf_range(34, 48)
			kit.cone(Vector3(cos(a) * d, -9.0 - (48 - d) * 0.6, sin(a) * d), 0.0, rng.randf_range(3.0, 6.0), rng.randf_range(8, 18), 6, Color("7a6a9c").lerp(Color("4a3c72"), rng.randf()))
		for i in 11:
			var a := i * TAU / 11.0 + 0.3
			var b2 := Basis(Vector3.UP, -a)
			for k in 3:
				var tall := rng.randf_range(8, 17)
				var c3 := b2 * Vector3(51.4, -tall / 2.0, (k - 1) * 1.5)
				fire.cone(c3, 0.25, 0.8, tall, 5, [Color("a8e4ff"), Color("d8f6ff"), Color("7cc8f4")][k])
		for i in 9:
			var a := i * TAU / 9.0 + 0.5
			var d := rng.randf_range(62, 76)
			var o3 := Vector3(cos(a) * d, rng.randf_range(-12, 7), sin(a) * d)
			var big := rng.randf_range(2.6, 5.0)
			kit.cone(o3 + Vector3(0, -big * 0.9, 0), 0.2, big, big * 1.8, 8, Color("6a5a8c"))
			kit.cone(o3 + Vector3(0, 0.2, 0), big * 1.02, big * 0.95, 0.7, 8, [Color("7cc257"), Color("e6eefb"), Color("d8a448")][i % 3])
			for k in 4:
				var q3 := o3 + Vector3(rng.randf_range(-0.5, 0.5) * big, 1.7, rng.randf_range(-0.5, 0.5) * big)
				kit.cone(q3, 0.9, 0.0, 2.6, 6, [Color("2f8a5c"), Color("7fb8b4"), Color("e08a34")][i % 3])
			if i % 2 == 0: fire.cone(o3 + Vector3(0, 3.4, 0), 0.5, 0.0, 3.2, 5, Color("c99cff"))
	var way := func(x: float, z: float) -> float:
		var best := INF
		for i in SPOTS.size() - 1: best = minf(best, Geometry2D.get_closest_point_to_segment(Vector2(x, z), w(SPOTS[i]), w(SPOTS[i + 1])).distance_to(Vector2(x, z)))
		return best
	for i in int(span.get_area() * (0.13 if K < 3 else 0.09)):
		var x := rng.randf_range(span.position.x, span.end.x)
		var z := rng.randf_range(span.position.y, span.end.y)
		var free := INF
		for s in SPOTS: free = minf(free, w(s).distance_to(Vector2(x, z)))
		if (K < 3 and Vector2(x, z).length() > 47.0) or h(x, z) < 0.6 or free < 5.5 or way.call(x, z) < 1.8: continue
		var o := zone(x, z)
		var n := noise.get_noise_2d(x * 3.0 + 200.0, z * 3.0)
		var p := Vector3(x, h(x, z), z)
		if (n > 0.34 or (o == 4 and n > 0.24)) and free > 9.0:
			var tall := rng.randf_range(3.5, 7.0)
			var rc: Color = [Color("8d94a8"), Color("7c8a84"), Color("9aa6c6"), Color("9a7f6a"), Color("3c2c56")][o]
			kit.cone(p + Vector3(0, tall / 2 - 0.3, 0), tall * 0.55, 0.0, tall, 6, rc)
			if o != 4: kit.cone(p + Vector3(0, tall * 0.84 - 0.3, 0), tall * 0.19, 0.0, tall * 0.36, 6, Color("f4f8ff"))
		elif n < 0.12:
			var s := rng.randf_range(0.8, 1.25)
			var lc: Color = [Color("2f8a5c"), Color("3a6f5a"), Color("5c9a96"), [Color("e08a34"), Color("d2602c"), Color("e6b53c")][i % 3], Color("6a3f86")][o]
			kit.cone(p + Vector3(0, 0.4, 0), 0.2, 0.2, 0.8, 4, Color("5a4030"))
			kit.cone(p + Vector3(0, 1.5 * s, 0), 0.95 * s, 0.0, 2.2 * s, 6, lc)
			if o == 2: kit.cone(p + Vector3(0, 1.95 * s, 0), 0.6 * s, 0.0, 1.3 * s, 6, Color("f0f6ff"))
	var lit := 3
	for i in SPOTS.size() - 1:
		var a := w(SPOTS[i]); var b := w(SPOTS[i + 1])
		var n := int(a.distance_to(b) / 1.9)
		if MODE == "c" and zone(a.x, a.y) != zone(b.x, b.y): n = 0
		for k in range(2, n - 1):
			var q := a.lerp(b, float(k) / n) + (b - a).normalized().orthogonal() * sin(PI * k / n) * (2.6 if i % 2 else -2.6)
			(fire if i < lit - 1 else kit).cone(Vector3(q.x, maxf(h(q.x, q.y), -0.2) + 0.22, q.y), 0.55, 0.45, 0.3, 6, Color("ffd45c") if i < lit - 1 else Color("f4ead0"))
	for i in SPOTS.size():
		var q := w(SPOTS[i]); var b := Vector3(q.x, h(q.x, q.y), q.y)
		if i == 8:
			for t: Array in [[0, 8, 1.7], [-3, 5.4, 1.2], [3, 5.8, 1.2]]:
				kit.cone(b + Vector3(t[0], t[1] / 2.0, 0), t[2], t[2] * 0.7, t[1], 6, Color("2c1d46"))
				kit.cone(b + Vector3(t[0], t[1] + 1.3, 0), t[2] * 1.05, 0.0, 2.8, 6, Color("c0408a"))
				fire.box(b + Vector3(t[0], t[1] * 0.7, t[2] * 0.85), Vector3(0.5, 1.1, 0.3), Color("f07bff"))
			continue
		var stone := Color("f0e2c0") if i <= lit else Color("8f8ca6")
		kit.cone(b + Vector3(0, 0.3, 0), 2.3, 2.1, 0.7, 10, stone.darkened(0.25))
		kit.cone(b + Vector3(0, 2.7, 0), 1.35, 1.0, 4.6, 8, stone)
		kit.cone(b + Vector3(0, 5.2, 0), 1.05, 1.5, 0.7, 8, stone.darkened(0.15))
		if i < lit:
			var one := MeshKit.new()
			one.cone(b + Vector3(0, 7.0, 0), 1.2, 0.0, 3.4, 7, Color("ff8a2a"))
			one.cone(b + Vector3(0.1, 6.6, 0.5), 0.75, 0.0, 2.2, 7, Color("ffe88a"))
			var fnode := MeshInstance3D.new()
			fnode.mesh = one.build(glow)
			add_child(fnode)
			fires.append(fnode)
	for m: Array in [[kit, paint], [fire, glow]]:
		var node := MeshInstance3D.new()
		node.mesh = m[0].build(m[1])
		add_child(node)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("aab4e8"); env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, -38, 0); sun.light_color = Color("ffe6bf"); sun.light_energy = 0.9; sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 300.0 if MODE in ["b", "d"] else 200.0
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 26; cam.far = 700
	add_child(cam)
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var em := ShaderMaterial.new()
	em.shader = load("res://map_edge.gdshader"); em.render_priority = -100
	quad.material = em
	var en := MeshInstance3D.new()
	en.mesh = quad; en.position.z = -2.0; en.extra_cull_margin = 2000.0
	cam.add_child(en)
	env.background_color = Color("8fc4ea")
	var sky := ShaderMaterial.new()
	sky.shader = load("res://galaxy.gdshader")
	if K < 3:
		var sk := Sky.new()
		sk.sky_material = sky
		env.background_mode = Environment.BG_SKY
		env.sky = sk
	env.fog_enabled = K == 3
	env.fog_light_color = Color("b8a8dc")
	env.fog_density = 0.0012
	var hero := MeshInstance3D.new()
	hero.mesh = KGame.build("captain", paint)
	hero.scale = Vector3.ONE * 1.8
	add_child(hero)
	var seq: Array = [2, 3, 5] if MODE == "c" else [2, 3, 4]
	var out: Array = []
	const FPS := 15
	for f in 8 * FPS:
		var t := float(f) / FPS
		var u := smoothstep(1.4, 3.6, t)
		var v := smoothstep(5.0, 6.8, t)
		var a := SPOTS[seq[0]].lerp(SPOTS[seq[1]], u)
		var at := a.lerp(SPOTS[seq[2]], v)
		fires[2].visible = t > 0.7
		for k in 3: fires[k].scale = Vector3.ONE
		var hp := a + Vector2(3.4, 2.0) if MODE != "c" else (SPOTS[2] + Vector2(3.4, 2.0) if u < 0.5 else SPOTS[3] + Vector2(3.4, 2.0))
		hero.position = Vector3(hp.x, maxf(h(hp.x, hp.y), 0.0) + absf(sin(t * 11.0)) * 0.5 * float(u > 0.0 and u < 1.0), hp.y)
		hero.rotation.y = 0.4 if u in [0.0, 1.0] else atan2(SPOTS[seq[1]].x - SPOTS[seq[0]].x, SPOTS[seq[1]].y - SPOTS[seq[0]].y)
		var hop := sin(PI * u) + sin(PI * v)
		cam.h_offset = 0.0
		match MODE:
			"a":
				cam.position = Vector3(at.x + 7.0, 37.0 + hop * 14.0, at.y + 37.5 + hop * 12.0)
				cam.rotation_degrees = Vector3(-41, 0, 0)
			"b":
				cam.position = Vector3(10.0, 47, at.y + 62.0)
				cam.rotation_degrees = Vector3(-29, 0, 0)
			"c":
				var isle := lerpf(lerpf(0.0, 70.0, u), 140.0, v)
				cam.position = Vector3(isle + 9.0, 54, 63)
				cam.rotation_degrees = Vector3(-41, 0, 0)
			"d":
				var turn := lerpf(lerpf(2.0, 3.0, u), 4.0, v) * 1.02
				var place := Basis(Vector3.UP, turn)
				cam.basis = place * Basis.from_euler(Vector3(deg_to_rad([0, -30.3, -32.3, -36][K]), 0, 0))
				sun.rotation.y = deg_to_rad(-38) + turn
				cam.position = place * [Vector3.ZERO, Vector3(0, 62.5, 117), Vector3(5, 59.5, 97), Vector3(8, 74, 97)][K]
				sky.set_shader_parameter("turn", turn)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%04d.png" % [OS.get_cmdline_user_args()[0], f])
		var row: Array = []
		for s in SPOTS:
			var p := Vector3(s.x, h(s.x, s.y), s.y)
			var p2 := cam.unproject_position(p)
			row.append([p2.x, p2.y] if not cam.is_position_behind(p) else [-99, -99])
		out.append(row)
	FileAccess.open(OS.get_cmdline_user_args()[0] + "/n.json", FileAccess.WRITE).store_string(JSON.stringify(out))
	get_tree().quit()
