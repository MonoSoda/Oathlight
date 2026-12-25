extends StyleBase
## D: geerdet realistisch. Natuerliche Proportionen, gedeckte Farben, Gras, Dunst, lange Schatten.

func _init() -> void:
	cell = 0.62
	man_size = 1.14
	tree_gap = 2.4
	post_gap = 0.85
	M.merge({hip = 0.92, sho = 1.45, hc = 1.66, hr = 0.12, sw = 0.235, lw = 0.1, lr = 0.078, ar = 0.056, waist = 0.165, chest = 0.215, depth = 0.68, sides = 8}, true)
	G.merge({grass = Color("5f6b38"), grass2 = Color("85814a"), wood = Color("4a4a2c"), high = Color("8a8558"), dirt = Color("7d6646"), road = Color("8f7854"), cliff = Color("6f695e"), cliff2 = Color("8e8778"), shore = Color("7f7355"), bed = Color("3f4536")}, true)
	P.merge({skin = Color("b9855f"), red = Color("7c1f2c"), steel = Color("8f9496", 0), steel2 = Color("767b7d", 0), brass = Color("a88347", 0), wood = Color("5e4630", 0.5), leather = Color("45301f"), linen = Color("b8a985"), hair = Color("8a5f30"), hair2 = Color("5e3a24"), green = Color("4a6b50"), blue = Color("2f4f86"), plaid = Color("75593a"), white = Color("cfc4a6"), goblin = Color("6d7f3c"), ogre = Color("7a6d74"), delf = Color("7d7394"), dark = Color("2b2930", 0), purple = Color("4a3358"), bone = Color("c9bd9c"), leaf_a = Color("9a6a94"), leaf_b = Color("6a6a94"), bark = Color("54484a", 0.5), cap = Color("94485a"), roof = Color("46587c", 0.5), crystal = Color("6fc4d0"), lamp = Color("f0c070"), hair_e = Color("d6c08a"), hair_w = Color("d2ced6")}, true)
	H.merge({layers = 1, bulge = 0.06, lip = 0.45, roof = [Color("8c7448", 0.5)], wall = Color("a89773"), wall2 = Color("8a7857"), beam = Color("4a3827", 0.5), stone = Color("8a867c"), sides = 20, rh = 3.7, wh = 1.55, sag = 0.28}, true)
	L.merge({bg = Color("c9c2ae"), amb = Color("9fb0cc"), amb_e = 0.5, rot = Vector3(-24, -66, 0), sun = Color("ffdfb0"), sun_e = 1.0, fog = 0.0028, fog_col = Color("cdc6b2"), blur = 1.4}, true)


func texture() -> Texture2D:
	return grain()


func paint() -> String:
	return """
	float g = texture(tex, p2 * 0.9).r;
	float s = texture(tex, p2 * vec2(1.1, 0.16)).g;
	float metal = 1.0 - step(0.25, tag);
	col *= mix(0.72 + 0.56 * g, 0.45 + 1.1 * s, step(0.25, tag) * step(tag, 0.75) * (1.0 - soldier));
	col *= mix(1.0, mix(0.68, 1.05, smoothstep(0.0, 1.2, op.y)), soldier);
	float spec = pow(max(dot(reflect(-wv, wn), normalize(vec3(-0.75, 0.55, 0.35))), 0.0), 10.0);
	col += vec3(1.0, 0.9, 0.72) * spec * metal * 0.55;
"""


func paint_ground() -> String:
	return """
	vec3 t = texture(tex, wp.xz * 0.55).rgb;
	float m = texture(tex, wp.xz * 0.047).r;
	if (wn.y < 0.8) t.r = texture(tex, vec2(wp.x + wp.z, wp.y * 2.6) * 0.16).r;
	col *= (0.68 + 0.64 * t.r) * (0.72 + 0.56 * m);
"""


func paint_water() -> String:
	return """
	float a = texture(tex, UV * vec2(0.07, 0.19) + vec2(TIME * 0.02, 0.0)).r;
	col = mix(vec3(0.30, 0.42, 0.38), vec3(0.14, 0.20, 0.32), smoothstep(0.0, 0.7, deep));
	col = mix(col, vec3(0.72, 0.72, 0.66), smoothstep(0.5, 0.78, a) * 0.3);
	col = mix(col, vec3(0.6, 0.58, 0.48), smoothstep(0.1, 0.0, deep) * 0.6);
"""


func rock(k: StyleKit) -> void:
	k.faceted = true
	k.lathe([Vector2(0.62, -0.2), Vector2(0.58, 0.2), Vector2(0.36, 0.5), Vector2(0, 0.56)], 7, G.cliff2, Transform3D(Basis.from_scale(Vector3(1, 1, 0.75)), Vector3.ZERO))


## Laubwerk aus kleinen Blattkarten, Umriss aus Dreiecken statt Transparenz
func trees() -> Array[Mesh]:
	var out: Array[Mesh] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for v in 3:
		var k := kit()
		var trunk := Color("54442f", 0.5)
		if v < 2:
			k.lathe([Vector2(0.34, -0.1), Vector2(0.2, 0.4), Vector2(0.15, 2.2)], 7, trunk)
			for i in 4:
				var a := i * 1.7
				k.rod(Vector3(0, 1.3 + i * 0.2, 0), Vector3(cos(a) * 1.0, 2.5 + i * 0.25, sin(a) * 1.0), 0.09, 0.04, trunk, 5)
		else:
			k.lathe([Vector2(0.2, -0.1), Vector2(0.05, 4.6)], 6, trunk)
		var g: Color = [Color("4f6a4a"), Color("7a5c78"), Color("2f4a48")][v]
		var core: Color = g.darkened(0.45)
		if v < 2:
			for b: Array in [[Vector3(0, 3.1, 0), 1.2], [Vector3(0.8, 2.7, 0.3), 0.75], [Vector3(-0.8, 2.8, -0.2), 0.75]]:
				k.ball(b[0], Vector3(1, 0.85, 1) * b[1] * 0.82, core, 7, 4)
		for i in (330 if v < 2 else 230):
			var at: Vector3
			var out_n: Vector3
			if v < 2:
				var b: Array = [[Vector3(0, 3.1, 0), 1.3], [Vector3(0.85, 2.7, 0.3), 0.95], [Vector3(-0.85, 2.8, -0.2), 0.95], [Vector3(0.1, 2.7, -0.85), 0.9]][i % 4]
				out_n = Vector3(rng.randfn(), rng.randfn() * 0.9 + 0.15, rng.randfn()).normalized()
				at = b[0] + out_n * b[1] * rng.randf_range(0.75, 1.02) * Vector3(1, 0.85, 1)
			else:
				var t := pow(rng.randf(), 1.3)
				var a := rng.randf() * TAU
				out_n = Vector3(cos(a), 0.45, sin(a)).normalized()
				at = Vector3(cos(a) * (1 - t) * 1.25, 0.9 + t * 4.0 , sin(a) * (1 - t) * 1.25) * Vector3(1, 1, 1)
			var side := out_n.cross(Vector3(rng.randfn(), rng.randfn(), rng.randfn())).normalized()
			var fwd := side.cross(out_n)
			if v == 2:
				side = Vector3.UP.cross(out_n).normalized()
				fwd = (Vector3(out_n.x, -0.5, out_n.z)).normalized()
			var r := rng.randf_range(0.19, 0.31) * (1.0 if v < 2 else 1.3)
			var c := g.lerp(g.lightened(0.28), rng.randf()).darkened(0.25 * clampf(1.0 - (at.y - 1.6) / 2.0, 0, 1))
			for q: Array in [[-side * r, side * r, fwd * r * 1.5], [-side * r * 0.9 - fwd * r * 0.3, side * r * 0.9 - fwd * r * 0.3, -fwd * r * 1.3]]:
				k.face([at + q[0], at + q[1], at + q[2] + out_n * 0.08], [out_n, out_n, out_n], [out_n, out_n, out_n], [c, c, c])
		var m := (material(false) as ShaderMaterial).duplicate() as ShaderMaterial
		m.shader = m.shader.duplicate()
		m.shader.code = m.shader.code.replace("specular_disabled", "specular_disabled, cull_disabled").replace("void fragment() {", "void fragment() {\n\tNORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);")
		out.append(k.build(m))
	return out


func blob(k: StyleKit, at: Vector3, r: float, col: Color) -> void:
	k.ball(at, Vector3(0.86, 0.62, 0.86) * r, col.darkened(0.5), 8, 5)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(at.x * 100 + at.z * 37)
	for i in int(95 * r):
		var o := Vector3(rng.randfn(), rng.randfn() + 0.15, rng.randfn()).normalized()
		var p := at + o * r * rng.randf_range(0.8, 1.0) * Vector3(1, 0.74, 1)
		var side := o.cross(Vector3(rng.randfn(), rng.randfn(), rng.randfn())).normalized() * rng.randf_range(0.2, 0.34)
		var fwd := side.cross(o)
		var c := col.lerp(col.lightened(0.3), rng.randf()).darkened(0.3 * clampf(0.5 - o.y, 0, 1))
		for f: float in [1.0, -1.0]:
			k.face([p - side, p + side, p + fwd * 1.6 + o * 0.08], [o * f, o * f, o * f], [o, o, o], [c, c, c])
			k.face([p - side, p + side, p - fwd * 1.3], [o * f, o * f, o * f], [o, o, o], [c, c, c])


func tuft() -> Array:
	var k := kit()
	for i in 9:
		var a := i * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		var w := d.cross(Vector3.UP) * 0.035
		var b := d * 0.09 * (i % 3)
		var c := Color("77763f").lerp(Color("a0965a"), (i % 4) / 4.0)
		k.face([b - w, b + w, b + d * 0.16 + Vector3(0, 0.3 + 0.07 * (i % 3), 0)], [Vector3.UP, Vector3.UP, Vector3.UP], [d, d, d], [c.darkened(0.35), c.darkened(0.35), c])
	var m := (material(false) as ShaderMaterial).duplicate() as ShaderMaterial
	m.shader = m.shader.duplicate()
	m.shader.code = m.shader.code.replace("specular_disabled", "specular_disabled, cull_disabled").replace("void fragment() {", "void fragment() {\n\tNORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);")
	return [k.build(m), 9000, false]


# Flechtzaun
func fence(k: StyleKit, ring: Array) -> void:
	for i in ring.size():
		var g: Vector3 = ring[i]
		k.rod(g - Vector3(0, 0.3, 0), g + Vector3(0.03 * sin(i * 5.0), 1.5 + 0.15 * sin(i * 3.1), 0.03 * cos(i * 4.0)), 0.075, 0.06, H.beam.lightened(0.12), 6)
		if i > 0:
			var q: Vector3 = ring[i - 1]
			var out_n := (g - q).cross(Vector3.UP).normalized() * 0.07
			for j in 8:
				var y := 0.12 + j * 0.155
				var s := 1.0 if (i + j) % 2 else -1.0
				k.beam(q + Vector3(0, y, 0) - out_n * s, g + Vector3(0, y + 0.02 * sin(i * 3.0 + j), 0) + out_n * s, 0.05, 0.12, Color("7a6242", 0.5).darkened(0.08 * (j % 3)))
