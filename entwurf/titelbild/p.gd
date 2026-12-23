extends Node3D
var noise := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
func river(z: float) -> float:
	return 6.0 + 16.0 * sin(z * 0.035 + 0.6) * smoothstep(-20.0, -60.0, z)
func h(x: float, z: float) -> float:
	var far := smoothstep(-14.0, -46.0, z)
	var y := lerpf(0.0, -17.0, far) + noise.get_noise_2d(x, z) * lerpf(0.8, 9.0, far)
	# Huegel im Vordergrund faellt links ab
	y -= smoothstep(0.0, 34.0, -x) * 7.0 * (1.0 - far)
	# Berge am Rand
	y += smoothstep(48.0, 130.0, absf(x - 6.0)) * 30.0 * far * (0.75 + absf(noise.get_noise_2d(x * 2.0 + 90.0, z * 2.0)) * 1.1)
	y += smoothstep(-190.0, -260.0, z) * 22.0 * (0.4 + absf(noise.get_noise_2d(x * 1.6, z)) * 2.4)
	var w := absf(x - river(z))
	return lerpf(y, -21.0, far * smoothstep(12.0, 4.0, w) * smoothstep(-215.0, -190.0, z))
func _ready() -> void:
	noise.seed = 9
	noise.frequency = 0.022
	rng.seed = 5
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 1.0
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	glow.vertex_color_is_srgb = true
	glow.disable_fog = true
	var kit := MeshKit.new()
	var fire := MeshKit.new()
	var st := 3.2
	for iz in range(-92, 5):
		for ix in range(-62, 63):
			var a := Vector3(ix * st, h(ix * st, iz * st), iz * st)
			var b := Vector3((ix + 1) * st, h((ix + 1) * st, iz * st), iz * st)
			var c := Vector3((ix + 1) * st, h((ix + 1) * st, (iz + 1) * st), (iz + 1) * st)
			var d := Vector3(ix * st, h(ix * st, (iz + 1) * st), (iz + 1) * st)
			for t: Array in [[a, b, c], [a, c, d]]:
				var n: Vector3 = (t[2] - t[0]).cross(t[1] - t[0]).normalized()
				var y: float = (t[0].y + t[1].y + t[2].y) / 3.0
				var g := Color("5fa352").lerp(Color("88b84e"), rng.randf())
				if absf(n.y) < 0.72:
					g = Color("6d6590").lerp(Color("554c78"), rng.randf())
				if y > 14.0:
					g = Color("e9e2f2")
				if t[0].z < -150.0:
					g = g.lerp(Color("4a3560"), smoothstep(-150.0, -215.0, t[0].z) * 0.85)
				kit.tri(t[0], t[1], t[2], g)
	# Fluss
	for iz in range(-66, -8):
		var z := iz * 3.2
		for s in 1:
			var a := Vector3(river(z) - 6, -18.6, z)
			var b := Vector3(river(z) + 6, -18.6, z)
			var c := Vector3(river(z + 3.2) + 6, -18.6, z + 3.2)
			var d := Vector3(river(z + 3.2) - 6, -18.6, z + 3.2)
			fire.tri(a, b, c, Color("f0a07c").lerp(Color("7f8fd0"), smoothstep(-160.0, -30.0, z)))
			fire.tri(a, c, d, Color("e8987c").lerp(Color("6f86cc"), smoothstep(-160.0, -30.0, z)))
	# Baeume
	for i in 1500:
		var x := rng.randf_range(-110, 120)
		var z := rng.randf_range(-190, -34)
		if absf(x - river(z)) < 15.0 or noise.get_noise_2d(x * 1.7 + 40.0, z * 1.7) < 0.06 or h(x, z) > 9.0:
			continue
		var s := rng.randf_range(0.8, 1.5)
		var p := Vector3(x, h(x, z), z)
		var col: Color = [Color("2f7d66"), Color("3d9468"), Color("2a6a63"), Color("c9813c"), Color("a968c0")][[0, 1, 2, 0, 1, 2, 0, 1, 3, 4][rng.randi() % 10]]
		col = col.lerp(Color("44305c"), smoothstep(-120.0, -200.0, z))
		kit.cone(p + Vector3(0, 1.0 * s, 0), 0.3, 0.3, 2.0 * s, 5, Color("54392c"))
		kit.cone(p + Vector3(0, 3.0 * s, 0), 1.9 * s, 0.0, 3.6 * s, 6, col)
		kit.cone(p + Vector3(0, 4.8 * s, 0), 1.35 * s, 0.0, 2.8 * s, 6, col.lightened(0.07))
	# Kette der Wachtuerme
	var spots := [Vector2(-22, -62), Vector2(30, -84), Vector2(-14, -112), Vector2(28, -140), Vector2(0, -168)]
	for i in spots.size():
		var q: Vector2 = spots[i]
		var g := h(q.x, q.y)
		var b := Vector3(q.x, g, q.y)
		var stone := Color("d6c8a8").lerp(Color("6b5a80"), i / 6.0)
		kit.cone(b + Vector3(0, 6, 0), 3.0, 2.1, 14.0, 8, stone)
		kit.cone(b + Vector3(0, 13.6, 0), 3.2, 3.2, 1.4, 8, stone.darkened(0.2))
		for k in 6:
			var e := Vector2.from_angle(k * TAU / 6.0) * 2.8
			kit.box(b + Vector3(e.x, 14.9, e.y), Vector3(1.0, 1.4, 1.0), stone)
		if i < 3:
			fire.cone(b + Vector3(0, 17.6, 0), 2.2, 0.0, 6.6, 7, Color("ff8a2a"))
			fire.cone(b + Vector3(0.3, 16.8, 1.0), 1.4, 0.0, 4.2, 7, Color("ffe07a"))
			_halo(b + Vector3(0, 17, 1.5), 24.0, Color(1.0, 0.55, 0.18, 0.42))
	# Dunkle Feste
	var f := Vector3(12, h(12, -214) + 2.0, -214)
	for t: Array in [[0, 40, 7.5], [-13, 27, 5.0], [13, 29, 5.0], [-23, 17, 4.0], [23, 18, 4.0]]:
		kit.cone(f + Vector3(t[0], t[1] / 2.0, 0), t[2], t[2] * 0.62, t[1], 6, Color("2a1b42"))
		kit.cone(f + Vector3(t[0], t[1] + 5.0, 0), t[2] * 0.95, 0.0, 12.0, 6, Color("1f1334"))
		fire.box(f + Vector3(t[0], t[1] * 0.72, t[2] * 0.9), Vector3(1.1, 2.8, 0.4), Color("e27bff"))
	kit.box(f + Vector3(0, 5, 0), Vector3(50, 13, 6), Color("2a1b42"))
	_halo(f + Vector3(0, 30, 6), 90.0, Color(0.6, 0.2, 0.85, 0.22))
	# Gras und Steine im Vordergrund
	for i in 260:
		var x := rng.randf_range(-24, 26)
		var z := rng.randf_range(-13, 8)
		var p := Vector3(x, h(x, z), z)
		for k in 3:
			kit.cone(p + Vector3(k * 0.13 - 0.13, 0.22, rng.randf() * 0.1), 0.06, 0.0, rng.randf_range(0.4, 0.8), 3, Color("7fae4a").lerp(Color("4f8a4c"), rng.randf()))
		if i % 9 == 0:
			fire.box(p + Vector3(0.3, 0.45, 0), Vector3(0.14, 0.14, 0.14), [Color("ffe07a"), Color("ff9ac8"), Color("b9a2ff")][i % 3])
	for m: Array in [[kit, paint], [fire, glow]]:
		var node := MeshInstance3D.new()
		node.mesh = m[0].build(m[1])
		add_child(node)
	# Der Bund
	for g: Array in [["captain", 5.2, -3.6, 172, 1.0], ["guard", 8.0, -3.0, 160, 1.0], ["guard", 9.9, -4.0, 168, 1.0], ["archer", 3.0, -4.6, 195, 1.0], ["rider", 11.0, -6.8, 205, 1.0], ["dwarf", 7.4, -0.8, 150, 1.0], ["wolf", 0.2, -3.2, 160, 1.0], ["hare", 10.8, 0.0, 200, 1.0], ["healer", 2.7, -0.2, 170, 1.0]]:
		var n := MeshInstance3D.new()
		n.mesh = KGame.build(g[0], paint)
		n.position = Vector3(g[1], h(g[1], g[2]) - 0.05, g[2])
		n.rotation_degrees.y = g[3]
		add_child(n)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://sky.gdshader")
	env.sky.sky_material = sm
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a99be0")
	env.ambient_light_energy = 0.62
	env.fog_enabled = true
	env.fog_light_color = Color("6b4c86")
	env.fog_density = 0.0021
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-24, 62, 0)
	sun.light_color = Color("ffbd85")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 46
	cam.far = 900
	add_child(cam)
	cam.position = Vector3(1.5, 4.6, 10.5)
	cam.look_at(Vector3(0.2, 3.0, -20))
	for i in 5:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
func _halo(p: Vector3, size: float, color: Color) -> void:
	var g := Gradient.new()
	g.set_color(0, color)
	g.set_color(1, Color(color, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = t
	m.disable_fog = true
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = m
	var n := MeshInstance3D.new()
	n.mesh = q
	n.position = p
	add_child(n)
