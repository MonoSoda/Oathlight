extends StyleBase
## C: Glasfenster. Farbige Scherben in dunklen Bleiruten, leuchtende Juwelenfarben, gestufte Huegel.

func _init() -> void:
	cell = 0.62
	man_size = 1.12
	tree_gap = 2.7
	post_gap = 1.1
	M.merge({hip = 0.95, sho = 1.55, hc = 1.85, hr = 0.18, sw = 0.33, lw = 0.14, lr = 0.1, ar = 0.08, waist = 0.17, chest = 0.31, depth = 0.55, sides = 7}, true)
	G.merge({grass = Color("3f9a72"), grass2 = Color("86b456"), wood = Color("2a6a72"), high = Color("a8c060"), dirt = Color("d9a24c"), road = Color("eec46e"), cliff = Color("6a4a9a"), cliff2 = Color("9a68b4"), shore = Color("f0dc9a"), bed = Color("2a3f8f")}, true)
	P.merge({skin = Color("f0b98a"), red = Color("c8203a"), steel = Color("b9d4e6"), steel2 = Color("7fa2c0"), brass = Color("f2b632"), wood = Color("7a4a34"), leather = Color("6b3a30"), linen = Color("f4e6c0"), hair = Color("e2762a"), green = Color("2fa06a"), blue = Color("2456c4"), white = Color("fff6dc"), goblin = Color("92c832"), ogre = Color("a06a9c"), delf = Color("9a86d0"), dark = Color("3a2a50"), purple = Color("7a34a4"), leaf_a = Color("e868a8"), leaf_b = Color("9a5cd8"), bark = Color("7a4a6a"), roof = Color("2456c4")}, true)
	H.merge({layers = 1, bulge = 0.0, lip = 0.22, roof = [Color("2f6ac8")], wall = Color("f6e2a8"), wall2 = Color("f2b632"), beam = Color("7a3a34"), stone = Color("9ab4c8"), sides = 12, rh = 2.8}, true)
	L.merge({bg = Color("1c2340"), amb = Color("dcd6f0"), amb_e = 0.6, rot = Vector3(-48, -48, 0), sun = Color("fff2d8"), sun_e = 0.46}, true)


func shape(h: float, _p: Vector2) -> float:
	if h < 0.5:
		return h
	var t := (h - 0.5) / 1.15
	return 0.5 + 1.15 * (floorf(t) + smoothstep(0.72, 1.0, t - floorf(t)))


func ground(p: Vector2, y: float, up: float) -> Color:
	var c := super(p, y, up)
	var e := minf(world.road(p), maxf(1.0, p.distance_to(StylePreview.VILLAGE) - 9.0))
	c.a = clampf(maxf(e, smoothstep(0.92, 0.8, up) * 4.0) / 4.0, 0, 1)
	return c


## R, B = Zufall je Stein, G = Fuge
func texture() -> Texture2D:
	var n := 14
	var size := 336
	var pts := []
	var rnd := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for i in n * n:
		pts.append(Vector2(rng.randf_range(0.08, 0.92), rng.randf_range(0.08, 0.92)))
		rnd.append(Vector2(rng.randf(), rng.randf()))
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	for y in size:
		for x in size:
			var p := Vector2(x, y) * n / size
			var c := p.floor()
			var best := 9.0
			var next := 9.0
			var id := 0
			for j in range(-1, 2):
				for i in range(-1, 2):
					var q := c + Vector2(i, j)
					var k := posmod(int(q.y), n) * n + posmod(int(q.x), n)
					var d: Vector2 = (q + pts[k] - p).abs()
					var e := d.length()
					if e < best:
						next = best
						best = e
						id = k
					elif e < next:
						next = e
			img.set_pixel(x, y, Color(rnd[id].x, smoothstep(0.05, 0.13, next - best), rnd[id].y))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func paint() -> String:
	return """
	vec3 t = texture(tex, p2 * mix(0.17, 0.62, soldier)).rgb;
	col *= 0.80 + 0.45 * t.r;
	col += (t.b - 0.5) * vec3(0.10, 0.0, -0.10);
	col = mix(vec3(0.09, 0.08, 0.13), col, mix(t.g, 0.6 + 0.4 * t.g, soldier));
"""


func paint_ground() -> String:
	return """
	vec3 t = texture(tex, wp.xz * 0.078).rgb;
	if (wn.y < 0.72) t = texture(tex, vec2(wp.x + wp.z, wp.y) * 0.078).rgb;
	// Wege und Dorfplatz als helle Scheiben mit Bleirand
	float e = tag * 4.0;
	if (e < 1.8) col = mix(vec3(0.93, 0.72, 0.36), vec3(0.96, 0.84, 0.56), t.b);
	else if (e < 2.05) col = vec3(0.10, 0.09, 0.14);
	col *= 0.72 + 0.32 * t.r;
	col += (t.b - 0.5) * vec3(0.12, 0.03, -0.12);
	col = mix(vec3(0.09, 0.08, 0.13), col, t.g);
"""


func paint_water() -> String:
	return """
	vec3 t = texture(tex, vec2(UV.x * 0.07, UV.y * 0.16)).rgb;
	float w = sin(UV.y * 2.1 + sin(UV.x * 0.55 + TIME * 0.4) * 1.5);
	col = mix(vec3(0.16, 0.22, 0.66), vec3(0.16, 0.62, 0.78), smoothstep(-0.5, 0.6, w + (t.b - 0.5)));
	col = mix(col, vec3(0.62, 0.92, 0.92), smoothstep(0.75, 0.85, w) * 0.8);
	col *= 0.75 + 0.6 * t.r;
	float seam = smoothstep(0.10, 0.03, abs(w));
	col = mix(vec3(0.07, 0.07, 0.14), col, min(t.g, 1.0 - seam * 0.9));
	col = mix(vec3(0.07, 0.07, 0.14), col, smoothstep(0.03, 0.09, deep));
"""


func shade() -> String:
	return "void light() { DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * mix(0.25, 1.0, smoothstep(0.22, 0.3, dot(NORMAL, LIGHT))) / PI; }"


func outline(anim: bool) -> Material:
	return hull(0.032 if anim else 0.055, Color("16141f"), anim)


func trees() -> Array[Mesh]:
	var out: Array[Mesh] = []
	var k := kit()
	k.lathe([Vector2(0.16, 0), Vector2(0.14, 0.7)], 6, P.wood)
	var g := Color("1f7a78")
	k.lathe([Vector2(0, 0.5), Vector2(0.62, 0.9), Vector2(0.8, 1.8), Vector2(0.62, 3.2), Vector2(0.3, 4.5), Vector2(0, 5.3)], 9, [g, g, g, g.lightened(0.12), g.lightened(0.12), g])
	out.append(k.build(material(false), outline(false)))
	k = kit()
	k.rod(Vector3(0, 0, 0), Vector3(0.15, 2.9, 0), 0.2, 0.13, P.wood, 6)
	g = Color("b04fa8")
	for b: Array in [[Vector3(0.1, 3.3, 0), 1.7], [Vector3(-0.3, 3.75, 0.2), 1.15]]:
		k.lathe([Vector2(0, -0.12), Vector2(b[1] * 0.85, -0.1), Vector2(b[1], 0.15), Vector2(b[1] * 0.7, 0.5), Vector2(0, 0.66)], 11, [g.darkened(0.4), g.darkened(0.3), g, g.lightened(0.12), g.lightened(0.18)], Transform3D(Basis(), b[0]))
	out.append(k.build(material(false), outline(false)))
	return out


# Gitterzaun aus gekreuzten Latten
func fence(k: StyleKit, ring: Array) -> void:
	for i in ring.size():
		var g: Vector3 = ring[i]
		k.box(g + Vector3(0, 0.75, 0), Vector3(0.24, 1.7, 0.24), P.blue)
		k.box(g + Vector3(0, 1.65, 0), Vector3(0.36, 0.16, 0.36), P.brass)
		if i > 0:
			var q: Vector3 = ring[i - 1]
			k.beam(q + Vector3(0, 0.15, 0), g + Vector3(0, 1.35, 0), 0.08, 0.13, H.beam)
			k.beam(q + Vector3(0, 1.35, 0), g + Vector3(0, 0.15, 0), 0.08, 0.13, H.beam)
			k.beam(q + Vector3(0, 1.42, 0), g + Vector3(0, 1.42, 0), 0.12, 0.14, P.red)


func roof_prof(w: float, h: float, y: float) -> Array:
	var pts := [Vector2(w - 0.05, y - 0.22)]
	for i in 6:
		pts.append(Vector2(lerpf(w, 0.14, i / 5.0), y + h * i / 5.0))
	return pts


func roof_cols(n: int) -> Array:
	var c := []
	for i in n:
		c.append([P.brass, Color("2f6ac8"), Color("3f8ad8"), Color("2456c4"), Color("3f8ad8"), Color("1f3f94")][i % 6])
	return c


func walls(k: StyleKit, len_x: float, w: float, wh: float) -> void:
	k.box(Vector3(0, wh / 2, 0), Vector3(len_x, wh, w), H.wall)
	k.box(Vector3(0, 0.45, 0), Vector3(len_x + 0.08, 0.3, w + 0.08), P.red)
	for i in 6:
		for z: float in [-1.0, 1.0]:
			k.lathe([Vector2(0.17, 0), Vector2(0.13, wh)], 7, P.brass, Transform3D(Basis(), Vector3(lerpf(-len_x / 2, len_x / 2, i / 5.0), 0, z * (w / 2 + 0.25))))


func ridge(k: StyleKit, length: float, y: float, _w: float) -> void:
	k.box(Vector3(0, y + 0.05, 0), Vector3(length + 0.1, 0.22, 0.34), P.blue)
	for x: float in [-1.0, 1.0]:
		k.lathe([Vector2(0.24, 0), Vector2(0.1, 0.2), Vector2(0.26, 0.5), Vector2(0, 0.8)], 8, P.brass, Transform3D(Basis(), Vector3(x * length / 2, y + 0.1, 0)))
