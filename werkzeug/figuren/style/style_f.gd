extends StyleBase
## F: handgeformter Ton, Engobe und Glasur. Alpha 0 = glasiert.

func _init() -> void:
	cell = 0.75
	man_size = 1.2
	tree_gap = 2.5
	post_gap = 0.72
	M.merge({hip = 0.58, sho = 1.12, hc = 1.42, hr = 0.215, sw = 0.33, lw = 0.15, lr = 0.15, ar = 0.105, waist = 0.25, chest = 0.31, depth = 0.85, sides = 8, stride = 0.5}, true)
	var clay := Color("bd7048")
	var slip := Color("ecdcbc")
	G.merge({grass = Color("a08a58"), grass2 = Color("7f9468"), wood = Color("66806a"), high = Color("a99a62"), dirt = Color("c98a5e"), road = Color("dcb28a"), cliff = Color("8f4a30"), cliff2 = Color("b05f3d"), shore = Color("d9a77c"), bed = Color("4a3a34")}, true)
	P.merge({skin = Color("dc9468"), red = Color("8f1f2c", 0), steel = Color("cfd0c4"), steel2 = Color("a9a594"), brass = Color("e0a04a"), wood = Color("6b3a28"), leather = Color("7a4028"), linen = slip, hair = Color("a8502c"), green = Color("4f9a78", 0), blue = Color("2a5a9c", 0), white = slip,
		goblin = Color("8f9a3c"), ogre = Color("8a6a70"), delf = Color("a893a8"), dark = Color("2b2326", 0), purple = Color("5a2f5e", 0), bone = slip, hair_e = Color("e8c87c"), hair_w = slip, leaf_a = Color("c0607c", 0), leaf_b = Color("6f6aa8", 0), bark = Color("8a4a30"), cap = Color("b03a4a", 0), roof = Color("2a5a9c", 0), crystal = Color("58d0cc")}, true)
	H.merge({layers = 3, bulge = 0.12, lip = 0.14, roof = [Color("8a4a30"), Color("a8593a"), clay], wall = slip, wall2 = Color("d8b48c"), beam = Color("6b3a28"), stone = Color("b98a68"), sides = 12, rh = 2.4}, true)
	L.merge({bg = Color("caa588"), amb = Color("e2d2d0"), amb_e = 0.46, rot = Vector3(-38, -58, 0), sun = Color("ffe6c8"), sun_e = 0.66, blur = 2.2}, true)


func texture() -> Texture2D:
	return grain()


func paint() -> String:
	return """
	float a = texture(tex, p2 * mix(0.35, 0.8, soldier)).r;
	float dots = step(0.76, texture(tex, p2 * 1.7).r);
	col *= 0.80 + 0.38 * a;
	col = mix(col, vec3(0.35, 0.18, 0.13), dots * 0.35 * step(0.3, tag));
	col *= mix(0.72, 1.06, wn.y * 0.5 + 0.5);
	// Glasur glaenzt, roher Ton nicht
	vec3 r = reflect(-wv, normalize(wn + (a - 0.5) * 0.25));
	float gl = smoothstep(0.80, 0.9, dot(r, normalize(vec3(-0.6, 0.62, 0.5))));
	col += vec3(0.95, 0.9, 0.85) * gl * 0.5 * (1.0 - step(0.1, tag));
"""


func paint_ground() -> String:
	return """
	float a = texture(tex, wp.xz * 0.14).r;
	float comb = texture(tex, vec2(wp.x * 0.05 + a * 0.12, wp.z * 0.5)).g;
	col *= 0.70 + 0.32 * a + 0.26 * comb;
	col = mix(col, vec3(0.42, 0.22, 0.15), step(0.77, texture(tex, wp.xz * 0.6).r) * 0.4);
"""


func paint_water() -> String:
	return """
	float a = texture(tex, UV * vec2(0.06, 0.12)).r;
	col = mix(vec3(0.62, 0.80, 0.70), vec3(0.08, 0.38, 0.46), smoothstep(0.0, 0.8, deep + (a - 0.5) * 0.7));
	vec2 c = UV * 0.9 + a * 1.5;
	vec2 f = abs(fract(vec2(c.x + 0.5 * floor(c.y), c.y)) - 0.5);
	col *= 1.0 - 0.22 * smoothstep(0.475, 0.5, max(f.x, f.y));
	col += vec3(0.9) * smoothstep(0.62, 0.7, texture(tex, UV * vec2(0.03, 0.09) + 0.4).r) * 0.3;
"""


func lump(p: Vector3, a: float, f: float) -> Vector3:
	return p + Vector3(sin(p.y * f + p.z * f * 0.7), sin(p.x * f * 1.1 + p.z * f) * 0.6, sin(p.y * f * 0.9 + p.x * f)) * a


func soldier(k: StyleKit, kind: String) -> void:
	super(k, kind)
	k.bend(func(p: Vector3) -> Vector3: return lump(p, 0.016, 9.0))


func plinth(k: StyleKit) -> void:
	var r: float = M.lw * 1.4 + 0.16
	k.lathe([Vector2(r, -0.02), Vector2(r + 0.04, 0.03), Vector2(r - 0.04, 0.07), Vector2(0, 0.08)], 9, Color("a85d3b"))


func _wobble(k: StyleKit, from: int) -> void:
	for i in range(from, k.v.size()):
		k.v[i] = lump(k.v[i], 0.06, 1.7)


func longhouse(k: StyleKit) -> void:
	var from := k.v.size()
	super(k)
	_wobble(k, from)


func tower(k: StyleKit) -> void:
	var from := k.v.size()
	super(k)
	_wobble(k, from)


func trees() -> Array[Mesh]:
	var out: Array[Mesh] = []
	for v in 3:
		var k := kit()
		k.lathe([Vector2(0.34, 0), Vector2(0.2, 0.35), Vector2(0.2, 1.4)], 8, P.bark)
		var g: Color = [Color("3f7a70", 0), Color("a86a94", 0), Color("7f9a5c", 0)][v]
		if v == 1:
			for i in 7:
				var a := i * 2.4
				k.ball(Vector3(cos(a) * 0.62, 1.8 + i * 0.22, sin(a) * 0.62), S * (0.72 - i * 0.03), [g.darkened(0.3), g.darkened(0.15), g, g, g.lightened(0.1)], 8, 4)
		else:
			for i in 4:
				var r := 1.15 - i * 0.24
				k.lathe([Vector2(0, 0), Vector2(r * 0.8, 0.02), Vector2(r, 0.25), Vector2(r * 0.85, 0.55), Vector2(r * 0.5, 0.85), Vector2(0, 0.95)], 9, [g.darkened(0.35), g.darkened(0.3), g, g, g.lightened(0.08), g], Transform3D(Basis(), Vector3(0.05 * (i % 2), 0.9 + i * 0.72, 0)))
		k.bend(func(p: Vector3) -> Vector3: return lump(p, 0.05, 3.1))
		out.append(k.build(material(false)))
	return out


# Wall aus gestapelten Tonwuelsten
func fence(k: StyleKit, ring: Array) -> void:
	for i in range(1, ring.size()):
		var a: Vector3 = ring[i - 1]
		var b: Vector3 = ring[i]
		for j in 4:
			var r := 0.24 - j * 0.022
			var y := 0.12 + j * 0.34
			k.rod(a + Vector3(0, y + 0.04 * sin((i - 1) * 1.7 + j), 0), b + Vector3(0, y + 0.04 * sin(i * 1.7 + j), 0), r, r, [Color("8f4a30"), Color("a8593a"), Color("bd7048"), Color("ecdcbc")][j], 8)
		if i % 3 == 0:
			k.ball(b + Vector3(0, 1.45, 0), Vector3(0.2, 0.26, 0.2), P.blue, 8, 5)


func ridge(k: StyleKit, length: float, y: float, _w: float) -> void:
	for i in 13:
		var x := lerpf(-length / 2 + 0.2, length / 2 - 0.2, i / 12.0)
		k.ball(Vector3(x, y + 0.02, 0), Vector3(0.36, 0.2, 0.24), P.blue if i % 2 else P.white, 8, 4)
