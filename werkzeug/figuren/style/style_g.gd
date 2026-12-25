extends StyleBase
## G: Papierdiorama. Flache Aufsteller mit weissem Schnittrand, geschichtete Kartonhuegel.

func _init() -> void:
	cell = 0.5
	man_size = 1.24
	tree_gap = 2.6
	tree_spin = false
	post_gap = 1.0
	M.merge({hip = 0.85, sho = 1.4, hc = 1.72, hr = 0.2, sw = 0.33, lw = 0.15, lr = 0.11, ar = 0.085, waist = 0.2, chest = 0.3, sides = 8, stride = 0.0, eyes = true}, true)
	G.merge({grass = Color("93c08f"), grass2 = Color("a3cb94"), wood = Color("7fb0a0"), high = Color("dbe4bd"), dirt = Color("e0b48a"), road = Color("ecca98"), cliff = Color("d8cfe0"), cliff2 = Color("c3b8d2"), shore = Color("f6e6cf"), bed = Color("5f8fae")}, true)
	P.merge({skin = Color("f2c29c"), red = Color("cf3f55"), steel = Color("b9c9d6"), steel2 = Color("93a9bb"), brass = Color("f2bd57"), wood = Color("8f6a56"), leather = Color("7a5650"), linen = Color("f3e6c8"), hair = Color("e2853a"), green = Color("4fa888"), blue = Color("3a6fb8"), white = Color("fffaf0"),
		goblin = Color("9cc45a"), ogre = Color("a58bb0"), delf = Color("a99ace"), dark = Color("4a4258"), purple = Color("7a54a0"), bone = Color("fff2d8"), leaf_a = Color("f0a0b8"), leaf_b = Color("b49ade"), bark = Color("9a7480"), cap = Color("e0607c"), roof = Color("4f86c8"), crystal = Color("74d6e0")}, true)
	H.merge({layers = 1, lip = 0.05, roof = [Color("e89a74")], wall = Color("fff6e4"), wall2 = Color("fff6e4"), beam = Color("a9705a"), stone = Color("cdd2dc"), sides = 6, rh = 2.7}, true)
	L.merge({bg = Color("b7d3d6"), amb = Color("dfe6f6"), amb_e = 0.44, rot = Vector3(-50, -40, 0), sun = Color("fff6e8"), sun_e = 0.38, blur = 2.5}, true)


const LAYERS := [Color("a3cb94"), Color("b5d293"), Color("cbd993"), Color("e0d593"), Color("ecc48f"), Color("e8ab94"), Color("d99ab0"), Color("b89ac6"), Color("9a9fd0")]


func shape(h: float, _p: Vector2) -> float:
	var t := (h + 0.45) / 0.8
	return 0.8 * (floorf(t) + smoothstep(0.88, 1.0, t - floorf(t)))


func ground(p: Vector2, y: float, _up: float) -> Color:
	var c := super(p, y, 1.0)
	if y > 0.6 and world.road(p) > 2.0:
		c = LAYERS[clampi(roundi(y / 0.8), 0, 8)]
	return c


func texture() -> Texture2D:
	return grain()


func paint() -> String:
	return "col *= 0.93 + 0.12 * texture(tex, p2 * 2.0).r; col *= mix(0.86, 1.04, wn.y * 0.5 + 0.5);"


func paint_ground() -> String:
	return """
	col *= 0.90 + 0.16 * texture(tex, wp.xz * 1.1).r;
	// Steile Stellen zeigen die Kartonlagen mit weissem Schnittrand
	float ly = (wp.y + 0.06 * sin(wp.x * 1.7 + wp.z)) * 1.25;
	float n = mod(floor(ly), 6.0);
	vec3 sheet = n < 1.0 ? vec3(0.71, 0.82, 0.58) : n < 2.0 ? vec3(0.86, 0.84, 0.58) : n < 3.0 ? vec3(0.93, 0.74, 0.54) : n < 4.0 ? vec3(0.90, 0.63, 0.58) : n < 5.0 ? vec3(0.80, 0.58, 0.70) : vec3(0.68, 0.58, 0.78);
	float f = fract(ly);
	sheet *= 0.80 + 0.22 * f;
	sheet = mix(sheet, vec3(1.0, 0.985, 0.95), smoothstep(0.76, 0.80, f));
	col = mix(col, sheet, smoothstep(0.93, 0.8, wn.y));
"""


func paint_water() -> String:
	return """
	float d = 1.15 - abs(UV.y) / 4.0 + 0.09 * sin(UV.x * 0.9 + UV.y) + 0.04 * sin(UV.x * 2.3);
	col = vec3(0.70, 0.88, 0.88);
	if (d > 0.3) col = vec3(0.47, 0.72, 0.82);
	if (d > 0.62) col = vec3(0.38, 0.55, 0.78);
	if (d > 0.9) col = vec3(0.34, 0.42, 0.70);
	float e = min(min(abs(d - 0.3), abs(d - 0.62)), abs(d - 0.9));
	col = mix(vec3(0.97), col, smoothstep(0.012, 0.03, e));
	col *= 0.92 + 0.14 * texture(tex, wp.xz * 1.1).r;
"""


func outline(anim: bool) -> Material:
	return hull(0.032, Color("fffdf6"), anim) if anim else null


func soldier(k: StyleKit, kind: String) -> void:
	super(k, kind)
	for i in k.v.size():
		k.v[i].z *= 0.16
		var s := signf(k.n[i].z) if absf(k.n[i].z) > 0.05 else 1.0
		k.n[i] = Vector3(k.n[i].x * 0.25, 0.35, s).normalized()
		k.o[i] = Vector3(k.o[i].x, k.o[i].y, k.o[i].z * 0.25).normalized()
	k.box(Vector3(0, 0.02, 0), Vector3(0.7, 0.05, 0.3), P.white)


func card(k: StyleKit, poly: Array, col: Color, yaw: float, thick := 0.06, at := Vector3.ZERO) -> void:
	var t := Transform3D(Basis(Vector3.UP, yaw), at)
	var big := []
	var mid := Vector2.ZERO
	for p: Vector2 in poly:
		mid += p / poly.size()
	for p: Vector2 in poly:
		big.append(p + (p - mid).normalized() * 0.09)
	k.extrude(big, thick, P.white, t)
	k.extrude(poly, thick + 0.05, col, t)


func disc(r: float, squash := 1.0) -> Array:
	var poly := []
	for i in 16:
		var d := Vector2.from_angle(i * TAU / 16)
		poly.append(Vector2(d.x, d.y * squash) * r)
	return poly


## Laub als gekreuzte Scheiben
func blob(k: StyleKit, at: Vector3, r: float, col: Color) -> void:
	for i in 2:
		card(k, disc(r, 0.75), col.darkened(0.07 * i), 0.3 + i * PI / 2, 0.08, at)


func trees() -> Array[Mesh]:
	var out: Array[Mesh] = []
	for v in 3:
		var k := kit()
		for a: float in [0.0, PI / 2]:
			var dark := 0.08 if a > 0 else 0.0
			k.extrude([Vector2(-0.13, 0), Vector2(0.13, 0), Vector2(0.1, 1.7), Vector2(-0.1, 1.7)], 0.08, P.wood.darkened(dark), Transform3D(Basis(Vector3.UP, a), Vector3.ZERO))
			if v == 0:
				for i in 3:
					var y := 0.8 + i * 1.0
					var r := 1.2 - i * 0.27
					card(k, [Vector2(-r, y), Vector2(r, y), Vector2(0, y + 1.65)], [Color("2f7f86"), Color("3f969c"), Color("5cb0a8")][i].darkened(dark), a, 0.07 + i * 0.05)
			else:
				var c: Color = Color("a48fd6") if v == 1 else Color("ee9ab0")
				card(k, disc(1.2, 1.0 if v == 1 else 1.25), c.darkened(dark), a, 0.06, Vector3(0, 2.5, 0))
				k.extrude(disc(0.65), 0.18, c.lightened(0.22).darkened(dark), Transform3D(Basis(Vector3.UP, a), Vector3(0, 2.7, 0)))
		out.append(k.build(material(false)))
	return out


# Papierstreifen mit gezackter Oberkante
func fence(k: StyleKit, ring: Array) -> void:
	for i in range(1, ring.size()):
		var a: Vector3 = ring[i - 1]
		var b: Vector3 = ring[i]
		var yaw := atan2(-(b - a).z, (b - a).x)
		var w := a.distance_to(b) / 2.0
		var t := Transform3D(Basis(Vector3.UP, yaw), (a + b) / 2.0)
		for j in 2:
			var x0 := -w + j * w
			k.extrude([Vector2(x0 + 0.02, 0), Vector2(x0 + w - 0.02, 0), Vector2(x0 + w - 0.02, 1.15), Vector2(x0 + w / 2, 1.55), Vector2(x0 + 0.02, 1.15)], 0.05, P.white, t)
			k.extrude([Vector2(x0 + 0.08, 0), Vector2(x0 + w - 0.08, 0), Vector2(x0 + w - 0.08, 1.1), Vector2(x0 + w / 2, 1.42), Vector2(x0 + 0.08, 1.1)], 0.09, Color("c98a6c"), t)
		k.beam(a + Vector3(0, 0.6, 0), b + Vector3(0, 0.6, 0), 0.13, 0.13, P.wood)


func walls(k: StyleKit, len_x: float, w: float, wh: float) -> void:
	k.box(Vector3(0, wh / 2, 0), Vector3(len_x, wh, w), H.wall)


func ridge(k: StyleKit, length: float, y: float, _w: float) -> void:
	k.beam(Vector3(-length / 2, y - 0.02, 0), Vector3(length / 2, y - 0.02, 0), 0.3, 0.06, P.white)


func finial(_k: StyleKit, _y: float) -> void:
	pass


func rock(k: StyleKit) -> void:
	k.faceted = true
	k.lathe([Vector2(0.6, -0.1), Vector2(0.45, 0.35), Vector2(0, 0.6)], 5, Color("d5dadb"))
