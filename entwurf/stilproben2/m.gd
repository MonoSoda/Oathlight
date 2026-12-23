extends Node3D
## Musterszene fuer Stilproben. Einstellungen kommen als JSON, heraus kommen Bildebenen.
var o := {}
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var mats: Array[ShaderMaterial] = []
var shader: Shader = load("res://base.gdshader")
var next_id := 1 # niedrige Farbwerte gehen beim Bildausgang verloren, deshalb ueberall + 50
var vox := 0.0
var cache := {}
var cat := 0 # 0 Boden, 1 Wasser, 2 Bauten, 3 Pflanzen, 4 Bund, 5 Horde, 6 Fahnen, 7 Gras

func opt(k: String, d: Variant) -> Variant:
	return o.get(k, d)

func col(k: String, d: String) -> Color:
	return Color(opt(k, d))

func mat(pose := Vector4.ZERO) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("oid", Vector3((50 + cat * 25) / 255.0, (50 + (next_id / 200) * 25) / 255.0, (50 + next_id % 200) / 255.0))
	next_id += 1
	m.set_shader_parameter("pose", pose)
	m.set_shader_parameter("cel", opt("cel", 0))
	m.set_shader_parameter("snap", opt("snap", 0.0))
	m.set_shader_parameter("grain", opt("grain", 0.0))
	mats.append(m)
	return m

func put(mesh: Mesh, at: Vector3, yaw := 0.0, scale := 1.0, pose := Vector4.ZERO, tex: Texture2D = null, ts := 0.5) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	if vox > 0.0 and cat in [2, 3, 6]:
		var key := "v%d" % mesh.get_instance_id()
		if key not in cache:
			cache[key] = _voxels(mesh.surface_get_arrays(0), 0.25 if cat != 6 else vox)
			cache[key + "m"] = mesh
		mesh = cache[key]
		if cat == 3:
			yaw = roundf(yaw / (PI / 2)) * PI / 2
			scale = 1.0
	elif opt("chunk", 0.0) > 0.0 and cat in [4, 5]:
		var key := "c%d" % mesh.get_instance_id()
		if key not in cache:
			cache[key] = _chunky(mesh, opt("chunk", 0.0))
		mesh = cache[key]
	n.mesh = mesh
	var m := mat(pose)
	if tex:
		m.set_shader_parameter("tex", tex)
		m.set_shader_parameter("tex_scale", ts)
	n.material_override = m
	add_child(n)
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * scale
	return n

# ---------- Gelaende ----------
func lay() -> String:
	return opt("layout", "")

func river(z: float) -> float:
	if lay() in ["winter", "forest"]:
		return -500.0
	if lay() == "night":
		return 23.0 - z * 0.3 + 2.0 * sin(z * 0.2)
	return -17.0 + z * 0.32 + 2.2 * sin(z * 0.16)

func h(x: float, z: float) -> float:
	if opt("scene", "battle") == "row":
		return 0.0
	var y := noise.get_noise_2d(x, z) * 0.7
	if lay() == "winter":
		var q := Vector2((x - 2.0) / 11.5, (z + 9.5) / 7.6).length() + noise.get_noise_2d(x * 3.0, z * 3.0) * 0.1
		y = lerpf(y, 3.4, 1.0 - smoothstep(0.93, 1.06, q))
		var rr := absf(x - 2.0)
		if z > -5.0 and z < 5.0 and rr < 2.9:
			y = maxf(y, lerpf(0.0, 3.4, smoothstep(4.6, -2.6, z)) * smoothstep(2.9, 2.2, rr))
		return y + smoothstep(-20.0, -40.0, z) * 6.0
	if lay() == "forest":
		var bank := absf(z - way(x))
		return y + smoothstep(5.5, 9.0, bank) * 2.1 + smoothstep(-14.0, -30.0, z) * 3.0
	if lay() == "night":
		var q := Vector2((x + 9.0) / 9.0, (z + 9.0) / 6.0).length() + noise.get_noise_2d(x * 3.0, z * 3.0) * 0.12
		y = lerpf(y, 3.6, 1.0 - smoothstep(0.92, 1.06, q))
		var rr := absf(z + 6.5)
		if x > -3.0 and x < 8.0 and rr < 2.4:
			y = maxf(y, lerpf(3.6, 0.0, smoothstep(-1.0, 7.6, x)) * smoothstep(2.4, 1.7, rr))
		return lerpf(-1.5, y, smoothstep(2.6, 4.6, absf(x - river(z))))
	# Hochebene hinten links
	var d := Vector2((x + 7.0) / 9.5, (z + 13.4) / 5.6).length() + noise.get_noise_2d(x * 3.0, z * 3.0) * 0.12
	y = lerpf(y, 3.6, 1.0 - smoothstep(0.92, 1.06, d))
	# Aufgang zur Hochebene
	var r := absf(x - 4.5 - (z + 13.0) * 0.1)
	if z > -13.5 and z < -2.6 and r < 2.6:
		y = maxf(y, lerpf(0.0, 3.5, smoothstep(-3.4, -11.4, z)) * smoothstep(2.6, 1.8, r))
	var w := absf(x - river(z))
	y = lerpf(-1.5, y, smoothstep(2.6, 4.6, w))
	return y

func way(x: float) -> float:
	return -1.0 + 3.2 * sin(x * 0.12 + 0.4)

func road(x: float, z: float) -> float:
	if lay() == "winter":
		return minf(absf(x - 2.0 - 1.5 * sin(z * 0.25) * smoothstep(3.0, 9.0, z)) if z > -12.0 else 99.0, absf(z - 9.5 - sin(x * 0.15)) if x < 3.0 else 99.0)
	if lay() == "forest":
		return absf(z - way(x))
	if lay() == "night":
		return absf(z + 6.5 - 7.5 * smoothstep(5.0, 13.0, x)) if x > -8.0 else 99.0
	var a := absf(z - (4.5 + 2.4 * sin(x * 0.11)))
	var b := absf(x - 13.0 - 2.0 * sin(z * 0.2)) if z < 4.0 else 99.0
	return minf(a, b)

func ground() -> void:
	var row: bool = opt("scene", "battle") == "row"
	var st: float = opt("ground_step", 0.6)
	var kit := MeshKit.new()
	var sm := SurfaceTool.new()
	sm.begin(Mesh.PRIMITIVE_TRIANGLES)
	var smooth: bool = opt("smooth_ground", true)
	var g1 := col("grass", "6fae4a")
	var g2 := col("grass2", "5a9a48")
	var way := col("road", "cda66a")
	var rock := col("rock", "9a8f86")
	var sand := col("sand", "d8c08a")
	var bed := col("bed", "4f7f86")
	var paint := func(x: float, z: float) -> Color:
		var c := g1.lerp(g2, clampf(noise.get_noise_2d(x * 2.2 + 50.0, z * 2.2) * 1.8 + 0.5, 0, 1))
		if row:
			return c
		var rd := road(x, z) + noise.get_noise_2d(x * 6.0, z * 6.0) * 0.7
		c = c.lerp(way, 1.0 - smoothstep(1.1, 1.7, rd))
		var e := 0.3
		var sl := Vector2(h(x + e, z) - h(x - e, z), h(x, z + e) - h(x, z - e)).length() / (2 * e)
		var w := absf(x - river(z))
		if w < 7.0:
			c = c.lerp(sand, 1.0 - smoothstep(4.2, 5.4, w + noise.get_noise_2d(x * 4.0, z * 4.0)))
			c = c.lerp(bed, 1.0 - smoothstep(2.8, 3.6, w))
		elif lay() != "":
			if sl > 0.62 and road(x, z) > 2.0:
				c = rock.lerp(rock.darkened(0.25), clampf(noise.get_noise_2d(x * 9.0, h(x, z) * 14.0) + 0.5, 0, 1))
		elif Vector2((x + 7.0) / 9.5, (z + 13.4) / 5.6).length() < 1.3 and sl > 0.3 and (absf(x - 4.5 - (z + 13.0) * 0.1) > 2.0 or z < -13.0):
			var y := h(x, z)
			if y > 0.5 and y < 3.45:
				c = rock.lerp(rock.darkened(0.25), clampf(noise.get_noise_2d(x * 9.0, y * 14.0) + 0.5, 0, 1))
		return c
	if vox > 0.0:
		var q := 0.5
		for iz in range(-92 if not row else -40, 52):
			for ix in range(-104, 104):
				var x := (ix + 0.5) * q
				var z := (iz + 0.5) * q
				var y := snappedf(h(x, z), q)
				var c: Color = paint.call(x, z)
				var j := (hash(Vector2i(ix, iz)) % 100) / 100.0
				c = c.lightened(j * 0.06) if j > 0.5 else c.darkened(j * 0.12)
				var side := c.lerp(col("dirt", "9a6b43"), 0.75)
				var a := Vector3(ix * q, y, iz * q)
				k_quad(kit, a, Vector3(q, 0, 0), Vector3(0, 0, q), c)
				for f: Array in [[Vector2(0, q), Vector3(0, 0, q), Vector3(q, 0, 0)], [Vector2(0, -q), Vector3(0, 0, 0), Vector3(q, 0, 0)], [Vector2(q, 0), Vector3(q, 0, 0), Vector3(0, 0, q)], [Vector2(-q, 0), Vector3(0, 0, 0), Vector3(0, 0, q)]]:
					var y2 := snappedf(h(x + f[0].x, z + f[0].y), q)
					var yy := y
					while yy > y2 + 0.01:
						var cc := c if yy == y else side
						if h(x, z) > 1.0 and yy < y:
							cc = rock.darkened(0.12 * absf(sin(ix * 3.1 + yy * 7.0)))
						k_quad(kit, Vector3(a.x, yy - q, a.z) + f[1], f[2], Vector3(0, q, 0), cc)
						yy -= q
		put(kit.build(null), Vector3.ZERO)
		if not row:
			cat = 1
			var wk0 := MeshKit.new()
			k_quad(wk0, Vector3(-52, -0.55, -46), Vector3(60, 0, 0), Vector3(0, 0, 72), col("water", "3f93c4"))
			put(wk0.build(null), Vector3.ZERO)
		return
	var x0: float = -52.0 if not row else -30.0
	var x1 := -x0
	var z0: float = -46.0 if not row else -30.0
	var z1: float = 26.0
	var nx := int((x1 - x0) / st)
	var nz := int((z1 - z0) / st)
	for iz in nz:
		for ix in nx:
			var x := x0 + ix * st
			var z := z0 + iz * st
			var p := [Vector3(x, h(x, z), z), Vector3(x + st, h(x + st, z), z), Vector3(x + st, h(x + st, z + st), z + st), Vector3(x, h(x, z + st), z + st)]
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				if smooth:
					for i: int in t:
						sm.set_color(paint.call(p[i].x, p[i].z))
						sm.set_smooth_group(0)
						sm.add_vertex(p[i])
				else:
					var m: Vector3 = (p[t[0]] + p[t[1]] + p[t[2]]) / 3.0
					kit.tri(p[t[0]], p[t[1]], p[t[2]], paint.call(m.x, m.z))
	var mesh: ArrayMesh
	if smooth:
		sm.generate_normals()
		mesh = sm.commit()
	else:
		mesh = kit.build(null)
	put(mesh, Vector3.ZERO, 0, 1, Vector4.ZERO, _tex("ground"), opt("ground_tex", 0.5))
	if row:
		return
	cat = 1
	var wk := MeshKit.new()
	for iz in range(-46, 26):
		wk.tri(Vector3(river(iz) - 5, -0.55, iz), Vector3(river(iz) + 5, -0.55, iz), Vector3(river(iz + 1) + 5, -0.55, iz + 1), col("water", "3f93c4"))
		wk.tri(Vector3(river(iz) - 5, -0.55, iz), Vector3(river(iz + 1) + 5, -0.55, iz + 1), Vector3(river(iz + 1) - 5, -0.55, iz + 1), col("water", "3f93c4"))
	put(wk.build(null), Vector3.ZERO, 0, 1, Vector4.ZERO, _tex("water"), 0.4).name = "Water"

func k_quad(k: MeshKit, a: Vector3, u: Vector3, v: Vector3, c: Color) -> void:
	k.tri(a, a + u, a + u + v, c)
	k.tri(a, a + u + v, a + v, c)

func _tex(k: String) -> Texture2D:
	if not opt("textures", false):
		return null
	if k in cache:
		return cache[k]
	var im := Image.create(32, 32, false, Image.FORMAT_RGB8)
	var r := RandomNumberGenerator.new()
	r.seed = hash(k)
	for y in 32:
		for x in 32:
			var v := 0.5 + r.randf_range(-0.09, 0.09)
			if k == "wood":
				v = 0.5 + 0.1 * sin(x * 0.785) + r.randf_range(-0.05, 0.05) - (0.16 if x % 8 == 0 else 0.0)
			elif k == "roof":
				v = 0.52 + r.randf_range(-0.06, 0.06) - (0.18 if y % 8 == 0 or (x + (y / 8) % 2 * 4) % 8 == 0 else 0.0)
			elif k == "stone":
				v = 0.52 + r.randf_range(-0.05, 0.05) - (0.17 if y % 8 == 0 or (x + (y / 8) % 2 * 8) % 16 == 0 else 0.0)
			elif k == "water":
				v = 0.5 + 0.11 * sin(y * 0.785 + 2.0 * sin(x * 0.39)) + r.randf_range(-0.03, 0.03)
			elif k == "ground" and (x * 7 + y * 13) % 23 == 0:
				v += 0.12
			im.set_pixel(x, y, Color(v, v, v))
	cache[k] = ImageTexture.create_from_image(im)
	return cache[k]

# ---------- Bauten ----------
func gable(k: MeshKit, c: Vector3, w: float, d: float, y0: float, rise: float, over: float, color: Color) -> void:
	var a := c + Vector3(-w / 2 - over, y0, -d / 2 - over)
	var b := c + Vector3(w / 2 + over, y0, -d / 2 - over)
	var e := c + Vector3(-w / 2 - over, y0, d / 2 + over)
	var f := c + Vector3(w / 2 + over, y0, d / 2 + over)
	var r1 := c + Vector3(-w / 2 - over, y0 + rise, 0)
	var r2 := c + Vector3(w / 2 + over, y0 + rise, 0)
	var u := Vector3(0, 0.22, 0)
	for t: Array in [[a, b, r2], [a, r2, r1], [e, r1, r2], [e, r2, f]]:
		k.tri(t[0] + u, t[1] + u, t[2] + u, color)
		k.tri(t[0], t[2], t[1], color.darkened(0.35))
	for s: Array in [[a, r1], [r1, e], [b, r2], [r2, f]]:
		k.tri(s[0], s[1], s[1] + u, color.darkened(0.25))
		k.tri(s[0], s[1] + u, s[0] + u, color.darkened(0.25))
	k.tri(a + u, b + u, b, color.darkened(0.25)); k.tri(a + u, b, a, color.darkened(0.25))
	k.tri(e + u, f, f + u, color.darkened(0.25)); k.tri(e + u, e, f, color.darkened(0.25))
	for sx: float in [-1.0, 1.0]:
		var g := col("wall", "ead9b5")
		k.tri(c + Vector3(sx * w / 2, y0 - 0.05, -d / 2), c + Vector3(sx * w / 2, y0 - 0.05, d / 2), c + Vector3(sx * w / 2, y0 + rise * 0.86, 0), g)

func house(at: Vector3, yaw: float, w: float, d: float, hh: float, roof: Color) -> void:
	var k := MeshKit.new()
	var wall := col("wall", "ead9b5")
	var beam := col("beam", "6d4a30")
	k.box(Vector3(0, 0.2, 0), Vector3(w + 0.3, 0.5, d + 0.3), col("stone", "a7a29a"))
	k.box(Vector3(0, hh / 2 + 0.3, 0), Vector3(w, hh, d), wall)
	for sx: float in [-1, 1]:
		for sz: float in [-1, 1]:
			k.box(Vector3(sx * w / 2, hh / 2 + 0.3, sz * d / 2), Vector3(0.24, hh, 0.24), beam)
	for sz: float in [-1, 1]:
		k.box(Vector3(0, hh * 0.62 + 0.3, sz * d / 2), Vector3(w, 0.18, 0.16), beam)
		k.box(Vector3(-w * 0.18, hh / 2 + 0.3, sz * d / 2), Vector3(0.18, hh, 0.16), beam)
		k.box(Vector3(w * 0.26, hh * 0.42 + 0.3, sz * (d / 2 + 0.03)), Vector3(w * 0.2, hh * 0.76, 0.14), beam.darkened(0.25))
		k.box(Vector3(-w * 0.34, hh * 0.42 + 0.3, sz * (d / 2 + 0.03)), Vector3(w * 0.17, 0.55, 0.12), col("window", "ffd879"))
	gable(k, Vector3.ZERO, w, d, hh + 0.2, d * 0.62, 0.42, roof)
	k.box(Vector3(w * 0.28, hh + d * 0.6, -d * 0.12), Vector3(0.55, 1.5, 0.55), col("stone", "a7a29a"))
	put(k.build(null), at, yaw, 1, Vector4.ZERO, _tex("wood"), 0.5)

func tower(at: Vector3) -> void:
	var k := MeshKit.new()
	var st := col("stone", "a7a29a")
	k.cone(Vector3(0, 0.4, 0), 2.1, 1.9, 0.9, 12, st.darkened(0.12))
	k.cone(Vector3(0, 3.6, 0), 1.75, 1.5, 6.4, 12, st)
	k.cone(Vector3(0, 6.9, 0), 1.5, 2.05, 0.7, 12, st.darkened(0.1))
	k.cone(Vector3(0, 7.6, 0), 2.05, 2.05, 0.8, 12, st)
	for i in 8:
		var a := i * TAU / 8
		k.box(Vector3(cos(a) * 1.85, 8.3, sin(a) * 1.85), Vector3(0.5, 0.6, 0.5), st)
	k.cone(Vector3(0, 9.9, 0), 2.0, 0.0, 3.4, 12, col("blue", "2f63c9"))
	k.box(Vector3(0, 4.2, 1.62), Vector3(0.45, 1.0, 0.2), col("window", "ffd879"))
	k.box(Vector3(0, 1.2, 1.78), Vector3(0.9, 1.7, 0.25), col("beam", "6d4a30"))
	put(k.build(null), at, 0, 1, Vector4.ZERO, _tex("stone"), 0.5)

func fence(c: Vector2, rad: float, gap: float) -> void:
	var k := MeshKit.new()
	var n := int(rad * TAU / 0.62)
	for i in n:
		var a := i * TAU / n
		if absf(angle_difference(a, gap)) < 0.26 or absf(angle_difference(a, PI)) < 0.17:
			continue
		var p := c + Vector2(cos(a), sin(a)) * rad
		var y := h(p.x, p.y)
		var hh := 1.55 + 0.16 * sin(i * 2.7)
		var b := col("fence", "8a5f3b").lerp(col("beam", "6d4a30"), 0.35 * (i % 3) / 2.0)
		k.cone(Vector3(p.x, y + hh / 2, p.y), 0.24, 0.22, hh, 6, b)
		k.cone(Vector3(p.x, y + hh + 0.17, p.y), 0.22, 0.0, 0.36, 6, b.lightened(0.18))
	put(k.build(null), Vector3.ZERO, 0, 1, Vector4.ZERO, _tex("wood"), 0.5)

func tent(at: Vector3, s: float) -> void:
	var k := MeshKit.new()
	for i in 8:
		var a := i * TAU / 8
		var b := (i + 1) * TAU / 8
		k.tri(Vector3(cos(a) * 1.8, 0, sin(a) * 1.8), Vector3(0, 2.9, 0), Vector3(cos(b) * 1.8, 0, sin(b) * 1.8), col("tent", "8a2340") if i % 2 else col("tent2", "4b2a5e"))
	for i in 4:
		var a := i * TAU / 4 + 0.3
		k.box(Vector3(cos(a) * 0.14, 3.0, sin(a) * 0.14), Vector3(0.09, 0.9, 0.09), col("bone", "e8dfc6"))
	put(k.build(null), at, 0.2, s, Vector4.ZERO, _tex("ground"), 0.5)

func flag(at: Vector3, color: Color, dark: bool) -> void:
	var was := cat
	cat = 6
	var k := MeshKit.new()
	k.cone(Vector3(0, 2.1, 0), 0.07, 0.07, 4.2, 6, col("beam", "6d4a30"))
	k.box(Vector3(0.62, 3.45, 0), Vector3(1.15, 1.25, 0.07), color)
	if dark:
		k.box(Vector3(0.62, 3.5, 0), Vector3(0.5, 0.45, 0.12), col("bone", "e8dfc6"))
		k.box(Vector3(0.62, 3.2, 0), Vector3(0.3, 0.2, 0.12), col("bone", "e8dfc6"))
	else:
		k.box(Vector3(0.62, 3.45, 0), Vector3(0.22, 0.9, 0.12), col("gold", "ffd257"))
		k.box(Vector3(0.62, 3.55, 0), Vector3(0.7, 0.2, 0.12), col("gold", "ffd257"))
	put(k.build(null), at, 0.0, opt("flag_scale", 1.0))
	cat = was

func bridge() -> void:
	var z := 4.5 + 2.4 * sin(-15.6 * 0.11)
	var x := river(z)
	var k := MeshKit.new()
	for i in 17:
		var t := i / 16.0 - 0.5
		k.box(Vector3(t * 10.5, 0.55 - t * t * 2.4, 0), Vector3(0.6, 0.16, 3.0), col("fence", "8a5f3b").lightened(0.08 * (i % 2)))
	for s: float in [-1.5, 1.5]:
		for i in 6:
			var t := i / 5.0 - 0.5
			k.box(Vector3(t * 10, 0.75 - t * t * 2.4, s), Vector3(0.2, 1.7, 0.2), col("beam", "6d4a30"))
		for i in 5:
			var t := (i + 0.5) / 5.0 - 0.5
			k.box(Vector3(t * 10, 1.45 - t * t * 2.4, s), Vector3(2.1, 0.13, 0.13), col("beam", "6d4a30"))
	put(k.build(null), Vector3(x, 0, z), 0, 1, Vector4.ZERO, _tex("wood"), 0.5)

# ---------- Pflanzen ----------
func tree(at: Vector3, s: float, kind: int) -> void:
	var key := "tree%d_%d" % [kind, rng.randi() % 3]
	if key not in cache:
		cache[key] = _tree_mesh(kind)
	put(cache[key], at, rng.randf() * TAU, s, Vector4.ZERO, _tex("ground"), 0.7)

func _tree_mesh(kind: int) -> ArrayMesh:
	var k := MeshKit.new()
	var trunk := col("trunk", "6b4a34")
	var leaf := col(["leaf", "leaf2", "leaf3"][kind], ["2f7d5b", "4f9a45", "c9793a"][kind])
	var how: String = opt("trees", "soft")
	if how == "cards":
		# Echte Blaetter: viele kleine Blattflaechen
		k.cone(Vector3(0, 1.4, 0), 0.24, 0.13, 2.8, 7, trunk)
		var pine := kind == 0
		for i in (900 if pine else 1100):
			var p: Vector3
			if pine:
				var t := pow(rng.randf(), 0.8)
				var layer := 1.0 - 0.28 * fmod(t * 7.0, 1.0)
				var r := (1.0 - t) * 1.55 * layer * sqrt(rng.randf_range(0.35, 1.0))
				var a := rng.randf() * TAU
				p = Vector3(cos(a) * r, 0.9 + t * 4.8 - r * 0.2, sin(a) * r)
			else:
				var lob: Vector3 = [Vector3(0, 3.9, 0), Vector3(0.8, 3.3, 0.3), Vector3(-0.8, 3.4, -0.2), Vector3(0.1, 3.2, -0.8), Vector3(-0.1, 3.2, 0.8)][i % 5]
				p = lob + Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized() * rng.randf_range(0.75, 1.08) * 1.05
			var u := Vector3(rng.randfn(), rng.randfn() * 0.5, rng.randfn()).normalized() * (0.2 if pine else 0.17)
			var v := u.cross(Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized())
			var shade := clampf((p.y - 1.0) / 4.5, 0, 1)
			var c := leaf.darkened(0.42 * (1.0 - shade)).lightened(rng.randf() * 0.14)
			k.tri(p - u, p + u, p + v * 1.7, c)
			k.tri(p - u, p + v * -1.3, p + u, c)
		return k.build(null)
	if how == "stack":
		k.cone(Vector3(0, 0.6, 0), 0.26, 0.2, 1.2, 6, trunk)
		if kind == 0:
			for i in 3:
				k.cone(Vector3(0, 1.8 + i * 1.1, 0), 1.4 - i * 0.36, 0.0, 1.9, 7, leaf.lightened(i * 0.05))
				if lay() == "winter":
					k.cone(Vector3(0, 2.2 + i * 1.1, 0), 1.05 - i * 0.27, 0.0, 1.35, 7, Color("eef4ff"))
		else:
			var m := SphereMesh.new()
			m.radius = 1.45; m.height = 2.5; m.radial_segments = 7; m.rings = 4
			k.add(m, Transform3D(Basis(), Vector3(0, 2.6, 0)), leaf)
		return k.build(null)
	# weiche Kugelwolken
	k.cone(Vector3(0, 0.8, 0), 0.3, 0.2, 1.6, 10, trunk)
	var balls := [[0, 2.7, 0, 1.25], [0.75, 2.2, 0.35, 0.85], [-0.75, 2.25, 0.2, 0.9], [0.1, 3.5, -0.1, 0.85], [0, 2.1, -0.75, 0.8], [-0.1, 2.0, 0.8, 0.75]]
	if kind == 0:
		balls = []
		for i in 4:
			balls.append([0, 1.4 + i * 0.95, 0, 1.3 - i * 0.29])
	for b: Array in balls:
		var m := SphereMesh.new()
		m.radius = b[3]; m.height = b[3] * (2.0 if kind else 1.5); m.radial_segments = 20; m.rings = 10
		var arr := m.get_mesh_arrays()
		k.add(m, Transform3D(Basis(), Vector3(b[0], b[1], b[2])), leaf)
	var mesh := k.build(null)
	return _soften(mesh)

## Glatte Normalen aus gleichen Punkten
func _soften(mesh: ArrayMesh) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var sum := {}
	for i in v.size():
		var key := Vector3i((v[i] * 200.0).round())
		sum[key] = sum.get(key, Vector3.ZERO) + n[i]
	for i in v.size():
		n[i] = (sum[Vector3i((v[i] * 200.0).round())] as Vector3).normalized()
	a[Mesh.ARRAY_NORMAL] = n
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out

func grass() -> void:
	var n: int = opt("blades", 0)
	if n == 0:
		return
	var k := MeshKit.new()
	var a1 := col("blade", "7fae4a")
	var a2 := col("blade2", "4f8a4c")
	for i in n:
		var x := rng.randf_range(-34, 34)
		var z := rng.randf_range(-30, 18)
		if opt("scene", "battle") == "row":
			x *= 0.4; z = rng.randf_range(-6, 6)
		elif road(x, z) < 1.6 or absf(x - river(z)) < 5.2 or Vector2(x - 17, z + 13).length() < 7.6:
			continue
		var y := h(x, z)
		if absf(h(x + 0.3, z) - y) > 0.25 or absf(h(x, z + 0.3) - y) > 0.25:
			continue
		var c := a1.lerp(a2, rng.randf())
		for j in 3:
			var q := Vector3(x + rng.randf_range(-0.14, 0.14), y - 0.03, z + rng.randf_range(-0.14, 0.14))
			var a := rng.randf() * TAU
			var w := Vector3(cos(a), 0, sin(a)) * 0.035
			k.tri(q - w, q + w, q + Vector3(rng.randf_range(-0.13, 0.13), rng.randf_range(0.18, 0.42), rng.randf_range(-0.13, 0.13)), c)
	put(k.build(null), Vector3.ZERO)

# ---------- Truppen ----------
## Koerperbau: head = Kopfgroesse, leg = Streckung, wide = Breite
func figure(kind: String) -> ArrayMesh:
	if kind in cache:
		return cache[kind]
	var mesh := KGame.build(kind)
	var hd: float = opt("head", 1.0)
	var leg: float = opt("leg", 1.0)
	var wide: float = opt("wide", 1.0)
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var top := mesh.get_aabb().end.y
	if hd != 1.0 or leg != 1.0 or wide != 1.0:
		var neck := top * float(opt("neck", 0.68))
		for i in v.size():
			var p := v[i]
			var on := kind not in ["rider", "ogre"] and p.y > neck and absf(p.x) < 0.34 and absf(p.z) < 0.4 and absf(uv[i].x) < 0.5
			if on:
				p = Vector3(p.x * hd, neck + (p.y - neck) * hd, p.z * hd)
				p.y = p.y - neck + neck * leg
			else:
				p.y *= leg
				p.x *= wide
				p.z *= wide
			v[i] = p
			uv[i].y *= leg
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_TEX_UV] = uv
	var sat: float = opt("sat", 1.0)
	var lum: float = opt("lum", 1.0)
	for i in c.size():
		var g := c[i].get_luminance()
		c[i] = Color(clampf(lerpf(g, c[i].r, sat) * lum, 0, 1), clampf(lerpf(g, c[i].g, sat) * lum, 0, 1), clampf(lerpf(g, c[i].b, sat) * lum, 0, 1))
	arr[Mesh.ARRAY_COLOR] = c
	if vox > 0.0:
		cache[kind] = _voxels(arr, vox)
		return cache[kind]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	cache[kind] = out
	return out

## Ecken auf ein grobes Raster ziehen: wenige grosse Flaechen
func _chunky(mesh: Mesh, s: float) -> ArrayMesh:
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
	var k := MeshKit.new()
	for i in range(0, idx.size(), 3):
		k.tri(v[idx[i]].snappedf(s), v[idx[i + 1]].snappedf(s), v[idx[i + 2]].snappedf(s), c[idx[i]], uv[idx[i]])
	return k.build(null)

func _voxels(arr: Array, s: float) -> ArrayMesh:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
	var cells := {}
	for i in range(0, idx.size(), 3):
		var a := v[idx[i]]; var b := v[idx[i + 1]]; var d := v[idx[i + 2]]
		var n := maxi(1, ceili(maxf(a.distance_to(b), maxf(a.distance_to(d), b.distance_to(d))) / s * 2.0))
		var area := (b - a).cross(d - a).length()
		for x in n + 1:
			for y in n + 1 - x:
				var p := a + (b - a) * x / n + (d - a) * y / n
				var key := Vector3i((p / s).floor())
				if key not in cells:
					cells[key] = {}
				var cc := c[idx[i]].to_rgba32()
				cells[key][cc] = cells[key].get(cc, 0.0) + area / n / n
	var k := MeshKit.new()
	var tone := func(key: Vector3i) -> Color:
		var best := 0; var w := -1.0
		for q: int in cells[key]:
			if cells[key][q] > w:
				w = cells[key][q]; best = q
		return Color.hex(best)
	for key: Vector3i in cells:
		var color: Color = tone.call(key)
		var j := (hash(key) % 100) / 100.0
		color = color.lightened(j * 0.05) if j > 0.5 else color.darkened(j * 0.09)
		_cube(k, cells, key, s, color)
	return k.build(null)

func _cube(k: MeshKit, cells: Dictionary, key: Vector3i, s: float, color: Color) -> void:
	var o0 := Vector3(key) * s
	for f: Array in [[Vector3i.UP, Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)], [Vector3i.DOWN, Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)], [Vector3i(1, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)], [Vector3i(-1, 0, 0), Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)], [Vector3i(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(1, 0, 0)], [Vector3i(0, 0, -1), Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 0)]]:
		if (key + (f[0] as Vector3i)) in cells:
			continue
		var a: Vector3 = o0 + f[1] * s
		var b: Vector3 = a + f[2] * s
		var c: Vector3 = b + f[3] * s
		var d: Vector3 = a + f[3] * s
		k.tri(a, b, c, color)
		k.tri(a, c, d, color)

func squad(kind: String, at: Vector2, n: int, cols: int, yaw: float, gap := 1.25, fight := 0.0, walk := 0.7) -> void:
	var s: float = opt("size", 1.0)
	gap *= opt("gap", 1.0)
	for i in n:
		var q := Vector2((i % cols - (cols - 1) / 2.0) * gap, (i / cols) * -gap)
		q = Vector2(q.x * cos(yaw) + q.y * sin(yaw), -q.x * sin(yaw) + q.y * cos(yaw)) + at
		q += Vector2(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12)) * float(opt("jitter", 1.0))
		put(figure(kind), Vector3(q.x, h(q.x, q.y), q.y), yaw + rng.randf_range(-0.12, 0.12) * float(opt("jitter", 1.0)), s, Vector4(rng.randf() * 6.0, walk, fight, 0) if vox == 0.0 else Vector4.ZERO)

func glow(k: MeshKit, at: Vector3, light: Color, reach: float, power := 1.6) -> void:
	var was := cat
	cat = 8
	put(k.build(null), at, rng.randf() * TAU)
	cat = was
	if reach > 0.0:
		var l := OmniLight3D.new()
		l.light_color = light
		l.light_energy = power
		l.omni_range = reach
		l.omni_attenuation = 0.9
		l.position = at + Vector3(0, 1.3, 0)
		l.visible = false
		l.shadow_enabled = false
		add_child(l)
		l.add_to_group("lamp")

func flame(at: Vector3, s: float, reach: float, power := 1.8) -> void:
	var k := MeshKit.new()
	k.cone(Vector3(0, 0.9 * s, 0), 0.62 * s, 0.0, 1.9 * s, 7, Color("ff8a2a"))
	k.cone(Vector3(0.12 * s, 0.7 * s, 0.3 * s), 0.36 * s, 0.0, 1.3 * s, 6, Color("ffe07a"))
	k.cone(Vector3(-0.35 * s, 0.6 * s, 0.05), 0.25 * s, 0.0, 1.1 * s, 6, Color("ffb03a"))
	glow(k, at, Color("ff9a45"), reach, power)

func crystal(at: Vector3, s: float, color: Color, reach: float) -> void:
	var k := MeshKit.new()
	for i in 5:
		var a := i * 1.3
		k.cone(Vector3(cos(a) * 0.4 * s * float(i > 0), (0.9 - i * 0.12) * s, sin(a) * 0.4 * s * float(i > 0)), 0.24 * s, 0.0, (2.0 - i * 0.25) * s, 5, color.lightened(0.12 * (i % 3)))
	glow(k, at, color, reach, 1.5)

func shroom(at: Vector3, s: float, color: Color, reach: float) -> void:
	var k := MeshKit.new()
	for i in 3:
		var p: Vector3 = [Vector3.ZERO, Vector3(0.65, 0, 0.3), Vector3(-0.5, 0, 0.45)][i] * s
		var q: float = s * [1.0, 0.55, 0.65][i]
		k.cone(p + Vector3(0, 0.55 * q, 0), 0.16 * q, 0.12 * q, 1.1 * q, 6, Color("e9dcff"))
		k.cone(p + Vector3(0, 1.25 * q, 0), 0.75 * q, 0.12 * q, 0.55 * q, 9, color)
	glow(k, at, color, reach, 1.3)

func on(x: float, z: float) -> Vector3:
	return Vector3(x, h(x, z), z)

func wagon(at: Vector3, yaw: float) -> void:
	var k := MeshKit.new()
	var b := col("fence", "8a5f3b")
	k.box(Vector3(0, 0.95, 0), Vector3(1.9, 0.18, 3.2), b)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.95, 1.3, 0), Vector3(0.12, 0.6, 3.2), b.lightened(0.1))
		k.box(Vector3(0, 1.3, s * 1.55), Vector3(1.9, 0.6, 0.12), b.lightened(0.1))
		for z: float in [-1.0, 1.0]:
			var w := CylinderMesh.new()
			w.top_radius = 0.6; w.bottom_radius = 0.6; w.height = 0.16; w.radial_segments = 10
			k.add(w, Transform3D(Basis(Vector3(0, 0, 1), PI / 2), Vector3(s * 1.12, 0.6, z)), Color("4e3322"))
	for i in 5:
		k.box(Vector3(-0.45 + 0.85 * (i % 2), 1.5 + 0.1 * (i % 3), -1.1 + i * 0.5), Vector3(0.75, 0.7, 0.6), [Color("d9b26a"), Color("a4472f"), Color("c79a54")][i % 3])
	k.box(Vector3(0, 0.95, 2.3), Vector3(0.12, 0.12, 1.8), b)
	put(k.build(null), at, yaw, opt("size", 1.0) * 0.95, Vector4.ZERO, _tex("wood"), 0.5)

func forest_fill(n: int, keep: Callable, mix_: Array) -> void:
	cat = 3
	for i in n:
		var x := rng.randf_range(-46, 46)
		var z := rng.randf_range(-42, 16)
		if keep.call(x, z) or absf(x - river(z)) < 6.0:
			continue
		tree(on(x, z) - Vector3(0, 0.05, 0), rng.randf_range(0.9, 1.35), mix_[rng.randi() % mix_.size()])

func winter() -> void:
	ground()
	cat = 2
	fence(Vector2(2, -9.5), 8.0, PI * 0.5)
	house(on(-2.2, -11.6), 0.2, 4.0, 3.0, 2.0, col("roof", "c2563a"))
	house(on(7.0, -9.2), -0.35, 3.6, 2.8, 1.8, col("roof2", "d9a441"))
	house(on(-3.2, -6.6), 0.5, 2.9, 2.4, 1.6, col("roof", "c2563a"))
	tower(on(3.4, -14.0))
	flag(on(-0.6, -3.6), col("blue", "2f63c9"), false)
	flame(on(2.2, -8.2), 0.8, 9.0)
	for p: Vector2 in [Vector2(-1.0, -1.6), Vector2(5.0, -1.6)]:
		flame(on(p.x, p.y) + Vector3(0, 0.1, 0), 0.45, 6.0, 1.3)
	tent(on(-15.5, 1.0), 1.2)
	tent(on(-19.5, 4.6), 1.1)
	flag(on(-12.8, 2.6), col("dark", "7b1fa2"), true)
	forest_fill(330, func(x: float, z: float) -> bool: return Vector2((x - 2.0) / 16.0, (z + 8.0) / 12.5).length() < 1.0 or (z > -7.0 and absf(x) < 21.0), [0, 0, 0, 0, 1])
	cat = 4
	squad("guard", Vector2(2.0, 0.6), 8, 4, 0.0, 1.15, 0.8, 0.0)
	squad("archer", Vector2(-4.9, -2.9), 4, 4, 0.0, 1.1, 0.5, 0.0)
	squad("archer", Vector2(8.6, -3.6), 4, 4, 0.1, 1.1, 0.5, 0.0)
	squad("healer", Vector2(5.0, -5.4), 3, 3, 0.0, 1.3, 0.0, 0.3)
	squad("captain", Vector2(2.0, -4.0), 1, 1, 0.0)
	squad("engineer", Vector2(-0.4, -7.6), 3, 3, 0.4, 1.2, 0.0, 0.6)
	cat = 5
	squad("orc", Vector2(2.2, 4.6), 6, 3, PI, 1.4, 0.9, 0.6)
	squad("undead", Vector2(-6.2, 6.4), 8, 4, PI * 0.85, 1.25, 0.0, 1.0)
	squad("goblin", Vector2(10.2, 5.8), 8, 4, PI * 1.2, 1.2, 0.3, 1.0)
	squad("ogre", Vector2(-11.4, 7.0), 1, 1, PI * 0.72, 1.0, 0.0, 0.8)

func night() -> void:
	ground()
	cat = 2
	var t := on(-10.0, -10.4)
	tower2(t)
	flame(t + Vector3(0, 8.0, 0), 2.3, 24.0, 2.6)
	house(on(-15.0, -6.6), 0.4, 3.4, 2.7, 1.8, col("roof", "c2563a"))
	flame(on(-6.6, -4.4), 0.6, 8.0)
	flag(on(-3.4, -8.8), col("blue", "2f63c9"), false)
	flag(on(17.2, 4.4), col("dark", "7b1fa2"), true)
	for p: Array in [[-17, 5, 1.5, "58f0e0", 9], [13.5, -13, 1.9, "b46bff", 10], [4.6, -13.5, 1.3, "58f0e0", 8], [-1.5, 10.6, 1.0, "58f0e0", 6], [18.6, 9.4, 1.4, "b46bff", 9]]:
		crystal(on(p[0], p[1]), p[2], Color(p[3]), p[4])
	for p: Array in [[-12, 1.8, 1.2, "ff7ad0", 6], [9.8, -10.4, 1.1, "ff7ad0", 6], [-20, -1, 1.5, "7af0a0", 8], [10.5, 10.6, 0.9, "7af0a0", 5], [17.2, -8, 1.2, "ff7ad0", 6], [-8.4, 9.2, 0.8, "ff7ad0", 5]]:
		shroom(on(p[0], p[1]), p[2], Color(p[3]), p[4])
	forest_fill(330, func(x: float, z: float) -> bool: return (x > -21.0 and x < 19.0 and z > -15.5) or road(x, z) < 3.0, [0, 0, 1, 1, 2])
	cat = 4
	squad("archer", Vector2(-3.6, -4.9), 6, 3, 1.0, 1.25, 0.5, 0.0)
	squad("guard", Vector2(3.4, 0.2), 8, 4, 1.45, 1.2, 0.8, 0.2)
	squad("dwarf", Vector2(3.0, 6.0), 6, 3, 1.6, 1.35, 0.8, 0.2)
	squad("captain", Vector2(-1.4, 1.2), 1, 1, 1.4)
	squad("healer", Vector2(-3.4, 5.0), 4, 2, 1.4, 1.3, 0.0, 0.4)
	cat = 5
	squad("imp", Vector2(7.4, 0.4), 8, 4, -1.6, 1.25, 0.9, 0.4)
	squad("orc", Vector2(7.6, 6.2), 6, 3, -1.55, 1.4, 0.9, 0.4)
	squad("darkelf", Vector2(12.6, 2.2), 6, 3, -1.5, 1.3, 0.4, 0.0)
	squad("undead", Vector2(13.0, 7.4), 6, 3, -1.6, 1.3, 0.0, 1.0)

## Wachturm mit offenem Feuerkorb
func tower2(at: Vector3) -> void:
	var k := MeshKit.new()
	var st := col("stone", "a7a29a")
	k.cone(Vector3(0, 0.4, 0), 2.2, 2.0, 0.9, 12, st.darkened(0.12))
	k.cone(Vector3(0, 3.6, 0), 1.85, 1.5, 6.4, 12, st)
	k.cone(Vector3(0, 6.9, 0), 1.5, 2.1, 0.7, 12, st.darkened(0.1))
	for i in 8:
		var a := i * TAU / 8
		k.box(Vector3(cos(a) * 1.85, 7.6, sin(a) * 1.85), Vector3(0.6, 0.8, 0.6), st)
	k.cone(Vector3(0, 7.7, 0), 0.7, 1.3, 0.9, 10, Color("4a4550"))
	k.box(Vector3(0, 4.2, 1.72), Vector3(0.45, 1.0, 0.2), col("window", "ffd879"))
	k.box(Vector3(0, 1.2, 1.86), Vector3(0.9, 1.7, 0.25), col("beam", "6d4a30"))
	put(k.build(null), at, 0.5, 1, Vector4.ZERO, _tex("stone"), 0.5)

func woods() -> void:
	ground()
	cat = 2
	wagon(on(1.0, way(1.0)), PI * 0.5 - 0.35)
	wagon(on(9.6, way(9.6)), PI * 0.5 + 0.1)
	flag(on(14.6, way(14.6) - 2.6), col("dark", "7b1fa2"), true)
	forest_fill(620, func(x: float, z: float) -> bool: return absf(z - way(x)) < 6.4 or (z > way(x) and z - way(x) < 13.5 and absf(x) < 15.0) or z > 11.5 or (z < way(x) and way(x) - z < 9.6 and x > -11.0 and x < 6.0), [0, 1, 2, 2, 2, 1])
	cat = 3
	for p: Vector2 in [Vector2(-14.0, 9.0), Vector2(14.8, 9.6), Vector2(-9.0, -8.6), Vector2(0.6, -9.6)]:
		tree(on(p.x, p.y), 0.95, 2 if p.x < 0.0 else 1)
	cat = 4
	squad("wolf", Vector2(-3.4, way(-3.4) + 5.2), 6, 3, 2.35, 1.3, 0.7, 0.8)
	squad("cat", Vector2(5.8, way(5.8) + 5.6), 6, 3, PI, 1.25, 0.6, 0.8)
	squad("hare", Vector2(-8.6, way(-8.6) + 4.6), 4, 2, 2.0, 1.3, 0.0, 1.0)
	squad("archer", Vector2(-3.6, way(-3.6) - 7.4), 6, 3, 0.35, 1.25, 0.5, 0.0)
	squad("wolf_beast", Vector2(1.6, way(1.6) + 3.9), 1, 1, PI * 0.95, 1.0, 0.9, 0.5)
	squad("captain", Vector2(-10.6, way(-10.6) - 1.2), 1, 1, PI * 0.5)
	cat = 5
	squad("goblin", Vector2(-3.4, way(-3.4) + 0.6), 6, 3, -0.6, 1.2, 0.8, 0.4)
	squad("goblin", Vector2(5.4, way(5.4) + 1.2), 6, 3, 0.0, 1.2, 0.8, 0.4)
	squad("orc", Vector2(13.4, way(13.4)), 4, 2, -PI * 0.5, 1.45, 0.4, 0.9)
	squad("ogre", Vector2(-0.6 + 6.4, way(5.8) - 4.0), 1, 1, -0.7, 1.0, 0.8, 0.3)

func battle() -> void:
	match lay():
		"winter": winter(); return
		"night": night(); return
		"forest": woods(); return
	ground()
	cat = 2
	bridge()
	var v := Vector2(17, -13)
	fence(v, 7.6, PI * 0.62)
	house(Vector3(14, h(14, -16), -16), 0.25, 4.0, 3.0, 2.0, col("roof", "c2563a"))
	house(Vector3(20.2, h(20, -12.5), -12.5), -0.5, 3.6, 2.8, 1.8, col("roof2", "d9a441"))
	house(Vector3(15.5, h(15, -9.8), -9.8), 0.1, 3.0, 2.5, 1.7, col("roof", "c2563a"))
	tower(Vector3(19, h(19, -17), -17.5))
	flag(Vector3(16.8, h(17, -12.6), -12.6), col("blue", "2f63c9"), false)
	# Lager der Horde vorn rechts
	tent(Vector3(20.5, h(20.5, -0.5), -0.5), 1.0)
	tent(Vector3(24.5, h(24.5, 3), 1.5), 1.2)
	flag(Vector3(18.4, h(18, 0.4), 0.4), col("dark", "7b1fa2"), true)
	cat = 3
	for i in 420:
		var x := rng.randf_range(-48, 48)
		var z := rng.randf_range(-44, 14)
		if road(x, z) < 3.2 or absf(x - river(z)) < 6.2 or Vector2(x - 17, z + 13).length() < 9.6:
			continue
		if z > -21.5 and not (x < -21 or x > 27):
			continue
		if h(x, z) > 1.5:
			continue
		tree(Vector3(x, h(x, z) - 0.05, z), rng.randf_range(0.85, 1.25), [0, 0, 1, 1, 1, 2][rng.randi() % 6])
	for p: Vector3 in [Vector3(-11.5, 0, -17), Vector3(-8.7, 0, -18.6), Vector3(-13, 0, -14.6), Vector3(1, 0, -17.6), Vector3(9.2, 0, -5.5), Vector3(7.7, 0, -7.4), Vector3(-20, 0, 9.5), Vector3(24.5, 0, -4.4)]:
		tree(Vector3(p.x, h(p.x, p.z) - 0.05, p.z), 0.95, [1, 0, 2][absi(int(p.x)) % 3])
	cat = 7
	grass()
	if not opt("troops", true):
		return
	cat = 4
	var e := PI * 0.5
	squad("guard", Vector2(-0.6, 6.0), 10, 5, e, 1.2, 0.8, 0.3)
	squad("dwarf", Vector2(-0.8, -1.9), 6, 3, e, 1.45, 0.8, 0.3)
	squad("archer", Vector2(-5.4, -11.0), 8, 4, 0.75, 1.4, 0.5, 0.0)
	squad("healer", Vector2(-8.6, 3.2), 4, 2, e, 1.3, 0.0, 0.5)
	squad("captain", Vector2(-5.2, 0.6), 1, 1, e, 1.0, 0.0, 0.0)
	squad("rider", Vector2(-4.9, 9.0), 4, 2, e, 2.0, 0.0, 1.0)
	flag(Vector3(-6.0, h(-6, -1.2), -1.2), col("blue", "2f63c9"), false)
	cat = 5
	squad("goblin", Vector2(3.5, 6.0), 10, 5, -e, 1.2, 0.9, 0.5)
	squad("orc", Vector2(4.0, -1.9), 6, 3, -e, 1.5, 0.9, 0.5)
	squad("undead", Vector2(10.2, 7.6), 6, 3, -e, 1.35, 0.0, 1.0)
	squad("ogre", Vector2(9.8, 0.6), 1, 1, -e, 1.0, 0.7, 0.4)
	squad("darkelf", Vector2(15.2, 4.0), 4, 2, -e, 1.4, 0.4, 0.2)

func row() -> void:
	ground()
	cat = 7
	grass()
	var ks: Array = opt("kinds", ["guard", "archer", "dwarf", "healer", "rider", "goblin", "orc", "undead", "ogre"])
	var x := 0.0
	var xs := []
	for k: String in ks:
		var w: float = {"rider": 2.5, "ogre": 3.6}.get(k, 1.75)
		xs.append(x + w / 2); x += w
	for i in ks.size():
		cat = 5 if ks[i] in KGame.DARK else 4
		put(figure(ks[i]), Vector3(xs[i] - x / 2, 0, 0), 0.45, 1.0, Vector4(0.6, 0.5, 0, 0) if vox == 0.0 else Vector4.ZERO)

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	o = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	var out: String = a[1]
	noise.seed = 4; noise.frequency = 0.05; noise.fractal_octaves = 3
	rng.seed = 11
	vox = opt("vox", 0.0)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = col("sky", "a9d3ea")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = col("ambient", "b8cbe8")
	env.ambient_light_energy = opt("ambient_e", 0.55)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(opt("sun_pitch", -48), opt("sun_yaw", -38), 0)
	sun.light_color = col("sun", "fff0d2")
	sun.light_energy = opt("sun_e", 0.9)
	sun.shadow_enabled = not (opt("snap", 0.0) > 0.0 and opt("scene", "battle") == "row")
	sun.directional_shadow_max_distance = 120
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_bias = 0.12
	sun.shadow_normal_bias = 2.5
	sun.shadow_blur = opt("shadow_blur", 1.0)
	add_child(sun)
	if opt("scene", "battle") == "row": row()
	elif opt("scene", "battle") == "sprite": pass
	else: battle()
	var cam := Camera3D.new()
	add_child(cam)
	var is_row: bool = opt("scene", "battle") == "row"
	var look := Vector3(opt("look_x", 3.0), 0, opt("look_z", -3.2)) if not is_row else Vector3(0, 1.55, 0)
	var pitch: float = deg_to_rad(opt("pitch", 42.0) if not is_row else 14.0)
	var yaw: float = deg_to_rad(opt("cam_yaw", 0.0) if not is_row else 0.0)
	var dist: float = opt("dist", 46.0) if not is_row else 40.0
	cam.position = look + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	cam.look_at(look)
	cam.far = 300
	if opt("ortho", false) or is_row:
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = opt("view", 27.0) if not is_row else opt("row_view", 5.0)
	else:
		cam.fov = opt("fov", 34.0)
	if opt("scene", "battle") == "sprite":
		await _sprites(cam, out)
		get_tree().quit()
		return
	for p: int in opt("passes", [0, 1, 2, 3, 4]):
		get_viewport().msaa_3d = Viewport.MSAA_4X if p in [0, 1, 5] and opt("msaa", true) else Viewport.MSAA_DISABLED
		for m in mats:
			m.set_shader_parameter("pass_no", p)
		env.background_color = col("sky", "a9d3ea") if p < 2 else Color.BLACK
		for l in get_tree().get_nodes_in_group("lamp"):
			l.visible = p == 6
		sun.visible = p != 6
		if p == 6:
			env.ambient_light_energy = 0.0
		if p == 5:
			env.ambient_light_energy = 0.0
			sun.light_energy = 1.0
			sun.light_color = Color.WHITE
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [out, p])
	get_tree().quit()

## Einzelne Figuren vor leerem Grund, fuer Pixelfiguren
func _sprites(cam: Camera3D, out: String) -> void:
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 5.0
	var env := (get_child(0) as WorldEnvironment).environment
	env.background_color = Color.MAGENTA
	for kind: String in KGame.KINDS:
		for f: Array in [["l", -PI * 0.36], ["r", PI * 0.36]]:
			for q: Array in [["a", 0.0, 0.0], ["b", 1.0, 0.0], ["c", 0.0, 1.0]]:
				var n := put(figure(kind), Vector3.ZERO, f[1], 1.0, Vector4(1.5, q[1], q[2], 0))
				var c := Vector3(0, 1.5, 0)
				var pit := deg_to_rad(float(opt("pitch", 28.0)))
				cam.position = c + Vector3(0, sin(pit), cos(pit)) * 30
				cam.look_at(c)
				for p: int in [0, 1]:
					(n.material_override as ShaderMaterial).set_shader_parameter("pass_no", p)
					for i in 2:
						await RenderingServer.frame_post_draw
					var im := get_viewport().get_texture().get_image()
					im.save_png("%s_%s_%s_%s_%d.png" % [out, kind, f[0], q[0], p])
				n.free()
