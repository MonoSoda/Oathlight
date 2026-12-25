class_name KMold
extends RefCounted
## Formenbau fuer Stil K: glatte Schlauchkoerper aus Ringen, Tuchbahnen und verschmolzene Koerper aus Abstandsfeldern.

var k: StyleKit
## 1 = Nahansicht, kleiner = weniger Seiten je Ring fuer viele Soldaten
var detail := 1.0
## Beulen und Kerben fuer die naechsten Ringe: [Mitte, Reichweite, Schub] oder dazu eine Farbe. Muskeln, Nase, Brauen.
var bumps := []


func _init(kit: StyleKit) -> void:
	k = kit


## Ein Dreieck mit eigenen Normalen, Farben und Gelenkdaten
func tri(p: Array, n: Array, c: Array, uv: Array) -> void:
	var a: Vector3 = k.xf * p[0]
	var b: Vector3 = k.xf * p[1]
	var d: Vector3 = k.xf * p[2]
	var g := (d - a).cross(b - a)
	if g.length_squared() < 1e-13:
		return
	var nb := k.xf.basis.inverse().transposed()
	var order := [0, 1, 2]
	if g.dot(nb * (n[0] + n[1] + n[2])) < 0.0:
		order = [0, 2, 1]
	for i: int in order:
		k.v.append(k.xf * p[i])
		var nn: Vector3 = (nb * n[i]).normalized()
		k.n.append(nn)
		k.o.append(nn)
		k.c.append(c[i])
		var u: Vector2 = uv[i]
		k.uv.append(Vector2(u.x, u.y + (k.xf.origin.y if u.x != 0.0 else 0.0)))


func _flat(p: Array, n: Vector3, c: Color) -> void:
	for i in range(1, p.size() - 1):
		tri([p[0], p[i], p[i + 1]], [n, n, n], [c, c, c], [k.limb, k.limb, k.limb])


## Ring: [Mitte, Breite, Tiefe, Farbe, Nase vorn, Welle]. Farbe darf [vorn, hinten] sein.
func loft(rings: Array, sides := 8, upright := false, fwd := Vector3.BACK, a0 := 0.0, a1 := TAU, off := 0.0, caps := true) -> void:
	if detail < 1.0:
		sides = maxi(3 if sides < 8 else 6, roundi(sides * detail)) if sides > 3 else sides
		if rings.any(func(r: Array) -> bool: return r.size() > 5) and sides % 2:
			sides += 1
	var m := rings.size()
	var closed := is_equal_approx(a1 - a0, TAU)
	var cols := sides if closed else sides + 1
	var pts := []
	var col := []
	var tan := []
	for i in m:
		var r: Array = rings[i]
		var t: Vector3 = ((rings[mini(i + 1, m - 1)][0] as Vector3) - (rings[maxi(i - 1, 0)][0] as Vector3)).normalized()
		if upright:
			t = Vector3.UP
		tan.append(t)
		var front := (fwd - t * fwd.dot(t)).normalized()
		var side := t.cross(front)
		for j in cols:
			var a := lerpf(a0, a1, float(j) / sides)
			var w: float = 1.0 + ((r[5] if r.size() > 5 else 0.0) as float) * (1.0 if j % 2 else -1.0)
			var push: float = r[4] if r.size() > 4 and (j == 0 and closed) else 0.0
			var p: Vector3 = r[0] + front * (cos(a) * (r[2] * w + off) + push) + side * (sin(a) * (r[1] * w + off))
			var c: Color = (r[3][1] as Color).lerp(r[3][0], smoothstep(-0.1, 0.45, cos(a))) if r[3] is Array else r[3]
			var rest := p
			for q: Array in bumps:
				var near := exp(-rest.distance_squared_to(q[0]) / (q[1] * q[1]))
				p += (q[2] as Vector3) * near
				if q.size() > 3:
					c = c.lerp(q[3], minf(near * 1.2, 1.0))
			pts.append(p)
			col.append(c)
	var nrm := []
	for i in m:
		for j in cols:
			var jl := (j + cols - 1) % cols if closed else maxi(j - 1, 0)
			var jr := (j + 1) % cols if closed else mini(j + 1, cols - 1)
			var pu: Vector3 = pts[i * cols + jr] - pts[i * cols + jl]
			var pv: Vector3 = pts[mini(i + 1, m - 1) * cols + j] - pts[maxi(i - 1, 0) * cols + j]
			var out: Vector3 = pts[i * cols + j] - rings[i][0]
			var q := pu.cross(pv)
			if q.length_squared() < 1e-14:
				q = out if out.length_squared() > 1e-10 else (tan[i] * (-1.0 if i == 0 else 1.0))
			q = q.normalized()
			nrm.append(-q if q.dot(out + tan[i] * (0.0 if i > 0 and i < m - 1 else (-0.001 if i == 0 else 0.001))) < 0 else q)
	var l := k.limb
	for i in m - 1:
		for j in sides:
			var a := i * cols + j
			var b := i * cols + (j + 1) % cols
			var c := b + cols
			var d := a + cols
			tri([pts[a], pts[b], pts[c]], [nrm[a], nrm[b], nrm[c]], [col[a], col[b], col[c]], [l, l, l])
			tri([pts[a], pts[c], pts[d]], [nrm[a], nrm[c], nrm[d]], [col[a], col[c], col[d]], [l, l, l])
	if closed and caps and (detail >= 1.0 or sides > 5):
		for i: int in [0, m - 1]:
			if rings[i][1] < 0.012:
				continue
			var t: Vector3 = tan[i] * (-1.0 if i == 0 else 1.0)
			for j in range(1, cols - 1):
				var a := i * cols
				tri([pts[a], pts[a + j], pts[a + j + 1]], [t, t, t], [col[a], col[a + j], col[a + j + 1]], [l, l, l])


## Offene Tuch- oder Plattenbahn, aussen und auf Wunsch innen
func panel(rings: Array, a0: float, a1: float, segs: int, off := 0.015, inner := true) -> void:
	var n0 := k.v.size()
	loft(rings, segs, true, Vector3.BACK, a0, a1, off, false)
	if inner:
		var from := k.v.size()
		for i in range(n0, from, 3):
			for j: int in [0, 2, 1]:
				k.v.append(k.v[i + j] - k.n[i + j] * 0.006)
				k.n.append(-k.n[i + j])
				k.o.append(-k.n[i + j])
				k.c.append(k.c[i + j].darkened(0.35))
				k.uv.append(k.uv[i + j])


func tube(pts: Array, radii: Array, col: Variant, sides := 6, caps := true) -> void:
	var rings := []
	for i in pts.size():
		var c: Variant = col[i] if col is Array else col
		rings.append([pts[i], radii[i], radii[i], c])
	loft(rings, sides, false, Vector3.BACK if absf(((pts[-1] - pts[0]) as Vector3).normalized().z) < 0.85 else Vector3.UP, 0.0, TAU, 0.0, caps)


## Schmales Band ueber eine Form gelegt: Rippe, Riemen, Zeichen. Normale je Punkt, Breite quer dazu.
func strip(pts: Array, ns: Array, w: Variant, col: Color) -> void:
	var l := k.limb
	var side := []
	for i in pts.size():
		var t: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		side.append((ns[i] as Vector3).cross(t).normalized() * ((w[i] if w is Array else w) as float) / 2.0)
	for i in pts.size() - 1:
		var n := [ns[i], ns[i + 1]]
		tri([pts[i] + side[i], pts[i + 1] + side[i + 1], pts[i + 1] - side[i + 1]], [n[0], n[1], n[1]], [col, col, col], [l, l, l])
		tri([pts[i] + side[i], pts[i + 1] - side[i + 1], pts[i] - side[i]], [n[0], n[1], n[0]], [col, col, col], [l, l, l])


func spike(a: Vector3, b: Vector3, r: float, col: Color, sides := 4, flat := 1.0) -> void:
	loft([[a, r, r * flat, col.darkened(0.12)], [b, 0.0, 0.0, col.lightened(0.08)]], sides, false, Vector3.BACK if absf((b - a).normalized().z) < 0.85 else Vector3.UP, 0.0, TAU, 0.0, false)


## Gebogene Spitze: Horn, Hauer, Kralle
func horn(a: Vector3, b: Vector3, c: Vector3, r: float, col: Color, sides := 5) -> void:
	tube([a, b, c], [r, r * 0.68, 0.0], [col.darkened(0.25), col, col.lightened(0.15)], sides, false)


func disc(at: Vector3, n: Vector3, rx: float, ry: float, col: Color, segs := 6, roll := 0.0) -> void:
	n = n.normalized()
	var x := Vector3.UP.cross(n).normalized().rotated(n, roll)
	var y := n.cross(x)
	var p := []
	for i in segs:
		var a := TAU * (i + 0.5) / segs
		p.append(at + x * cos(a) * rx + y * sin(a) * ry)
	_flat(p, n, col)


func dome(at: Vector3, r: Vector3, col: Variant, sides := 8, rings := 3, b := Basis(), low := 0.0) -> void:
	var keep := k.xf
	k.xf = k.xf * Transform3D(b, at)
	var rs := []
	for i in rings + 1:
		var a := lerpf(low, PI / 2, float(i) / rings)
		rs.append([Vector3(0, sin(a) * r.y, 0), cos(a) * r.x, cos(a) * r.z, col])
	loft(rs, sides, true, Vector3.BACK, 0.0, TAU, 0.0, false)
	k.xf = keep


func ball(at: Vector3, r: Vector3, col: Variant, sides := 6, rings := 4) -> void:
	dome(at, r, col, sides, rings, Basis(), -PI / 2)


# ---------- Verschmolzene Koerper ----------

## Baustein: Kapsel von a nach b mit Radien ra, rb oder Ellipsoid (r), weich verbunden mit Weite w
static func cap(a: Vector3, b: Vector3, ra: float, rb: float, w: float, col: Color, limb := Vector2.ZERO) -> Dictionary:
	return {a = a, b = b, ra = ra, rb = rb, w = w, col = col, limb = limb, neg = false, e = false}


static func ell(at: Vector3, r: Vector3, w: float, col: Color, limb := Vector2.ZERO) -> Dictionary:
	return {a = at, r = r, w = w, col = col, limb = limb, neg = false, e = true}


## Kerbe: Augenhoehle, Mund, Hautfalte
static func cut(a: Vector3, b: Vector3, r: float, w: float) -> Dictionary:
	return {a = a, b = b, ra = r, rb = r, w = w, col = Color.BLACK, limb = Vector2.ZERO, neg = true, e = false}


static func one(q: Dictionary, p: Vector3) -> float:
	if q.e:
		var d := p - (q.a as Vector3)
		var r: Vector3 = q.r
		var k0 := (d / r).length()
		var k1 := (d / (r * r)).length()
		return k0 * (k0 - 1.0) / k1 if k1 > 0.0001 else -minf(r.x, minf(r.y, r.z))
	var ba: Vector3 = q.b - q.a
	var pa := p - (q.a as Vector3)
	var h := clampf(pa.dot(ba) / maxf(ba.length_squared(), 0.000001), 0.0, 1.0)
	return pa.distance_to(ba * h) - lerpf(q.ra, q.rb, h)


static func field(body: Array, p: Vector3) -> float:
	var d := 9.0
	for q: Dictionary in body:
		var e := one(q, p)
		var w: float = q.w
		if q.neg:
			var h := clampf(0.5 - 0.5 * (d + e) / w, 0.0, 1.0)
			d = lerpf(d, -e, h) + w * h * (1.0 - h)
		elif e - d < w:
			var h := clampf(0.5 + 0.5 * (d - e) / w, 0.0, 1.0)
			d = lerpf(d, e, h) - w * h * (1.0 - h)
	return d


static func slope(body: Array, p: Vector3, e := 0.012) -> Vector3:
	return Vector3(field(body, p + Vector3(e, 0, 0)) - field(body, p - Vector3(e, 0, 0)), field(body, p + Vector3(0, e, 0)) - field(body, p - Vector3(0, e, 0)), field(body, p + Vector3(0, 0, e)) - field(body, p - Vector3(0, 0, e))).normalized()


## Punkt auf die Koerperoberflaeche ziehen
static func snap(body: Array, p: Vector3, lift := 0.0) -> Vector3:
	for i in 6:
		p -= slope(body, p) * field(body, p) * 0.9
	return p + slope(body, p) * lift


## Oberflaeche des Feldes als zusammenhaengendes Netz mit weichen Normalen
func skin(body: Array, box: AABB, h: float, tone := Callable(), keep := Callable()) -> void:
	var nx := int(ceil(box.size.x / h)) + 1
	var ny := int(ceil(box.size.y / h)) + 1
	var nz := int(ceil(box.size.z / h)) + 1
	var val := PackedFloat32Array()
	val.resize(nx * ny * nz)
	for z in nz:
		for y in ny:
			for x in nx:
				val[(z * ny + y) * nx + x] = field(body, box.position + Vector3(x, y, z) * h)
	var id := {}
	var pts := []
	var nrm := []
	var col := []
	var uv := []
	for z in nz - 1:
		for y in ny - 1:
			for x in nx - 1:
				var sum := Vector3.ZERO
				var hits := 0
				var c := []
				for i in 8:
					c.append(val[((z + (i >> 2)) * ny + y + ((i >> 1) & 1)) * nx + x + (i & 1)])
				for e: Array in [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]:
					var a: float = c[e[0]]
					var b: float = c[e[1]]
					if (a < 0.0) != (b < 0.0):
						var pa := Vector3(e[0] & 1, (e[0] >> 1) & 1, e[0] >> 2)
						var pb := Vector3(e[1] & 1, (e[1] >> 1) & 1, e[1] >> 2)
						sum += pa.lerp(pb, a / (a - b))
						hits += 1
				if hits == 0:
					continue
				var p := box.position + (Vector3(x, y, z) + sum / hits) * h
				for i in 2:
					p -= slope(body, p) * clampf(field(body, p), -h * 0.4, h * 0.4)
				id[(z * ny + y) * nx + x] = pts.size()
				pts.append(p)
				var nn := slope(body, p, 0.018)
				nrm.append(nn)
				var low := 9.0
				var ds := []
				for q: Dictionary in body:
					var d := 9.0 if q.neg else one(q, p)
					ds.append(d)
					low = minf(low, d)
				var tot := 0.0
				var cc := Color(0, 0, 0, 0)
				var lx := 0.0
				var arm := 0.0
				var ly := 0.0
				var lw := 0.0
				for i in body.size():
					var w := exp(-(ds[i] - low) / 0.035)
					tot += w
					cc += (body[i].col as Color) * w
					var l: Vector2 = body[i].limb
					if l.x == 2.0:
						arm += w
					else:
						lx += l.x * w
					if l.x != 0.0 and w > lw:
						lw = w
						ly = l.y
				cc /= tot
				cc.a = body[0].col.a
				col.append(tone.call(p, nn, cc) if tone.is_valid() else cc)
				# Arme gehen weich in den Rumpf ueber: UV.x = 3 + Anteil
				uv.append(Vector2(3.0 + arm / tot, ly) if arm / tot > 0.02 else Vector2(lx / tot, ly))
	for z in range(1, nz - 1):
		for y in range(1, ny - 1):
			for x in range(1, nx - 1):
				var i := (z * ny + y) * nx + x
				var a := val[i] < 0.0
				for ax: Array in [[1, nx, nx * ny], [nx, nx * ny, 1], [nx * ny, 1, nx]]:
					if a == (val[i + ax[0]] < 0.0):
						continue
					var q := [i, i - ax[1], i - ax[1] - ax[2], i - ax[2]]
					if not (id.has(q[0]) and id.has(q[1]) and id.has(q[2]) and id.has(q[3])):
						continue
					var w := q.map(func(e: int) -> int: return id[e])
					var mid: Vector3 = (pts[w[0]] + pts[w[2]]) / 2.0
					if keep.is_valid() and not keep.call(mid):
						continue
					var alt: bool = pts[w[0]].distance_squared_to(pts[w[2]]) > pts[w[1]].distance_squared_to(pts[w[3]])
					for t: Array in ([[0, 1, 3], [1, 2, 3]] if alt else [[0, 1, 2], [0, 2, 3]]):
						tri([pts[w[t[0]]], pts[w[t[1]]], pts[w[t[2]]]], [nrm[w[t[0]]], nrm[w[t[1]]], nrm[w[t[2]]]], [col[w[t[0]]], col[w[t[1]]], col[w[t[2]]]], [uv[w[t[0]]], uv[w[t[1]]], uv[w[t[2]]]])


## Band auf der Haut: Guertel, Riemen, Narbe. up = Vector3.ZERO legt die Breite quer zum Verlauf.
func band(body: Array, line: Array, w: float, lift: float, col: Color, closed := false, up := Vector3.ZERO) -> void:
	var p := line.map(func(q: Vector3) -> Vector3: return snap(body, q))
	var m := p.size()
	var top := []
	var bot := []
	var ns := []
	for i in m:
		var t: Vector3 = (p[(i + 1) % m] - p[(i + m - 1) % m]) if closed else (p[mini(i + 1, m - 1)] - p[maxi(i - 1, 0)])
		var nn := slope(body, p[i], 0.03)
		var side := nn.cross(t.normalized()).normalized() if up == Vector3.ZERO else up
		var ww := w * (1.0 if closed or (i > 0 and i < m - 1) else 0.35)
		top.append(p[i] + nn * lift + side * ww / 2)
		bot.append(p[i] + nn * lift - side * ww / 2)
		ns.append(nn)
	var l := k.limb
	for i in (m if closed else m - 1):
		var j := (i + 1) % m
		tri([top[i], top[j], bot[j]], [ns[i], ns[j], ns[j]], [col, col, col], [l, l, l])
		tri([top[i], bot[j], bot[i]], [ns[i], ns[j], ns[i]], [col, col, col], [l, l, l])
		if lift > 0.012:
			var dark := col.darkened(0.3)
			for e: Array in [[top, 1.0], [bot, -1.0]]:
				var a: Vector3 = e[0][i]
				var b: Vector3 = e[0][j]
				var side: Vector3 = (top[i] - bot[i]).normalized() * e[1]
				tri([a, b, b - ns[j] * lift * 1.6], [side, side, side], [dark, dark, dark], [l, l, l])
				tri([a, b - ns[j] * lift * 1.6, a - ns[i] * lift * 1.6], [side, side, side], [dark, dark, dark], [l, l, l])
