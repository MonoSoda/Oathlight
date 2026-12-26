class_name SlabLook
extends RefCounted
## Knoepfe und Tafeln der Pakete: Bauklotz, gemaltes Schild oder Eisenplatte. Lage und Groesse bleiben wie in Slab.

const TINT := Color("16303f") # Kloetzchenwelt: dunkler Rand
const INK := Color("261c42") # Bilderbuch: Tusche
const PAPER := Color("fcf7ed")
const IRON := Color("0b0d10")


static func draw(s: Slab, to: RID, rect: Rect2, tone: Array) -> void:
	var top := s.face(rect).grow(2.0)
	var high: Color = tone[0]
	var low: Color = tone[1]
	if s.off:
		high = high.darkened(0.45)
		low = low.darkened(0.25)
	elif s.down:
		high = high.lightened(0.3)
		low = low.lightened(0.2)
	match Looks.now:
		Looks.BLOCKS:
			_brick(s, to, top, high, low)
		Looks.BOOK:
			_painted(s, to, top, high, low)
		Looks.WILDS:
			_plank(s, to, top, high, low)
		_:
			_forged(s, to, top, high, low, tone[2])


static func _fill(s: Slab, to: RID, pts: PackedVector2Array, high: Color, low: Color) -> void:
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(p)
	var tint := PackedColorArray()
	for p in pts:
		var c := high.lerp(low, clampf((p.y - box.position.y) / maxf(box.size.y, 1.0), 0.0, 1.0))
		c.a *= s.alpha
		tint.append(c)
	RenderingServer.canvas_item_add_polygon(to, pts, tint)


static func _rect(s: Slab, to: RID, r: Rect2, c: Color) -> void:
	RenderingServer.canvas_item_add_rect(to, r, Color(c, c.a * s.alpha))


## Rechteck mit Stufen statt runder Ecken
static func _notched(r: Rect2, n: float) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	return PackedVector2Array([Vector2(a.x + n * 2, a.y), Vector2(b.x - n * 2, a.y), Vector2(b.x - n * 2, a.y + n), Vector2(b.x - n, a.y + n), Vector2(b.x - n, a.y + n * 2), Vector2(b.x, a.y + n * 2),
		Vector2(b.x, b.y - n * 2), Vector2(b.x - n, b.y - n * 2), Vector2(b.x - n, b.y - n), Vector2(b.x - n * 2, b.y - n), Vector2(b.x - n * 2, b.y), Vector2(a.x + n * 2, b.y),
		Vector2(a.x + n * 2, b.y - n), Vector2(a.x + n, b.y - n), Vector2(a.x + n, b.y - n * 2), Vector2(a.x, b.y - n * 2), Vector2(a.x, a.y + n * 2), Vector2(a.x + n, a.y + n * 2), Vector2(a.x + n, a.y + n), Vector2(a.x + n * 2, a.y + n)])


static func _brick(s: Slab, to: RID, top: Rect2, high: Color, low: Color) -> void:
	var board := s.hue == "panel"
	var n := 2.5
	var sock := s.depth - (3.0 if s.down else 0.0)
	_fill(s, to, _notched(Rect2(top.position + Vector2(0, sock), top.size).grow(0.5), n), TINT, TINT)
	_fill(s, to, _notched(top, n), TINT, TINT)
	if board:
		high = Color("24505f")
		low = Color("1c4052")
	else:
		low = high.lerp(low, 0.25)
	var face := top.grow(-2.5)
	_rect(s, to, face, high.lerp(low, 0.5))
	# grobe Tupfen, immer an derselben Stelle
	for p in Slab._flecks(face.size):
		var q := (p / 4.0).floor() * 4.0
		if q.x > 4 and q.y > 6 and q.x < face.size.x - 8 and q.y < face.size.y - 10:
			_rect(s, to, Rect2(face.position + q, Vector2(4, 4)), Color(1, 1, 1, 0.07 if board else 0.13))
	var edge := 3.0
	_rect(s, to, Rect2(face.position, Vector2(face.size.x, edge)), high.lightened(0.18 if board else 0.42))
	_rect(s, to, Rect2(face.position, Vector2(edge, face.size.y)), high.lightened(0.10 if board else 0.22))
	_rect(s, to, Rect2(face.position + Vector2(0, face.size.y - edge - 1.0), Vector2(face.size.x, edge + 1.0)), low.darkened(0.38))
	_rect(s, to, Rect2(face.position + Vector2(face.size.x - edge, 0), Vector2(edge, face.size.y)), low.darkened(0.24))


## Alter Wald: fast schwarze Tafel, Kupferrand mit Stufenecken, bei Knoepfen etwas Farbe des Knopfs
static func _plank(s: Slab, to: RID, top: Rect2, high: Color, low: Color) -> void:
	var board := s.hue == "panel"
	var rim := Color("08070a")
	var copper := Color("5a3a30") if s.off else (Color("d29a6c") if s.down else Color("9c6650"))
	_fill(s, to, _notched(Rect2(top.position + Vector2(0, s.depth - (3.0 if s.down else 0.0)), top.size).grow(0.5), 2.5), rim, rim)
	_fill(s, to, _notched(top, 2.5), rim, rim)
	_fill(s, to, _notched(top.grow(-1.5), 2.5), copper.lightened(0.12), copper.darkened(0.30))
	var fill := Color("131014") if board else Color("1b1618").lerp(high.lerp(low, 0.5), 0.30)
	var face := top.grow(-3.5)
	_fill(s, to, _notched(face, 2.5), rim, rim)
	_fill(s, to, _notched(face.grow(-1.0), 2.5), fill.lightened(0.05), fill.darkened(0.18))
	if minf(top.size.x, top.size.y) > 44.0: # geknickte Zierecken
		for i in 4:
			var a := Vector2(face.position.x + 5.0 if i % 2 == 0 else face.end.x - 5.0, face.position.y + 5.0 if i < 2 else face.end.y - 5.0)
			var dx := 7.0 if i % 2 == 0 else -7.0
			var dy := 7.0 if i < 2 else -7.0
			_rect(s, to, Rect2(a, Vector2(dx, signf(dy) * 1.8)).abs(), Color(copper, 0.75))
			_rect(s, to, Rect2(a, Vector2(signf(dx) * 1.8, dy)).abs(), Color(copper, 0.75))


## Von Hand gezogener Umriss, fuer jede Groesse immer gleich
static func _wobble(r: Rect2, round_by: float, shake: float, luck: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = luck + int(r.size.x * 131.0 + r.size.y)
	var line := PackedVector2Array()
	for i in 4:
		var mid := Vector2(r.end.x - round_by if i in [0, 3] else r.position.x + round_by, r.end.y - round_by if i in [0, 1] else r.position.y + round_by)
		for k in 5:
			line.append(mid + Vector2.from_angle((i + k / 4.0) * PI / 2.0) * round_by)
	for i in line.size():
		var a := line[i]
		var b := line[(i + 1) % line.size()]
		var many := maxi(1, int(a.distance_to(b) / 26.0))
		for k in many:
			pts.append(a.lerp(b, float(k) / many) + Vector2(rng.randf_range(-shake, shake), rng.randf_range(-shake, shake)))
	return pts


static func _painted(s: Slab, to: RID, top: Rect2, high: Color, low: Color) -> void:
	var board := s.hue == "panel"
	var bow := minf(s.radius, minf(top.size.x, top.size.y) * 0.32)
	var paper := Color(PAPER, 0.95 if s.alpha > 0.8 else 0.8)
	_fill(s, to, _wobble(Rect2(top.position + Vector2(1.5, s.depth - 1.0), top.size).grow(0.5), bow, 0.7, 5), Color(INK, 0.35), Color(INK, 0.35))
	_fill(s, to, _wobble(top.grow(0.5), bow, 0.9, 1), paper, paper)
	if board:
		high = Color("4d4a86")
		low = Color("37386e")
	else:
		high = high.lerp(Color("fff1dc"), 0.10)
		low = high.lerp(low, 0.55)
	var body := top.grow(-3.2)
	_fill(s, to, _wobble(body, maxf(bow - 2.5, 1.0), 1.0, 2), high, low)
	# Pinselzuege quer ueber die Flaeche
	var rng := RandomNumberGenerator.new()
	rng.seed = int(top.size.x * 7.0 + top.size.y)
	var y := 5.0
	while y < body.size.y - 5.0:
		var a := Vector2(rng.randf_range(3, body.size.x * 0.35), y)
		var b := Vector2(rng.randf_range(body.size.x * 0.55, body.size.x - 4.0), y + rng.randf_range(-1.5, 1.5))
		var tone := Color(1, 0.97, 0.9, 0.08 if board else 0.17) if rng.randf() < 0.6 else Color(0.1, 0.05, 0.3, 0.10)
		tone.a *= s.alpha
		RenderingServer.canvas_item_add_line(to, body.position + a, body.position + b, tone, rng.randf_range(1.5, 4.0), true)
		y += rng.randf_range(4.0, 9.0) * (2.0 if board else 1.0)
	for k in 2:
		var line := _wobble(top.grow(-0.8 - 0.7 * k), bow, 0.9 + 0.5 * k, 3 + k)
		line.append(line[0])
		RenderingServer.canvas_item_add_polyline(to, line, PackedColorArray([Color(INK, (0.95 if k == 0 else 0.5) * maxf(s.alpha, 0.8))]), 1.8 if k == 0 else 0.9, true)


static func _forged(s: Slab, to: RID, top: Rect2, high: Color, low: Color, glow: Color) -> void:
	var board := s.hue == "panel"
	var cut := minf(s.radius, minf(top.size.x, top.size.y) * 0.3) * 0.5
	s._plate(to, Rect2(top.position + Vector2(0, s.depth - (3.0 if s.down else 0.0)), top.size).grow(1.0), cut, Color(IRON, 0.7), Color(IRON, 0.7))
	s._plate(to, top, cut, IRON, IRON)
	s._plate(to, top.grow(-1.2), cut - 0.5, Color("8a939b"), Color("2b3036"))
	s._plate(to, top.grow(-3.0), cut - 1.2, IRON, IRON)
	var plate := top.grow(-3.8)
	if board:
		s._plate(to, plate, cut - 1.6, Color("23282d"), Color("14171b"))
	else:
		s._plate(to, plate, cut - 1.6, Color("343a41").lerp(high, 0.30), Color("15181c").lerp(low, 0.34))
	for f: Vector2 in Slab._flecks(plate.size): # Hammerschlaege
		_rect(s, to, Rect2(plate.position + f, Vector2(3.0, 1.2)), Color(0.8, 0.88, 0.95, 0.07))
		_rect(s, to, Rect2(plate.position + f + Vector2(0, 1.2), Vector2(3.0, 1.0)), Color(0, 0, 0, 0.25))
	if board:
		for x: float in [6.5, plate.size.x - 6.5]:
			for y: float in [6.5, plate.size.y - 6.5]:
				var p := plate.position + Vector2(x, y)
				RenderingServer.canvas_item_add_circle(to, p, 2.8, Color(IRON, s.alpha))
				RenderingServer.canvas_item_add_circle(to, p - Vector2(0.4, 0.5), 1.9, Color(Color("7c858d"), s.alpha))
	elif not s.off:
		# Glut in einem Spalt, gedrueckt lodert sie auf
		var y := plate.end.y - 3.6
		var w := plate.size.x * 0.5 - 7.0
		var mid := plate.get_center().x
		for k in 3:
			_rect(s, to, Rect2(mid - w * (1.0 - k * 0.12), y - 3.0 + k * 1.2, w * 2.0 * (1.0 - k * 0.12), 6.0 - k * 2.3), Color(high if k < 2 else glow, [0.16, 0.34, 1.0][k] * (1.0 if s.down else 0.85)))
