extends StyleBase
## B: bemalte Tabletop-Miniaturen auf Rundbasen, Modellbaugelaende.

func _init() -> void:
	cell = 0.75
	man_size = 1.16
	post_gap = 0.5
	tree_gap = 2.5
	M.merge({hip = 0.52, sho = 1.02, hc = 1.38, hr = 0.29, sw = 0.35, lw = 0.16, lr = 0.145, ar = 0.115, waist = 0.27, chest = 0.34, depth = 0.8, sides = 9, lift = 0.1, stride = 0.8, eyes = true}, true)
	G.merge({grass = Color("6fa63c"), grass2 = Color("93bf4a"), wood = Color("4f8a38"), high = Color("a8c258"), dirt = Color("b98f5c"), road = Color("cfa66c"), cliff = Color("8b8f98"), cliff2 = Color("b4b6b8"), shore = Color("d3b985"), bed = Color("5f7d74")}, true)
	P.merge({skin = Color("e9a878"), red = Color("cf2440"), steel = Color("b9c4cf", 0), steel2 = Color("8f9dab", 0), brass = Color("f0bb3c", 0), leather = Color("7a4a2a"), hair = Color("eca12f"), green = Color("3fae6a"), blue = Color("2c66d6"), plaid = Color("b8763a"), linen = Color("f0e2bd")}, true)
	H.merge({layers = 1, bulge = 0.42, lip = 0.42, roof = [Color("c9954a", 0.5)], wall = Color("f0dcae"), wall2 = Color("d9b57c"), beam = Color("8a5a34", 0.5), stone = Color("a9adb5"), sides = 18, rh = 2.7}, true)
	L.merge({bg = Color("cfdde0"), amb = Color("dfe6f2"), amb_e = 0.52, rot = Vector3(-55, -42, 0), sun = Color("fff4e2"), sun_e = 0.5, blur = 2.5}, true)


func texture() -> Texture2D:
	return grain()


# Trockenbuersten: Kanten oben heller, Vertiefungen dunkler
func paint() -> String:
	return """
	float up = wn.y * 0.5 + 0.5;
	col *= mix(0.74, 1.1, up);
	if (tag < 0.75 && tag > 0.25) col *= 0.8 + 0.4 * texture(tex, p2 * vec2(0.5, 0.12)).g;
	float gloss = pow(max(dot(reflect(-wv, wn), normalize(vec3(-0.5, 0.75, 0.45))), 0.0), 14.0);
	col += vec3(1.0) * gloss * mix(0.65, 0.1, step(0.25, tag));
	col = mix(col, col * 1.25 + 0.05, pow(1.0 - max(dot(wn, wv), 0.0), 2.5) * 0.7);
"""


func paint_ground() -> String:
	return "float f = texture(tex, wp.xz * 0.55).r; col *= 0.72 + 0.5 * f; col = mix(col, col * vec3(1.12, 1.1, 0.7), step(0.62, texture(tex, wp.xz * 0.31 + 0.3).r) * 0.5);"


func paint_water() -> String:
	return """col = mix(vec3(0.40,0.84,0.78), vec3(0.16,0.38,0.70), smoothstep(0.0, 0.75, deep));
	float w = texture(tex, UV * vec2(0.05, 0.13) + TIME * 0.01).r;
	col += vec3(0.35) * smoothstep(0.58, 0.66, w) * 0.6; col = mix(col, vec3(0.95), step(deep, 0.09));"""


func plinth(k: StyleKit) -> void:
	k.lathe([Vector2(0.47, 0), Vector2(0.5, 0.03), Vector2(0.45, 0.1), Vector2(0, 0.1)], 16, [Color("2f2a28"), Color("2f2a28"), Color("2f2a28"), Color("2f2a28")])
	k.lathe([Vector2(0.42, 0.09), Vector2(0.38, 0.125), Vector2(0, 0.13)], 12, Color("6d8f3a"))


func rock(k: StyleKit) -> void:
	k.rbox(Vector3(0, 0.15, 0), Vector3(1.1, 0.8, 0.9), G.cliff2, Basis(Vector3.UP, 0.4), 0.7, 10, 6)


func trees() -> Array[Mesh]:
	var out: Array[Mesh] = []
	for v in 3:
		var k := kit()
		k.lathe([Vector2(0.4, 0), Vector2(0.24, 0.3), Vector2(0.2, 1.6)], 9, Color("8a5f3c", 0.5))
		var g: Color = [Color("3f9f8a"), Color("b06fd0"), Color("2f7f96")][v]
		var parts: Array = [[Vector3(0, 2.4, 0), 1.25], [Vector3(0.7, 2.0, 0.4), 0.8], [Vector3(-0.75, 2.1, 0.2), 0.8], [Vector3(0, 3.3, -0.1), 0.85]]
		if v == 2:
			parts = [[Vector3(0, 1.7, 0), 1.2], [Vector3(0, 2.7, 0), 0.98], [Vector3(0, 3.6, 0), 0.72], [Vector3(0, 4.25, 0), 0.42]]
		for b: Array in parts:
			k.ball(b[0], S * b[1], [g.darkened(0.3), g.darkened(0.2), g.darkened(0.05), g, g.lightened(0.12), g.lightened(0.2), g.lightened(0.2)], 11, 6)
		out.append(k.build(material(false)))
	return out


func tuft() -> Array:
	var k := kit()
	for p: Vector3 in [Vector3(0, 0.08, 0), Vector3(0.2, 0.05, 0.1), Vector3(-0.15, 0.05, 0.16)]:
		k.ball(p, Vector3(0.2, 0.2, 0.2), Color("5f9a35"), 6, 4)
	k.ball(Vector3(0.08, 0.28, 0.05), S * 0.06, Color("f2d24a"), 5, 3)
	return [k.build(material(false)), 380, true]


func fence(k: StyleKit, ring: Array) -> void:
	for i in ring.size():
		var g: Vector3 = ring[i]
		var tall := 1.45 + 0.14 * sin(i * 2.3)
		k.lathe([Vector2(0.25, -0.2), Vector2(0.24, tall - 0.18), Vector2(0.15, tall), Vector2(0, tall + 0.04)], 8, [H.beam, H.beam, H.beam.lightened(0.4), H.beam.lightened(0.45)], Transform3D(Basis(), g))


func walls(k: StyleKit, len_x: float, w: float, wh: float) -> void:
	k.rbox(Vector3(0, wh / 2, 0), Vector3(len_x + 0.2, wh + 0.4, w + 0.2), H.wall, Basis(), 0.2, 20, 6)
	for i in 5:
		for z: float in [-1.0, 1.0]:
			k.rod(Vector3(lerpf(-len_x / 2 + 0.3, len_x / 2 - 0.3, i / 4.0), 0, z * (w / 2 + 0.05)), Vector3(lerpf(-len_x / 2 + 0.3, len_x / 2 - 0.3, i / 4.0), wh, z * (w / 2 + 0.05)), 0.15, 0.13, H.beam, 7)


func ridge(k: StyleKit, length: float, y: float, _w: float) -> void:
	k.rod(Vector3(-length / 2 - 0.15, y + 0.02, 0), Vector3(length / 2 + 0.15, y + 0.02, 0), 0.27, 0.27, H.roof[0].darkened(0.18), 9, true)
	for i in 4:
		var x := lerpf(-length / 2 + 0.6, length / 2 - 0.6, i / 3.0)
		k.rod(Vector3(x - 0.05, y + 0.02, 0), Vector3(x + 0.05, y + 0.02, 0), 0.33, 0.33, H.beam, 9)
