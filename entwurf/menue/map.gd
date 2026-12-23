extends Node3D
## Feldzugskarte als kleine 3D-Insel
var noise := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
const SPOTS: Array[Vector2] = [Vector2(0.09, 0.80), Vector2(0.23, 0.62), Vector2(0.17, 0.30), Vector2(0.36, 0.22), Vector2(0.45, 0.50), Vector2(0.43, 0.84), Vector2(0.62, 0.80), Vector2(0.70, 0.50), Vector2(0.86, 0.27)]
func w(s: Vector2) -> Vector2: return Vector2((s.x - 0.5) * 116.0, (s.y - 0.5) * 62.0)
func h(x: float, z: float) -> float:
	var edge := maxf(absf(x) / 67.0, absf(z) / 39.0) + noise.get_noise_2d(x, z) * 0.16
	var y := lerpf(1.2 + noise.get_noise_2d(x * 1.4 + 50.0, z * 1.4) * 1.6, -3.0, smoothstep(0.86, 1.0, edge))
	var r := absf(x - (-26.0 + 5.0 * sin(z * 0.13)))
	y = lerpf(-1.6, y, smoothstep(1.1, 2.6, r))
	var near := INF
	for s in SPOTS: near = minf(near, w(s).distance_to(Vector2(x, z)))
	return lerpf(1.2, y, smoothstep(3.0, 6.0, near))
func zone(x: float, z: float) -> int:
	var q := x + noise.get_noise_2d(x * 2.0, z * 2.0 + 30.0) * 9.0
	var u := z + noise.get_noise_2d(x * 2.0 + 90.0, z * 2.0) * 7.0
	if q > 33.0: return 4 # dunkles Land
	if q > 5.0: return 3 # Herbst
	if u < -8.0 and q > -31.0: return 2 # Schnee
	if u > 13.0 and q > -18.0: return 1 # Moor
	return 0
func _ready() -> void:
	noise.seed = 4; noise.frequency = 0.035; rng.seed = 3
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true; paint.vertex_color_is_srgb = true; paint.roughness = 1.0; paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var glow := paint.duplicate() as StandardMaterial3D
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var kit := MeshKit.new()
	var fire := MeshKit.new()
	var ground: Array = [[Color("6fae52"), Color("86bd58")], [Color("5b8a68"), Color("6b9a62")], [Color("e6eefb"), Color("d2dff4")], [Color("b89a4a"), Color("a3a04c")], [Color("4b3a66"), Color("574372")]]
	var st := 1.0
	for iz in range(-46, 46):
		for ix in range(-78, 78):
			var p: Array = []
			for d: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				p.append(Vector3((ix + d.x) * st, h((ix + d.x) * st, (iz + d.y) * st), (iz + d.y) * st))
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				var g: Array = ground[zone(ix, iz)]
				var y: float = (p[t[0]].y + p[t[1]].y + p[t[2]].y) / 3.0
				var c: Color = g[0].lerp(g[1], clampf(noise.get_noise_2d(ix * 5.0, iz * 5.0) + 0.5, 0, 1))
				if y < 0.35: c = Color("e6cf94") if ix < 30 else Color("6a5878")
				kit.tri(p[t[0]], p[t[1]], p[t[2]], c)
	var sea := PlaneMesh.new()
	sea.size = Vector2(400, 300)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color("235f9c"); sm.roughness = 1.0
	sea.material = sm
	var sn := MeshInstance3D.new()
	sn.mesh = sea; sn.position.y = -0.3
	add_child(sn)
	var way := func(x: float, z: float) -> float:
		var best := INF
		for i in SPOTS.size() - 1: best = minf(best, Geometry2D.get_closest_point_to_segment(Vector2(x, z), w(SPOTS[i]), w(SPOTS[i + 1])).distance_to(Vector2(x, z)))
		return best
	for i in 1500:
		var x := rng.randf_range(-64, 64)
		var z := rng.randf_range(-37, 37)
		var free := INF
		for s in SPOTS: free = minf(free, w(s).distance_to(Vector2(x, z)))
		if h(x, z) < 0.6 or free < 5.5 or way.call(x, z) < 1.8: continue
		var o := zone(x, z)
		var n := noise.get_noise_2d(x * 3.0 + 200.0, z * 3.0)
		var p := Vector3(x, h(x, z), z)
		if n > 0.34 or (o == 4 and n > 0.24):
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
	var lit := 2
	for i in SPOTS.size() - 1:
		var a := w(SPOTS[i]); var b := w(SPOTS[i + 1])
		var n := int(a.distance_to(b) / 1.9)
		for k in range(2, n - 1):
			var q := a.lerp(b, float(k) / n) + (b - a).normalized().orthogonal() * sin(PI * k / n) * (2.6 if i % 2 else -2.6)
			(fire if i < lit else kit).cone(Vector3(q.x, maxf(h(q.x, q.y), -0.2) + 0.22, q.y), 0.55, 0.45, 0.3, 6, Color("ffd45c") if i < lit else Color("f4ead0"))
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
			fire.cone(b + Vector3(0, 7.0, 0), 1.2, 0.0, 3.4, 7, Color("ff8a2a"))
			fire.cone(b + Vector3(0.1, 6.6, 0.5), 0.75, 0.0, 2.2, 7, Color("ffe88a"))
		if i == lit:
			var c := MeshInstance3D.new()
			c.mesh = KGame.build("captain", paint)
			c.position = b + Vector3(3.2, 0, 1.6); c.scale = Vector3.ONE * 1.7; c.rotation_degrees.y = 20
			add_child(c)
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
	sun.directional_shadow_max_distance = 260.0
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 24; cam.far = 500
	add_child(cam)
	cam.position = Vector3(25.5, 139, 113.5)
	cam.rotation_degrees = Vector3(-51, 0, 0)
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var em := ShaderMaterial.new()
	em.shader = load("res://map_edge.gdshader"); em.render_priority = -100
	quad.material = em
	var en := MeshInstance3D.new()
	en.mesh = quad; en.position.z = -2.0; en.extra_cull_margin = 2000.0
	cam.add_child(en)
	for i in 5: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	var out: Array = []
	for s in SPOTS:
		var q := w(s); var u := cam.unproject_position(Vector3(q.x, h(q.x, q.y), q.y)) / get_viewport().get_visible_rect().size
		out.append([u.x, u.y])
	FileAccess.open(OS.get_cmdline_user_args()[0] + ".json", FileAccess.WRITE).store_string(JSON.stringify(out))
	get_tree().quit()
