extends StyleBase
## E: gedrechselte, bemalte Holzfiguren und Sperrholzschichten.

const RAW := Color("dcb27c", 0.5)

func _init() -> void:
	cell = 0.5
	man_size = 1.3
	tree_gap = 2.8
	post_gap = 0.66
	M.merge({hip = 0.46, sho = 0.96, hc = 1.29, hr = 0.215, sw = 0.33, lw = 0.1, lr = 0.1, ar = 0.075, waist = 0.27, chest = 0.3, depth = 1.0, sides = 10, eyes = true}, true)
	G.merge({grass = Color("93a660"), grass2 = Color("a3b26a"), wood = Color("7c9465"), high = Color("b3b775"), dirt = Color("d2a56e"), road = Color("e3bd88"), cliff = Color("c99c66"), cliff2 = Color("b98d5c", 0.5), shore = Color("e3bd88"), bed = Color("5d8fa3")}, true)
	P.merge({skin = Color("e8c391", 0.5), red = Color("b0303a", 0.5), steel = Color("9fb0b8", 0.5), steel2 = Color("748791", 0.5), brass = Color("e0a93f", 0.5), wood = Color("8d5f38", 0.5), leather = Color("70452a", 0.5), linen = Color("efdfbb", 0.5), hair = Color("cf7f2e", 0.5), hair2 = Color("8c4f2a", 0.5), green = Color("4f8f62", 0.5), blue = Color("35669f", 0.5), white = Color("f6ecd2", 0.5),
		goblin = Color("8aa544", 0.5), ogre = Color("93798f", 0.5), delf = Color("8f80a8", 0.5), dark = Color("40343c", 0.5), purple = Color("6b3f78", 0.5), bone = Color("f0e4c4", 0.5), hair_e = Color("f0d68c", 0.5), hair_w = Color("f0ebe0", 0.5), leaf_a = Color("d08aa0", 0.5), leaf_b = Color("8f7fb8", 0.5), bark = Color("a97a4c", 0.5), cap = Color("c04a58", 0.5), roof = Color("35669f", 0.5)}, true)
	H.merge({layers = 1, lip = 0.12, roof = [Color("b9683f", 0.5)], wall = RAW, wall2 = Color("c89a63", 0.5), beam = Color("8d5f38", 0.5), stone = Color("c9a878", 0.5), sides = 18, rh = 2.6}, true)
	L.merge({bg = Color("e9dcc6"), amb = Color("f0e4d4"), amb_e = 0.46, rot = Vector3(-46, -46, 0), sun = Color("fff0d8"), sun_e = 0.48, blur = 2.0}, true)


func shape(h: float, _p: Vector2) -> float:
	if h < 0.35:
		return h
	var t := (h - 0.35) / 0.95
	return 0.35 + 0.95 * (floorf(t) + smoothstep(0.86, 1.0, t - floorf(t)))


func texture() -> Texture2D:
	return grain()


const GRAIN := """
	float g1 = texture(tex, q * vec2(1.0, 0.07)).g;
	float g2 = texture(tex, q * vec2(0.16, 0.02) + 0.37).r;
	float ring = abs(fract(g2 * 7.0 + q.x * 0.35) - 0.5) * 2.0;
	col *= 0.78 + 0.30 * g1 + 0.12 * ring;
	col = mix(col, vec3(0.78, 0.58, 0.36) * (0.8 + 0.3 * g1), 0.12);
"""

func paint() -> String:
	return "vec2 q = p2 * mix(0.55, 1.5, soldier);" + GRAIN + """
	float gl = pow(max(dot(reflect(-wv, wn), normalize(vec3(-0.55, 0.7, 0.45))), 0.0), 9.0);
	col += vec3(1.0, 0.93, 0.8) * gl * 0.2;
	col *= mix(0.86, 1.05, wn.y * 0.5 + 0.5);
"""


func paint_ground() -> String:
	return "vec2 q = wp.zx * 0.42;" + GRAIN + """
	// Schnittkanten der Schichten
	float cut = smoothstep(0.86, 0.72, wn.y) * step(0.3, wp.y);
	float ply = step(0.5, fract(wp.y * 4.2));
	vec3 edge = mix(vec3(0.86, 0.67, 0.44), vec3(0.55, 0.36, 0.2), ply) * (0.85 + 0.25 * texture(tex, vec2(wp.x + wp.z, wp.y * 6.0) * 0.4).r);
	col = mix(col, edge, cut);
"""


func paint_water() -> String:
	return """vec2 q = UV.yx * 0.42; col = mix(vec3(0.46, 0.74, 0.74), vec3(0.25, 0.46, 0.66), step(0.38, deep));
	float w = fract(UV.y * 0.8 + sin(UV.x * 1.6) * 0.16);
	col = mix(col, col * 0.62, smoothstep(0.0, 0.05, w) * smoothstep(0.17, 0.12, w));""" + GRAIN


# Kegelfuss statt Beinen
func legs(k: StyleKit, thigh: Color, _shin: Color, _shoe: Color) -> void:
	var r: float = M.waist * 1.15
	k.lathe([Vector2(0, 0), Vector2(r * 1.05, 0), Vector2(r * 1.15, 0.03), Vector2(r * 1.15, 0.09), Vector2(r * 0.85, 0.12), Vector2(r * 0.88, 0.16), Vector2(r * 1.0, M.hip)], 14, [RAW, RAW, RAW, RAW, RAW, thigh, thigh])


func skirt(k: StyleKit, col: Color, _longer: float) -> void:
	var r: float = M.waist * 1.15
	k.lathe([Vector2(r * 0.95, M.hip * 0.62), Vector2(r * 1.08, M.hip * 0.64), Vector2(r * 1.06, M.hip + 0.04), Vector2(r * 0.9, M.hip + 0.05)], 14, col)


# Rumpf mit gedrehten Rillen
func torso(k: StyleKit, cols: Array, belt: Color, _bands: int) -> void:
	var prof := []
	var cs := []
	var h: float = (M.sho - M.hip - 0.06) / 4.0
	for i in 4:
		var a: float = M.hip + 0.05 + h * i
		var r: float = M.chest * [0.92, 1.0, 1.02, 0.92][i]
		var c: Color = belt if i == 0 else cols[i % 2]
		prof.append_array([Vector2(r - 0.02, a), Vector2(r, a + h * 0.18), Vector2(r, a + h * 0.86)])
		cs.append_array([c.darkened(0.35), c, c])
	prof.append_array([Vector2(M.chest * 0.62, M.sho + 0.03), Vector2(M.chest * 0.34, M.sho + 0.07), Vector2(0, M.sho + 0.08)])
	cs.append_array([cols[0], RAW, RAW])
	k.lathe(prof, 14, cs)


func tabard(k: StyleKit, col: Color) -> void:
	k.box(Vector3(0, lerpf(M.hip, M.sho, 0.5), M.chest * 0.95), Vector3(M.chest * 0.6, (M.sho - M.hip) * 0.55, 0.08), col)


func trees() -> Array[Mesh]:
	var out: Array[Mesh] = []
	var k := kit()
	k.lathe([Vector2(0.5, 0), Vector2(0.5, 0.14), Vector2(0.14, 0.18), Vector2(0.14, 0.9)], 12, RAW)
	var prof := [Vector2(0, 0.85)]
	for i in 6:
		var r := 1.2 - i * 0.19
		var y := 0.85 + i * 0.58
		prof.append_array([Vector2(r, y), Vector2(r, y + 0.16), Vector2(r * 0.72, y + 0.57)])
	prof.append(Vector2(0, 4.5))
	k.lathe(prof, 12, Color("4f8a7c", 0.5))
	k.ball(Vector3(0, 4.5, 0), S * 0.14, P.brass, 8, 5)
	out.append(k.build(material(false)))
	k = kit()
	k.lathe([Vector2(0.5, 0), Vector2(0.5, 0.14), Vector2(0.15, 0.18), Vector2(0.13, 1.4)], 12, RAW)
	# Zwei gesteckte Scheiben
	for a: float in [0.0, PI / 2]:
		var poly := []
		for i in 14:
			poly.append(Vector2.from_angle(i * TAU / 14) * 1.35)
		k.extrude(poly, 0.26, RAW, Transform3D(Basis(Vector3.UP, a), Vector3(0, 2.6, 0)), Color("9a86bd", 0.5))
	out.append(k.build(material(false)))
	k = kit()
	k.lathe([Vector2(0.45, 0), Vector2(0.45, 0.14), Vector2(0.15, 0.18), Vector2(0.13, 1.3)], 12, RAW)
	k.lathe([Vector2(0.14, 1.2), Vector2(0.7, 1.5), Vector2(1.08, 2.2), Vector2(1.08, 2.32), Vector2(1.02, 2.36), Vector2(1.08, 2.4), Vector2(0.98, 2.9), Vector2(0.55, 3.45), Vector2(0, 3.6)], 12, Color("d98f9c", 0.5))
	out.append(k.build(material(false)))
	return out


func blob(k: StyleKit, at: Vector3, r: float, col: Color) -> void:
	k.lathe([Vector2(0, -r * 0.6), Vector2(r * 0.75, -r * 0.5), Vector2(r, -r * 0.15), Vector2(r, 0.0), Vector2(r * 0.94, 0.04), Vector2(r, 0.08), Vector2(r * 0.8, r * 0.45), Vector2(r * 0.3, r * 0.68), Vector2(0, r * 0.7)], 14, col, Transform3D(Basis(), at))


# Latten wie aus einem Spielzeugzaun
func fence(k: StyleKit, ring: Array) -> void:
	for i in range(1, ring.size()):
		var a: Vector3 = ring[i - 1]
		var b: Vector3 = ring[i]
		var yaw := atan2(-(b - a).z, (b - a).x)
		var poly := [Vector2(-0.21, -0.1), Vector2(0.21, -0.1), Vector2(0.21, 1.15), Vector2(0, 1.5), Vector2(-0.21, 1.15)]
		k.extrude(poly, 0.14, RAW, Transform3D(Basis(Vector3.UP, yaw), (a + b) / 2.0), P.blue if i % 2 else P.white)
		for y: float in [0.35, 0.95]:
			k.beam(a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.2, 0.13, P.wood)


func walls(k: StyleKit, len_x: float, w: float, wh: float) -> void:
	for i in 4:
		k.box(Vector3(0, wh * (i + 0.5) / 4, 0), Vector3(len_x, wh / 4 - 0.05, w), RAW if i % 2 else Color("c89a63", 0.5))
	k.box(Vector3(0, wh / 2, 0), Vector3(len_x - 0.1, wh, w - 0.1), P.wood)


func ridge(k: StyleKit, length: float, y: float, _w: float) -> void:
	k.rod(Vector3(-length / 2 - 0.2, y, 0), Vector3(length / 2 + 0.2, y, 0), 0.2, 0.2, RAW, 10)
	for x: float in [-1.0, 1.0]:
		k.ball(Vector3(x * (length / 2 + 0.25), y, 0), S * 0.28, P.brass, 10, 6)


func rock(k: StyleKit) -> void:
	k.rbox(Vector3(0, 0.2, 0), Vector3(0.9, 0.7, 0.75), G.cliff2, Basis(), 0.6, 10, 6)
