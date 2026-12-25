extends StyleBase
## A: verfeinertes Low-Poly, Facetten, warmes Abendlicht.

func _init() -> void:
	cell = 1.15
	jitter = 0.18
	faceted_ground = true
	G.merge({grass = Color("7c9a41"), grass2 = Color("a9b24f"), wood = Color("58793a"), cliff = Color("8f7d62"), cliff2 = Color("b39c78"), road = Color("c0a06c"), dirt = Color("bd9d63")}, true)
	P.merge({red = Color("b8263c"), green = Color("4aa06c"), blue = Color("2f66c8")}, true)
	L.merge({bg = Color("e6c79c"), amb = Color("93a7d8"), amb_e = 0.42, rot = Vector3(-34, -56, 0), sun = Color("ffd49a"), sun_e = 0.82}, true)


func kit() -> StyleKit:
	var k := StyleKit.new()
	k.faceted = true
	k.speck = 0.1
	return k


func paint() -> String:
	return "col *= mix(1.0, mix(0.72, 1.08, smoothstep(0.0, 1.5, op.y)), soldier); col += vec3(0.14, 0.09, 0.03) * pow(1.0 - max(dot(wn, wv), 0.0), 3.0);"


func trees() -> Array[Mesh]:
	var out: Array[Mesh] = []
	for v in 3:
		var k := kit()
		if v == 0:
			k.lathe([Vector2(0.24, 0), Vector2(0.14, 1.3)], 5, P.wood)
			for i in 4:
				var y := 0.8 + i * 0.95
				var r := 1.45 - i * 0.32
				var g := Color("1f5a63").lerp(Color("55b095"), i / 3.0)
				k.lathe([Vector2(0, y + 0.18), Vector2(r, y - 0.05), Vector2(r * 0.42, y + 0.85), Vector2(0, y + 1.5)], 7, [g.darkened(0.3), g, g, g.lightened(0.1)], Transform3D(Basis(Vector3.UP, i * 0.6), Vector3.ZERO))
		else:
			k.rod(Vector3(0, 0, 0), Vector3(0.1, 1.7, 0), 0.26, 0.15, P.wood, 5)
			k.rod(Vector3(0.08, 1.2, 0), Vector3(0.8, 2.2, 0.2), 0.12, 0.08, P.wood, 5)
			var g := Color("9a6fc4") if v == 1 else Color("e08aa8")
			for b: Array in [[Vector3(0, 2.7, 0), 1.3], [Vector3(0.95, 2.35, 0.25), 0.85], [Vector3(-0.8, 2.3, 0.35), 0.8], [Vector3(0.1, 2.4, -0.8), 0.85]]:
				k.ball(b[0], Vector3(1, 0.85, 1) * b[1], [g.darkened(0.35), g.darkened(0.2), g, g.lightened(0.1), g.lightened(0.18)], 7, 4)
		out.append(k.build(material(false)))
	return out


func tuft() -> Array:
	var k := kit()
	for i in 5:
		var a := i * 2.4
		var d := Vector3(cos(a), 0, sin(a))
		k.lathe([Vector2(0.06, 0), Vector2(0, 0.45)], 3, Color("8fae4a"), Transform3D(Basis(d.cross(Vector3.UP), -0.4), d * 0.08))
	return [k.build(material(false)), 700, false]
