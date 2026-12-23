class_name StyleKit
extends RefCounted
## Baukasten fuer die Stilproben: glatte oder facettierte Drehkoerper, Bloecke, Schilde und Daecher.
## UV wie im MeshKit: x = Gelenkart, y = Gelenkhoehe.

var v := PackedVector3Array()
var n := PackedVector3Array()
var o := PackedVector3Array() # Richtung fuer die Umrisslinie
var c := PackedColorArray()
var uv := PackedVector2Array()
var faceted := false
var speck := 0.0
var limb := Vector2.ZERO
var xf := Transform3D()


func face(p: Array, ns: Array, os: Array, cols: Array) -> void:
	var a: Vector3 = xf * p[0]
	var b: Vector3 = xf * p[1]
	var d: Vector3 = xf * p[2]
	var g := (d - a).cross(b - a)
	if g.length_squared() < 1e-12:
		return
	g = g.normalized()
	var nb := xf.basis.inverse().transposed()
	var order := [0, 1, 2]
	if g.dot(nb * (ns[0] + ns[1] + ns[2])) < 0.0:
		order = [0, 2, 1]
		g = -g
	var dark := 1.0 - speck * fposmod(sin(a.x * 12.9 + a.y * 37.7 + d.z * 78.2) * 43758.5, 1.0)
	for i: int in order:
		v.append(xf * p[i])
		n.append(g if faceted else (nb * ns[i]).normalized())
		o.append((nb * os[i]).normalized())
		var col: Color = cols[i]
		c.append(Color(col.r * dark, col.g * dark, col.b * dark, col.a))
		uv.append(Vector2(limb.x, limb.y + (xf.origin.y if limb.x != 0.0 else 0.0)))


func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, nn: Vector3, col: Color) -> void:
	face([a, b, d], [nn, nn, nn], [nn, nn, nn], [col, col, col])
	face([a, d, e], [nn, nn, nn], [nn, nn, nn], [col, col, col])


## Drehkoerper. prof = (Radius, Hoehe) von unten nach oben, col = Farbe oder eine je Ring.
func lathe(prof: Array, sides: int, col: Variant, t := Transform3D(), turn := 0.0) -> void:
	var keep := xf
	xf = xf * t
	var m := prof.size()
	var sn: Array[Vector2] = []
	for i in m - 1:
		var d: Vector2 = prof[i + 1] - prof[i]
		sn.append(Vector2(d.y, -d.x).normalized())
	for i in m - 1:
		var lo := sn[i]
		var hi := sn[i]
		if i > 0 and sn[i - 1].dot(sn[i]) > 0.45:
			lo = (sn[i - 1] + sn[i]).normalized()
		if i < m - 2 and sn[i + 1].dot(sn[i]) > 0.45:
			hi = (sn[i + 1] + sn[i]).normalized()
		var lo2 := sn[i] if i == 0 else (sn[i - 1] + sn[i]).normalized()
		var hi2 := sn[i] if i == m - 2 else (sn[i + 1] + sn[i]).normalized()
		var ca: Color = col[i] if col is Array else col
		var cb: Color = col[i + 1] if col is Array else col
		for s in sides:
			var x := Vector2.from_angle(turn + s * TAU / sides)
			var y := Vector2.from_angle(turn + (s + 1) * TAU / sides)
			var r0: Vector2 = prof[i]
			var r1: Vector2 = prof[i + 1]
			var p := [_r(x, r0), _r(y, r0), _r(y, r1), _r(x, r1)]
			var ns := [_r(x, lo), _r(y, lo), _r(y, hi), _r(x, hi)]
			var os := [_r(x, lo2), _r(y, lo2), _r(y, hi2), _r(x, hi2)]
			face([p[0], p[1], p[2]], [ns[0], ns[1], ns[2]], [os[0], os[1], os[2]], [ca, ca, cb])
			face([p[0], p[2], p[3]], [ns[0], ns[2], ns[3]], [os[0], os[2], os[3]], [ca, cb, cb])
	xf = keep


func _r(d: Vector2, p: Vector2) -> Vector3:
	return Vector3(d.x * p.x, p.y, d.y * p.x)


func ball(at: Vector3, r: Vector3, col: Variant, sides := 8, rings := 5, b := Basis()) -> void:
	var prof := []
	for i in rings + 1:
		var a := PI * i / rings
		prof.append(Vector2(sin(a), -cos(a)))
	lathe(prof, sides, col, Transform3D(b * Basis.from_scale(r), at))


## Rundes Glied von a nach b mit Kappen
func rod(a: Vector3, b: Vector3, ra: float, rb: float, col: Variant, sides := 6, soft := false) -> void:
	var l := a.distance_to(b)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var t := Transform3D(Basis(x, y, x.cross(y)), a)
	if soft:
		lathe([Vector2(0, -ra * 0.8), Vector2(ra * 0.75, -ra * 0.5), Vector2(ra, 0), Vector2(rb, l), Vector2(rb * 0.75, l + rb * 0.5), Vector2(0, l + rb * 0.8)], sides, col, t)
	else:
		lathe([Vector2(0, 0), Vector2(ra, 0), Vector2(rb, l), Vector2(0, l)], sides, col, t)


func box(at: Vector3, size: Vector3, col: Color, b := Basis(), top := Vector2.ONE) -> void:
	var keep := xf
	xf = xf * Transform3D(b, at)
	var h := size / 2.0
	var p := []
	for y: float in [-1.0, 1.0]:
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var s := top if y > 0 else Vector2.ONE
			p.append(Vector3(q.x * h.x * s.x, y * h.y, q.y * h.z * s.y))
	for f: Array in [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
		var mid: Vector3 = (p[f[0]] + p[f[1]] + p[f[2]] + p[f[3]]) / 4.0
		var nn: Vector3 = (p[f[1]] - p[f[0]]).cross(p[f[3]] - p[f[0]]).normalized()
		if nn.dot(mid) < 0:
			nn = -nn
		for t: Array in [[0, 1, 2], [0, 2, 3]]:
			var q := [p[f[t[0]]], p[f[t[1]]], p[f[t[2]]]]
			var os := q.map(func(e: Vector3) -> Vector3: return Vector3(signf(e.x), signf(e.y), signf(e.z)).normalized())
			face(q, [nn, nn, nn], os, [col, col, col])
	xf = keep


## Balken von a nach b
func beam(a: Vector3, b: Vector3, w: float, h: float, col: Color) -> void:
	var up := Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT
	box((a + b) / 2.0, Vector3(w, h, a.distance_to(b)), col, Basis.looking_at(b - a, up))


## Block mit weichen Kanten
func rbox(at: Vector3, size: Vector3, col: Variant, b := Basis(), e := 0.4, sides := 12, rings := 6) -> void:
	var keep := xf
	xf = xf * Transform3D(b, at)
	var h := size / 2.0
	var pt := func(i: int, s: int) -> Array:
		var a := PI * i / rings - PI / 2.0
		var w := TAU * (s + 0.5) / sides
		var ca := maxf(cos(a), 0.0)
		var q := Vector3(_p(ca, e) * _p(cos(w), e), _p(sin(a), e), _p(ca, e) * _p(sin(w), e))
		var m := Vector3(_p(ca, 2 - e) * _p(cos(w), 2 - e) / h.x, _p(sin(a), 2 - e) / h.y, _p(ca, 2 - e) * _p(sin(w), 2 - e) / h.z)
		return [q * h, m.normalized()]
	for i in rings:
		for s in sides:
			var q := [pt.call(i, s), pt.call(i, s + 1), pt.call(i + 1, s + 1), pt.call(i + 1, s)]
			var ca: Color = col[0].lerp(col[1], float(i) / rings) if col is Array else col
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				var ns := [q[t[0]][1], q[t[1]][1], q[t[2]][1]]
				face([q[t[0]][0], q[t[1]][0], q[t[2]][0]], ns, ns, [ca, ca, ca])
	xf = keep


func _p(x: float, e: float) -> float:
	return signf(x) * pow(absf(x), e)


## Gewoelbte Platte (Rechteckschild), nach +z gewoelbt
func plate(at: Vector3, w: float, h: float, r: float, thick: float, col: Color, b := Basis(), segs := 6) -> void:
	var keep := xf
	xf = xf * Transform3D(b, at)
	var span := w / r
	for i in segs:
		var a := -span / 2.0 + span * i / segs
		var e := -span / 2.0 + span * (i + 1) / segs
		var na := Vector3(sin(a), 0, cos(a))
		var ne := Vector3(sin(e), 0, cos(e))
		var z := Vector3(0, 0, r)
		var y := Vector3(0, h / 2.0, 0)
		var fa := na * (r + thick) - z
		var fe := ne * (r + thick) - z
		var ba := na * r - z
		var be := ne * r - z
		for q: Array in [[fa - y, fe - y, fe + y, fa + y, na, ne], [ba - y, be - y, be + y, ba + y, -na, -ne], [fa + y, fe + y, be + y, ba + y, Vector3.UP, Vector3.UP], [fa - y, fe - y, be - y, ba - y, Vector3.DOWN, Vector3.DOWN]]:
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				var ns := []
				var os := []
				for k: int in t:
					ns.append(q[4] if k == 0 or k == 3 else q[5])
					var pp: Vector3 = q[k]
					os.append((ns[-1] * Vector3(1, 0, 1) + Vector3(signf(pp.x) * (0.9 if absf(pp.x) > w * 0.42 else 0.0), signf(pp.y) * 0.9, 0)).normalized())
				face([q[t[0]], q[t[1]], q[t[2]]], ns, os, [col, col, col])
		if i == 0:
			quad(fa - y, fa + y, ba + y, ba - y, Vector3.LEFT, col)
		if i == segs - 1:
			quad(fe - y, fe + y, be + y, be - y, Vector3.RIGHT, col)
	xf = keep


## Konvexes Vieleck (x, y) entlang z ziehen
func extrude(poly: Array, length: float, col: Variant, t := Transform3D(), cap: Variant = null, sag := 0.0, segs := 1) -> void:
	var keep := xf
	xf = xf * t
	var m := poly.size()
	var mid := Vector2.ZERO
	for p: Vector2 in poly:
		mid += p / m
	var en: Array[Vector2] = []
	for i in m:
		var d: Vector2 = poly[(i + 1) % m] - poly[i]
		var q := Vector2(d.y, -d.x).normalized()
		if q.dot((poly[i] + poly[(i + 1) % m]) / 2.0 - mid) < 0:
			q = -q
		en.append(q)
	for i in m:
		var j := (i + 1) % m
		var na := en[i]
		var nb := en[i]
		if en[(i + m - 1) % m].dot(en[i]) > 0.6:
			na = (en[(i + m - 1) % m] + en[i]).normalized()
		if en[j].dot(en[i]) > 0.6:
			nb = (en[j] + en[i]).normalized()
		var col_i: Color = col[i] if col is Array else col
		for s in segs:
			var z0 := -length / 2.0 + length * s / segs
			var z1 := -length / 2.0 + length * (s + 1) / segs
			var p := []
			var ns := []
			var os := []
			for e: Array in [[i, z0, na], [j, z0, nb], [j, z1, nb], [i, z1, na]]:
				var q: Vector2 = poly[e[0]]
				var u: float = 1.0 - pow(2.0 * e[1] / length, 2.0)
				p.append(Vector3(q.x, q.y - sag * u * clampf(q.y - poly[0].y, 0.0, 1.0), e[1]))
				ns.append(Vector3(e[2].x, e[2].y, 0))
				var out: Vector2 = (q - mid).normalized()
				os.append(Vector3(out.x, out.y, signf(e[1]) * (0.7 if absf(e[1]) > length * 0.49 else 0.0)).normalized())
			face([p[0], p[1], p[2]], [ns[0], ns[1], ns[2]], [os[0], os[1], os[2]], [col_i, col_i, col_i])
			face([p[0], p[2], p[3]], [ns[0], ns[2], ns[3]], [os[0], os[2], os[3]], [col_i, col_i, col_i])
	var cc: Color = cap if cap != null else (col[0] if col is Array else col)
	for z: float in [-1.0, 1.0]:
		var nn := Vector3(0, 0, z)
		for i in m:
			var a: Vector2 = poly[i]
			var b: Vector2 = poly[(i + 1) % m]
			var e := z * length / 2.0
			var os := [nn, Vector3((a - mid).x, (a - mid).y, z).normalized(), Vector3((b - mid).x, (b - mid).y, z).normalized()]
			face([Vector3(mid.x, mid.y, e), Vector3(a.x, a.y, e), Vector3(b.x, b.y, e)], [nn, nn, nn], os, [cc, cc, cc])
	xf = keep


## Punkte versetzen, zum Beispiel fuer handgeknetete Formen
func bend(f: Callable) -> void:
	for i in v.size():
		v[i] = f.call(v[i])


func tris() -> int:
	return v.size() / 3


func build(mat: Material, outline: Material = null, size := 1.0) -> ArrayMesh:
	if size != 1.0:
		for i in v.size():
			v[i] *= size
			uv[i].y *= size
	var mesh := ArrayMesh.new()
	for pass_i in (2 if outline else 1):
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n if pass_i == 0 else o
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_TEX_UV] = uv
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(pass_i, mat if pass_i == 0 else outline)
	return mesh
