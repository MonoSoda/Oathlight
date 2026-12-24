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

	## Karte mit Blaettern, von beiden Seiten sichtbar
	func card(at: Vector3, x: Vector3, y: Vector3, out: Vector3, tone: float, plot: Vector2, glow := 1.0) -> void:
		var pts := [at - x - y, at + x - y, at + x + y, at - x + y]
		var spots := [Vector2(0, 0), Vector2(3, 0), Vector2(3, 3), Vector2(0, 3)]
		for i: int in [0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2]:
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


## Oberflaeche der Krone in dieser Richtung: mehrere Ballen, die ineinander uebergehen
static func _crown(dir: Vector3, balls: Array) -> Vector3:
	var far := 0.0
	for b: Array in balls:
		var mid: Vector3 = b[0]
		var along := mid.dot(dir)
		var gap := mid.length_squared() - along * along
		if gap < b[1] * b[1]:
			far = maxf(far, along + sqrt(b[1] * b[1] - gap))
	return dir * far


static func oak(mat: Material, level: int) -> ArrayMesh:
	var k := Leafy.new()
	_trunk(k, 0.2, 1.7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var balls: Array = [[Vector3.ZERO, 0.92]]
	for i in 7:
		var a := i * TAU / 5.0 + 0.4
		balls.append([Vector3(cos(a) * 0.62, -0.18 + 0.12 * (i % 2), sin(a) * 0.62) if i < 5 else Vector3(cos(a) * 0.3, 0.5, sin(a) * 0.3), 0.62 if i < 5 else 0.58])
	var mid := Vector3(0, 2.3, 0)
	var sides := 16 if level > 1 else 11
	var rings := 9 if level > 1 else 6
	var at := func(r: int, s: int) -> Vector3:
		var t := PI * r / rings
		var a := TAU * (s % sides) / sides + 0.5 * TAU / sides * (r % 2)
		return Vector3(sin(t) * cos(a), cos(t), sin(t) * sin(a))
	var put := func(dirs: Array) -> void:
		var pts := dirs.map(func(d: Vector3) -> Vector3: return mid + _crown(d, balls))
		var face: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
		if face.dot(dirs[0]) < 0.0:
			face = -face
		k.tri(pts, dirs.map(func(d: Vector3) -> Vector3: return (d * 0.6 + face * 0.6).normalized()), Color(0.93, 0.93, 0.93))
	for r in rings:
		for s in sides:
			var a: Vector3 = at.call(r, s)
			var b: Vector3 = at.call(r, s + 1)
			var c: Vector3 = at.call(r + 1, s)
			var d: Vector3 = at.call(r + 1, s + 1)
			if r > 0:
				put.call([a, b, c])
			if r < rings - 1:
				put.call([b, d, c])
	# Blattbueschel: kleine Karten, aus denen der Shader einzelne Blaetter schneidet
	var many := 120 if level > 1 else 54
	for i in many:
		var y := 1.0 - 1.7 * (i + 0.5) / many
		var a := i * 2.39996
		var dir := Vector3(sqrt(1.0 - y * y) * cos(a), y, sqrt(1.0 - y * y) * sin(a))
		var side := dir.cross(Vector3.UP).normalized().rotated(dir, rng.randf() * TAU)
		var lean := (dir + side * rng.randf_range(-0.5, 0.5) + side.cross(dir) * rng.randf_range(-0.7, 0.7)).normalized()
		side = lean.cross(side).normalized()
		var up := lean.cross(side)
		var r := rng.randf_range(0.30, 0.42) * (1.0 if level > 1 else 1.35)
		var at_mid := mid + _crown(dir, balls) * rng.randf_range(0.97, 1.07)
		k.card(at_mid, side * r, up * r, dir, rng.randf_range(0.80, 1.0), Vector2(i % 7, i % 5) * 3.0)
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
	for i in 26:
		var y := 1.0 - (i + 0.5) / 26.0
		var a := i * 2.39996
		var dir := Vector3(sqrt(1.0 - y * y) * cos(a), y, sqrt(1.0 - y * y) * sin(a))
		var side := dir.cross(Vector3(0.1, 1.0, 0.1)).normalized()
		var lean := (dir + side * rng.randf_range(-0.4, 0.4)).normalized()
		side = lean.cross(Vector3(0.1, 1.0, 0.1)).normalized()
		var r := rng.randf_range(0.20, 0.28)
		k.card(dir * Vector3(0.55, 0.5, 0.5) + Vector3(0, 0.08, 0), side * r, lean.cross(side) * r, dir, rng.randf_range(0.9, 1.0), Vector2(i % 7, i % 5) * 3.0, 2.0)
	for i in 8: # dunkler Kern, damit man nicht hindurchsieht
		var p := Vector3(cos(i * TAU / 8.0), 0.0, sin(i * TAU / 8.0)) * 0.42
		var q := Vector3(cos((i + 1) * TAU / 8.0), 0.0, sin((i + 1) * TAU / 8.0)) * 0.42
		k.tri([p, q, Vector3(0, 0.46, 0)], [p.normalized(), q.normalized(), Vector3.UP], Color(0.8, 0.8, 0.8), Vector2(0, 0.4))
	return k.build(mat)
