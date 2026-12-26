class_name Blocks
extends RefCounted
## Formen fuer das Aussehen "Kloetzchenwelt": Kegel, Kugeln und Daecher werden zu gestapelten Kloetzen,
## Figuren zu Bauklotzteilen, das Gelaende zu Stufen. Nur das Bild aendert sich, Hoehen und Wege der Regeln bleiben.

const SLAB := 0.42 # Hoehe der Kloetze, aus denen Koerper und Umhaenge bestehen
const STEP := 0.4 # Hoehe einer Gelaendestufe
const SINK := 0.1 # Stufen liegen etwas tiefer, damit Ringe und Haeuser nicht darin verschwinden
enum { BOX, CONE, BALL, ROOF }


class Heap:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var rise := false # UV.y zaehlt die Hoehe mit
	var foot := 0.0

	func quad(a: Vector3, x: Vector3, y: Vector3, out: Vector3, color: Color, limb: Vector2) -> void:
		var pts := [a, a + x, a + x + y, a, a + x + y, a + y]
		if x.cross(y).dot(out) > 0.0:
			pts = [a, a + x + y, a + x, a, a + y, a + x + y]
		for p: Vector3 in pts:
			v.append(p)
			n.append(out)
			c.append(color)
			uv.append(Vector2(limb.x, limb.y + p.y - foot) if rise else limb)

	## Klotz mit Mitte und halben Kanten im Raum des Bauteils
	func block(t: Transform3D, mid: Vector3, half: Vector3, color: Color, limb: Vector2, floor_too := true) -> void:
		var o := t * mid
		var x := t.basis.x * half.x
		var y := t.basis.y * half.y
		var z := t.basis.z * half.z
		var nx := x.normalized()
		var ny := y.normalized()
		var nz := z.normalized()
		quad(o - x + y - z, x * 2.0, z * 2.0, ny, color, limb)
		if floor_too:
			quad(o - x - y - z, x * 2.0, z * 2.0, -ny, color, limb)
		quad(o + x - y - z, z * 2.0, y * 2.0, nx, color, limb)
		quad(o - x - y - z, z * 2.0, y * 2.0, -nx, color, limb)
		quad(o - x - y + z, x * 2.0, y * 2.0, nz, color, limb)
		quad(o - x - y - z, x * 2.0, y * 2.0, -nz, color, limb)

	func arrays() -> Array:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		return arr


## Merkzettel fuer ein Bauteil: Beginn, Anzahl, Art, Masse, Lage. Leer, wenn es bleibt, wie es ist.
static func note(prim: PrimitiveMesh, from: int, many: int, at: Transform3D) -> Array:
	if prim is CylinderMesh:
		return [from, many, CONE, Vector3(prim.bottom_radius, prim.height, prim.top_radius), at]
	if prim is SphereMesh:
		return [from, many, BALL, Vector3(prim.radius, prim.height, prim.radius), at]
	if prim is PrismMesh:
		return [from, many, ROOF, prim.size, at]
	return []


## Stapelt die gemerkten Bauteile neu, alles andere bleibt.
static func cut(plain: Array, parts: Array, tall := 0.5) -> Array:
	var h := Heap.new()
	var v: PackedVector3Array = plain[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = plain[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = plain[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = plain[Mesh.ARRAY_TEX_UV]
	var done := 0
	for p: Array in parts:
		var from: int = p[0]
		if from > done:
			h.v.append_array(v.slice(done, from))
			h.n.append_array(n.slice(done, from))
			h.c.append_array(c.slice(done, from))
			h.uv.append_array(uv.slice(done, from))
		done = from + int(p[1])
		if p[1] < 3:
			continue
		var limb := uv[from]
		h.rise = uv[from] != uv[from + 1] or uv[from] != uv[from + 2]
		h.foot = v[from].y
		_stack(h, p[2], p[3], p[4], c[from], limb, tall)
		h.rise = false
	if done < v.size():
		h.v.append_array(v.slice(done))
		h.n.append_array(n.slice(done))
		h.c.append_array(c.slice(done))
		h.uv.append_array(uv.slice(done))
	return h.arrays()


static func _stack(h: Heap, kind: int, s: Vector3, at: Transform3D, color: Color, limb: Vector2, tall: float) -> void:
	var up := s.y * at.basis.y.length()
	var steps := clampi(roundi(up / tall), 1, 5)
	match kind:
		CONE:
			var low := s.x
			var high := s.z
			if minf(low, high) > maxf(low, high) * 0.72 or maxf(low, high) * at.basis.x.length() < 0.2:
				steps = 1
			else:
				steps = maxi(steps, 2)
			for i in steps:
				var r := lerpf(low, high, (i + 0.4) / steps if steps > 1 else 0.5) * 0.88
				h.block(at, Vector3(0, s.y * ((i + 0.5) / steps - 0.5), 0), Vector3(r, s.y / steps / 2.0, r), color, limb, i == 0 or high > low)
		BALL:
			steps = maxi(steps, 3)
			for i in steps:
				var y := (i + 0.5) / steps * 2.0 - 1.0
				var r := s.x * sqrt(1.0 - y * y * 0.86) * 0.9
				h.block(at, Vector3(0, y * s.y / 2.0, 0), Vector3(r, s.y / steps / 2.0, r), color, limb, y < 0.0)
		ROOF:
			steps = maxi(steps, 3)
			for i in steps:
				h.block(at, Vector3(0, s.y * ((i + 0.5) / steps - 0.5), 0), Vector3(s.x / 2.0 * (1.0 - (i + 0.25) / steps), s.y / steps / 2.0, s.z / 2.0), color, limb, i == 0)


## Figur aus Bauklotzteilen: Jedes zusammenhaengende Stueck einer Farbe wird zu einem Klotz oder, wenn es hoch ist,
## zu mehreren uebereinander. Jedes Glied behaelt sein Gelenk und bewegt sich wie vorher. slab = Hoehe eines Klotzes.
static func figure(plain: Array, slab: float) -> Array:
	var h := Heap.new()
	var v: PackedVector3Array = plain[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = plain[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = plain[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = plain[Mesh.ARRAY_TEX_UV]
	var order: PackedInt32Array = plain[Mesh.ARRAY_INDEX] if plain[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
	# Zusammenhaengende Stuecke: Dreiecke mit gemeinsamer Ecke, gleichem Farbton und gleichem Gelenk
	var spots := {}
	var root := PackedInt32Array()
	root.resize(order.size())
	for i in range(0, order.size(), 3):
		var mean := (c[order[i]] + c[order[i + 1]] + c[order[i + 2]]) / 3.0
		var tint := -1 if mean.s < 0.24 else roundi(mean.h * 14.0) % 14
		for j in 3:
			root[i + j] = spots.get_or_add([v[order[i + j]].snappedf(0.004), tint, uv[order[i + j]], c[order[i]].a], i + j)
	var top_of := func(i: int) -> int:
		while root[i] != i:
			root[i] = root[root[i]]
			i = root[i]
		return i
	for i in range(0, order.size(), 3):
		var a: int = top_of.call(i)
		root[top_of.call(i + 1)] = a
		root[top_of.call(i + 2)] = a
	var pieces := {}
	for i in range(0, order.size(), 3):
		pieces.get_or_add(top_of.call(i), []).append(i)
	for id: int in pieces:
		var tris := PackedInt32Array(pieces[id])
		if uv[order[tris[0]]].x > 8.5:
			continue
		# Schraege Schilde und Klingen liegen in ihrer eigenen Richtung
		var best := 0.0
		var skin := 0.0
		var out := Vector3.UP
		var along := Vector3.RIGHT
		for i in tris:
			var a := v[order[i]]
			var x := v[order[i + 1]] - a
			var y := v[order[i + 2]] - a
			skin += x.cross(y).length() / 2.0
			if x.cross(y).length() > best:
				best = x.cross(y).length()
				out = x.cross(y).normalized()
				along = x if x.length() > y.length() else y
		var frame := Basis.IDENTITY
		var box := _span(v, order, tris, frame)
		if best > 0.0:
			var x := along.normalized()
			var tilted := Basis(x, out.cross(x).normalized(), out)
			var other := _span(v, order, tris, tilted)
			if _bulk(other) < _bulk(box) * 0.6:
				frame = tilted
				box = other
		var size := box.size
		var long := maxf(size.x, maxf(size.y, size.z))
		var thin := size.x + size.y + size.z - long - minf(size.x, minf(size.y, size.z)) # die mittlere Kante
		var level := frame == Basis.IDENTITY
		var hull := 2.0 * (size.x * size.y + size.y * size.z + size.z * size.x)
		if tris.size() <= 2 or (long > 0.7 and thin < 0.13) or (thin > 0.13 and skin < hull * 0.22) or (level and thin > 0.25 and size.y < 0.2):
			for i in tris: # Schaefte, Klingen, Boegen und Reifen bleiben, wie sie sind
				for j in 3:
					h.v.append(v[order[i + j]])
					h.n.append(n[order[i + j]])
					h.c.append(c[order[i + j]])
					h.uv.append(uv[order[i + j]])
			continue
		var steps := clampi(roundi(size.y / slab), 1, 4) if level and tris.size() > 12 else 1
		var limb := uv[order[tris[0]]]
		var tone := Color(0, 0, 0)
		for i in tris:
			tone += (c[order[i]] + c[order[i + 1]] + c[order[i + 2]]) / (tris.size() * 3.0)
		tone.a = c[order[tris[0]]].a # Kennzeichen aus mixed.gdshaderinc
		var thick := 0.03
		for s in steps:
			var part := box
			if steps > 1:
				part = _slice(v, order, tris, box.position.y + size.y * s / steps, box.position.y + size.y * (s + 1) / steps)
			var half := part.size / 2.0
			if level and tris.size() > 12: # aus rund wird eckig, bei gleichem Umfang
				half *= Vector3(0.88, 1.0, 0.88)
			half = half.max(Vector3.ONE * thick)
			h.block(Transform3D(frame, Vector3.ZERO), part.get_center(), half, tone, limb)
	return h.arrays()


static func _bulk(b: AABB) -> float:
	return (b.size.x + 0.05) * (b.size.y + 0.05) * (b.size.z + 0.05)


static func _span(v: PackedVector3Array, order: PackedInt32Array, tris: PackedInt32Array, frame: Basis) -> AABB:
	var back := frame.transposed()
	var box := AABB(back * v[order[tris[0]]], Vector3.ZERO)
	for i in tris:
		for j in 3:
			box = box.expand(back * v[order[i + j]])
	return box


## Umfang des Stuecks zwischen zwei Hoehen
static func _slice(v: PackedVector3Array, order: PackedInt32Array, tris: PackedInt32Array, low: float, high: float) -> AABB:
	var box := AABB()
	var first := true
	for i in tris:
		for j in 3:
			var a := v[order[i + j]]
			var b := v[order[i + (j + 1) % 3]]
			for k in 6:
				var p := a.lerp(b, (k + 0.5) / 6.0)
				if p.y < low or p.y > high:
					continue
				if first:
					box = AABB(p, Vector3.ZERO)
					first = false
				box = box.expand(p)
	if first:
		return AABB(Vector3(0, (low + high) / 2.0, 0), Vector3.ZERO)
	box.position.y = low
	box.size.y = high - low
	return box


## Hoehe der Gelaendestufe eines Feldes
static func top(t: Terrain, x: int, z: int) -> float:
	var i := z * (Terrain.N + 1) + x
	var h := (t.heights[i] + t.heights[i + 1] + t.heights[i + Terrain.N + 1] + t.heights[i + Terrain.N + 2]) / 4.0
	return snappedf(h, STEP) - SINK


## Ein Stueck Gelaende aus Stufen. Gleich hohe Felder einer Reihe werden zu einer Flaeche.
static func land(t: Terrain, tops: PackedFloat32Array, cx: int, cz: int, wide: int) -> ArrayMesh:
	var h := Heap.new()
	var n := Terrain.N
	var s := Terrain.CELL
	for z in range(cz * wide, (cz + 1) * wide):
		var from := cx * wide
		while from < (cx + 1) * wide:
			var y := tops[z * n + from]
			var to := from + 1
			while to < (cx + 1) * wide and tops[z * n + to] == y:
				to += 1
			h.quad(Vector3(from * s - Terrain.HALF, y, z * s - Terrain.HALF), Vector3((to - from) * s, 0, 0), Vector3(0, 0, s), Vector3.UP, Color.WHITE, Vector2.ZERO)
			from = to
		for x in range(cx * wide, (cx + 1) * wide):
			var y := tops[z * n + x]
			var at := Vector3(x * s - Terrain.HALF, 0, z * s - Terrain.HALF)
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := Vector2i(x, z) + d
				if q.x < 0 or q.y < 0 or q.x >= n or q.y >= n:
					continue
				var low := tops[q.y * n + q.x]
				if low < y - 0.01:
					var foot := at + Vector3(s if d.x > 0 else 0.0, low, s if d.y > 0 else 0.0)
					h.quad(foot, Vector3(0, 0, s) if d.x != 0 else Vector3(s, 0, 0), Vector3(0, y - low, 0), Vector3(d.x, 0, d.y), Color.WHITE, Vector2.ZERO)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, h.arrays())
	return mesh


## Bewuchs aus kleinen Kloetzen: 0 Gras, 1 Blume, 2 Gestruepp, 3 Schilf
static func sprig(kind: int, mat: Material) -> ArrayMesh:
	var h := Heap.new()
	var posts: Array = [
		[[0.0, 0.0, 0.30, 0.09], [0.24, 0.10, 0.18, 0.08], [-0.18, 0.18, 0.22, 0.08]],
		[[0.0, 0.0, 0.22, 0.05], [0.26, 0.2, 0.16, 0.05]],
		[[0.0, 0.0, 0.42, 0.24], [0.36, 0.14, 0.26, 0.18], [-0.24, 0.3, 0.2, 0.16]],
		[[0.0, 0.0, 0.95, 0.07], [0.22, 0.12, 0.70, 0.07], [-0.18, 0.2, 0.55, 0.07], [0.1, -0.2, 0.8, 0.07]]][kind]
	for p: Array in posts:
		var green := Color(0.35, 0.55, 0.3) if kind == 1 else Color.WHITE
		h.block(Transform3D(), Vector3(p[0], p[2] / 2.0, p[1]), Vector3(p[3], p[2] / 2.0, p[3]), green, Vector2.ZERO, false)
		if kind == 1:
			h.block(Transform3D(), Vector3(p[0], p[2] + 0.08, p[1]), Vector3(0.13, 0.08, 0.13), Color.WHITE, Vector2.ZERO)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, h.arrays())
	mesh.surface_set_material(0, mat)
	return mesh
