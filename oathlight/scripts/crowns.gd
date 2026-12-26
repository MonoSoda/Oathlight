class_name Crowns
extends RefCounted
## Baeume fuer "Bilderbuch" und "Duestere Sage". Groesse und Standort bleiben, damit der Wald gleich gut deckt.
## UV wie in foliage.gd: UV.x = 1 ist Rinde. Die Farbe der Landschaft kommt beim Zeichnen dazu.

const BARK := Color("6b5148")
const DEAD := Color("4a4248")


## key: Aussehen, 0 schlicht oder 1 fein, Baumart (0 Nadelbaum, 1 Laubbaum im Wald, 2 frei stehend)
static func make(key: Vector3i, mat: Material, snow: bool) -> ArrayMesh:
	var k := Foliage.Leafy.new()
	var fine := key.y > 0
	if key.x == Looks.BOOK:
		_book(k, key.z, fine, snow)
	elif key.x == Looks.WILDS:
		_wilds(k, key.z, fine, snow)
	else:
		_saga(k, key.z, fine, snow)
	return k.build(mat)


## Umlaufende Form aus einem Profil (Radius, Hoehe), unten auf Wunsch gewellt wie ein Kuchenrand
static func _bell(k: Foliage.Leafy, mid: Vector3, line: Array[Vector2], sides: int, wave: float, low: Color, high: Color) -> void:
	var at := func(ring: int, s: int) -> Array:
		var a := TAU * s / sides
		var p := line[ring]
		var next := line[mini(ring + 1, line.size() - 1)]
		var last := line[maxi(ring - 1, 0)]
		var r := p.x
		var y := p.y
		if ring == 0 and s % 2 == 1:
			r *= 1.0 - wave * 0.6
			y += wave * 0.5
		var way := next - last
		var out := Vector3(cos(a) * way.y, -way.x, sin(a) * way.y).normalized()
		return [mid + Vector3(cos(a) * r, y, sin(a) * r), out, low.lerp(high, float(ring) / (line.size() - 1))]
	for ring in line.size() - 1:
		for s in sides:
			var q := [at.call(ring, s), at.call(ring, s + 1), at.call(ring + 1, s + 1), at.call(ring + 1, s)]
			for t: Array in ([[0, 1, 2], [0, 2, 3]] if line[ring + 1].x > 0.01 else [[0, 1, 3]]):
				_soft(k, [q[t[0]], q[t[1]], q[t[2]]])


## Dreieck mit eigener Farbe und Richtung je Ecke
static func _soft(k: Foliage.Leafy, q: Array, kind := Vector2.ZERO) -> void:
	var flip: bool = (q[1][0] - q[0][0]).cross(q[2][0] - q[0][0]).dot(q[0][1] + q[1][1] + q[2][1]) > 0.0
	for i: int in ([0, 2, 1] if flip else [0, 1, 2]):
		k.v.append(q[i][0])
		k.n.append(q[i][1])
		k.c.append(q[i][2])
		k.uv.append(kind)
		k.uv2.append(Vector2.ZERO)


## Ast oder Stamm von a nach b
static func _limb(k: Foliage.Leafy, a: Vector3, b: Vector3, ra: float, rb: float, sides: int, color: Color, bark := true) -> void:
	var way := (b - a).normalized()
	var x := way.cross(Vector3(0.3, 0.1, 1.0)).normalized()
	var z := way.cross(x)
	for s in sides:
		var u := x * cos(TAU * s / sides) + z * sin(TAU * s / sides)
		var w := x * cos(TAU * (s + 1) / sides) + z * sin(TAU * (s + 1) / sides)
		var kind := Vector2(1.0 if bark else 0.0, 0)
		k.tri([a + u * ra, a + w * ra, b + w * rb], [u, w, w], color, kind)
		if rb > 0.02:
			k.tri([a + u * ra, b + w * rb, b + u * rb], [u, w, u], color, kind)


static func _book(k: Foliage.Leafy, kind: int, fine: bool, snow: bool) -> void:
	var sides := 10 if fine else 6
	var white := Color("f4f6fb")
	if kind == 0:
		# Tanne aus drei runden Roecken, oben mit krummer Spitze
		_limb(k, Vector3.ZERO, Vector3(0, 1.0, 0), 0.24, 0.16, 5 if fine else 3, BARK)
		for i in 3:
			var r: float = [1.38, 1.06, 0.72][i]
			var y: float = [0.62, 1.72, 2.72][i]
			var tall: float = [1.75, 1.6, 1.55][i]
			var low := Color("2f7a70").lerp(Color("4fa58c"), i / 2.0)
			var high := Color("6cc0a0").lerp(white, 0.75 if snow else 0.0)
			var line: Array[Vector2] = [Vector2(r, 0), Vector2(r * 0.62, tall * 0.42), Vector2(0, tall)]
			_bell(k, Vector3(0.07 * i * i, y, 0), line, sides, 0.34, low, high)
		return
	# Laubbaum wie mit dem Pinsel getupft: ein paar pralle Ballen, unten flach
	var lone := kind == 2
	var foot := 2.1 if lone else 1.25
	_limb(k, Vector3.ZERO, Vector3(0.12, foot + 0.5, 0), 0.3, 0.17, 5 if fine else 4, BARK)
	var balls: Array = [[Vector3(0, foot, 0), 1.28, 2.0], [Vector3(0.5, foot + 1.05, 0.1), 0.86, 1.45]]
	if lone:
		balls = [[Vector3(0, foot, 0), 1.12, 1.9], [Vector3(0.12, foot + 1.25, 0), 0.82, 1.75]]
	elif fine:
		balls.append([Vector3(-0.72, foot + 0.35, 0.45), 0.78, 1.15])
	for b: Array in balls:
		var r: float = b[1]
		var tall: float = b[2]
		var line: Array[Vector2] = [Vector2(r * 0.80, 0), Vector2(r * 1.04, tall * 0.30), Vector2(r * 0.78, tall * 0.72), Vector2(0, tall)]
		if fine:
			line = [Vector2(r * 0.80, 0), Vector2(r * 1.04, tall * 0.26), Vector2(r * 0.96, tall * 0.55), Vector2(r * 0.60, tall * 0.86), Vector2(0, tall)]
		_bell(k, b[0], line, sides, 0.16, Color(0.72, 0.74, 0.86), Color(1.06, 1.05, 0.98))


## Alter Wald: Wurzeln, knorriger Stamm und eine Krone aus vielen kleinen Blattkarten, die am Umriss ausfranst.
## Innen steht ein dunkler Kern, damit man nicht hindurchsieht. Ton der Karte: oben hell, unten dunkel.
static func _wilds(k: Foliage.Leafy, kind: int, fine: bool, snow: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 70 + kind
	var leaf := func(at: Vector3, out: Vector3, r: float, tone: float) -> void:
		var face := (out + Vector3(0, 0.55, 0) + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))).normalized()
		var side := face.cross(Vector3(0.2, 1.0, 0.1)).normalized().rotated(face, rng.randf_range(-0.5, 0.5))
		k.card(at, side * r, face.cross(side) * r, out, tone, Vector2(rng.randi_range(0, 40), rng.randi_range(0, 40)) * 3.0)
	var core := func(mid: Vector3, r: Vector3) -> void:
		for i in 6:
			var a := Vector3(cos(i * TAU / 6.0), 0, sin(i * TAU / 6.0))
			var b := Vector3(cos((i + 1) * TAU / 6.0), 0, sin((i + 1) * TAU / 6.0))
			for up: float in [1.0, -1.0]:
				var tip := Vector3(0, up, 0)
				k.tri([mid + a * r, mid + b * r, mid + tip * r], [a, b, tip], Color(0.24, 0.24, 0.24), Vector2.ZERO)
	var lone := kind == 2
	var tall := 1.2 if kind == 0 else (2.4 if lone else 1.8)
	_limb(k, Vector3.ZERO, Vector3(0.06, tall, 0.0), 0.26 if kind == 0 else 0.30, 0.15, 5, BARK)
	for i in 5: # Wurzeln
		var a := i * TAU / 5.0 + rng.randf() * 0.5
		_limb(k, Vector3(0, 0.38, 0), Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.55, 0.85) + Vector3(0, -0.05, 0), 0.13, 0.03, 3, BARK)
	if kind == 0:
		# Fichte: Stufen aus haengenden Zweigen, nach oben schmaler
		core.call(Vector3(0, 2.3, 0), Vector3(0.62, 1.75, 0.62))
		var tiers := 9 if fine else 6
		for t in tiers:
			var f := float(t) / (tiers - 1)
			var r := lerpf(1.18, 0.10, f)
			var many := int(lerpf(11.0 if fine else 7.0, 3.0, f))
			for i in many:
				var a := t * 0.7 + i * TAU / many
				var out := Vector3(cos(a), 0.0, sin(a))
				var tone := lerpf(0.42, 0.80, f) + 0.16 * (t % 2) + rng.randf_range(-0.06, 0.06)
				leaf.call(out * r * rng.randf_range(0.78, 1.0) + Vector3(0, lerpf(0.85, 4.15, f) - 0.14 * r, 0), (out + Vector3(0, 0.45, 0)).normalized(), lerpf(0.47, 0.27, f), tone + 0.12)
		for i in k.c.size(): # kuehles Tannengruen
			if k.uv[i].x < 0.5:
				k.c[i] *= Color("a0e0d4") if snow else Color("6cc4a8")
		return
	var mid := Vector3(0, 3.15 if lone else 2.35, 0)
	core.call(mid, Vector3(0.95, 0.85, 0.95))
	var clumps := 12 if fine else 8
	for i in clumps:
		var y := 1.0 - 1.55 * (i + 0.5) / clumps
		var a := i * 2.39996
		var dir := Vector3(sqrt(1.0 - y * y) * cos(a), y, sqrt(1.0 - y * y) * sin(a))
		var heart := mid + dir * Vector3(0.86, 0.74, 0.86)
		var many := 9 if fine else 7
		for s in many:
			var v := 1.0 - 1.4 * (s + 0.5) / many
			var b := s * 2.39996 + i
			var out := Vector3(sqrt(1.0 - v * v) * cos(b), v, sqrt(1.0 - v * v) * sin(b))
			if out.dot(dir) < -0.45:
				continue
			leaf.call(heart + out * 0.46, (out + dir * 0.6).normalized(), rng.randf_range(0.34, 0.44), clampf(0.60 + 0.34 * out.y + 0.18 * dir.y, 0.10, 1.0))


static func _saga(k: Foliage.Leafy, kind: int, fine: bool, snow: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + kind
	if kind == 0:
		# Hohe, schmale Fichte: haengende, zerzauste Zweige, dazwischen sieht man den Stamm
		_limb(k, Vector3.ZERO, Vector3(0.05, 4.3, 0), 0.2, 0.0, 4 if fine else 3, DEAD)
		var tiers := 6 if fine else 5
		var tips := 7 if fine else 5
		for t in tiers:
			var f := float(t) / (tiers - 1)
			var y := lerpf(1.0, 4.0, f)
			var r := lerpf(1.24, 0.34, f) * (1.0 if t % 2 == 0 else 0.84)
			var tone := Color("39544f").lerp(Color("5d7a70"), f)
			if snow:
				tone = tone.lerp(Color("e6ecf2"), 0.55)
			for i in tips:
				var a := t * 0.9 + i * TAU / tips
				var long := rng.randf_range(0.72, 1.15)
				var out := Vector3(cos(a), 0, sin(a))
				var tip := out * r * long + Vector3(0, y - 0.42 * long, 0)
				var peak := Vector3(0, y + 0.72, 0)
				for s: float in [-1.0, 1.0]:
					var b := a + s * TAU / tips * 0.5
					var dent := Vector3(cos(b), 0, sin(b))
					k.tri([peak, tip, dent * r * 0.36 + Vector3(0, y + 0.12, 0)], [(out + Vector3(0, 1.0, 0)).normalized(), out, (dent + Vector3(0, 0.6, 0)).normalized()], tone if s > 0.0 else tone.darkened(0.16))
		return
	# Knorriger Baum: krummer Stamm, kahle Aeste
	var lone := kind == 2
	var top := 2.5 if lone else 1.9
	var bend := Vector3(0.24, top * 0.5, 0.1)
	var head := Vector3(-0.08, top, 0)
	_limb(k, Vector3.ZERO, bend, 0.32, 0.22, 5 if fine else 4, DEAD)
	_limb(k, bend, head, 0.22, 0.17, 5 if fine else 4, DEAD)
	var arms := 6 if fine else 4
	for i in arms:
		var a := i * TAU / arms + rng.randf() * 0.6
		var out := Vector3(cos(a), 0, sin(a))
		var from := bend.lerp(head, 0.55 + 0.45 * (i % 3) / 2.0)
		var elbow := from + out * rng.randf_range(0.65, 0.95) + Vector3(0, rng.randf_range(0.35, 0.8), 0)
		var end := elbow + out.rotated(Vector3.UP, 0.6) * rng.randf_range(0.35, 0.6) + Vector3(0, rng.randf_range(0.7, 1.35), 0)
		_limb(k, from, elbow, 0.12, 0.075, 3, DEAD.lightened(0.05), false)
		_limb(k, elbow, end, 0.075, 0.0, 3, DEAD.lightened(0.12), false)
		if fine or lone:
			_limb(k, elbow, elbow + out.rotated(Vector3.UP, -0.8) * 0.62 + Vector3(0, 0.55, 0), 0.055, 0.0, 3, DEAD.lightened(0.12), false)
	# Im Wald haengt noch zerfetztes, dunkles Laub daran, sonst gaebe er keine Deckung mehr
	for i in (3 if lone else (7 if fine else 4)):
		var a := i * 2.4 + 0.5
		var mid := Vector3(cos(a) * 0.72, top + 0.55 + 0.30 * (i % 3), sin(a) * 0.72)
		var r := rng.randf_range(0.34, 0.46) if lone else rng.randf_range(0.70, 0.90)
		var tone := Color(0.60, 0.60, 0.60).lerp(Color(0.95, 0.92, 0.86), i % 3 / 2.0)
		for s in 6:
			var b0 := s * TAU / 6.0
			var b1 := (s + 1) * TAU / 6.0
			var ra := r * (1.15 if s % 2 == 0 else 0.62)
			var rb := r * (1.15 if s % 2 == 1 else 0.62)
			var p := mid + Vector3(cos(b0) * ra, -0.16 * (s % 2), sin(b0) * ra)
			var q := mid + Vector3(cos(b1) * rb, -0.16 * ((s + 1) % 2), sin(b1) * rb)
			var up := (p + q) / 2.0 - mid + Vector3(0, r, 0)
			k.tri([p, q, mid + Vector3(0, r * 0.62, 0)], [up.normalized(), up.normalized(), Vector3.UP], tone)


## Alter Wald: dieselbe Figur schlanker, mit kleinerem Kopf und laengeren Beinen. Waffen in der Hand bleiben, wie sie sind.
## Das Gelenk des Waffenarms (UV.x = 2) verraet, wie hoch die Schultern sitzen.
static func lanky(plain: Array) -> Array:
	var v: PackedVector3Array = plain[Mesh.ARRAY_VERTEX].duplicate()
	var uv: PackedVector2Array = plain[Mesh.ARRAY_TEX_UV].duplicate()
	var arm := 0.0
	var hip := 0.0
	var fire := false
	for u in uv:
		if absf(u.x - 2.0) < 0.05:
			arm = u.y
		elif u.x > 8.5:
			fire = true # das Feuer am Schwert rechnet mit dem alten Gelenk
		elif absf(u.x) > 0.1:
			hip = u.y
	if arm < 0.5 or arm > 2.5:
		return [] # Maschinen und Riesen
	var tall := 0.0 if fire or arm > 1.6 or hip < 0.4 else 0.26 # so viel laenger werden die Beine
	var neck := arm + 0.10
	for i in v.size():
		var p := v[i]
		var u := uv[i]
		if absf(u.x) < 0.1 and p.y > neck and absf(p.z) < 0.75:
			# Kopf, Helm, Haar. Was seitlich in der Hand liegt, bleibt
			var much := 1.0 - smoothstep(0.42, 0.60, absf(p.x))
			p = p.lerp(Vector3(p.x * 0.74, neck + (p.y - neck) * 0.78, p.z * 0.76), much)
		if tall > 0.0:
			if absf(u.x) > 1.5 or p.y > hip:
				p.y += tall * hip
			else:
				p.y *= 1.0 + tall
			if absf(u.x) < 1.5 and p.y < neck + tall * hip:
				p.x *= 0.90
				p.z *= 0.92
			if absf(u.x) > 0.1:
				uv[i].y = u.y * (1.0 + tall) if absf(u.x) < 1.5 else u.y + tall * hip
		v[i] = p
	var out := plain.duplicate()
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_TEX_UV] = uv
	return out


## Alter Wald: glatte Laubkugeln an Haeusern, Weiden und Riesenbaeumen bekommen Blattbueschel, der Umriss franst aus.
## Die Tafeln erkennt look_paint an UV.x > 50.
static func tufted(plain: Array, parts: Array) -> Array:
	var v: PackedVector3Array = plain[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = plain[Mesh.ARRAY_COLOR]
	var spots := []
	var all := 0.0
	for part: Array in parts:
		if not part[2] in [Blocks.BALL, Blocks.CONE]:
			continue
		var tint := c[part[0]]
		if not (absf(tint.a - MeshKit.LEAF) < 0.05 or (tint.g > tint.r and tint.g > tint.b * 0.9 and maxf(tint.r, tint.b) < tint.g - 0.10)):
			continue
		var mid: Vector3 = (part[4] as Transform3D).origin
		for i in range(part[0], part[0] + part[1], 3):
			var area := (v[i + 1] - v[i]).cross(v[i + 2] - v[i]).length() * 0.5
			all += area
			spots.append([i, area, mid])
	if spots.is_empty():
		return []
	var out := plain.duplicate(true)
	out[Mesh.ARRAY_TANGENT] = null # rechnet die Engine selbst dazu, hier braucht sie niemand
	var rng := RandomNumberGenerator.new()
	rng.seed = v.size()
	var per := maxf(0.22, all / 1400.0) # hoechstens 1400 Tafeln je Netz
	var due := 0.0
	var nv := PackedVector3Array()
	var nn := PackedVector3Array()
	var nc := PackedColorArray()
	var nu := PackedVector2Array()
	for s: Array in spots:
		due += s[1] / per
		while due >= 1.0:
			due -= 1.0
			var a := rng.randf()
			var b := rng.randf()
			if a + b > 1.0:
				a = 1.0 - a
				b = 1.0 - b
			var at: Vector3 = v[s[0]] + (v[s[0] + 1] - v[s[0]]) * a + (v[s[0] + 2] - v[s[0]]) * b
			var away: Vector3 = (at - s[2]).normalized()
			var face := (away + Vector3(0, 0.5, 0) + Vector3(rng.randf_range(-0.35, 0.35), 0, rng.randf_range(-0.35, 0.35))).normalized()
			var x := face.cross(Vector3(0.2, 1.0, 0.1)).normalized().rotated(face, rng.randf_range(-0.5, 0.5))
			var r := rng.randf_range(0.36, 0.50) * maxf(1.0, sqrt(per / 0.22) * 0.8)
			var y := x.cross(face) * r
			x *= r
			at += away * 0.10
			var plot := Vector2(60 + 3 * rng.randi_range(0, 40), 60 + 3 * rng.randi_range(0, 40))
			var pts := [at - x - y, at + x - y, at + x + y, at - x + y]
			var ends := [Vector2(0, 0), Vector2(3, 0), Vector2(3, 3), Vector2(0, 3)]
			var turn := [0, 1, 2, 0, 2, 3]
			if (pts[2] - pts[0]).cross(pts[1] - pts[0]).dot(away) < 0.0:
				turn = [0, 2, 1, 0, 3, 2]
			for k: int in turn:
				nv.append(pts[k])
				nn.append(away)
				nc.append(c[s[0]])
				nu.append(plot + ends[k])
	out[Mesh.ARRAY_VERTEX].append_array(nv)
	out[Mesh.ARRAY_NORMAL].append_array(nn)
	out[Mesh.ARRAY_COLOR].append_array(nc)
	out[Mesh.ARRAY_TEX_UV].append_array(nu)
	return out
