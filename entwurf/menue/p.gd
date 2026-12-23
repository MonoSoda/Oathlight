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
var V := "a"
var G := -1 # Stand des Feldzugs: besiegte Generaele, 5 = Sieg
const LANDS := [["6fae52", "93c052"], ["a3a84a", "c9a244"], ["e4ecfa", "c6d4ee"], ["4f7a6c", "5c6f86"], ["5a4a5c", "6e4a50"], ["6fb656", "a2d05a"]]
const WOODS := [["2f8a5c", "44a066", "6fb04a"], ["e08a34", "d2602c", "e6b53c"], ["7fb0b4", "a9cdd6", "dfeaf8"], ["2c5f6e", "3b5290", "6a4aa0"], ["4a3450", "6a3444", "33263e"], ["3a9a60", "5cb45c", "f0a0c8"]]
func _house(k: MeshKit, p: Vector3, s: float, yaw: float, roof: Color) -> void:
	var b := Basis(Vector3.UP, yaw) * s
	var q := func(x: float, y: float, z: float) -> Vector3: return p + b * Vector3(x, y, z)
	for f: Array in [[-2, 1.5, 2, 1.5], [2, 1.5, 2, -1.5], [2, -1.5, -2, -1.5], [-2, -1.5, -2, 1.5]]:
		k.tri(q.call(f[0], -1, f[1]), q.call(f[0], 2, f[1]), q.call(f[2], 2, f[3]), Color("f0dcb0"))
		k.tri(q.call(f[0], -1, f[1]), q.call(f[2], 2, f[3]), q.call(f[2], -1, f[3]), Color("f0dcb0"))
	for z: float in [-1.0, 1.0]:
		k.tri(q.call(-2.4, 1.8, z * 1.9), q.call(-2.4, 4.0, 0), q.call(2.4, 4.0, 0), roof)
		k.tri(q.call(-2.4, 1.8, z * 1.9), q.call(2.4, 4.0, 0), q.call(2.4, 1.8, z * 1.9), roof)
	for x: float in [-2.0, 2.0]:
		k.tri(q.call(x, 1.9, -1.6), q.call(x, 3.8, 0), q.call(x, 1.9, 1.6), Color("d8bf8e"))

func _ready() -> void:
	V = OS.get_cmdline_user_args()[1]
	if V.begins_with("s"):
		G = int(V.substr(1))
		V = "a"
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
				if G >= 0:
					g = Color(LANDS[G][0]).lerp(Color(LANDS[G][1]), rng.randf())
				if absf(n.y) < 0.72:
					g = Color("6d6590").lerp(Color("554c78"), rng.randf())
				if y > 14.0:
					g = Color("e9e2f2")
				if t[0].z < -150.0 and G != 5:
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
		if (V == "c" and Vector2(x + 26, z + 49).length() < 17.0) or absf(x - river(z)) < 15.0 or noise.get_noise_2d(x * 1.7 + 40.0, z * 1.7) < 0.06 or h(x, z) > 9.0:
			continue
		var s := rng.randf_range(0.8, 1.5)
		var p := Vector3(x, h(x, z), z)
		var col: Color = [Color("2f7d66"), Color("3d9468"), Color("2a6a63"), Color("c9813c"), Color("a968c0")][[0, 1, 2, 0, 1, 2, 0, 1, 3, 4][rng.randi() % 10]]
		if G >= 0:
			col = Color(WOODS[G][rng.randi() % 3])
		if G != 5: col = col.lerp(Color("44305c"), smoothstep(-120.0, -200.0, z))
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
		if i < (3 if G < 0 else mini(G + 1, 5)):
			fire.cone(b + Vector3(0, 17.6, 0), 2.2, 0.0, 6.6, 7, Color("ff8a2a"))
			fire.cone(b + Vector3(0.3, 16.8, 1.0), 1.4, 0.0, 4.2, 7, Color("ffe07a"))
			_halo(b + Vector3(0, 17, 1.5), 24.0, Color(1.0, 0.55, 0.18, 0.42))
	# Dunkle Feste
	var f := Vector3(12, h(12, -214) + 2.0, -214)
	var big_f: float = 1.0 if G < 0 else [0.8, 1.0, 1.25, 1.5, 2.1, 1.25][G]
	var dusk := Color("2a1b42") if G != 5 else Color("a89a90")
	var eyes := Color("e27bff") if G != 5 else Color("ffd45c")
	for t: Array in [[0, 40, 7.5], [-13, 27, 5.0], [13, 29, 5.0], [-23, 17, 4.0], [23, 18, 4.0]]:
		for n in 3: t[n] *= big_f
		kit.cone(f + Vector3(t[0], t[1] / 2.0, 0), t[2], t[2] * 0.62, t[1], 6, dusk)
		kit.cone(f + Vector3(t[0], t[1] + 5.0, 0), t[2] * 0.95, 0.0, 12.0 * big_f, 6, Color("1f1334") if G != 5 else Color("4a74c8"))
		fire.box(f + Vector3(t[0], t[1] * 0.72, t[2] * 0.9), Vector3(1.1, 2.8, 0.4) * big_f, eyes)
	kit.box(f + Vector3(0, 5, 0), Vector3(50, 13, 6) * big_f, dusk)
	_halo(f + Vector3(0, 30, 6), 90.0 * big_f, Color(0.6, 0.2, 0.85, 0.22) if G < 4 else (Color(1.0, 0.1, 0.2, 0.30) if G == 4 else Color(1.0, 0.8, 0.4, 0.2)))
	var grass := MeshKit.new()
	var soft := paint.duplicate() as StandardMaterial3D
	soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	soft.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	# Gras und Steine im Vordergrund
	for i in 260:
		var x := rng.randf_range(-24, 26)
		var z := rng.randf_range(-13, 8)
		var p := Vector3(x, h(x, z), z)
		for k in 3:
			grass.cone(p + Vector3(k * 0.13 - 0.13, 0.22, rng.randf() * 0.1), 0.06, 0.0, rng.randf_range(0.4, 0.8), 3, Color("7fae4a").lerp(Color("4f8a4c"), rng.randf()) if G < 0 else Color(LANDS[G][0]).darkened(rng.randf_range(0.15, 0.4)))
		if i % 9 == 0 and G not in [2, 4]:
			fire.box(p + Vector3(0.3, 0.45, 0), Vector3(0.14, 0.14, 0.14), [Color("ffe07a"), Color("ff9ac8"), Color("b9a2ff")][i % 3])
	for m: Array in [[kit, paint], [fire, glow], [grass, soft]]:
		var node := MeshInstance3D.new()
		node.mesh = m[0].build(m[1])
		add_child(node)
	if V == "b":
		var big := MeshKit.new()
		var bf := MeshKit.new()
		var o := Vector3(9.5, h(9.5, -9.0) - 0.5, -9.0)
		big.cone(o + Vector3(0, 5, 0), 2.6, 1.9, 11.0, 10, Color("a99cae"))
		big.cone(o + Vector3(0, 10.9, 0), 2.0, 2.8, 1.0, 10, Color("a89a90"))
		for k in 8:
			var e := Vector2.from_angle(k * TAU / 8.0) * 2.5
			big.box(o + Vector3(e.x, 11.9, e.y), Vector3(0.9, 1.1, 0.9), Color("cfc0b0"))
		big.box(o + Vector3(0, 1.6, 2.35), Vector3(1.3, 2.6, 0.5), Color("5a3a2a"))
		bf.box(o + Vector3(0, 6.4, 2.12), Vector3(0.5, 1.3, 0.4), Color("ffd879"))
		bf.cone(o + Vector3(0, 14.0, 0), 1.9, 0.0, 5.6, 7, Color("ff8a2a"))
		bf.cone(o + Vector3(0.4, 13.4, 1.0), 1.1, 0.0, 3.6, 7, Color("ffe07a"))
		bf.cone(o + Vector3(-0.9, 13.2, 0.6), 0.7, 0.0, 2.8, 6, Color("ffb03a"))
		for m: Array in [[big, paint], [bf, glow]]:
			var node := MeshInstance3D.new()
			node.mesh = m[0].build(m[1])
			add_child(node)
		_halo(o + Vector3(0, 13.6, 2.5), 26.0, Color(1.0, 0.55, 0.18, 0.5))
		var l := OmniLight3D.new()
		l.light_color = Color("ffa050"); l.light_energy = 1.5; l.omni_range = 30.0; l.omni_attenuation = 0.8
		l.position = o + Vector3(-3.0, 12.0, 5.0)
		add_child(l)
	if V == "c":
		var town := MeshKit.new()
		for t: Array in [[-26, -40, 0.3, "c2563a"], [-34, -46, -0.4, "d9a441"], [-19, -46, 1.2, "c2563a"], [-27, -52, 0.1, "8a5fc0"], [-38, -56, 0.8, "c2563a"], [-14, -54, -0.3, "d9a441"], [-31, -62, 0.5, "c2563a"]]:
			_house(town, Vector3(t[0], h(t[0], t[1]) + 2.2, t[1]), 1.35, t[2], Color(t[3]))
		var rock := MeshKit.new()
		rock.cone(Vector3(4.6, h(4.6, -3.4) + 0.1, -3.4), 2.6, 1.7, 1.5, 7, Color("8d86a8"))
		rock.cone(Vector3(6.6, h(6.6, -3.0) - 0.1, -3.0), 1.4, 0.8, 1.0, 6, Color("7a7398"))
		for m: MeshKit in [town, rock]:
			var node := MeshInstance3D.new()
			node.mesh = m.build(paint)
			add_child(node)
	if V == "a":
		# Lagerfeuer
		var camp := Vector3(5.6, h(5.6, -1.9), -1.9)
		var logs := MeshKit.new()
		for k in 5:
			logs.box(camp + Vector3(cos(k * 1.26) * 0.35, 0.12, sin(k * 1.26) * 0.35), Vector3(0.5, 0.2, 0.2), Color("5a3a2a"))
		var ln := MeshInstance3D.new()
		ln.mesh = logs.build(paint)
		add_child(ln)
		var flame := MeshKit.new()
		flame.cone(camp + Vector3(0, 0.75, 0), 0.36, 0.0, 1.3, 6, Color("ff8a2a"))
		flame.cone(camp + Vector3(0.05, 0.55, 0.16), 0.22, 0.0, 0.85, 6, Color("ffe07a"))
		var fn := MeshInstance3D.new()
		fn.mesh = flame.build(glow)
		add_child(fn)
		_halo(camp + Vector3(0, 0.8, 0.3), 6.0, Color(1.0, 0.55, 0.18, 0.4))
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ff9a45")
		lamp.light_energy = 2.2
		lamp.omni_range = 8.0
		lamp.position = camp + Vector3(0, 1.3, 0.2)
		add_child(lamp)
	# Der Bund
	var folk: Array = [["captain", 5.2, -3.6, 172, 1.0], ["guard", 8.0, -3.0, 160, 1.0], ["guard", 9.9, -4.0, 168, 1.0], ["archer", 3.0, -4.6, 195, 1.0], ["rider", 11.0, -6.8, 205, 1.0], ["dwarf", 7.4, -0.8, 150, 1.0], ["wolf", 0.2, -3.2, 160, 1.0], ["hare", 10.8, 0.0, 200, 1.0], ["healer", 2.7, -0.2, 170, 1.0]]
	if V == "c":
		folk = [["captain", 4.6, -3.4, 186, 1.0], ["hare", 7.0, -4.4, 200, 1.0], ["wolf", 2.0, -4.2, 172, 1.0], ["archer", 8.6, -5.6, 190, 1.0]]
	if V == "b":
		folk = [["captain", 1.2, -5.4, 205, 1.0], ["healer", 4.6, -4.2, 200, 1.0], ["engineer", 6.0, -2.6, 215, 1.0]]
		for r in 3:
			for c in 5:
				folk.append(["guard", -2.4 - c * 1.25 - r * 0.35, -5.2 + r * 1.45 + c * 0.2, 200, 1.0])
		for c in 4:
			folk.append(["archer", -1.4 + c * 1.3, -0.9 + c * 0.1, 200, 1.0])
		for c in 3:
			folk.append(["rider", -12.4 + c * 2.0, -8.0 + c * 0.7, 205, 1.0])
	if G >= 0:
		folk = [["captain", 5.2, -3.6, 172, 1.0], ["guard", 8.0, -3.0, 160, 1.0], ["hare", 2.9, -1.0, 170, 1.0]]
		if G >= 1: folk.append_array([["guard", 9.9, -4.0, 168, 1.0], ["archer", 3.0, -4.6, 195, 1.0], ["healer", 1.3, -1.6, 165, 1.0]])
		if G >= 2: folk.append_array([["dwarf", 8.6, -0.8, 150, 1.0], ["dwarf", 10.4, -1.6, 160, 1.0], ["archer", 1.4, -5.2, 190, 1.0], ["guard", 11.8, -5.0, 170, 1.0]])
		if G >= 3: folk.append_array([["wolf", -0.6, -3.4, 165, 1.0], ["wolf", -2.0, -4.8, 175, 1.0], ["rider", 11.6, -8.6, 200, 1.0], ["engineer", -0.4, -0.8, 170, 1.0], ["archer", -0.2, -6.2, 190, 1.0]])
		if G >= 4:
			for r in 2:
				for c in 7:
					folk.append(["guard", -9.6 + c * 1.35, -9.2 - r * 1.7, 180, 1.0])
			for c in 4:
				folk.append(["rider", 2.4 + c * 2.3, -11.6, 184, 1.0])
		# Erbeutete Banner der besiegten Generaele
		var loot := MeshKit.new()
		for i in mini(G, 4):
			var p := Vector3(-8.4 + i * 1.7, 0, -4.4 + 0.5 * (i % 2))
			p.y = h(p.x, p.z)
			var hue: Color = [Color("c23a3a"), Color("d08a2a"), Color("3f8fc0"), Color("7b2fb0")][i]
			loot.box(p + Vector3(0, 1.7, 0), Vector3(0.14, 3.6, 0.14), Color("4a3428"))
			loot.box(p + Vector3(0, 3.3, 0), Vector3(1.3, 0.12, 0.12), Color("4a3428"))
			loot.box(p + Vector3(0, 2.55, 0.02), Vector3(1.05, 1.4, 0.07), hue)
			loot.tri(p + Vector3(-0.52, 1.86, 0.05), p + Vector3(-0.2, 1.3, 0.05), p + Vector3(0.05, 1.86, 0.05), hue)
			loot.tri(p + Vector3(0.05, 1.86, 0.05), p + Vector3(0.38, 1.45, 0.05), p + Vector3(0.52, 1.86, 0.05), hue)
			loot.box(p + Vector3(0, 2.75, 0.07), Vector3(0.5, 0.42, 0.06), Color("f4ead0"))
			loot.box(p + Vector3(0, 2.42, 0.07), Vector3(0.28, 0.26, 0.06), Color("f4ead0"))
			for q: float in [-0.12, 0.12]:
				loot.box(p + Vector3(q, 2.74, 0.11), Vector3(0.12, 0.14, 0.04), Color("20142c"))
		if G > 0:
			var ln2 := MeshInstance3D.new()
			ln2.mesh = loot.build(paint)
			add_child(ln2)
	for g: Array in folk:
		var n := MeshInstance3D.new()
		n.mesh = KGame.build(g[0], paint)
		n.position = Vector3(g[1], h(g[1], g[2]) - 0.05 + (0.85 if V == "c" and g[0] == "captain" else 0.0), g[2])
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
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var em := ShaderMaterial.new()
	em.shader = load("res://pixel_edge.gdshader")
	em.render_priority = -100
	quad.material = em
	var en := MeshInstance3D.new()
	en.mesh = quad
	en.position.z = -2.0
	en.extra_cull_margin = 2000.0
	cam.add_child(en)
	cam.position = Vector3(1.5, 4.6, 10.5)
	cam.look_at(Vector3(0.2, 3.0, -20))
	if G >= 0:
		cam.position = Vector3(0.6, 5.2, 12.0)
		cam.look_at(Vector3(0.6, 4.4, -20))
		var v := func(a: float, b: float, c: float) -> Vector3: return Vector3(a, b, c)
		var skies := [
			{"c0": v.call(1.0, 0.84, 0.56), "c1": v.call(0.74, 0.82, 0.84), "c2": v.call(0.36, 0.62, 0.86), "c3": v.call(0.16, 0.38, 0.74), "hi": v.call(1.0, 0.95, 0.86), "lo": v.call(0.86, 0.90, 1.0), "orb": v.call(1.0, 0.94, 0.62), "stars": 0.0, "at": v.call(-0.34, 0.25, -1.0)},
			{},
			{"c0": v.call(0.92, 0.78, 0.84), "c1": v.call(0.62, 0.66, 0.88), "c2": v.call(0.32, 0.42, 0.74), "c3": v.call(0.14, 0.20, 0.50), "hi": v.call(0.95, 0.92, 1.0), "lo": v.call(0.52, 0.58, 0.82), "orb": v.call(0.96, 0.97, 1.0), "stars": 0.5},
			{"c0": v.call(0.40, 0.30, 0.66), "c1": v.call(0.24, 0.20, 0.54), "c2": v.call(0.10, 0.11, 0.38), "c3": v.call(0.04, 0.05, 0.20), "hi": v.call(0.44, 0.36, 0.70), "lo": v.call(0.16, 0.14, 0.40), "orb": v.call(0.80, 0.90, 1.0), "aurora": 0.9, "at": v.call(0.66, 0.25, -1.0)},
			{"c0": v.call(1.0, 0.34, 0.16), "c1": v.call(0.66, 0.10, 0.16), "c2": v.call(0.26, 0.04, 0.14), "c3": v.call(0.07, 0.02, 0.08), "hi": v.call(0.95, 0.30, 0.16), "lo": v.call(0.16, 0.04, 0.10), "orb": v.call(0.05, 0.01, 0.04), "at": v.call(-0.30, 0.25, -1.0), "rim": 1.0},
			{"c0": v.call(1.0, 0.90, 0.62), "c1": v.call(1.0, 0.76, 0.66), "c2": v.call(0.50, 0.74, 0.94), "c3": v.call(0.26, 0.54, 0.90), "hi": v.call(1.0, 0.97, 0.88), "lo": v.call(1.0, 0.84, 0.80), "orb": v.call(1.0, 0.96, 0.70), "stars": 0.0, "at": v.call(0.06, 0.20, -1.0)}]
		for n: String in skies[G]:
			sm.set_shader_parameter(n, skies[G][n])
		var tones: Array = [["ffe2ae", 0.9, "9ab4e6", 0.45, "b8c4dc"], ["ffbd85", 1.1, "a99be0", 0.6, "7a4c86"], ["d8dcff", 0.62, "98a6e6", 0.52, "98a4d0"], ["8fa4ff", 0.55, "6a72d0", 0.55, "30307a"], ["ff6a48", 0.85, "80509a", 0.5, "5c1830"], ["ffe6b0", 0.8, "a4bcf0", 0.38, "e8d4c4"]][G]
		sun.light_color = Color(tones[0]); sun.light_energy = tones[1]
		env.ambient_light_color = Color(tones[2]); env.ambient_light_energy = tones[3]
		env.fog_light_color = Color(tones[4])
	if V == "b":
		cam.position = Vector3(0.5, 6.8, 17.5)
		cam.look_at(Vector3(1.0, 6.6, -20))
		var sets := {"c0": Vector3(0.34, 0.30, 0.62), "c1": Vector3(0.20, 0.20, 0.52), "c2": Vector3(0.09, 0.11, 0.36), "c3": Vector3(0.04, 0.05, 0.20), "hi": Vector3(0.40, 0.36, 0.66), "lo": Vector3(0.14, 0.14, 0.38), "orb": Vector3(0.86, 0.93, 1.0), "at": Vector3(0.78, 0.27, -1.0), "aurora": 1.0}
		for n: String in sets:
			sm.set_shader_parameter(n, sets[n])
		sun.light_color = Color("8fa4ff"); sun.light_energy = 0.55; sun.rotation_degrees = Vector3(-38, -40, 0)
		env.ambient_light_color = Color("6a72d0"); env.ambient_light_energy = 0.55
		env.fog_light_color = Color("30307a"); env.fog_density = 0.003
	if V == "c":
		cam.position = Vector3(2.6, 8.6, 6.4)
		cam.look_at(Vector3(-2.6, 1.3, -20))
		var sets := {"c0": Vector3(1.0, 0.86, 0.60), "c1": Vector3(0.80, 0.86, 0.84), "c2": Vector3(0.42, 0.70, 0.90), "c3": Vector3(0.20, 0.46, 0.80), "hi": Vector3(1.0, 0.95, 0.86), "lo": Vector3(0.92, 0.94, 1.0), "orb": Vector3(1.0, 0.92, 0.62), "at": Vector3(-0.52, 0.17, -1.0), "stars": 0.0}
		for n: String in sets:
			sm.set_shader_parameter(n, sets[n])
		sun.light_color = Color("ffe2ae"); sun.light_energy = 0.85; sun.rotation_degrees = Vector3(-34, -52, 0)
		env.ambient_light_color = Color("9ab4e6"); env.ambient_light_energy = 0.42
		env.fog_light_color = Color("a9b4d6"); env.fog_density = 0.0022
	var z := get_viewport().get_visible_rect().size
	if z.x / z.y < 1.8:
		cam.fov = 64
		cam.position += Vector3(-2.2, 0.6, 1.5)
		cam.rotation_degrees.x += 1.0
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
