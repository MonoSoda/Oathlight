class_name Foliage
extends RefCounted
## Belaubte Baeume fuer die Grafikstufen Hoch und Ultra. Gleiche Groesse und Farbe wie die schlichten,
## nur mit unregelmaessiger Krone und einzelnen Blaettern. UV.x = 1 heisst Rinde, UV.y = 1 heisst loses Blatt.

const BARK := Color("6b4d31")


class Leafy:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()

	func tri(p: Array, normals: Array, color: Color, kind := Vector2.ZERO) -> void:
		var flip: bool = (p[1] - p[0]).cross(p[2] - p[0]).dot(normals[0] + normals[1] + normals[2]) > 0.0
		for i: int in ([0, 2, 1] if flip else [0, 1, 2]):
			v.append(p[i])
			n.append(normals[i])
			c.append(color)
			uv.append(kind)
			uv2.append(Vector2.ZERO)

	## Flaeche der Krone mit weichem Uebergang und dunklen Falten
	func face(p: Array, mid: Vector3) -> void:
		var flip: bool = (p[1][0] - p[0][0]).cross(p[2][0] - p[0][0]).dot(p[0][1] + p[1][1] + p[2][1]) > 0.0
		for i: int in ([0, 2, 1] if flip else [0, 1, 2]):
			var tone: float = 1.0 - float(p[i][2])
			v.append(mid + p[i][0])
			n.append(p[i][1])
			c.append(Color(tone, tone, tone))
			uv.append(Vector2.ZERO)
			uv2.append(Vector2.ZERO)

	## Karte mit Blaettern, von beiden Seiten sichtbar
	func card(at: Vector3, x: Vector3, y: Vector3, out: Vector3, tone: float, plot: Vector2, glow := 1.0) -> void:
		var pts := [at - x - y, at + x - y, at + x + y, at - x + y]
		var spots := [Vector2(0, 0), Vector2(3, 0), Vector2(3, 3), Vector2(0, 3)]
		for i: int in [0, 1, 2, 0, 2, 3]: # der Shader zeichnet beide Seiten
			v.append(pts[i])
			n.append((out + (pts[i] - at) * 0.8).normalized())
			c.append(Color(tone, tone, tone * 0.95))
			uv.append(Vector2(0, glow))
			uv2.append(spots[i] + plot)

	func build(mat: Material) -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(0, mat)
		return mesh


static func _trunk(k: Leafy, r: float, tall: float) -> void:
	for i in 6:
		var a := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 6.0)
		var b := Vector3.FORWARD.rotated(Vector3.UP, (i + 1) * TAU / 6.0)
		var foot := a * r * (1.7 if i % 2 == 0 else 1.1)
		var next := b * r * (1.1 if i % 2 == 0 else 1.7)
		var top := Vector3(0, tall, 0)
		k.tri([foot, next, top + a * r * 0.7], [a, b, a], BARK, Vector2(1, 0))
		k.tri([next, top + b * r * 0.7, top + a * r * 0.7], [b, b, a], BARK, Vector2(1, 0))


## Laubbaum aus vielen kleinen Laubpolstern: oben hell, in den Fugen dunkel, am Umriss einzelne Blaetter.
## Frei stehende sind schlanker und haben einen langen, freien Stamm.
static func oak(mat: Material, level: int, lone := false) -> ArrayMesh:
	var k := Leafy.new()
	_trunk(k, 0.2, 2.3 if lone else 1.7)
	var wide := Vector3(1.02, 1.12, 0.92) if lone else Vector3.ONE
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var mid := Vector3(0, 3.15 if lone else 2.25, 0)
	var puffs := 19 if level > 1 else 13
	var sides := 8 if level > 1 else 6
	for i in puffs:
		var y := 1.0 - 1.5 * (i + 0.5) / puffs
		var a := i * 2.39996
		var dir := Vector3(sqrt(1.0 - y * y) * cos(a), y, sqrt(1.0 - y * y) * sin(a))
		var r := (0.50 if level > 1 else 0.60) * rng.randf_range(0.88, 1.15)
		var heart := mid + dir * Vector3(0.80, 0.70, 0.80) * wide
		var x := dir.cross(Vector3(0.3, 1.0, 0.1)).normalized()
		var z := dir.cross(x)
		var shade := lerpf(0.80, 1.0, smoothstep(-0.5, 0.8, y))
		# Halbkugel nach aussen, zwei Ringe und Spitze
		var at := func(ring: int, s: int) -> Array:
			var t: float = [0.0, 0.85, 1.65][ring]
			var b := TAU * (s % sides) / sides + ring * 0.35
			var out := dir * cos(t) + (x * cos(b) + z * sin(b)) * sin(t)
			var bump := 1.0 + 0.10 * sin(b * 3.0 + i)
			return [out * r * (bump if ring > 0 else 1.0), (out * 0.75 + dir * 0.45).normalized(), [0.0, 0.16, 1.0][ring] * 0.42 + (1.0 - shade)]
		for s in sides:
			k.face([at.call(0, 0), at.call(1, s), at.call(1, s + 1)], heart)
			k.face([at.call(1, s), at.call(2, s), at.call(1, s + 1)], heart)
			k.face([at.call(1, s + 1), at.call(2, s), at.call(2, s + 1)], heart)
	var many := 22 if level > 1 else 12
	for i in many:
		var y := 0.55 - 0.95 * (i + 0.5) / many
		var a := i * 2.39996 + 0.5
		var dir := Vector3(sqrt(1.0 - y * y) * cos(a), y, sqrt(1.0 - y * y) * sin(a))
		var side := dir.cross(Vector3.UP).normalized()
		var lean := (dir + side * rng.randf_range(-0.7, 0.7)).normalized()
		side = lean.cross(Vector3.UP).normalized()
		var r := rng.randf_range(0.22, 0.30)
		k.card(mid + dir * Vector3(1.22, 1.12, 1.22) * wide, side * r, lean.cross(side) * r, dir, 0.9, Vector2(i % 7, i % 5) * 3.0)
	return k.build(mat)


static func fir(mat: Material, level: int, snow: bool) -> ArrayMesh:
	var k := Leafy.new()
	_trunk(k, 0.17, 1.2)
	var tiers := 6 if level > 1 else 4
	var tips := 9 if level > 1 else 7
	for t in tiers:
		var f := float(t) / (tiers - 1)
		var y := lerpf(0.75, 2.95, f)
		var r := lerpf(1.32, 0.52, f)
		var peak := Vector3(0, y + lerpf(1.35, 1.38, f), 0)
		var tone := Color("2c6a5d").lerp(Color("4a9a85"), f)
		if snow:
			tone = tone.lerp(Color("f2f7fd"), 0.35 + 0.35 * f)
		var turn := t * 0.37
		for i in tips:
			# Zweige: Spitzen haengen nach aussen unten, dazwischen Kerben
			var a := turn + i * TAU / tips
			var half := TAU / tips * 0.5
			var out := Vector3(cos(a), 0, sin(a))
			var tip := out * r * (1.0 + 0.1 * (i % 2)) + Vector3(0, y - 0.16, 0)
			for s: float in [-1.0, 1.0]:
				var dent := Vector3(cos(a + half * s), 0, sin(a + half * s))
				var notch := dent * r * 0.66 + Vector3(0, y + 0.16, 0)
				var tilt := (out + dent * 0.6 + Vector3(0, 0.75, 0)).normalized()
				k.tri([peak, tip, notch], [tilt, (out + Vector3(0, 0.5, 0)).normalized(), tilt], tone.lightened(0.07) if s > 0.0 else tone)
				k.tri([tip, notch, Vector3(0, y + 0.1, 0)], [Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], tone.darkened(0.45))
	return k.build(mat)


## Kleiner Busch aus Blattbuescheln
static func bush(mat: Material) -> ArrayMesh:
	var k := Leafy.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 20:
		var y := 1.0 - (i + 0.5) / 20.0
		var a := i * 2.39996
		var dir := Vector3(sqrt(1.0 - y * y) * cos(a), y, sqrt(1.0 - y * y) * sin(a))
		var side := dir.cross(Vector3(0.1, 1.0, 0.1)).normalized()
		var lean := (dir + side * rng.randf_range(-0.4, 0.4)).normalized()
		side = lean.cross(Vector3(0.1, 1.0, 0.1)).normalized()
		var r := rng.randf_range(0.24, 0.32)
		k.card(dir * Vector3(0.55, 0.5, 0.5) + Vector3(0, 0.08, 0), side * r, lean.cross(side) * r, dir, rng.randf_range(0.9, 1.0), Vector2(i % 7, i % 5) * 3.0, 2.0)
	for i in 8: # dunkler Kern, damit man nicht hindurchsieht
		var p := Vector3(cos(i * TAU / 8.0), 0.0, sin(i * TAU / 8.0)) * 0.42
		var q := Vector3(cos((i + 1) * TAU / 8.0), 0.0, sin((i + 1) * TAU / 8.0)) * 0.42
		k.tri([p, q, Vector3(0, 0.46, 0)], [p.normalized(), q.normalized(), Vector3.UP], Color(0.8, 0.8, 0.8), Vector2(0, 0.4))
	return k.build(mat)
