class_name KFigures
extends RefCounted
## Alle Truppen im Stil K. Blick nach +z, rechte Hand bei -x. Masse je Figur, Endgroesse in SIZE.

const SIZE := {
	guard = 1.0, archer = 1.09, dwarf = 0.86, captain = 1.2, hare = 0.98, wolf = 1.1, wolf_beast = 1.5, cat = 0.96,
	goblin = 0.7, goblin_hood = 0.67, goblin_pot = 0.72, darkelf = 1.1, orc = 1.2, undead = 1.02, imp = 0.62, ogre = 2.35}
const ALIAS := {human = "guard", elf = "archer", commander = "captain"}

var m: KMold
var k: StyleKit
var P: Dictionary
var glow: Callable


func _init(kit: StyleKit, pal: Dictionary, shine: Callable, detail := 1.0) -> void:
	k = kit
	m = KMold.new(kit)
	m.detail = detail
	P = pal
	glow = shine


static func size_of(kind: String) -> float:
	return SIZE[ALIAS.get(kind, kind)]


func build(kind: String) -> void:
	kind = ALIAS.get(kind, kind)
	if kind.begins_with("goblin"):
		_goblin(kind)
	else:
		call("_" + kind)
	k.limb = Vector2.ZERO


func V(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


# ---------- Bausteine ----------

## Bein mit Wade und Schuh. r = [Schenkel, Knie, Wade, Knoechel]
func leg(s: float, hip: Vector3, knee: Vector3, ank: Vector3, r: Array, upper: Color, lower: Color, shoe: Color, foot := 0.2, cuff := true) -> void:
	k.limb = Vector2(s, hip.y)
	var j := hip.lerp(knee, 0.94)
	var rings := [[hip, r[0], r[0] * 1.08, upper], [hip.lerp(knee, 0.5), r[0] * 0.92, r[0] * 0.98, upper], [j, r[1], r[1] * 1.05, upper]]
	if cuff:
		rings.append([knee.lerp(ank, 0.02), r[1] * 1.18, r[1] * 1.22, lower.lightened(0.08)])
	rings.append_array([[knee.lerp(ank, 0.3) + V(0, 0, -0.012), r[2], r[2] * 1.1, lower], [ank + V(0, 0.03, 0), r[3], r[3] * 1.1, lower]])
	m.loft(rings, 7)
	var f := shoe
	m.loft([[ank + V(0, -0.035, -0.07), 0.032, 0.035, f], [ank + V(0, 0.0, -0.01), 0.05, 0.06, f], [ank + V(s * 0.008, -0.03, foot * 0.55), 0.056, 0.042, f], [ank + V(s * 0.012, -0.05, foot), 0.036, 0.022, f.darkened(0.12)]], 6, false, Vector3.UP)
	k.limb = Vector2.ZERO


## Arm mit Ellenbogen. r = [Schulter, Ellenbogen, Unterarm, Handgelenk]
func arm(s: float, sh: Vector3, el: Vector3, wr: Vector3, r: Array, sleeve: Color, fore: Color, cuff := true) -> void:
	k.limb = Vector2(2, sh.y) if s < 0 else Vector2.ZERO
	var rings := [[sh + (sh - el).normalized() * r[0] * 0.75, r[0] * 0.55, r[0] * 0.55, sleeve], [sh, r[0], r[0], sleeve], [sh.lerp(el, 0.55), r[0] * 0.86, r[0] * 0.9, sleeve]]
	if not cuff:
		rings.append_array([[sh.lerp(el, 0.88), r[1] * 1.04, r[1] * 1.04, sleeve], [el.lerp(wr, 0.14), r[1] * 1.04, r[1] * 1.04, fore]])
	if cuff:
		rings.append([el, r[1], r[1], sleeve])
		rings.append([el.lerp(wr, 0.08), r[1] * 1.15, r[1] * 1.15, fore.lightened(0.08)])
	rings.append_array([[el.lerp(wr, 0.32), r[2], r[2], fore], [wr, r[3], r[3], fore]])
	m.loft(rings, 7)


## Faust um einen Schaft. ax = Richtung des Schafts
func fist(s: float, wr: Vector3, at: Vector3, r: float, col: Color, ax := Vector3.UP) -> void:
	var d := (at - wr).normalized()
	var out := d.cross(ax).normalized()
	m.loft([[wr, r * 0.62, r * 0.7, col], [wr.lerp(at, 0.55), r * 0.8, r * 1.05, col], [at + d * r * 0.25, r * 0.72, r * 1.0, col], [at + d * r * 0.7, r * 0.3, r * 0.75, col.darkened(0.1)]], 7, false, ax)
	if m.detail < 1.0:
		return
	for i in 4:
		var h := (i - 1.5) * r * 0.47
		var a := at + ax * h + d * r * 0.55 - out * s * r * 0.3
		m.tube([a - out * s * r * 0.2, a + d * r * 0.42 + out * s * r * 0.42, a - d * r * 0.05 + out * s * r * 0.95], [r * 0.24, r * 0.27, r * 0.18], [col.darkened(0.08), col, col.darkened(0.06)], 4)
	m.tube([wr.lerp(at, 0.6) + ax * r * 0.5, at + ax * r * 0.95 + d * r * 0.2, at + ax * r * 0.8 + d * r * 0.85], [r * 0.3, r * 0.3, r * 0.17], col, 5)


## Menschenaehnlicher Kopf. o: jaw, nose, brow, ear, eye, iris, age
func head(at: Vector3, r: float, skin: Color, o := {}) -> void:
	var jaw: float = o.get("jaw", 1.0)
	var nose: float = o.get("nose", 0.26)
	var warm := skin.lerp(Color("b0503c"), 0.12)
	var shade := skin.darkened(0.14)
	m.loft([
		[at + V(0, -1.22, 0.42) * r, 0.16 * r * jaw, 0.12 * r, skin],
		[at + V(0, -1.08, 0.36) * r, 0.42 * r * jaw, 0.42 * r, skin],
		[at + V(0, -0.72, 0.2) * r, 0.68 * r * jaw, 0.66 * r, skin, 0.03 * r],
		[at + V(0, -0.5, 0.12) * r, 0.78 * r * lerpf(1, jaw, 0.6), 0.76 * r, warm, 0.03 * r],
		[at + V(0, -0.26, 0.06) * r, 0.85 * r, 0.83 * r, [warm, skin], nose * r],
		[at + V(0, 0.08, 0.02) * r, 0.88 * r, 0.84 * r, [shade, skin], nose * 0.45 * r],
		[at + V(0, 0.34, 0.0) * r, 0.92 * r, 0.94 * r, skin, 0.05 * r],
		[at + V(0, 0.72, -0.04) * r, 0.82 * r, 0.86 * r, skin],
		[at + V(0, 1.02, -0.08) * r, 0.45 * r, 0.5 * r, skin],
		[at + V(0, 1.12, -0.08) * r, 0.0, 0.0, skin]], 10, true)
	if o.get("neck", true):
		m.loft([[at + V(0, -2.1, -0.15) * r, r * 0.62, r * 0.62, shade], [at + V(0, -0.7, -0.08) * r, r * 0.52, r * 0.52, shade]], 7, true, Vector3.BACK, 0, TAU, 0, false)
	face(at + V(0, 0.07, 0.86) * r, r, o.get("eye", Color("f6f1e6")), o.get("iris", Color("3a2a20")), o.get("brow", skin.darkened(0.5)), o.get("angry", 0.0), skin.darkened(0.42))


func face(at: Vector3, r: float, white: Color, iris: Color, brow: Color, angry: float, lip: Color, spread := 0.38) -> void:
	for s: float in [-1.0, 1.0]:
		var n := V(s * 0.42, 0.02, 1)
		var e := at + V(s * spread * r, 0, -0.02 * r)
		if white.a < 0.5:
			m.disc(e + n * 0.012 * r, n, 0.2 * r, 0.12 * r, white, 6, -s * angry)
		else:
			m.disc(e + n * 0.012 * r, n, 0.2 * r, 0.115 * r, white, 6, -s * angry * 0.6)
			m.disc(e + V(-s * 0.02, 0.0, 0.05) * r, n, 0.085 * r, 0.105 * r, iris, 6)
		var a := e + V(-s * 0.2, 0.15 - angry * 0.12, 0.1) * r
		var b := e + V(s * 0.2, 0.2 + angry * 0.12, -0.02) * r
		m.tube([a, a.lerp(b, 0.5) + V(0, 0.04, 0.03) * r, b], [0.05 * r, 0.06 * r, 0.02 * r], brow, 4)
	if lip.a > 0.0:
		m.disc(at + V(0, -0.66, 0.02) * r, V(0, -0.1, 1), 0.24 * r, 0.035 * r, lip, 6)


## Rumpf aus Huefte, Taille, Brust, Schultern
func trunk(y0: float, y1: float, hip: float, waist: float, chest: float, deep: float, col: Color, lean := 0.0) -> void:
	var h := y1 - y0
	var f := func(t: float) -> Vector3: return V(0, y0 + h * t, lean * t * t)
	m.loft([[f.call(-0.12), hip * 0.8, hip * deep * 0.85, col.darkened(0.25)], [f.call(0.05), hip, hip * deep, col.darkened(0.1)], [f.call(0.3), waist, waist * deep, col], [f.call(0.6), chest * 0.96, chest * deep, col, 0.012], [f.call(0.82), chest, chest * deep * 0.98, col, 0.01], [f.call(0.96), chest * 0.78, chest * deep * 0.72, col], [f.call(1.06), chest * 0.36, chest * deep * 0.46, col]], 10, true)


func skirt(y0: float, y1: float, r0: float, r1: float, deep: float, col: Color, wave := 0.05, sides := 12) -> void:
	m.loft([[V(0, y0, 0), r0, r0 * deep, col], [V(0, lerpf(y0, y1, 0.5), 0), lerpf(r0, r1, 0.6), lerpf(r0, r1, 0.6) * deep, col, 0.0, wave * 0.6], [V(0, y1, 0), r1, r1 * deep, col.darkened(0.1), 0.0, wave], [V(0, y1 + 0.02, 0), r1 * 0.9, r1 * deep * 0.9, col.darkened(0.45), 0.0, wave], [V(0, lerpf(y0, y1, 0.55), 0), r0 * 0.7, r0 * deep * 0.7, col.darkened(0.6)]], sides, true, Vector3.BACK, 0, TAU, 0, false)


## Zerfetzter Schurz: Zipfel ungleicher Laenge
func rags(y0: float, r: float, deep: float, col: Color, length: float, n := 9, wide := 1.25) -> void:
	for i in n:
		var a := i * TAU / n
		var b := (i + 1.12) * TAU / n
		var c := (a + b) / 2
		var l := length * (0.72 + 0.4 * fposmod(sin(i * 12.9) * 43.7, 1.0))
		var p := func(t: float, rr: float, y: float) -> Vector3: return V(sin(t) * rr, y, cos(t) * rr * deep)
		var nn := V(sin(c), 0.15, cos(c)).normalized()
		var na := V(sin(a), 0.15, cos(a)).normalized()
		var nb := V(sin(b), 0.15, cos(b)).normalized()
		var cc := col.darkened(0.16 * (i % 3) / 2.0)
		var q := [p.call(a, r, y0), p.call(b, r, y0), p.call(b, r * wide, y0 - l * 0.66), p.call(c, r * wide * 1.03, y0 - l), p.call(a, r * wide, y0 - l * 0.6)]
		var ns := [na, nb, nb, nn, na]
		var u := [k.limb, k.limb, k.limb]
		for t: Array in [[0, 1, 2], [0, 2, 4], [4, 2, 3]]:
			m.tri([q[t[0]], q[t[1]], q[t[2]]], [ns[t[0]], ns[t[1]], ns[t[2]]], [cc, cc, cc.darkened(0.15)], u)
			m.tri([q[t[0]], q[t[1]], q[t[2]]], [-ns[t[0]], -ns[t[1]], -ns[t[2]]], [cc.darkened(0.5), cc.darkened(0.5), cc.darkened(0.5)], u)


func belt(y: float, r: float, deep: float, h: float, col: Color, buckle: Color, z := 0.0) -> void:
	m.loft([[V(0, y - h, z), r * 0.97, r * deep * 0.97, col.darkened(0.2)], [V(0, y - h * 0.8, z), r * 1.06, r * deep * 1.07, col], [V(0, y + h * 0.8, z), r * 1.05, r * deep * 1.06, col], [V(0, y + h, z), r * 0.96, r * deep * 0.96, col.darkened(0.2)]], 10, true, Vector3.BACK, 0, TAU, 0, false)
	m.disc(V(0, y, z + r * deep * 1.1 + 0.006), V(0, 0, 1), h * 1.2, h * 1.2, buckle, 4)


## Umhang mit Falten
func cloak(y0: float, y1: float, r0: float, r1: float, deep: float, col: Color, open := 0.62, segs := 10, z := 0.0) -> void:
	var rings := [[V(0, y0, z), r0 * 0.62, r0 * deep * 0.7, col], [V(0, y0 - 0.05, z), r0, r0 * deep, col.lightened(0.04)], [V(0, lerpf(y0, y1, 0.45), z), lerpf(r0, r1, 0.4), lerpf(r0, r1, 0.45) * deep, col, 0, 0.045], [V(0, y1, z), r1, r1 * deep * 1.05, col.darkened(0.12), 0, 0.085]]
	m.panel(rings, PI * open, TAU - PI * open, segs, 0.03)


func pad(s: float, at: Vector3, r: Vector3, col: Color, trim: Color, tilt := 0.5) -> void:
	var b := Basis(Vector3.BACK, -s * tilt)
	m.dome(at, r, col, 8, 3, b, -0.35)
	var keep := k.xf
	k.xf = k.xf * Transform3D(b, at)
	m.loft([[V(0, -r.y * 0.36, 0), r.x * 0.96, r.z * 0.96, trim], [V(0, -r.y * 0.3, 0), r.x * 1.05, r.z * 1.05, trim], [V(0, -r.y * 0.1, 0), r.x * 1.04, r.z * 1.04, trim]], 8, true, Vector3.BACK, 0, TAU, 0, false)
	k.xf = keep


func shaft(a: Vector3, b: Vector3, r: float, col: Color) -> void:
	m.tube([a, b], [r, r * 0.85], col, 5)


func blade_head(at: Vector3, d: Vector3, length: float, w: float, col: Color, ring: Color) -> void:
	m.tube([at - d * 0.05, at + d * 0.03], [0.034, 0.026], ring, 6)
	m.loft([[at + d * 0.02, 0.018, 0.014, col.darkened(0.15)], [at + d * length * 0.32, w, 0.017, col], [at + d * length, 0.0, 0.0, col.lightened(0.2)]], 4, false, Vector3.BACK)


## Klinge in der x-z-Ebene von at in Richtung d
func blade(at: Vector3, d: Vector3, length: float, w: float, col: Color, hilt: Color, grip: Color, guard := 0.08) -> void:
	var side := Vector3.RIGHT
	m.tube([at - d * 0.1, at + d * 0.08], [0.019, 0.021], grip, 5)
	m.ball(at - d * 0.12, Vector3.ONE * 0.03, hilt, 5, 3)
	m.tube([at + d * 0.085 - d.cross(side) * guard, at + d * 0.1, at + d * 0.085 + d.cross(side) * guard], [0.016, 0.025, 0.016], hilt, 5)
	m.loft([[at + d * 0.1, 0.013, w, col.darkened(0.08)], [at + d * (0.1 + length * 0.82), 0.011, w * 0.82, col], [at + d * (0.1 + length), 0.0, 0.0, col.lightened(0.15)]], 4, false, d.cross(side))


func poly(at: Transform3D, pts: Array, z: float, col: Color) -> void:
	m._flat(pts.map(func(p: Vector2) -> Vector3: return at * V(p.x, p.y, z)), at.basis.z.normalized(), col)


## Haarbueschel oder Fellzotte
func lock(a: Vector3, d: Vector3, length: float, w: float, col: Color) -> void:
	m.loft([[a, w, w * 0.55, col.darkened(0.15)], [a + d * length, 0.0, 0.0, col.lightened(0.12)]], 4, false, Vector3.BACK if absf(d.z) < 0.8 else Vector3.UP, 0, TAU, 0, false)


# ---------- Licht ----------

func _guard() -> void:
	var mail := P.steel2.darkened(0.12) as Color
	leg(-1, V(-0.1, 0.9, 0), V(-0.13, 0.48, 0.05), V(-0.15, 0.08, 0.03), [0.095, 0.068, 0.07, 0.046], P.blue.darkened(0.45), P.steel, P.leather)
	leg(1, V(0.1, 0.9, 0), V(0.14, 0.48, 0.0), V(0.17, 0.08, -0.08), [0.095, 0.068, 0.07, 0.046], P.blue.darkened(0.45), P.steel, P.leather)
	trunk(0.9, 1.42, 0.175, 0.165, 0.215, 0.7, P.blue)
	skirt(1.0, 0.62, 0.17, 0.245, 0.8, P.blue, 0.045)
	# Heller Wappenrock
	m.panel([[V(0, 1.4, 0), 0.19, 0.13, P.white], [V(0, 1.2, 0), 0.215, 0.158, P.white], [V(0, 1.02, 0), 0.178, 0.133, P.white], [V(0, 0.8, 0), 0.215, 0.175, P.white], [V(0, 0.56, 0), 0.25, 0.205, P.white.darkened(0.1)]], -0.62, 0.62, 4, 0.03)
	m.disc(V(0, 1.24, 0.194), V(0, 0, 1), 0.06, 0.08, P.blue, 4, PI / 4)
	belt(1.0, 0.18, 0.78, 0.028, P.leather, P.brass)
	var wr := V(-0.33, 1.06, 0.22)
	arm(-1, V(-0.245, 1.4, 0), V(-0.34, 1.16, -0.03), wr, [0.075, 0.056, 0.056, 0.044], mail, P.steel)
	fist(-1, wr, V(-0.33, 1.08, 0.29), 0.055, P.leather)
	shaft(V(-0.33, 0.03, 0.29), V(-0.33, 1.98, 0.29), 0.02, P.wood)
	blade_head(V(-0.33, 1.98, 0.29), Vector3.UP, 0.34, 0.055, P.steel, P.brass)
	arm(1, V(0.245, 1.4, 0), V(0.36, 1.18, 0.02), V(0.27, 1.06, 0.25), [0.075, 0.056, 0.056, 0.044], mail, P.steel)
	pad(-1, V(-0.25, 1.43, 0), V(0.115, 0.085, 0.12), P.steel, P.brass)
	pad(1, V(0.25, 1.43, 0), V(0.115, 0.085, 0.12), P.steel, P.brass)
	var h := V(0, 1.67, 0.015)
	head(h, 0.128, P.skin, {jaw = 1.05, neck = false, iris = Color("2f4a6a"), brow = Color("7a4a28")})
	# Kettenhaube und spitzer Helm mit Nasenschutz
	m.panel([[V(0, 1.41, 0), 0.19, 0.15, mail], [V(0, 1.5, 0), 0.125, 0.115, mail], [V(0, 1.62, 0.0), 0.125, 0.125, mail], [V(0, 1.75, 0.0), 0.125, 0.13, mail]], 0.72, TAU - 0.72, 9, 0.01)
	m.loft([[V(0, 1.50, 0), 0.13, 0.13, mail], [V(0, 1.42, 0.0), 0.185, 0.165, mail.darkened(0.1)]], 10, true)
	m.loft([[V(0, 1.715, 0.005), 0.134, 0.146, P.brass], [V(0, 1.722, 0.005), 0.147, 0.158, P.brass], [V(0, 1.755, 0.005), 0.145, 0.156, P.brass], [V(0, 1.76, 0.0), 0.136, 0.147, P.steel], [V(0, 1.84, -0.005), 0.112, 0.122, P.steel], [V(0, 1.9, -0.01), 0.06, 0.066, P.steel], [V(0, 1.97, -0.01), 0.012, 0.012, P.steel.lightened(0.1)]], 10, true)
	k.box(V(0, 1.67, 0.163), V(0.026, 0.12, 0.018), P.brass)
	var t := Transform3D(Basis(Vector3.UP, 0.22), V(0.3, 1.04, 0.33))
	_kite(t)


func _kite(t: Transform3D) -> void:
	var line := func(s: float) -> Array: return [Vector2(-0.31, 0.42), Vector2(0, 0.5), Vector2(0.31, 0.42), Vector2(0.33, 0.08), Vector2(0.22, -0.32), Vector2(0, -0.62), Vector2(-0.22, -0.32), Vector2(-0.33, 0.08)].map(func(p: Vector2) -> Vector2: return p * s)
	k.extrude(line.call(1.0), 0.045, P.brass, t, P.brass)
	# leicht gewoelbte Flaeche
	var rim: Array = line.call(0.89)
	var top := t * V(0, 0.0, 0.075)
	for i in rim.size():
		var a: Vector2 = rim[i]
		var b: Vector2 = rim[(i + 1) % rim.size()]
		var z := t.basis.z
		var na := (z + t.basis * V(a.x, a.y, 0) * 0.45).normalized()
		var nb := (z + t.basis * V(b.x, b.y, 0) * 0.45).normalized()
		m.tri([top, t * V(a.x, a.y, 0.026), t * V(b.x, b.y, 0.026)], [z, na, nb], [P.blue, P.blue, P.blue], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	poly(t, [Vector2(0, 0.31), Vector2(0.09, 0.2), Vector2(0, 0.09), Vector2(-0.09, 0.2)], 0.082, P.white)
	for y: float in [0.0, -0.18]:
		for s: float in [-1.0, 1.0]:
			poly(t, [Vector2(0, y + 0.02), Vector2(0, y - 0.06), Vector2(s * (0.17 + y * 0.25), y - 0.17), Vector2(s * (0.17 + y * 0.25), y - 0.09)], 0.083, P.white)


func _archer() -> void:
	var hair: Color = P.hair_e
	leg(-1, V(-0.08, 0.95, 0), V(-0.1, 0.52, 0.06), V(-0.12, 0.08, 0.08), [0.078, 0.055, 0.056, 0.037], P.linen, P.leather, P.leather)
	leg(1, V(0.08, 0.95, 0), V(0.12, 0.52, 0.0), V(0.16, 0.08, -0.1), [0.078, 0.055, 0.056, 0.037], P.linen, P.leather, P.leather)
	trunk(0.95, 1.46, 0.145, 0.125, 0.175, 0.7, P.green)
	# Langer geschlitzter Rock mit Goldsaum
	for q: Array in [[-0.75, 0.75], [PI - 1.35, PI + 1.35]]:
		var g: Color = P.green
		m.panel([[V(0, 1.1, 0), 0.128, 0.098, g], [V(0, 0.92, 0), 0.17, 0.14, g], [V(0, 0.62, 0), 0.215, 0.185, g, 0, 0.03], [V(0, 0.5, 0), 0.23, 0.2, g.darkened(0.08), 0, 0.04], [V(0, 0.495, 0), 0.232, 0.202, P.brass, 0, 0.04], [V(0, 0.465, 0), 0.236, 0.206, P.brass, 0, 0.04]], q[0], q[1], 6, 0.008)
	m.panel([[V(0, 1.44, 0), 0.13, 0.085, P.white], [V(0, 1.3, 0), 0.17, 0.123, P.white], [V(0, 1.12, 0), 0.13, 0.095, P.white]], -0.36, 0.36, 2, 0.027, false)
	belt(1.09, 0.13, 0.76, 0.024, P.leather, P.brass)
	cloak(1.5, 0.62, 0.21, 0.27, 0.8, P.blue, 0.66, 8)
	var wr := V(-0.27, 1.1, 0.2)
	arm(-1, V(-0.2, 1.43, 0), V(-0.3, 1.18, -0.05), wr, [0.056, 0.042, 0.043, 0.03], P.linen, P.leather)
	fist(-1, wr, V(-0.265, 1.1, 0.27), 0.042, P.skin, V(0.2, 0.9, 0.4).normalized())
	# Pfeil in der rechten Hand
	var ad := V(0.12, -0.92, 0.36).normalized()
	shaft(V(-0.265, 1.1, 0.27) - ad * 0.22, V(-0.265, 1.1, 0.27) + ad * 0.5, 0.008, P.wood)
	m.spike(V(-0.265, 1.1, 0.27) + ad * 0.48, V(-0.265, 1.1, 0.27) + ad * 0.58, 0.02, P.steel)
	for r: float in [0.0, PI / 2]:
		m.disc(V(-0.265, 1.1, 0.27) - ad * 0.19, V(cos(r), 0.2, sin(r)), 0.02, 0.055, P.white, 4)
		m.disc(V(-0.265, 1.1, 0.27) - ad * 0.19, -V(cos(r), 0.2, sin(r)), 0.02, 0.055, P.white, 4)
	k.limb = Vector2.ZERO
	var wl := V(0.31, 1.13, 0.27)
	arm(1, V(0.2, 1.43, 0), V(0.31, 1.22, 0.02), wl, [0.056, 0.042, 0.043, 0.03], P.linen, P.leather)
	var g := V(0.32, 1.13, 0.34)
	fist(1, wl, g, 0.042, P.skin)
	# Langbogen aus hellem Holz mit geschwungenen Enden
	var out := V(0.62, 0, 0.78).normalized()
	var pts := []
	var rad := []
	for i in 11:
		var a := (i - 5) / 5.0
		pts.append(g + V(0, a * 0.82, 0) + out * (0.02 - 0.36 * a * a + (0.1 if absf(a) > 0.95 else 0.0)))
		rad.append(lerpf(0.027, 0.011, absf(a)))
	m.tube(pts, rad, [P.brass, P.white, P.white, P.white, P.wood, P.wood, P.wood, P.white, P.white, P.white, P.brass], 5)
	m.tube([pts[1], pts[9]], [0.004, 0.004], P.white, 3)
	pad(-1, V(-0.21, 1.45, 0), V(0.08, 0.055, 0.09), P.green.lightened(0.12), P.brass)
	pad(1, V(0.21, 1.45, 0), V(0.08, 0.055, 0.09), P.green.lightened(0.12), P.brass)
	# Koecher
	var qb := V(0.12, 1.12, -0.2)
	var qt := V(-0.08, 1.52, -0.22)
	m.tube([qb, qt], [0.045, 0.06], [P.leather, P.leather.lightened(0.1)], 6)
	for i in 4:
		var f := qt + V(0.025 * (i - 1.5) - 0.02, 0.13 + 0.02 * (i % 2), 0.02 * (i % 2 * 2 - 1))
		m.tube([qt + V(0.02 * (i - 1.5), -0.03, 0.0), f], [0.006, 0.006], P.wood, 3)
		m.disc(f, V(0, 0, 1), 0.016, 0.06, P.white, 4)
		m.disc(f, V(0, 0, -1), 0.016, 0.06, P.white, 4)
	var h := V(0, 1.68, 0.02)
	head(h, 0.112, P.skin.lightened(0.12), {jaw = 0.78, nose = 0.15, iris = Color("3f8a5a"), brow = hair.darkened(0.25)})
	_elf_hair(h, 0.112, hair, 1.24)
	_ear(h, 0.112, P.skin.lightened(0.1), 1.35, 0.62)
	# Stirnreif
	m.panel([[h + V(0, 0.052, 0), 0.107, 0.112, P.brass], [h + V(0, 0.068, 0), 0.106, 0.112, P.brass]], -1.5, 1.5, 6, 0.008, false)
	m.disc(h + V(0, 0.062, 0.125), V(0, 0, 1), 0.014, 0.018, glow.call(P.crystal), 4)


## Scheitelhaar mit Straehnen vor den Schultern, y1 = Ende im Ruecken
func _elf_hair(h: Vector3, r: float, c: Color, y1: float) -> void:
	m.panel([[h + V(0, 1.2, -0.08) * r, 0.02, 0.02, c.lightened(0.1)], [h + V(0, 1.12, -0.06) * r, 0.55 * r, 0.6 * r, c.lightened(0.06)], [h + V(0, 0.78, -0.04) * r, 0.92 * r, 0.96 * r, c], [h + V(0, 0.42, -0.03) * r, 1.0 * r, 1.02 * r, c]], -PI, PI, 12, 0.012, false)
	m.panel([[h + V(0, 0.42, -0.03) * r, 1.0 * r, 1.02 * r, c], [h + V(0, -0.5, -0.08) * r, 1.0 * r, 1.0 * r, c, 0, 0.03], [h + V(0, -1.6, -0.2) * r, 1.08 * r, 0.95 * r, c.darkened(0.05), 0, 0.05], [V(0, lerpf(h.y - r * 1.6, y1, 0.6), -0.05), 1.1 * r, 1.25 * r, c.darkened(0.1), 0, 0.07], [V(0, y1, -0.05), 0.7 * r, 1.25 * r, c.darkened(0.18), 0, 0.1]], 1.0, TAU - 1.0, 9, 0.012)
	for s: float in [-1.0, 1.0]:
		m.tube([h + V(s * 0.04, 1.08, 0.5) * r, h + V(s * 0.42, 0.72, 0.84) * r, h + V(s * 0.82, 0.3, 0.6) * r], [0.12 * r, 0.24 * r, 0.12 * r], c.lightened(0.04), 5)
		m.tube([h + V(s * 0.8, 0.4, 0.55) * r, h + V(s * 0.95, -0.5, 0.45) * r, h + V(s * 1.0, -1.7, 0.6) * r, h + V(s * 0.85, -2.7, 0.95) * r], [0.16 * r, 0.2 * r, 0.17 * r, 0.02], c, 5)


func _ear(h: Vector3, r: float, skin: Color, length: float, up: float) -> void:
	for s: float in [-1.0, 1.0]:
		var a := h + V(s * 0.84, -0.05, 0.02) * r
		var d := V(s, up, -0.28).normalized()
		m.loft([[a - d * r * 0.1, r * 0.1, r * 0.2, skin.darkened(0.1)], [a + d * r * length * 0.35, r * 0.09, r * 0.27, skin], [a + d * r * length * 0.7, r * 0.05, r * 0.15, skin], [a + d * r * length + V(0, 0.05, 0) * r, 0.0, 0.0, skin]], 5, false, Vector3.BACK)
		m.disc(a + d * r * length * 0.36 + V(0, -0.02, 0.27) * r, V(s * 0.25, -0.1, 1), r * length * 0.24, r * 0.09, skin.darkened(0.25).lerp(Color("a04030"), 0.2), 5, s * up * 0.5)


func _dwarf() -> void:
	var beard: Color = P.hair
	leg(-1, V(-0.14, 0.56, 0), V(-0.18, 0.32, 0.05), V(-0.2, 0.08, 0.04), [0.14, 0.1, 0.105, 0.075], P.leather, P.steel2, P.leather.darkened(0.2), 0.24)
	leg(1, V(0.14, 0.56, 0), V(0.19, 0.32, 0.0), V(0.23, 0.08, -0.04), [0.14, 0.1, 0.105, 0.075], P.leather, P.steel2, P.leather.darkened(0.2), 0.24)
	trunk(0.56, 1.12, 0.27, 0.285, 0.315, 0.78, P.steel2)
	skirt(0.68, 0.34, 0.275, 0.35, 0.85, P.blue, 0.04)
	# Schuppenreihen als versetzte Baender
	for i in 3:
		var y := 0.76 + i * 0.1
		var r := 0.29 + i * 0.012
		m.loft([[V(0, y - 0.02, 0), r * 1.045, r * 0.82, P.steel2.darkened(0.15), 0, 0.012], [V(0, y + 0.075, 0), r * 0.99, r * 0.77, P.steel]], 14, true, Vector3.BACK, 0, TAU, 0.0, false)
	belt(0.68, 0.285, 0.82, 0.042, P.leather, P.brass)
	var wr := V(-0.42, 0.72, 0.24)
	arm(-1, V(-0.35, 1.06, 0), V(-0.47, 0.84, -0.03), wr, [0.115, 0.09, 0.095, 0.068], P.blue, P.leather)
	var g := V(-0.42, 0.74, 0.33)
	fist(-1, wr, g, 0.082, P.skin)
	shaft(V(-0.42, 0.36, 0.33), V(-0.42, 1.5, 0.33), 0.028, P.wood)
	for y: float in [0.38, 1.18]:
		m.tube([V(-0.42, y, 0.33), V(-0.42, y + 0.05, 0.33)], [0.037, 0.037], P.brass, 6)
	var ax := Transform3D(Basis(Vector3.UP, PI - 0.2), V(-0.42, 1.38, 0.33))
	k.extrude([Vector2(0.0, -0.06), Vector2(0.14, -0.1), Vector2(0.27, -0.21), Vector2(0.31, 0.0), Vector2(0.27, 0.2), Vector2(0.14, 0.1), Vector2(0.0, 0.06)], 0.034, P.steel, ax)
	k.extrude([Vector2(-0.02, -0.055), Vector2(-0.15, -0.07), Vector2(-0.17, 0.0), Vector2(-0.15, 0.07), Vector2(-0.02, 0.055)], 0.06, P.steel2, ax)
	m.spike(V(-0.42, 1.48, 0.33), V(-0.42, 1.62, 0.33), 0.03, P.brass, 5)
	k.limb = Vector2.ZERO
	arm(1, V(0.35, 1.06, 0), V(0.48, 0.86, 0.02), V(0.36, 0.76, 0.27), [0.115, 0.09, 0.095, 0.068], P.blue, P.leather)
	pad(-1, V(-0.35, 1.1, 0), V(0.155, 0.11, 0.165), P.steel, P.brass, 0.45)
	pad(1, V(0.35, 1.1, 0), V(0.155, 0.11, 0.165), P.steel, P.brass, 0.45)
	var h := V(0, 1.3, 0.06)
	head(h, 0.158, P.skin.lerp(Color("c06a4a"), 0.15), {jaw = 1.1, nose = 0.4, neck = false, brow = beard, iris = Color("3a3a2a")})
	m.ball(h + V(0, -0.045, 0.19), V(0.05, 0.045, 0.045), P.skin.lerp(Color("c05040"), 0.3), 6, 4)
	# Bart: breite Bahn mit zwei Zoepfen
	m.loft([[h + V(0, -0.02, 0.03), 0.145, 0.10, beard], [h + V(0, -0.09, 0.075), 0.165, 0.125, beard.lightened(0.05), 0, 0.03], [h + V(0, -0.22, 0.12), 0.165, 0.13, beard, 0, 0.06], [h + V(0, -0.36, 0.15), 0.12, 0.1, beard.darkened(0.06), 0, 0.08], [h + V(0, -0.5, 0.17), 0.05, 0.05, beard.darkened(0.12), 0, 0.08], [h + V(0, -0.58, 0.18), 0.0, 0.0, beard.darkened(0.2)]], 12, true)
	for s: float in [-1.0, 1.0]:
		m.tube([h + V(s * 0.012, -0.07, 0.205), h + V(s * 0.09, -0.1, 0.2), h + V(s * 0.17, -0.17, 0.15)], [0.036, 0.034, 0.0], beard.lightened(0.12), 5)
		m.tube([h + V(s * 0.13, -0.2, 0.15), h + V(s * 0.15, -0.36, 0.2), h + V(s * 0.13, -0.48, 0.21)], [0.04, 0.036, 0.026], beard.lightened(0.05), 5)
		m.tube([h + V(s * 0.137, -0.45, 0.208), h + V(s * 0.131, -0.485, 0.21)], [0.036, 0.034], P.brass, 6)
		m.spike(h + V(s * 0.13, -0.48, 0.21), h + V(s * 0.125, -0.57, 0.21), 0.028, beard, 5)
	# Runder Helm mit Goldreif und Mittelgrat
	var t := h + V(0, 0.03, -0.015)
	m.loft([[t + V(0, 0.0, 0), 0.16, 0.168, P.brass], [t + V(0, 0.01, 0), 0.176, 0.185, P.brass], [t + V(0, 0.065, 0), 0.174, 0.183, P.brass], [t + V(0, 0.07, 0), 0.164, 0.172, P.steel], [t + V(0, 0.15, -0.005), 0.135, 0.142, P.steel], [t + V(0, 0.21, -0.01), 0.07, 0.075, P.steel], [t + V(0, 0.225, -0.01), 0.0, 0.0, P.steel]], 12, true)
	m.panel([[t + V(0, -0.14, 0), 0.165, 0.16, P.steel2], [t + V(0, 0.02, 0), 0.165, 0.17, P.steel2]], 1.0, TAU - 1.0, 8, 0.006)
	m.tube([t + V(0, 0.05, 0.19), t + V(0, 0.17, 0.12), t + V(0, 0.24, -0.01), t + V(0, 0.17, -0.14), t + V(0, 0.05, -0.2)], [0.02, 0.026, 0.028, 0.026, 0.02], P.brass, 5)
	# Rundschild
	var s := Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, PI / 2), V(0.4, 0.74, 0.35))
	k.lathe([Vector2(0, -0.02), Vector2(0.33, -0.025), Vector2(0.35, 0.0), Vector2(0.345, 0.035), Vector2(0.295, 0.04), Vector2(0.29, 0.03), Vector2(0.11, 0.065), Vector2(0.1, 0.09), Vector2(0.05, 0.13), Vector2(0, 0.14)], 14, [P.wood, P.wood, P.brass, P.brass, P.brass, P.blue, P.blue, P.brass, P.brass, P.brass], s)
	for i in 4:
		var a := i * PI / 2 + PI / 4
		m.disc(s * V(cos(a) * 0.2, 0.058, sin(a) * 0.2), s.basis.y, 0.045, 0.045, P.white, 4)


func _captain() -> void:
	var st: Color = P.steel.lightened(0.12)
	leg(-1, V(-0.1, 0.92, 0), V(-0.13, 0.5, 0.06), V(-0.15, 0.08, 0.08), [0.1, 0.075, 0.078, 0.05], st.darkened(0.12), st, st.darkened(0.15), 0.22)
	leg(1, V(0.1, 0.92, 0), V(0.15, 0.5, 0.0), V(0.2, 0.08, -0.08), [0.1, 0.075, 0.078, 0.05], st.darkened(0.12), st, st.darkened(0.15), 0.22)
	for q: Vector3 in [V(-0.13, 0.5, 0.13), V(0.15, 0.5, 0.075)]:
		m.dome(q, V(0.062, 0.075, 0.035), P.brass, 6, 2, Basis(), -PI / 2)
	trunk(0.92, 1.44, 0.18, 0.165, 0.23, 0.72, st)
	skirt(1.02, 0.66, 0.172, 0.25, 0.82, P.white, 0.05)
	# Brustplatte mit goldenem Rand und blauem Feld
	m.panel([[V(0, 1.45, 0), 0.19, 0.13, st], [V(0, 1.34, 0), 0.232, 0.175, st], [V(0, 1.2, 0), 0.215, 0.18, st], [V(0, 1.06, 0), 0.172, 0.14, st]], -1.35, 1.35, 8, 0.016, false)
	m.disc(V(0, 1.29, 0.212), V(0, 0, 1), 0.105, 0.135, P.brass, 4, PI / 4)
	m.disc(V(0, 1.29, 0.217), V(0, 0, 1), 0.082, 0.108, P.blue, 4, PI / 4)
	m.disc(V(0, 1.29, 0.222), V(0, 0, 1), 0.035, 0.048, P.brass, 4, PI / 4)
	for i in 5:
		var a := (i - 2) * 0.48
		m.panel([[V(0, 1.02, 0), 0.178, 0.15, P.brass], [V(0, 0.82, 0), 0.225, 0.19, st]], a - 0.2, a + 0.2, 1, 0.022, false)
	belt(1.03, 0.18, 0.8, 0.032, P.leather, P.brass)
	cloak(1.52, 0.22, 0.28, 0.4, 0.8, P.blue, 0.6, 10)
	var wr := V(-0.36, 1.08, 0.24)
	arm(-1, V(-0.26, 1.42, 0), V(-0.38, 1.18, -0.03), wr, [0.082, 0.062, 0.066, 0.048], st.darkened(0.1), st)
	fist(-1, wr, V(-0.36, 1.1, 0.32), 0.058, st.darkened(0.12), V(-0.42, 0.88, 0.22).normalized())
	blade(V(-0.36, 1.1, 0.32), V(-0.42, 0.88, 0.22).normalized(), 0.95, 0.05, Color("f2f5f8"), P.brass, P.leather, 0.13)
	k.limb = Vector2.ZERO
	var wl := V(0.33, 1.02, 0.2)
	arm(1, V(0.26, 1.42, 0), V(0.39, 1.18, 0.0), wl, [0.082, 0.062, 0.066, 0.048], st.darkened(0.1), st)
	fist(1, wl, V(0.31, 0.98, 0.26), 0.056, st.darkened(0.12), V(-0.3, 0.2, 0.9).normalized())
	for s: float in [-1.0, 1.0]:
		pad(s, V(s * 0.275, 1.45, 0), V(0.145, 0.105, 0.15), st, P.brass, 0.42)
		m.dome(V(s * 0.255, 1.5, 0), V(0.085, 0.07, 0.1), P.brass, 7, 2, Basis(Vector3.BACK, -s * 0.3))
	var h := V(0, 1.68, 0.02)
	head(h, 0.128, P.skin, {jaw = 1.08, iris = Color("2f4a7a"), brow = Color("5a3a22")})
	# kurzer Bart
	m.panel([[h + V(0, -0.165, 0.045), 0.03, 0.05, Color("6b4428")], [h + V(0, -0.13, 0.04), 0.075, 0.08, Color("6b4428")], [h + V(0, -0.08, 0.02), 0.102, 0.1, Color("6b4428")]], -1.25, 1.25, 6, 0.008, false)
	# Offener Helm: Kalotte, Wangenklappen, Stirnband, Federbusch
	m.loft([[h + V(0, 0.045, -0.01), 0.128, 0.14, P.brass], [h + V(0, 0.05, -0.01), 0.142, 0.152, P.brass], [h + V(0, 0.085, -0.01), 0.14, 0.15, P.brass], [h + V(0, 0.09, -0.01), 0.132, 0.142, st], [h + V(0, 0.16, -0.015), 0.1, 0.11, st], [h + V(0, 0.195, -0.02), 0.045, 0.055, st], [h + V(0, 0.2, -0.02), 0, 0, st]], 11, true)
	m.panel([[h + V(0, -0.17, -0.02), 0.13, 0.13, st], [h + V(0, -0.09, -0.01), 0.128, 0.13, st], [h + V(0, 0.05, -0.01), 0.13, 0.138, st]], 0.95, TAU - 0.95, 8, 0.008)
	var tail := []
	for i in 7:
		var a := lerpf(-0.75, 1.9, i / 6.0)
		tail.append(h + V(0, 0.1 + cos(a) * 0.13, -0.02 - sin(a) * 0.17))
	for i in 13:
		var a := lerpf(-0.75, 2.1, i / 12.0)
		var d := V(0.12 * (i % 2 * 2 - 1), cos(a), -sin(a) - 0.45).normalized()
		lock(h + V(0, 0.1 + cos(a) * 0.13, -0.02 - sin(a) * 0.17), d, 0.19 + 0.09 * sin(i * 0.26), 0.085, P.blue.lightened(0.12) if i % 3 else P.white)
	m.tube(tail, [0.012, 0.02, 0.022, 0.022, 0.02, 0.018, 0.01], P.brass, 5)


## Sprungbein der Tiervoelker mit langem Mittelfuss
func paw_leg(s: float, hip: Vector3, knee: Vector3, hock: Vector3, toe: Vector3, r: Array, fur: Color, light: Color, cloth: Color, paw: Vector2) -> void:
	k.limb = Vector2(s, hip.y)
	m.loft([[hip, r[0], r[0] * 1.15, cloth], [hip.lerp(knee, 0.5), r[0] * 0.95, r[0] * 1.08, cloth], [hip.lerp(knee, 0.93), r[1] * 1.12, r[1] * 1.15, cloth.darkened(0.1)], [knee, r[1], r[1] * 1.05, fur], [knee.lerp(hock, 0.35), r[1] * 0.92, r[1], fur], [hock, r[2], r[2] * 1.05, fur], [hock.lerp(toe, 0.8), r[2] * 0.95, r[2], [light, fur]]], 7)
	m.loft([[toe + V(0, 0.005, -0.06), paw.x * 0.6, paw.x * 0.55, light], [toe + V(0, 0.01, 0.0), paw.x, paw.x * 0.85, light], [toe + V(0, -0.005, paw.y * 0.6), paw.x * 1.08, paw.x * 0.7, light], [toe + V(0, -0.02, paw.y), paw.x * 0.55, paw.x * 0.35, light]], 6, false, Vector3.UP)
	k.limb = Vector2.ZERO


func beast_eyes(at: Vector3, dx: float, n: Vector3, w: float, h: float, col: Color, pupil: Color, slit := 0.45, lift := 0.0) -> void:
	for s: float in [-1.0, 1.0]:
		var nn := V(n.x * s, n.y, n.z).normalized()
		var e := V(at.x + dx * s, at.y, at.z) + nn * lift
		m.disc(e, nn, w * 1.14, h * 1.18, Color("2a2024"), 6, -s * 0.25)
		m.disc(e + nn * 0.004, nn, w, h, col, 6, -s * 0.25)
		if pupil.a > 0.5:
			m.disc(e + nn * 0.008, nn, w * slit, h * 0.92, pupil, 6)


func _hare() -> void:
	var fur := Color("b99872")
	var light := Color("f1e4cc")
	var vest: Color = P.blue
	paw_leg(-1, V(-0.09, 0.84, -0.02), V(-0.12, 0.54, 0.14), V(-0.13, 0.26, -0.1), V(-0.13, 0.05, 0.02), [0.1, 0.066, 0.036], fur, light, P.linen.darkened(0.12), Vector2(0.05, 0.24))
	paw_leg(1, V(0.09, 0.84, -0.02), V(0.14, 0.54, 0.08), V(0.16, 0.26, -0.16), V(0.17, 0.05, -0.06), [0.1, 0.066, 0.036], fur, light, P.linen.darkened(0.12), Vector2(0.05, 0.24))
	trunk(0.84, 1.3, 0.145, 0.122, 0.155, 0.74, vest)
	m.panel([[V(0, 1.31, 0), 0.1, 0.07, light], [V(0, 1.2, 0), 0.155, 0.116, light], [V(0, 1.02, 0), 0.128, 0.095, light]], -0.4, 0.4, 2, 0.026, false)
	rags(0.98, 0.128, 0.78, vest.darkened(0.08), 0.34, 8, 1.6)
	belt(0.98, 0.132, 0.78, 0.022, P.leather, P.brass)
	# Umhaengetasche und Schal
	m.panel([[V(0, 0.98, 0), 0.142, 0.115, P.leather], [V(0, 1.0, 0), 0.142, 0.115, P.leather]], 1.2, 2.0, 1, 0.01, false)
	k.rbox(V(0.17, 0.9, 0.0), V(0.075, 0.14, 0.13), P.leather, Basis(), 0.45, 8, 4)
	m.loft([[V(0, 1.27, 0.0), 0.125, 0.105, P.green], [V(0, 1.31, 0.005), 0.135, 0.12, P.green.lightened(0.1), 0, 0.04], [V(0, 1.36, 0.005), 0.095, 0.09, P.green]], 9, true)
	m.tube([V(0.05, 1.31, -0.1), V(0.09, 1.2, -0.2), V(0.1, 1.05, -0.24)], [0.03, 0.045, 0.05], P.green, 4)
	var g := V(-0.28, 1.0, 0.26)
	var wr := V(-0.265, 1.0, 0.19)
	arm(-1, V(-0.17, 1.26, 0), V(-0.28, 1.05, -0.04), wr, [0.05, 0.037, 0.04, 0.03], P.linen, fur)
	fist(-1, wr, g, 0.042, light)
	# Langer Speer mit Wimpel
	shaft(V(-0.28, 0.02, 0.26), V(-0.28, 2.3, 0.26), 0.017, P.wood)
	blade_head(V(-0.28, 2.3, 0.26), Vector3.UP, 0.32, 0.042, P.steel, P.brass)
	for side: float in [1.0, -1.0]:
		m._flat([V(-0.28, 2.24, 0.26), V(-0.28, 2.02, 0.26), V(-0.5, 2.1, 0.2), V(-0.46, 2.14, 0.22), V(-0.54, 2.2, 0.17)], V(0.2, 0, 1) * side, P.blue)
	k.limb = Vector2.ZERO
	var wl := V(0.22, 0.98, 0.17)
	arm(1, V(0.17, 1.26, 0), V(0.29, 1.06, -0.02), wl, [0.05, 0.037, 0.04, 0.03], P.linen, fur)
	fist(1, wl, V(0.2, 0.96, 0.235), 0.04, light, V(0.6, 0.3, 0.7).normalized())
	# Kopf: kurze Schnauze, Pausbacken, sehr lange Ohren
	var h := V(0, 1.5, 0.03)
	m.loft([[h + V(0, 0, -0.12), 0.05, 0.05, fur], [h + V(0, 0.01, -0.075), 0.1, 0.108, fur], [h + V(0, 0.015, 0.01), 0.112, 0.12, [fur, light]], [h + V(0, -0.005, 0.075), 0.095, 0.1, [fur, light]], [h + V(0, -0.028, 0.125), 0.066, 0.066, [fur.lightened(0.15), light]], [h + V(0, -0.035, 0.165), 0.036, 0.034, light], [h + V(0, -0.035, 0.175), 0, 0, light]], 10, false, Vector3.UP)
	m.loft([[V(0, 1.3, 0), 0.07, 0.065, fur], [V(0, 1.45, 0.01), 0.068, 0.066, fur]], 7, true, Vector3.BACK, 0, TAU, 0, false)
	for s: float in [-1.0, 1.0]:
		m.ball(h + V(s * 0.03, -0.05, 0.148), V(0.036, 0.03, 0.03), light, 6, 3)
		m.ball(h + V(s * 0.07, -0.045, 0.07), V(0.045, 0.045, 0.055), light, 6, 3)
	m.disc(h + V(0, -0.016, 0.182), V(0, 0.2, 1), 0.02, 0.013, Color("c0626a"), 5)
	k.box(h + V(0, -0.083, 0.155), V(0.024, 0.026, 0.008), Color("fffaf0"))
	beast_eyes(h + V(0, 0.035, 0.098), 0.075, V(1.0, 0.1, 0.75), 0.024, 0.029, Color("6b3f1e"), Color("1c1412"), 0.6)
	for s: float in [-1.0, 1.0]:
		m.disc(h + V(s * 0.081, 0.047, 0.111), V(s, 0.1, 0.75), 0.006, 0.007, Color.WHITE, 4)
		var a := h + V(s * 0.045, 0.1, -0.03)
		var b := h + V(s * 0.09, 0.27, -0.05)
		var c := h + V(s * 0.125, 0.44, -0.08) if s < 0 else h + V(s * 0.14, 0.4, -0.05)
		var d := h + V(s * 0.13, 0.57, -0.13) if s < 0 else h + V(s * 0.24, 0.42, 0.02)
		m.loft([[a, 0.026, 0.026, fur], [b, 0.05, 0.022, fur], [c, 0.045, 0.02, fur], [d, 0.004, 0.004, fur.darkened(0.45)]], 6, false, Vector3.BACK)
		m.loft([[a + V(0, 0.03, 0.02), 0.012, 0.006, Color("e2a49a")], [b + V(0, 0, 0.017), 0.032, 0.008, Color("e2a49a")], [c + V(0, 0, 0.013), 0.027, 0.008, Color("e2a49a")], [c.lerp(d, 0.7) + V(0, 0, 0.01), 0.0, 0.0, Color("e2a49a")]], 4, false, Vector3.BACK, 0, TAU, 0, false)
	m.ball(V(0, 0.86, -0.15), V(0.06, 0.06, 0.055), light, 7, 4)


func wolf_head(h: Vector3, r: float, fur: Color, light: Color, dark: Color, eye: Color, pupil: Color) -> void:
	m.loft([[h + V(0, -0.1, -1.0) * r, 0.5 * r, 0.6 * r, fur], [h + V(0, 0.05, -0.5) * r, 0.95 * r, 1.0 * r, fur], [h + V(0, 0.08, 0.15) * r, 1.0 * r, 0.98 * r, [fur, light]], [h + V(0, -0.08, 0.7) * r, 0.74 * r, 0.74 * r, [fur, light]], [h + V(0, -0.22, 1.1) * r, 0.44 * r, 0.44 * r, [fur, light]], [h + V(0, -0.28, 1.65) * r, 0.33 * r, 0.32 * r, [fur, light]], [h + V(0, -0.27, 1.95) * r, 0.24 * r, 0.2 * r, [dark, light]], [h + V(0, -0.25, 2.02) * r, 0.0, 0.0, dark]], 10, false, Vector3.UP)
	m.ball(h + V(0, -0.12, 1.93) * r, V(0.17, 0.13, 0.13) * r, Color("1e1a1e"), 6, 3)
	for s: float in [-1.0, 1.0]:
		m.disc(h + V(s * 0.325, -0.42, 1.45) * r, V(s, -0.15, 0.12), 0.42 * r, 0.035 * r, Color("2a2024"), 5)
		m.spike(h + V(s * 0.3, -0.42, 1.68) * r, h + V(s * 0.31, -0.62, 1.7) * r, 0.05 * r, Color("fff6e0"), 4)
		var a := h + V(s * 0.55, 0.72, -0.15) * r
		var t := h + V(s * 0.82, 1.85, -0.25) * r
		m.loft([[a, 0.36 * r, 0.2 * r, fur], [a.lerp(t, 0.55), 0.24 * r, 0.13 * r, fur], [t, 0, 0, dark]], 6, false, Vector3.BACK, 0, TAU, 0, false)
		m.disc(a.lerp(t, 0.4) + V(0, 0, 0.17) * r, V(s * 0.1, -0.05, 1), 0.15 * r, 0.42 * r, Color("8a6468"), 4, -s * 0.22)
		# Wangenfell
		for i in 3:
			lock(h + V(s * 0.8, -0.1 - i * 0.28, -0.05 - i * 0.12) * r, V(s * 0.75, -0.55 - 0.15 * i, -0.45).normalized(), 0.75 * r, 0.26 * r, light if i == 1 else fur)
	beast_eyes(h + V(0, 0.2, 0.83) * r, 0.42 * r, V(0.75, 0.25, 1.0), 0.2 * r, 0.14 * r, eye, pupil, 0.4, 0.16 * r)
	for s: float in [-1.0, 1.0]:
		m.tube([h + V(s * 0.16, 0.42, 1.02) * r, h + V(s * 0.45, 0.6, 0.9) * r, h + V(s * 0.75, 0.66, 0.55) * r], [0.09 * r, 0.1 * r, 0.02 * r], dark, 4)


func ruff(at: Vector3, rx: float, rz: float, n: int, length: float, w: float, a: Color, b: Color, down := -0.6) -> void:
	for i in n:
		var t := (i + 0.5) * TAU / n
		var d := V(sin(t), down, cos(t)).normalized()
		lock(at + V(sin(t) * rx, 0.02 * (i % 2), cos(t) * rz), d, length * (0.85 + 0.3 * (i % 2)), w, a if i % 2 else b)


func hand_axe(g: Vector3, d: Vector3, face_dir: Vector3) -> void:
	shaft(g - d * 0.14, g + d * 0.42, 0.018, P.wood)
	m.tube([g - d * 0.03, g + d * 0.03], [0.021, 0.021], P.leather, 5)
	var c := g + d * 0.35
	var x := face_dir.normalized()
	var z := x.cross(d).normalized()
	k.extrude([Vector2(-0.05, -0.035), Vector2(0.06, -0.05), Vector2(0.17, -0.13), Vector2(0.19, 0.0), Vector2(0.15, 0.12), Vector2(0.06, 0.05), Vector2(-0.05, 0.035)], 0.026, P.steel, Transform3D(Basis(x, d, z), c))


func _wolf() -> void:
	var fur := Color("7f8794")
	var light := Color("c2c3c0")
	var dark := Color("4a505e")
	paw_leg(-1, V(-0.12, 0.86, -0.04), V(-0.17, 0.54, 0.12), V(-0.18, 0.27, -0.08), V(-0.19, 0.055, 0.06), [0.12, 0.082, 0.05], fur, light, P.leather, Vector2(0.066, 0.17))
	paw_leg(1, V(0.12, 0.86, -0.04), V(0.19, 0.54, 0.02), V(0.22, 0.27, -0.2), V(0.23, 0.055, -0.08), [0.12, 0.082, 0.05], fur, light, P.leather, Vector2(0.066, 0.17))
	# Vorgebeugter breiter Rumpf
	m.loft([[V(0, 0.8, -0.05), 0.15, 0.13, P.leather], [V(0, 0.92, -0.04), 0.17, 0.14, P.leather], [V(0, 1.06, 0.0), 0.175, 0.14, [light, fur]], [V(0, 1.22, 0.06), 0.245, 0.185, [light, fur]], [V(0, 1.36, 0.1), 0.265, 0.19, [light, fur]], [V(0, 1.46, 0.13), 0.18, 0.15, fur], [V(0, 1.53, 0.17), 0.1, 0.1, fur]], 11)
	# Blaue Schaerpe quer, Riemen, Lendentuch
	m.loft([[V(0, 0.9, -0.05), 0.178, 0.148, P.blue.darkened(0.1)], [V(0, 0.93, -0.04), 0.19, 0.16, P.blue], [V(0, 1.01, -0.02), 0.186, 0.156, P.blue]], 11, true, Vector3.BACK, 0, TAU, 0, false)
	for q: Array in [[-0.55, 0.55], [PI - 0.6, PI + 0.6]]:
		m.panel([[V(0, 0.95, -0.04), 0.185, 0.155, P.blue], [V(0, 0.72, -0.03), 0.2, 0.2, P.blue, 0, 0.03], [V(0, 0.5, -0.03), 0.19, 0.22, P.blue.darkened(0.12), 0, 0.07]], q[0], q[1], 4, 0.01)
	m.disc(V(0, 0.965, 0.145), V(0, 0, 1), 0.045, 0.045, P.brass, 6)
	m.tube([V(-0.18, 1.46, 0.2), V(-0.04, 1.28, 0.275), V(0.14, 1.02, 0.15)], [0.026, 0.028, 0.026], P.leather, 4)
	for s: float in [-1.0, 1.0]:
		var sh := V(s * 0.29, 1.38, 0.09)
		var el := V(s * 0.42, 1.12, 0.02)
		var wr := V(s * 0.38, 0.92, 0.26)
		arm(s, sh, el, wr, [0.1, 0.07, 0.076, 0.05], fur, fur, false)
		m.tube([el.lerp(wr, 0.45), el.lerp(wr, 0.9)], [0.08, 0.06], P.leather, 7)
		lock(el + V(0, 0.02, -0.03), V(s * 0.3, -0.35, -1).normalized(), 0.13, 0.05, dark)
		var g := V(s * 0.375, 0.91, 0.335)
		var d := V(s * 0.12, 0.62, 0.72).normalized()
		fist(s, wr, g, 0.06, dark, d)
		hand_axe(g, d, V(0, -0.75, 0.62))
		k.limb = Vector2.ZERO
	# Pelzkragen
	m.loft([[V(0, 1.36, 0.1), 0.24, 0.2, Color("8d7d69")], [V(0, 1.44, 0.11), 0.27, 0.225, Color("a2937e"), 0, 0.05], [V(0, 1.52, 0.13), 0.21, 0.19, Color("b5a68f"), 0, 0.05], [V(0, 1.57, 0.15), 0.1, 0.11, Color("a2937e")]], 14, true)
	ruff(V(0, 1.43, 0.11), 0.22, 0.18, 17, 0.17, 0.075, Color("b8ab95"), Color("968671"), -1.1)
	ruff(V(0, 1.52, 0.13), 0.17, 0.15, 13, 0.15, 0.065, Color("c9beaa"), Color("a89982"), -0.7)
	wolf_head(V(0, 1.66, 0.22), 0.118, fur, light, dark, Color("f0b42c"), Color("1c1412"))
	m.tube([V(0, 0.92, -0.16), V(0.03, 0.8, -0.36), V(0.06, 0.6, -0.48), V(0.07, 0.42, -0.5)], [0.05, 0.095, 0.085, 0.0], [fur, fur, dark, light], 7)


func _cat() -> void:
	var fur := Color("d99a4e")
	var light := Color("fbeed2")
	var dark := Color("7a4522")
	var teal := Color("3f9a92")
	paw_leg(-1, V(-0.09, 0.82, -0.04), V(-0.16, 0.52, 0.16), V(-0.17, 0.25, -0.02), V(-0.18, 0.045, 0.1), [0.095, 0.062, 0.038], fur, light, P.leather, Vector2(0.05, 0.13))
	paw_leg(1, V(0.09, 0.82, -0.04), V(0.17, 0.52, 0.02), V(0.21, 0.25, -0.22), V(0.23, 0.045, -0.12), [0.095, 0.062, 0.038], fur, light, P.leather, Vector2(0.05, 0.13))
	trunk(0.82, 1.28, 0.128, 0.112, 0.15, 0.74, P.linen, 0.04)
	m.loft([[V(0, 0.76, 0), 0.115, 0.1, P.leather], [V(0, 0.84, 0), 0.142, 0.12, P.leather], [V(0, 0.95, 0), 0.128, 0.1, P.leather]], 8, true)
	m.panel([[V(0, 1.26, 0.035), 0.13, 0.095, P.leather], [V(0, 1.12, 0.015), 0.146, 0.112, P.leather], [V(0, 0.94, 0.0), 0.118, 0.09, P.leather]], 0.32, TAU - 0.32, 9, 0.02, false)
	rags(0.95, 0.14, 0.82, P.leather.lightened(0.12), 0.2, 7, 1.3)
	belt(0.96, 0.142, 0.8, 0.026, P.blue, P.brass)
	# Leichter Kapuzenumhang
	m.loft([[V(0, 1.24, 0.03), 0.19, 0.15, teal], [V(0, 1.31, 0.03), 0.165, 0.14, teal.lightened(0.08), 0, 0.03], [V(0, 1.37, 0.03), 0.09, 0.09, teal]], 10, true)
	cloak(1.33, 0.66, 0.18, 0.27, 0.95, teal, 0.64, 8)
	m.disc(V(0, 1.27, 0.185), V(0, 0.1, 1), 0.026, 0.026, P.brass, 6)
	for s: float in [-1.0, 1.0]:
		var sh := V(s * 0.165, 1.24, 0.03)
		var el := V(s * 0.32, 1.07, 0.0)
		var wr := V(s * 0.31, 0.97, 0.21) if s < 0 else V(s * 0.27, 1.05, 0.24)
		arm(s, sh, el, wr, [0.052, 0.038, 0.042, 0.03], P.linen, fur)
		var g := wr + V(0, 0.0, 0.066)
		var d := V(s * 0.35, 0.35, 0.87).normalized() if s < 0 else V(-0.25, 0.75, 0.6).normalized()
		fist(s, wr, g, 0.042, light, d)
		blade(g, d, 0.32, 0.028, Color("eef2f5"), P.brass, P.leather, 0.045)
		k.limb = Vector2.ZERO
	var h := V(0, 1.5, 0.07)
	m.loft([[V(0, 1.3, 0.03), 0.06, 0.06, fur], [V(0, 1.45, 0.05), 0.065, 0.065, fur]], 7, true, Vector3.BACK, 0, TAU, 0, false)
	m.loft([[h + V(0, 0, -0.115), 0.05, 0.05, fur], [h + V(0, 0.01, -0.06), 0.112, 0.105, fur], [h + V(0, 0.012, 0.02), 0.125, 0.112, [fur, light]], [h + V(0, 0.0, 0.07), 0.104, 0.092, [fur, light]], [h + V(0, -0.022, 0.105), 0.062, 0.056, [fur.lightened(0.15), light]], [h + V(0, -0.028, 0.135), 0.03, 0.028, light], [h + V(0, -0.028, 0.14), 0, 0, light]], 10, false, Vector3.UP)
	m.disc(h + V(0, -0.012, 0.145), V(0, 0.2, 1), 0.018, 0.012, Color("b85a5a"), 3, PI)
	for s: float in [-1.0, 1.0]:
		m.ball(h + V(s * 0.024, -0.042, 0.122), V(0.03, 0.022, 0.024), light, 6, 3)
		for i in 2:
			m.tube([h + V(s * 0.045, -0.038 - i * 0.012, 0.13), h + V(s * 0.17, -0.025 - i * 0.035, 0.1)], [0.0025, 0.001], Color("fffaf0"), 3)
		var a := h + V(s * 0.07, 0.075, -0.01)
		var t := h + V(s * 0.115, 0.215, -0.03)
		m.loft([[a, 0.052, 0.026, fur], [t, 0, 0, dark]], 6, false, Vector3.BACK, 0, TAU, 0, false)
		m.disc(a.lerp(t, 0.36) + V(0, 0, 0.02), V(s * 0.1, 0.14, 1), 0.021, 0.042, Color("d99a90"), 4, -s * 0.28)
		# Fellstreifen auf Stirn und Wangen
		m.tube([h + V(s * 0.03, 0.06, 0.092), h + V(s * 0.035, 0.112, 0.03)], [0.007, 0.009], dark, 4)
		m.tube([h + V(s * 0.1, -0.005, 0.07), h + V(s * 0.128, -0.012, 0.015)], [0.005, 0.009], dark, 4)
	m.tube([h + V(0, 0.062, 0.1), h + V(0, 0.122, 0.02)], [0.006, 0.01], dark, 4)
	beast_eyes(h + V(0, 0.022, 0.1), 0.055, V(0.6, 0.1, 1.0), 0.03, 0.026, Color("8fd04a"), Color("181410"), 0.26, 0.02)
	m.tube([V(0, 0.86, -0.13), V(0.06, 0.74, -0.32), V(0.16, 0.78, -0.5), V(0.24, 1.0, -0.56), V(0.2, 1.22, -0.55), V(0.12, 1.32, -0.54)], [0.032, 0.036, 0.036, 0.036, 0.036, 0.0], [fur, fur, dark, fur, dark, dark], 6)


func _wolf_beast() -> void:
	var fur := Color("68707f")
	var light := Color("b9bcc0")
	var dark := Color("363b49")
	var body := [
		KMold.ell(V(0, 0.8, -0.2), V(0.19, 0.17, 0.19), 0.1, fur),
		KMold.cap(V(0, 0.86, -0.18), V(0, 1.12, -0.02), 0.17, 0.19, 0.1, fur),
		KMold.ell(V(0, 1.2, 0.08), V(0.3, 0.23, 0.25), 0.1, fur),
		KMold.ell(V(0, 1.1, 0.17), V(0.19, 0.18, 0.17), 0.07, light),
		KMold.cap(V(0, 1.3, 0.14), V(0, 1.4, 0.36), 0.17, 0.12, 0.08, fur)]
	for s: float in [-1.0, 1.0]:
		var l := Vector2(s, 0.8)
		var kz := 0.1 if s < 0 else -0.04
		body.append_array([
			KMold.cap(V(s * 0.15, 0.78, -0.18), V(s * 0.23, 0.48, 0.06 + kz), 0.165, 0.105, 0.07, fur, l),
			KMold.cap(V(s * 0.23, 0.48, 0.06 + kz), V(s * 0.24, 0.27, -0.2 + kz), 0.09, 0.055, 0.04, fur, l),
			KMold.cap(V(s * 0.24, 0.27, -0.2 + kz), V(s * 0.25, 0.07, -0.05 + kz), 0.056, 0.058, 0.04, fur, l),
			KMold.cap(V(s * 0.25, 0.065, -0.03 + kz), V(s * 0.27, 0.05, 0.13 + kz), 0.075, 0.062, 0.03, dark, l)])
		var a := Vector2(2, 1.26) if s < 0 else Vector2.ZERO
		body.append_array([
			KMold.ell(V(s * 0.33, 1.26, 0.1), V(0.155, 0.15, 0.155), 0.09, fur, a),
			KMold.cap(V(s * 0.37, 1.22, 0.1), V(s * 0.53, 0.9, 0.06), 0.12, 0.085, 0.06, fur, a),
			KMold.cap(V(s * 0.53, 0.9, 0.06), V(s * 0.5, 0.64, 0.3), 0.095, 0.062, 0.04, fur, a)])
	m.skin(body, AABB(V(-0.75, -0.02, -0.5), V(1.5, 1.66, 1.1)), 0.072 if m.detail >= 1.0 else 0.096)
	for s: float in [-1.0, 1.0]:
		var kz := 0.1 if s < 0 else -0.04
		k.limb = Vector2(s, 0.8)
		for i in 3:
			var c := V(s * 0.27 + (i - 1) * 0.045, 0.05, 0.17 + kz)
			m.horn(c, c + V(0, 0.005, 0.055), c + V(0, -0.045, 0.1), 0.024, Color("e8dcc0"), 4)
		k.limb = Vector2(2, 1.26) if s < 0 else Vector2.ZERO
		# Pranke mit vier Fingern und Krallen
		var w := V(s * 0.5, 0.62, 0.32)
		m.loft([[w + V(0, 0.05, -0.05), 0.055, 0.06, fur], [w + V(0, -0.02, 0.02), 0.085, 0.06, dark], [w + V(0, -0.08, 0.06), 0.08, 0.045, dark], [w + V(0, -0.1, 0.075), 0.05, 0.02, dark]], 7)
		for i in 4:
			var b := w + V((i - 1.5) * 0.045, -0.08, 0.06)
			var c := b + V((i - 1.5) * 0.022, -0.07, 0.05)
			var e := c + V((i - 1.5) * 0.006, -0.065, 0.015)
			m.tube([b, c, e], [0.027, 0.026, 0.02], dark, 5)
			m.horn(e, e + V(0, -0.055, 0.02), e + V(0, -0.13, -0.01), 0.019, Color("e8dcc0"), 4)
		var th := w + V(-s * 0.075, -0.03, 0.04)
		m.tube([w, th, th + V(-s * 0.02, -0.06, 0.05)], [0.03, 0.026, 0.018], dark, 5)
		m.horn(th + V(-s * 0.02, -0.06, 0.05), th + V(-s * 0.025, -0.1, 0.065), th + V(-s * 0.01, -0.15, 0.055), 0.017, Color("e8dcc0"), 4)
		for i in 3:
			lock(V(s * (0.555 - i * 0.02), 0.95 - i * 0.07, -0.0 + i * 0.05), V(s * 0.55, -0.35, -0.8).normalized(), 0.13, 0.055, dark if i % 2 else fur)
		for i in 4:
			lock(V(s * (0.32 + 0.045 * i), 1.38 - 0.04 * i, 0.02), V(s * 0.45, 0.25 - i * 0.2, -0.75).normalized(), 0.17, 0.09, dark if i % 2 else dark.lightened(0.1))
	k.limb = Vector2.ZERO
	# Maehne von der Stirn ueber den Buckel
	for i in 12:
		var t := i / 11.0
		var c := V(0, 1.53, 0.36).lerp(V(0, 1.42, 0.02), minf(t * 1.6, 1.0)) if t < 0.62 else V(0, 1.42, 0.02).lerp(V(0, 1.06, -0.2), (t - 0.62) / 0.38)
		for x: float in [-0.09, 0.0, 0.09]:
			lock(c + V(x * (1 + t), -absf(x) * 0.35, 0), V(x * 3.0, 0.42 - t * 0.6, -0.95).normalized(), 0.22 - 0.4 * absf(x), 0.1, dark if (i + int(x * 20)) % 2 else dark.lightened(0.1))
	ruff(V(0, 1.31, 0.3), 0.16, 0.14, 15, 0.19, 0.075, fur.lightened(0.14), fur.lightened(0.04), -1.2)
	# Kopf: fast ganz Wolf, Maul offen
	var h := V(0, 1.46, 0.46)
	var r := 0.135
	m.loft([[h + V(0, -0.1, -1.1) * r, 0.5 * r, 0.6 * r, fur], [h + V(0, 0.05, -0.5) * r, 1.0 * r, 1.0 * r, fur], [h + V(0, 0.05, 0.15) * r, 1.02 * r, 0.95 * r, fur], [h + V(0, -0.02, 0.7) * r, 0.76 * r, 0.68 * r, [fur, light]], [h + V(0, -0.1, 1.15) * r, 0.48 * r, 0.4 * r, [fur, Color("5a2a30")]], [h + V(0, -0.12, 1.75) * r, 0.37 * r, 0.3 * r, [fur, Color("5a2a30")]], [h + V(0, -0.1, 2.1) * r, 0.27 * r, 0.2 * r, dark], [h + V(0, -0.1, 2.18) * r, 0, 0, dark]], 10, false, Vector3.UP)
	m.ball(h + V(0, 0.05, 2.1) * r, V(0.18, 0.14, 0.14) * r, Color("1a161a"), 6, 3)
	m.loft([[h + V(0, -0.55, 0.3) * r, 0.62 * r, 0.42 * r, light], [h + V(0, -0.78, 0.95) * r, 0.42 * r, 0.22 * r, [Color("7a3238"), light]], [h + V(0, -0.98, 1.6) * r, 0.28 * r, 0.16 * r, [Color("7a3238"), light]], [h + V(0, -1.02, 1.85) * r, 0.12 * r, 0.08 * r, light]], 8, false, Vector3.UP)
	m.loft([[h + V(0, -0.62, 0.8) * r, 0.22 * r, 0.07 * r, Color("c2606a")], [h + V(0, -0.74, 1.3) * r, 0.2 * r, 0.06 * r, Color("c2606a")], [h + V(0, -0.84, 1.62) * r, 0.05 * r, 0.03 * r, Color("c2606a")]], 6, false, Vector3.UP)
	for s: float in [-1.0, 1.0]:
		m.spike(h + V(s * 0.27, -0.3, 1.85) * r, h + V(s * 0.27, -0.72, 1.88) * r, 0.085 * r, Color("fff6e0"), 4)
		m.spike(h + V(s * 0.2, -0.88, 1.62) * r, h + V(s * 0.23, -0.55, 1.68) * r, 0.065 * r, Color("fff6e0"), 4)
		for i in 3:
			m.spike(h + V(s * (0.36 + i * 0.03), -0.36, 1.55 - i * 0.24) * r, h + V(s * (0.36 + i * 0.03), -0.55, 1.55 - i * 0.24) * r, 0.05 * r, Color("fff6e0"), 3)
		var a := h + V(s * 0.6, 0.62, -0.35) * r
		var t := h + V(s * 1.05, 1.5, -1.05) * r
		m.loft([[a, 0.36 * r, 0.2 * r, fur], [a.lerp(t, 0.5), 0.26 * r, 0.12 * r, fur], [t, 0, 0, dark]], 6, false, Vector3.BACK, 0, TAU, 0, false)
		m.disc(a.lerp(t, 0.38) + V(0, 0.03, 0.18) * r, V(s * 0.2, 0.5, 1), 0.14 * r, 0.4 * r, Color("8a5a60"), 4, -s * 0.4)
		for i in 3:
			lock(h + V(s * 0.82, -0.1 - i * 0.28, -0.1 - i * 0.15) * r, V(s * 0.7, -0.6, -0.6).normalized(), 0.95 * r, 0.3 * r, light if i == 1 else fur)
		m.tube([h + V(s * 0.14, 0.44, 1.12) * r, h + V(s * 0.48, 0.66, 0.95) * r, h + V(s * 0.85, 0.76, 0.5) * r], [0.12 * r, 0.14 * r, 0.02 * r], dark, 4)
	beast_eyes(h + V(0, 0.26, 0.87) * r, 0.43 * r, V(0.7, 0.3, 1.0), 0.23 * r, 0.15 * r, glow.call(Color("ffd23a")), Color(0, 0, 0, 0), 0.45, 0.15 * r)
	# Reste der blauen Schaerpe
	var ring := []
	for i in 12:
		var a := i * TAU / 12
		ring.append(V(sin(a) * 0.3, 0.87 + 0.05 * cos(a), -0.17 + cos(a) * 0.3))
	m.band(body, ring, 0.075, 0.016, P.blue, true, Vector3.UP)
	for i in 12:
		if i % 12 in [2, 3, 9, 10]:
			continue
		var a: Vector3 = KMold.snap(body, ring[i], 0.012)
		var b: Vector3 = KMold.snap(body, ring[(i + 1) % 12], 0.012)
		var c := (a + b) / 2 + V(0, -0.2 - 0.16 * fposmod(i * 0.618, 1.0), 0) + ((a + b) / 2 - V(0, a.y, -0.17)).normalized() * 0.05
		var nn := ((a + b) / 2 - V(0, a.y, -0.17)).normalized()
		for side: float in [1.0, -1.0]:
			m._flat([a, b, c + (b - a) * 0.22, c, a.lerp(c, 0.6) - (b - a) * 0.05], nn * side, P.blue.darkened(0.1 * (i % 3) + (0.0 if side > 0 else 0.35)))
	m.tube([V(0, 0.86, -0.36), V(0.05, 0.84, -0.58), V(0.12, 0.66, -0.76), V(0.16, 0.42, -0.84)], [0.06, 0.12, 0.11, 0.0], [fur, fur, dark, light], 7)


# ---------- Dunkel ----------

func _goblin(kind: String) -> void:
	var skin: Color = P.goblin
	if kind == "goblin_hood":
		skin = skin.lerp(Color("a89a3c"), 0.35)
	elif kind == "goblin_pot":
		skin = skin.lerp(Color("4f8a4a"), 0.35)
	var cloth: Color = {"goblin": P.purple, "goblin_hood": Color("4a3a5c"), "goblin_pot": Color("5c3048")}[kind]
	# Krumme Beine mit grossen blossen Fuessen
	for s: float in [-1.0, 1.0]:
		var z := 0.07 if s < 0 else -0.05
		leg(s, V(s * 0.11, 0.62, -0.03), V(s * 0.2, 0.36, 0.09 + z), V(s * 0.17, 0.075, 0.0 + z), [0.085, 0.056, 0.052, 0.036], skin, skin, skin.darkened(0.12), 0.24, false)
		k.limb = Vector2(s, 0.62)
		m.tube([V(s * 0.183, 0.24, 0.035 + z), V(s * 0.175, 0.14, 0.012 + z)], [0.064, 0.056], P.linen.darkened(0.3), 6)
		for i in 3:
			var t := V(s * 0.182 + (i - 1) * 0.034, 0.028, 0.225 + z - 0.012 * absi(i - 1))
			m.tube([t, t + V((i - 1) * 0.012, 0.004, 0.05), t + V((i - 1) * 0.016, -0.018, 0.085)], [0.026, 0.02, 0.0], [skin.darkened(0.1), skin.darkened(0.05), Color("3a3428")], 5, false)
	k.limb = Vector2.ZERO
	# Gebeugter Rumpf
	m.loft([[V(0, 0.55, -0.04), 0.13, 0.11, cloth.darkened(0.3)], [V(0, 0.66, -0.03), 0.155, 0.135, cloth], [V(0, 0.8, 0.0), 0.16, 0.14, cloth], [V(0, 0.95, 0.04), 0.175, 0.135, cloth], [V(0, 1.05, 0.08), 0.15, 0.115, cloth], [V(0, 1.11, 0.13), 0.07, 0.07, skin]], 10)
	rags(0.68, 0.158, 0.88, cloth, 0.24, 9, 1.35)
	belt(0.68, 0.158, 0.88, 0.026, P.leather, P.bone, -0.02)
	m.tube([V(-0.13, 1.06, 0.14), V(0.0, 0.88, 0.175), V(0.14, 0.7, 0.1)], [0.02, 0.022, 0.02], P.leather, 4)
	k.box(V(0.075, 0.8, 0.13), V(0.085, 0.085, 0.02), cloth.lightened(0.2), Basis(Vector3.UP, 0.4) * Basis(Vector3.BACK, 0.3))
	var wr := V(-0.33, 0.68, 0.22)
	arm(-1, V(-0.19, 1.0, 0.05), V(-0.34, 0.8, 0.02), wr, [0.058, 0.044, 0.05, 0.034], skin, skin, false)
	var g := V(-0.33, 0.67, 0.3)
	var d := V(-0.1, 0.72, 0.68).normalized()
	fist(-1, wr, g, 0.052, skin, d)
	# Schartiges Hackmesser
	m.tube([g - d * 0.13, g + d * 0.1], [0.022, 0.022], P.wood, 5)
	var x := V(0, -0.68, 0.72).normalized()
	x = (x - d * x.dot(d)).normalized()
	var bt := Transform3D(Basis(x, d, x.cross(d)), g + d * 0.1)
	k.extrude([Vector2(-0.03, 0), Vector2(0.06, 0.0), Vector2(0.085, 0.12), Vector2(0.105, 0.3), Vector2(0.03, 0.42), Vector2(-0.03, 0.34)], 0.022, P.steel2.darkened(0.1), bt, P.steel2)
	k.extrude([Vector2(0.055, 0.05), Vector2(0.12, 0.09), Vector2(0.07, 0.15)], 0.02, P.steel2, bt)
	k.extrude([Vector2(0.08, 0.18), Vector2(0.145, 0.23), Vector2(0.09, 0.28)], 0.02, P.steel2, bt)
	k.limb = Vector2.ZERO
	var wl := V(0.34, 0.74, 0.2)
	arm(1, V(0.19, 1.0, 0.05), V(0.35, 0.82, -0.02), wl, [0.058, 0.044, 0.05, 0.034], skin, skin, false)
	# Offene Krallenhand
	m.loft([[wl, 0.034, 0.03, skin], [wl + V(0, 0.01, 0.06), 0.055, 0.03, skin], [wl + V(0, 0.015, 0.1), 0.045, 0.02, skin]], 6, false, Vector3.UP)
	for i in 4:
		var a := wl + V((i - 1.5) * 0.028, 0.012, 0.1)
		var b := a + V((i - 1.5) * 0.02, 0.03, 0.055)
		m.tube([a, b, b + V(0, -0.015, 0.045)], [0.017, 0.015, 0.0], [skin, skin, Color("3a3428")], 4)
	# Grosser Kopf nach vorn geschoben
	var h := V(0, 1.24, 0.2)
	var r := 0.172
	head(h, r, skin, {jaw = 0.8, nose = 0.2, neck = false, eye = glow.call(Color("ffb52e")), angry = 0.55, brow = skin.darkened(0.4)})
	for s: float in [-1.0, 1.0]:
		m.disc(h + V(s * 0.36, 0.06, 0.95) * r, V(s * 0.42, 0, 1), 0.045 * r, 0.1 * r, Color("1c1410"), 5)
	m.tube([h + V(0, 0.05, 0.85) * r, h + V(0, -0.12, 1.35) * r, h + V(0, -0.4, 1.62) * r], [0.17 * r, 0.21 * r, 0.05 * r], [skin, skin.lerp(Color("a05040"), 0.25), skin.lerp(Color("a05040"), 0.3)], 6)
	# Schiefes Grinsen mit Zaehnen
	m.disc(h + V(0.05, -0.62, 0.9) * r, V(0, -0.25, 1), 0.46 * r, 0.11 * r, Color("3a1a1c"), 6, 0.12)
	for i in 5:
		var tx := (i - 2) * 0.17 + 0.05
		m.spike(h + V(tx, -0.55 + 0.02 * (i % 2), 0.9 - absf(tx) * 0.12) * r, h + V(tx, -0.72, 0.95 - absf(tx) * 0.12) * r, 0.055 * r, P.bone, 3)
	_ear(h, r, skin, 2.0 if kind != "goblin_hood" else 1.8, 0.22 if kind != "goblin_pot" else -0.12)
	m.loft([[V(0, 1.04, 0.07), 0.09, 0.09, skin.darkened(0.15)], [V(0, 1.2, 0.17), 0.085, 0.085, skin.darkened(0.1)]], 7)
	match kind:
		"goblin":
			# Kahler Schaedel mit struppigem Schopf
			for i in 7:
				var a := (i - 3) * 0.32
				lock(h + V(sin(a) * 0.3, 1.0 - absf(a) * 0.06, -0.25 - 0.06 * (i % 2)) * r, V(sin(a) * 0.8, 1.0, -0.35 - 0.2 * (i % 2)).normalized(), r * (1.0 - absf(a) * 0.3), 0.17 * r, Color("2a2230") if i % 2 else Color("4a3a50"))
			m.tube([h + V(0, 1.02, -0.28) * r, h + V(0, 1.22, -0.3) * r], [0.26 * r, 0.22 * r], P.bone, 6)
		"goblin_hood":
			# Geflickte Lederkapuze
			var c := Color("6a4c34")
			m.panel([[h + V(0, 1.42, -0.55) * r, 0.02, 0.02, c.lightened(0.1)], [h + V(0, 1.2, -0.22) * r, 0.55 * r, 0.6 * r, c], [h + V(0, 0.75, -0.06) * r, 0.98 * r, 1.0 * r, c], [h + V(0, 0.42, -0.04) * r, 1.06 * r, 1.08 * r, c]], -PI, PI, 10, 0.01, false)
			m.panel([[h + V(0, 0.42, -0.04) * r, 1.06 * r, 1.08 * r, c], [h + V(0, -0.5, -0.1) * r, 1.02 * r, 1.0 * r, c], [h + V(0, -1.35, -0.4) * r, 1.15 * r, 0.95 * r, c.darkened(0.12), 0, 0.05]], 0.95, TAU - 0.95, 8, 0.01)
			m.disc(h + V(0.62, 0.74, 0.72) * r, V(0.62, 0.35, 0.7), 0.26 * r, 0.22 * r, P.purple.lightened(0.15), 5, 0.3)
			for i in 3:
				k.box(h + V(0.42 + i * 0.17, 0.58, 0.9 - i * 0.13) * r, V(0.01, 0.036, 0.01), P.linen, Basis(Vector3.BACK, 0.2))
		"goblin_pot":
			# Verbeulter Topf als Helm mit Henkel und Loch
			var c := Color("7d8288", 0.0)
			var t := Basis(Vector3.BACK, 0.16) * Basis(Vector3.RIGHT, -0.1)
			var keep := k.xf
			k.xf = k.xf * Transform3D(t, h + V(0, 0.28, -0.05) * r)
			m.loft([[V(0, 0.0, 0) * r, 1.02 * r, 1.05 * r, c.darkened(0.3)], [V(0, 0.02, 0) * r, 1.16 * r, 1.2 * r, c.lightened(0.1)], [V(0, 0.14, 0) * r, 1.14 * r, 1.18 * r, c.lightened(0.1)], [V(0, 0.17, 0) * r, 1.04 * r, 1.08 * r, c], [V(0, 0.8, 0) * r, 1.0 * r, 0.96 * r, c, -0.07 * r], [V(0, 0.95, 0) * r, 0.88 * r, 0.85 * r, c.darkened(0.1)], [V(0, 0.93, 0) * r, 0, 0, c.darkened(0.15)]], 11, true)
			m.disc(V(0.42, 0.5, 1.0) * r, V(0.35, 0, 1), 0.13 * r, 0.12 * r, Color("8a4a2a"), 6)
			m.tube([V(-1.05, 0.6, 0) * r, V(-1.35, 0.55, 0) * r, V(-1.35, 0.25, 0) * r, V(-1.05, 0.2, 0) * r], [0.06 * r, 0.06 * r, 0.06 * r, 0.06 * r], c.darkened(0.25), 5)
			k.xf = keep


func _darkelf() -> void:
	var skin: Color = P.delf
	var metal: Color = P.dark
	leg(-1, V(-0.08, 0.95, 0), V(-0.1, 0.52, 0.06), V(-0.12, 0.08, 0.07), [0.08, 0.057, 0.058, 0.038], metal, metal, metal)
	leg(1, V(0.08, 0.95, 0), V(0.13, 0.52, 0.0), V(0.17, 0.08, -0.09), [0.08, 0.057, 0.058, 0.038], metal, metal, metal)
	trunk(0.95, 1.46, 0.148, 0.122, 0.18, 0.7, metal)
	# Violetter Rock in spitzen Bahnen
	for i in 5:
		var a := i * TAU / 5
		var c: Color = P.purple.lightened(0.06 * (i % 2))
		m.panel([[V(0, 1.08, 0), 0.13, 0.1, c], [V(0, 0.9, 0), 0.175, 0.145, c], [V(0, 0.56, 0), 0.215, 0.185, c]], a - 0.62, a + 0.62, 3, 0.008 + 0.006 * (i % 2))
		var p := func(t: float, y: float, q: float) -> Vector3: return V(sin(t) * (0.222 + q), y, cos(t) * (0.192 + q))
		var nn := V(sin(a), 0, cos(a))
		for side: float in [1.0, -1.0]:
			m._flat([p.call(a - 0.62, 0.56, 0), p.call(a + 0.62, 0.56, 0), p.call(a, 0.3, 0.02)], nn * side, c.darkened(0.12 if side > 0 else 0.4))
	# Schuppenpanzer: gestufte Spitzen auf der Brust
	for i in 3:
		var y := 1.4 - i * 0.11
		for s: float in [-1.0, 1.0]:
			var z := 0.13 + 0.004 * (2 - i)
			var nn := V(s * 0.45, 0.1, 1).normalized()
			m._flat([V(0, y, z + 0.022), V(s * (0.15 - i * 0.018), y + 0.03, z - 0.035), V(s * (0.13 - i * 0.02), y - 0.06, z - 0.02), V(0, y - 0.13, z + 0.024)], nn, P.purple.darkened(0.2) if i % 2 else metal.lightened(0.18))
	m.disc(V(0, 1.36, 0.165), V(0, 0.1, 1), 0.026, 0.036, glow.call(P.eye), 4, PI / 4)
	belt(1.07, 0.13, 0.78, 0.024, P.red, P.steel)
	cloak(1.5, 0.3, 0.23, 0.33, 0.8, P.red.darkened(0.12), 0.64, 9)
	var g := V(-0.4, 1.12, 0.2)
	var wr := V(-0.385, 1.11, 0.135)
	arm(-1, V(-0.205, 1.43, 0), V(-0.34, 1.2, -0.05), wr, [0.058, 0.044, 0.046, 0.032], metal, metal)
	fist(-1, wr, g, 0.043, skin)
	# Gleve mit geschwungener Klinge
	shaft(V(-0.4, 0.03, 0.2), V(-0.4, 1.9, 0.2), 0.018, metal)
	m.tube([V(-0.4, 1.84, 0.2), V(-0.4, 1.93, 0.2)], [0.033, 0.026], P.brass.darkened(0.2), 6)
	var bl := []
	for i in 6:
		var a := i / 5.0
		bl.append([V(-0.4, 1.92 + a * 0.62, 0.2 + 0.2 * sin(a * 2.7)), 0.013 * (1 - a), 0.085 * sin(minf(a * 2.4 + 0.55, PI * 0.5)) * (1.0 - a * a), P.steel2.lerp(Color("9a86c0"), 0.4)])
	m.loft(bl, 4)
	m.horn(V(-0.4, 1.97, 0.18), V(-0.4, 2.02, 0.08), V(-0.4, 2.12, 0.04), 0.024, P.steel, 4)
	k.limb = Vector2.ZERO
	var wl := V(0.24, 1.0, 0.15)
	arm(1, V(0.205, 1.43, 0), V(0.32, 1.18, -0.02), wl, [0.058, 0.044, 0.046, 0.032], metal, metal)
	fist(1, wl, V(0.225, 0.96, 0.2), 0.042, skin, V(0.5, 0.4, 0.75).normalized())
	for s: float in [-1.0, 1.0]:
		pad(s, V(s * 0.225, 1.46, 0), V(0.105, 0.075, 0.11), metal.lightened(0.08), P.purple, 0.42)
		m.horn(V(s * 0.24, 1.5, 0), V(s * 0.33, 1.6, -0.02), V(s * 0.37, 1.76, -0.05), 0.036, metal.lightened(0.15), 5)
		m.horn(V(s * 0.28, 1.46, 0.0), V(s * 0.39, 1.49, -0.02), V(s * 0.47, 1.58, -0.04), 0.028, metal.lightened(0.15), 5)
	var h := V(0, 1.71, 0.02)
	head(h, 0.112, skin, {jaw = 0.82, nose = 0.22, eye = glow.call(P.eye), angry = 0.4, brow = P.hair_w.darkened(0.1)})
	_elf_hair(h, 0.112, P.hair_w, 1.16)
	_ear(h, 0.112, skin, 1.45, 0.55)
	# Zackenkrone
	for i in 7:
		var a := (i - 3) * 0.42
		var c := h + V(sin(a) * 0.106, 0.066, cos(a) * 0.112)
		m.spike(c, c + V(sin(a) * 0.05, 0.2 - absf(i - 3) * 0.035, cos(a) * 0.02), 0.026, metal.lightened(0.1), 4)
	m.panel([[h + V(0, 0.045, 0), 0.107, 0.112, metal.lightened(0.05)], [h + V(0, 0.08, 0), 0.105, 0.11, metal.lightened(0.05)]], -1.6, 1.6, 7, 0.01, false)


func _orc() -> void:
	var skin := Color("a85a42")
	var iron := Color("565b66", 0.0)
	leg(-1, V(-0.14, 0.76, -0.03), V(-0.2, 0.42, 0.08), V(-0.21, 0.08, 0.06), [0.135, 0.098, 0.1, 0.07], P.leather.darkened(0.25), P.dark, P.dark, 0.25)
	leg(1, V(0.14, 0.76, -0.03), V(0.22, 0.42, 0.02), V(0.26, 0.08, -0.08), [0.135, 0.098, 0.1, 0.07], P.leather.darkened(0.25), P.dark, P.dark, 0.25)
	m.loft([[V(0, 0.68, -0.05), 0.18, 0.15, P.leather], [V(0, 0.8, -0.04), 0.205, 0.17, P.leather], [V(0, 0.94, 0.0), 0.21, 0.175, skin], [V(0, 1.12, 0.05), 0.285, 0.205, skin, 0.015], [V(0, 1.26, 0.08), 0.31, 0.2, skin, 0.01], [V(0, 1.37, 0.09), 0.23, 0.165, skin], [V(0, 1.45, 0.12), 0.12, 0.12, skin]], 12)
	# Brustmuskeln und Bauch
	for s: float in [-1.0, 1.0]:
		m.ball(V(s * 0.115, 1.2, 0.175), V(0.135, 0.09, 0.075), skin.lightened(0.05), 8, 4)
	rags(0.84, 0.205, 0.86, P.purple, 0.36, 9, 1.25)
	belt(0.84, 0.21, 0.86, 0.045, P.leather, iron.lightened(0.2), -0.03)
	for i in 3:
		m.spike(V((i - 1) * 0.09, 0.8, 0.165), V((i - 1) * 0.09, 0.68, 0.175), 0.022, P.bone, 4)
	m.tube([V(0.22, 1.36, 0.17), V(0.05, 1.16, 0.262), V(-0.16, 0.9, 0.17)], [0.032, 0.036, 0.032], P.leather, 4)
	var g := V(-0.45, 0.88, 0.34)
	var wr := V(-0.44, 0.88, 0.25)
	arm(-1, V(-0.34, 1.27, 0.06), V(-0.5, 1.02, 0.0), wr, [0.125, 0.088, 0.098, 0.066], skin, skin, false)
	var el := V(-0.5, 1.02, 0.0)
	m.tube([el.lerp(wr, 0.4), el.lerp(wr, 0.92)], [0.105, 0.08], iron, 7)
	fist(-1, wr, g, 0.082, skin.darkened(0.05))
	# Langaxt mit breitem Blatt
	shaft(V(-0.45, 0.12, 0.34), V(-0.45, 1.98, 0.34), 0.028, P.wood)
	for y: float in [0.62, 1.42]:
		m.tube([V(-0.45, y, 0.34), V(-0.45, y + 0.06, 0.34)], [0.038, 0.038], P.leather, 5)
	var ax := Transform3D(Basis(Vector3.UP, PI - 0.2), V(-0.45, 1.78, 0.34))
	k.extrude([Vector2(0.0, -0.07), Vector2(0.14, -0.13), Vector2(0.26, -0.3), Vector2(0.34, -0.1), Vector2(0.35, 0.1), Vector2(0.27, 0.25), Vector2(0.14, 0.12), Vector2(0.0, 0.08)], 0.036, Color("aab0b8", 0.0), ax)
	m.horn(ax * V(-0.02, 0, 0), ax * V(-0.14, 0.02, 0), ax * V(-0.24, -0.07, 0), 0.045, iron, 5)
	k.limb = Vector2.ZERO
	var wl := V(0.45, 0.82, 0.18)
	arm(1, V(0.34, 1.27, 0.06), V(0.51, 1.02, -0.02), wl, [0.125, 0.088, 0.098, 0.066], skin, skin, false)
	fist(1, wl, V(0.45, 0.75, 0.24), 0.08, skin.darkened(0.05), V(0.2, 0.25, 0.9).normalized())
	pad(1, V(0.37, 1.34, 0.05), V(0.19, 0.14, 0.19), iron, iron.lightened(0.18), 0.45)
	for i in 3:
		var a := 0.15 + i * 0.5
		var c := V(0.37 + sin(a) * 0.15, 1.35 + cos(a) * 0.13, 0.05)
		m.spike(c, c + V(sin(a), cos(a), 0) * 0.14, 0.034, P.bone, 5)
	for i in 5:
		var a := i * 1.25
		lock(V(-0.33 + sin(a) * 0.05, 1.39, 0.05 + cos(a) * 0.08), V(-0.7, 0.05 - 0.3 * (i % 2), cos(a) * 0.6).normalized(), 0.17, 0.06, Color("3a3038") if i % 2 else Color("55465a"))
	# Kopf tief zwischen den Schultern: schwerer Kiefer, Hauer, Borstenkamm
	var h := V(0, 1.52, 0.2)
	var r := 0.142
	head(h, r, skin, {jaw = 1.45, nose = 0.14, neck = false, eye = glow.call(Color("ffd23a")), angry = 0.5, brow = skin.darkened(0.45)})
	m.ball(h + V(0, -0.2, 0.93) * r, V(0.27, 0.19, 0.17) * r, skin.darkened(0.08), 7, 3)
	m.loft([[h + V(0, -0.98, 0.62) * r, 0.5 * r, 0.3 * r, skin.darkened(0.1)], [h + V(0, -0.74, 0.7) * r, 0.72 * r, 0.36 * r, skin.darkened(0.06)], [h + V(0, -0.6, 0.66) * r, 0.6 * r, 0.28 * r, skin.darkened(0.3)]], 8, true)
	for s: float in [-1.0, 1.0]:
		m.horn(h + V(s * 0.42, -0.66, 0.88) * r, h + V(s * 0.52, -0.3, 1.05) * r, h + V(s * 0.5, 0.05, 1.05) * r, 0.12 * r, P.bone, 5)
	_ear(h, r, skin, 0.85, 0.35)
	for i in 7:
		var t := i / 6.0
		var c := h + V(0, 1.0 - t * t * 1.5, 0.3 - t * 1.5) * r
		lock(c, V(0, 1.0 - t * 1.1, -0.35 - t).normalized(), r * (1.25 - 0.25 * absf(t - 0.4)), 0.32 * r, Color("241d26"))


func _undead() -> void:
	var bone := Color("e2dbc0")
	var gap := Color("2c2830")
	var cloth := Color("4b3a62")
	for s: float in [-1.0, 1.0]:
		var z := 0.06 if s < 0 else -0.05
		k.limb = Vector2(s, 0.88)
		var hip := V(s * 0.085, 0.88, 0)
		var knee := V(s * 0.12, 0.48, 0.05 + z)
		var ank := V(s * 0.14, 0.07, z)
		m.tube([hip, hip.lerp(knee, 0.12), hip.lerp(knee, 0.85), knee], [0.038, 0.024, 0.024, 0.042], bone, 6)
		m.tube([knee, knee.lerp(ank, 0.15), knee.lerp(ank, 0.85), ank], [0.036, 0.024, 0.018, 0.03], bone, 6)
		for i in 3:
			m.tube([ank + V((i - 1) * 0.012, -0.01, 0.0), ank + V((i - 1) * 0.034, -0.045, 0.15)], [0.018, 0.012], bone.darkened(0.08), 4)
	k.limb = Vector2.ZERO
	# Becken, Wirbel, Brustkorb
	m.loft([[V(0, 0.82, 0), 0.06, 0.05, bone.darkened(0.15)], [V(0, 0.88, 0), 0.115, 0.075, bone], [V(0, 0.95, -0.005), 0.13, 0.08, bone], [V(0, 0.97, -0.005), 0.05, 0.045, bone]], 8, true)
	for i in 4:
		m.tube([V(0, 0.98 + i * 0.045, -0.015), V(0, 1.012 + i * 0.045, -0.015)], [0.034, 0.03], bone.darkened(0.06 * (i % 2)), 5)
	m.loft([[V(0, 1.12, 0), 0.08, 0.055, gap], [V(0, 1.26, 0), 0.135, 0.09, gap], [V(0, 1.4, 0), 0.1, 0.07, gap]], 8, true)
	for i in 4:
		var y := 1.14 + i * 0.07
		var rx: float = [0.115, 0.145, 0.155, 0.14][i]
		var ring := []
		for j in 9:
			var a := lerpf(0.28, TAU - 0.28, j / 8.0)
			ring.append(V(sin(a) * rx, y + 0.035 * -cos(a), cos(a) * rx * 0.72))
		m.tube(ring, [0.012, 0.017, 0.018, 0.018, 0.02, 0.018, 0.018, 0.017, 0.012], bone, 4)
	m.tube([V(0, 1.12, 0.09), V(0, 1.4, 0.095)], [0.014, 0.024], bone, 4)
	m.tube([V(-0.2, 1.42, 0.0), V(0, 1.42, 0.06), V(0.2, 1.42, 0.0)], [0.02, 0.022, 0.02], bone, 5)
	var g := V(-0.31, 1.0, 0.29)
	for s: float in [-1.0, 1.0]:
		k.limb = Vector2(2, 1.4) if s < 0 else Vector2.ZERO
		var sh := V(s * 0.205, 1.4, 0)
		var el := V(s * 0.31, 1.15, -0.05)
		var wr := V(-0.31, 1.0, 0.21) if s < 0 else V(0.26, 1.0, 0.2)
		m.tube([sh, sh.lerp(el, 0.15), sh.lerp(el, 0.85), el], [0.04, 0.024, 0.021, 0.034], bone, 6)
		m.tube([el, el.lerp(wr, 0.5), wr], [0.03, 0.022, 0.026], bone, 6)
		fist(s, wr, g if s < 0 else V(0.25, 1.0, 0.26), 0.04, bone)
	k.limb = Vector2(2, 1.4)
	# Rostige Sense
	shaft(V(-0.31, 0.04, 0.29), V(-0.31, 1.98, 0.29), 0.019, P.wood)
	var bl := []
	for i in 6:
		var a := i / 5.0
		bl.append([V(-0.31 + 0.62 * a, 1.95 + 0.11 * sin(a * 2.4) - 0.17 * a * a, 0.3 + 0.12 * a), 0.012, 0.055 * (1 - a * a * 0.95), Color("a8683e").lerp(Color("c9b49a"), a * 0.5)])
	m.loft(bl, 4, false, Vector3.UP)
	m.tube([V(-0.31, 1.88, 0.29), V(-0.31, 2.02, 0.29)], [0.03, 0.028], Color("6a4a38"), 6)
	k.limb = Vector2.ZERO
	# Zerbrochener Schild aus Brettern
	var t := Transform3D(Basis(Vector3.UP, 0.25), V(0.29, 0.98, 0.32))
	for i in 4:
		var top: float = [0.26, 0.36, 0.3, 0.12][i]
		var bot: float = [-0.24, -0.38, -0.42, -0.26][i]
		k.extrude([Vector2(-0.062, bot + 0.05 * (i % 2)), Vector2(0.062, bot), Vector2(0.062, top), Vector2(0.0, top + 0.05), Vector2(-0.062, top - 0.04)], 0.035, Color("5c463a") if i % 2 else Color("6d5445"), t * Transform3D(Basis(), V((i - 1.5) * 0.13, 0, 0)))
	k.box(t * V(-0.01, 0.12, 0.03), V(0.5, 0.055, 0.02), Color("8a5a3c"), t.basis)
	k.box(t * V(-0.01, -0.16, 0.03), V(0.5, 0.055, 0.02), Color("8a5a3c"), t.basis)
	m.disc(t * V(0, 0, 0.026), t.basis.z, 0.07, 0.07, Color("8a5a3c"), 6)
	# Leichentuch: Kapuze und zerfetzter Umhang
	rags(0.98, 0.125, 0.75, cloth.darkened(0.1), 0.42, 8, 1.35)
	m.panel([[V(0, 1.5, 0), 0.13, 0.12, cloth], [V(0, 1.42, 0), 0.225, 0.15, cloth], [V(0, 1.27, 0.0), 0.25, 0.175, cloth.darkened(0.1), 0, 0.07]], 0.45, TAU - 0.45, 12, 0.02)
	cloak(1.45, 0.5, 0.21, 0.28, 0.8, cloth, 0.68, 8)
	# Schaedel
	var h := V(0, 1.66, 0.03)
	var r := 0.12
	m.loft([[h + V(0, -0.62, 0.35) * r, 0.42 * r, 0.42 * r, bone.darkened(0.1)], [h + V(0, -0.3, 0.2) * r, 0.68 * r, 0.7 * r, bone], [h + V(0, 0.0, 0.05) * r, 0.86 * r, 0.86 * r, bone], [h + V(0, 0.45, -0.02) * r, 0.98 * r, 1.0 * r, bone], [h + V(0, 0.85, -0.08) * r, 0.75 * r, 0.8 * r, bone], [h + V(0, 1.1, -0.1) * r, 0, 0, bone]], 10, true)
	m.loft([[h + V(0, -1.08, 0.34) * r, 0.36 * r, 0.34 * r, bone.darkened(0.08)], [h + V(0, -0.8, 0.3) * r, 0.5 * r, 0.46 * r, bone.darkened(0.05)], [h + V(0, -0.72, 0.28) * r, 0.42 * r, 0.4 * r, gap]], 8, true)
	for s: float in [-1.0, 1.0]:
		m.disc(h + V(s * 0.36, 0.08, 0.9) * r, V(s * 0.4, 0, 1), 0.26 * r, 0.24 * r, gap, 7)
		m.disc(h + V(s * 0.35, 0.06, 0.95) * r, V(s * 0.3, 0, 1), 0.1 * r, 0.1 * r, glow.call(Color("7dffb8")), 6)
	m.disc(h + V(0, -0.24, 0.93) * r, V(0, -0.1, 1), 0.09 * r, 0.14 * r, gap, 3, PI)
	for i in 5:
		var tx := (i - 2) * 0.13
		k.box(h + V(tx, -0.66, 0.76 - absf(tx) * 0.35) * r, V(0.1, 0.2, 0.05) * r, Color("f4efdc"))
	var c := cloth
	m.panel([[h + V(0, 1.55, -0.55) * r, 0.02, 0.02, c.lightened(0.08)], [h + V(0, 1.22, -0.2) * r, 0.6 * r, 0.7 * r, c], [h + V(0, 0.6, -0.1) * r, 1.12 * r, 1.12 * r, c], [h + V(0, -0.4, -0.1) * r, 1.2 * r, 1.1 * r, c], [h + V(0, -1.35, -0.12) * r, 1.15 * r, 1.05 * r, c.darkened(0.1)]], 0.62, TAU - 0.62, 10, 0.012)


func _imp() -> void:
	var skin := Color("d8623a")
	var belly := Color("f2ab66")
	var dark := Color("3a2430")
	for s: float in [-1.0, 1.0]:
		var z := 0.05 if s < 0 else -0.05
		k.limb = Vector2(s, 0.52)
		m.loft([[V(s * 0.09, 0.54, -0.02), 0.09, 0.095, skin], [V(s * 0.15, 0.36, 0.07 + z), 0.058, 0.06, skin], [V(s * 0.15, 0.2, -0.05 + z), 0.036, 0.038, dark], [V(s * 0.15, 0.07, 0.0 + z), 0.036, 0.04, dark]], 7)
		m.loft([[V(s * 0.15, 0.05, -0.03 + z), 0.036, 0.04, dark], [V(s * 0.155, 0.035, 0.09 + z), 0.045, 0.03, dark], [V(s * 0.16, 0.02, 0.15 + z), 0.0, 0.0, dark]], 6, false, Vector3.UP)
	k.limb = Vector2.ZERO
	m.loft([[V(0, 0.46, -0.02), 0.09, 0.08, skin], [V(0, 0.56, 0.0), 0.15, 0.14, [belly, skin]], [V(0, 0.7, 0.03), 0.155, 0.155, [belly, skin]], [V(0, 0.86, 0.03), 0.145, 0.12, [belly, skin]], [V(0, 0.95, 0.04), 0.12, 0.1, skin], [V(0, 1.02, 0.06), 0.06, 0.06, skin]], 10)
	rags(0.58, 0.152, 0.95, P.purple, 0.2, 7, 1.25)
	belt(0.58, 0.153, 0.94, 0.02, dark, P.bone)
	var g := V(-0.3, 0.74, 0.27)
	var wr := V(-0.29, 0.74, 0.2)
	arm(-1, V(-0.15, 0.9, 0.03), V(-0.29, 0.76, -0.02), wr, [0.05, 0.036, 0.04, 0.03], skin, skin, false)
	fist(-1, wr, g, 0.045, dark)
	# Zweizack mit Glut
	shaft(V(-0.3, 0.06, 0.27), V(-0.3, 1.36, 0.27), 0.017, dark)
	for s: float in [-1.0, 1.0]:
		m.tube([V(-0.3, 1.32, 0.27), V(-0.3 + s * 0.085, 1.4, 0.27), V(-0.3 + s * 0.09, 1.52, 0.27), V(-0.3 + s * 0.06, 1.68, 0.27)], [0.02, 0.022, 0.018, 0.0], P.steel2, 5)
	m.ball(V(-0.3, 1.42, 0.27), V(0.032, 0.045, 0.032), glow.call(Color("ff8a2a")), 6, 4)
	k.limb = Vector2.ZERO
	var wl := V(0.3, 0.86, 0.17)
	arm(1, V(0.15, 0.9, 0.03), V(0.31, 0.78, -0.02), wl, [0.05, 0.036, 0.04, 0.03], skin, skin, false)
	m.loft([[wl, 0.03, 0.03, dark], [wl + V(0.0, 0.05, 0.03), 0.05, 0.03, dark], [wl + V(0, 0.085, 0.045), 0.04, 0.02, dark]], 6)
	for i in 4:
		var a := wl + V((i - 1.5) * 0.026, 0.08, 0.042)
		m.tube([a, a + V((i - 1.5) * 0.018, 0.045, 0.03), a + V((i - 1.5) * 0.02, 0.095, 0.02)], [0.016, 0.014, 0.0], dark, 4)
	# Flamme ueber der offenen Hand
	for i in 3:
		m.loft([[wl + V((i - 1) * 0.035, 0.17, 0.06), 0.0, 0.0, glow.call(Color("ff7a24"))], [wl + V((i - 1) * 0.045, 0.22, 0.06), 0.035, 0.035, glow.call(Color("ff9a30"))], [wl + V((i - 1) * 0.06, 0.38 - 0.06 * absi(i - 1), 0.05), 0.0, 0.0, glow.call(Color("ffe07a"))]], 5)
	# Kopf mit Hoernern, breitem Grinsen, grossen Ohren
	var h := V(0, 1.18, 0.1)
	var r := 0.165
	head(h, r, skin, {jaw = 1.0, nose = 0.12, neck = false, eye = glow.call(Color("ffe25a")), angry = 0.5, brow = dark})
	m.disc(h + V(0, -0.6, 0.9) * r, V(0, -0.25, 1), 0.5 * r, 0.12 * r, Color("3a1418"), 6)
	for i in 6:
		var tx := (i - 2.5) * 0.15
		m.spike(h + V(tx, -0.51, 0.92 - absf(tx) * 0.2) * r, h + V(tx, -0.66, 0.94 - absf(tx) * 0.2) * r, 0.05 * r, Color("fff2d8"), 3)
	_ear(h, r, skin, 1.1, 0.4)
	for s: float in [-1.0, 1.0]:
		m.tube([h + V(s * 0.5, 0.7, 0.1) * r, h + V(s * 0.85, 1.3, 0.0) * r, h + V(s * 0.8, 1.9, 0.12) * r, h + V(s * 0.5, 2.3, 0.35) * r], [0.24 * r, 0.19 * r, 0.12 * r, 0.0], [dark, dark, dark.lightened(0.15), P.bone], 6)
		# Fledermausfluegel: drei Rippen, Haut dazwischen
		var root := V(s * 0.08, 0.94, -0.08)
		var wrist := V(s * 0.42, 1.32, -0.26)
		var tips := [V(s * 0.95, 1.36, -0.42), V(s * 0.9, 0.98, -0.42), V(s * 0.62, 0.72, -0.34), V(s * 0.1, 0.72, -0.12)]
		m.tube([root, wrist], [0.03, 0.022], dark, 5)
		var wing := Color("7a2c48")
		for i in 3:
			m.tube([wrist, tips[i]], [0.018, 0.004], dark, 4)
			var mid: Vector3 = (tips[i] + tips[i + 1]) / 2 + (wrist - (tips[i] + tips[i + 1]) / 2) * 0.22
			for side: float in [1.0, -1.0]:
				var nn := V(-s * 0.35, 0.1, 1) * side
				m._flat([wrist, tips[i], mid, tips[i + 1]], nn, wing.lightened(0.07 * i) if side > 0 else wing.darkened(0.25))
		for side: float in [1.0, -1.0]:
			m._flat([wrist, tips[3], root], V(-s * 0.35, 0.1, 1) * side, wing.lightened(0.2) if side > 0 else wing.darkened(0.25))
		m.horn(wrist, wrist + V(s * 0.02, 0.06, 0.02), wrist + V(s * 0.0, 0.12, 0.06), 0.02, P.bone, 4)
	m.tube([V(0, 0.54, -0.1), V(0.05, 0.4, -0.26), V(0.16, 0.36, -0.42), V(0.28, 0.5, -0.5), V(0.33, 0.66, -0.48)], [0.036, 0.028, 0.022, 0.018, 0.014], skin, 6)
	m.loft([[V(0.33, 0.64, -0.48), 0.0, 0.0, dark], [V(0.34, 0.7, -0.47), 0.05, 0.014, dark], [V(0.36, 0.82, -0.45), 0, 0, dark]], 4)


func _ogre() -> void:
	var hide := (P.ogre as Color).lerp(Color("a8887c"), 0.35)
	var soft := hide.lightened(0.16).lerp(Color("d0a890"), 0.25)
	var dark := hide.darkened(0.18)
	var body := [
		KMold.ell(V(0, 0.68, -0.02), V(0.33, 0.21, 0.27), 0.1, hide),
		KMold.ell(V(0, 0.9, 0.08), V(0.41, 0.31, 0.36), 0.11, soft),
		KMold.ell(V(0, 1.24, 0.0), V(0.42, 0.28, 0.28), 0.12, hide),
		KMold.ell(V(-0.17, 1.24, 0.19), V(0.2, 0.135, 0.12), 0.05, soft),
		KMold.ell(V(0.17, 1.24, 0.19), V(0.2, 0.135, 0.12), 0.05, soft),
		KMold.cap(V(0, 1.4, -0.03), V(0, 1.54, 0.12), 0.23, 0.15, 0.1, hide),
		# Kopf
		KMold.ell(V(0, 1.66, 0.2), V(0.15, 0.155, 0.165), 0.06, hide),
		KMold.ell(V(0, 1.565, 0.265), V(0.15, 0.085, 0.13), 0.045, soft),
		KMold.cap(V(-0.085, 1.705, 0.325), V(0.085, 1.705, 0.325), 0.034, 0.034, 0.035, dark),
		KMold.cap(V(0, 1.69, 0.355), V(0, 1.635, 0.395), 0.026, 0.046, 0.025, soft.lerp(Color("b06050"), 0.25)),
		KMold.ell(V(-0.036, 1.625, 0.385), V(0.027, 0.023, 0.028), 0.018, soft.lerp(Color("b06050"), 0.25)),
		KMold.ell(V(0.036, 1.625, 0.385), V(0.027, 0.023, 0.028), 0.018, soft.lerp(Color("b06050"), 0.25)),
		KMold.ell(V(-0.095, 1.625, 0.3), V(0.052, 0.042, 0.05), 0.04, soft),
		KMold.ell(V(0.095, 1.625, 0.3), V(0.052, 0.042, 0.05), 0.04, soft),
		KMold.cap(V(-0.075, 1.545, 0.365), V(0.075, 1.545, 0.365), 0.03, 0.03, 0.03, soft),
		KMold.cap(V(-0.075, 1.592, 0.36), V(0.075, 1.592, 0.36), 0.022, 0.022, 0.02, dark)]
	for s: float in [-1.0, 1.0]:
		var l := Vector2(s, 0.66)
		var z := 0.06 if s < 0 else -0.05
		body.append_array([
			KMold.cap(V(s * 0.19, 0.64, 0), V(s * 0.27, 0.37, 0.05 + z), 0.205, 0.15, 0.08, hide, l),
			KMold.cap(V(s * 0.27, 0.37, 0.05 + z), V(s * 0.28, 0.12, 0.0 + z), 0.145, 0.108, 0.06, hide, l),
			KMold.cap(V(s * 0.28, 0.08, -0.02 + z), V(s * 0.32, 0.065, 0.2 + z), 0.105, 0.085, 0.04, dark, l)])
		var a := Vector2(2, 1.36) if s < 0 else Vector2.ZERO
		var el := V(s * 0.67, 1.03, -0.01)
		var wr := V(-0.66, 0.79, 0.27) if s < 0 else V(0.66, 0.72, 0.16)
		body.append_array([
			KMold.ell(V(s * 0.45, 1.37, -0.02), V(0.19, 0.17, 0.18), 0.12, hide, a),
			KMold.cap(V(s * 0.5, 1.33, -0.02), el, 0.155, 0.122, 0.08, hide, a),
			KMold.ell(V(s * 0.585, 1.2, 0.04), V(0.12, 0.13, 0.11), 0.06, hide, a),
			KMold.cap(el, wr, 0.138, 0.088, 0.06, hide, a),
			KMold.cap(V(s * 0.13, 1.68, 0.17), V(s * 0.235, 1.72, 0.12), 0.034, 0.018, 0.03, hide)])
	# Augenhoehlen, Mundspalte, Hautfalten
	for s: float in [-1.0, 1.0]:
		body.append(KMold.cut(V(s * 0.062, 1.675, 0.385), V(s * 0.07, 1.675, 0.385), 0.032, 0.02))
		body.append(KMold.cut(V(s * 0.12, 1.095, 0.37), V(s * 0.33, 1.13, 0.235), 0.02, 0.05))
	body.append(KMold.cut(V(-0.095, 1.565, 0.385), V(0.095, 1.565, 0.385), 0.012, 0.014))
	body.append(KMold.cut(V(-0.24, 0.745, 0.40), V(0.24, 0.745, 0.40), 0.018, 0.06))
	body.append(KMold.cut(V(0, 0.93, 0.47), V(0, 0.93, 0.47), 0.028, 0.02))
	var tone := func(p: Vector3, n: Vector3, c: Color) -> Color:
		var mott := sin(p.x * 23.0 + p.y * 11.0) * sin(p.y * 19.0 - p.z * 17.0)
		c = c.darkened(clampf(mott * 0.07 + (0.12 if n.z < -0.2 else 0.0) - 0.0, 0.0, 0.25))
		return c.darkened(0.1 * clampf(-n.y, 0.0, 1.0))
	m.skin(body, AABB(V(-0.92, -0.05, -0.42), V(1.84, 1.66, 1.0)), 0.079 if m.detail >= 1.0 else 0.092, tone, func(p: Vector3) -> bool: return p.y < 1.485 or p.z < 0.02)
	m.skin(body, AABB(V(-0.3, 1.4, -0.06), V(0.6, 0.47, 0.56)), 0.033 if m.detail >= 1.0 else 0.042, tone, func(p: Vector3) -> bool: return p.y > 1.465 and p.z > 0.0)
	for s: float in [-1.0, 1.0]:
		var e := V(s * 0.064, 1.676, 0.352)
		m.ball(e, V(0.022, 0.016, 0.017), glow.call(Color("ffb43a")), 7, 4)
		m.disc(e + V(-s * 0.003, 0, 0.0185), V(s * 0.1, 0, 1), 0.007, 0.011, Color("1c1410"), 6)
		m.tube([V(s * 0.022, 1.688, 0.392), V(s * 0.066, 1.704, 0.385), V(s * 0.118, 1.722, 0.338)], [0.017, 0.021, 0.008], dark.darkened(0.12), 6)
		m.horn(V(s * 0.078, 1.55, 0.375), V(s * 0.096, 1.59, 0.415), V(s * 0.094, 1.65, 0.415), 0.026, P.bone, 6)
		# Zehen mit Naegeln
		k.limb = Vector2(s, 0.66)
		var z := 0.06 if s < 0 else -0.05
		for i in 4:
			var c := V(s * (0.265 + 0.05 * (i - 0.3)) , 0.045, 0.27 + z - 0.018 * i * i * 0.5)
			var rr := 0.044 - i * 0.005
			m.ball(c, V(rr, rr * 0.9, rr * 1.35), dark, 6, 3)
			m.disc(c + V(0, rr * 0.62, rr * 0.95), V(0, 0.8, 0.6), rr * 0.55, rr * 0.5, P.bone.darkened(0.1), 5)
	m.band(body, [V(-0.1, 1.562, 0.39), V(-0.05, 1.572, 0.41), V(0, 1.575, 0.41), V(0.05, 1.572, 0.41), V(0.1, 1.562, 0.39)], 0.02, 0.004, Color("4a2a30"))
	# Haende: rechte Faust um die Keule, linke halb offen
	k.limb = Vector2(2, 1.36)
	var axr := V(-0.42, 0.88, 0.05).normalized()
	var g := V(-0.665, 0.77, 0.375)
	_big_fist(-1, V(-0.66, 0.79, 0.27), g, 0.105, hide, axr)
	_club(g, axr)
	k.limb = Vector2.ZERO
	var w := V(0.66, 0.72, 0.16)
	m.loft([[w + V(0, 0.04, -0.03), 0.09, 0.095, hide], [w + V(0.0, -0.06, 0.03), 0.085, 0.12, hide], [w + V(-0.005, -0.14, 0.055), 0.07, 0.125, hide], [w + V(-0.01, -0.175, 0.06), 0.045, 0.1, dark]], 9)
	for i in 4:
		var b := w + V(-0.005, -0.15, 0.055 + (i - 1.5) * 0.062)
		m.tube([b + V(0, 0.03, 0), b + V(0.012, -0.075, 0.012), b + V(-0.02, -0.15, 0.02), b + V(-0.05, -0.175, 0.02)], [0.036, 0.036, 0.031, 0.012], [hide, hide, dark, dark], 6)
		m.disc(b + V(0.004, -0.15, 0.022), V(0.9, -0.35, 0), 0.016, 0.022, P.bone.darkened(0.1), 5)
	m.tube([w + V(-0.02, -0.03, 0.1), w + V(-0.04, -0.09, 0.165), w + V(-0.05, -0.16, 0.175)], [0.042, 0.036, 0.014], hide, 6)
	# Guertel und Lendenschurz folgen dem Bauch
	var ring := []
	for i in 20:
		var a := i * TAU / 20
		ring.append(V(sin(a) * 0.45, 0.685 - 0.055 * cos(a), cos(a) * 0.45))
	m.band(body, ring, 0.085, 0.022, P.leather, true, Vector3.UP)
	var hang := []
	for i in 20:
		var p := KMold.snap(body, ring[i], 0.012)
		hang.append(p)
	for i in 20:
		var a: Vector3 = hang[i]
		var b: Vector3 = hang[(i + 1) % 20]
		var out := func(p: Vector3, y: float, x: float) -> Vector3:
			var q := V(p.x * x, y, p.z * x)
			for j in 8:
				var d := KMold.field(body, q)
				if d < 0.045:
					q += V(p.x, 0, p.z).normalized() * (0.05 - d)
			return q
		var front := absi((i + 10) % 20 - 10)
		var l0 := 0.33 + 0.07 * (i % 2) if front < 3 else 0.22 + 0.08 * (i % 2)
		var l1 := 0.33 + 0.07 * ((i + 1) % 2) if absi((i + 11) % 20 - 10) < 3 else 0.22 + 0.08 * ((i + 1) % 2)
		var a1: Vector3 = out.call(a, a.y - 0.13, 1.02)
		var b1: Vector3 = out.call(b, b.y - 0.13, 1.02)
		var a2: Vector3 = out.call(a, a.y - l0, 1.03)
		var b2: Vector3 = out.call(b, b.y - l1, 1.03)
		var na := V(a.x, 0.1, a.z).normalized()
		var nb := V(b.x, 0.1, b.z).normalized()
		var c: Color = P.purple.darkened(0.12) if front < 3 or absi((i + 11) % 20 - 10) < 3 else P.leather.darkened(0.1 + 0.08 * (i % 2))
		var u := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
		for q: Array in [[a, b, b1, a1], [a1, b1, b2, a2]]:
			for side: float in [1.0, -1.0]:
				var cc: Color = c if side > 0 else c.darkened(0.5)
				m.tri([q[0], q[1], q[2]], [na * side, nb * side, nb * side], [cc, cc, cc], u)
				m.tri([q[0], q[2], q[3]], [na * side, nb * side, na * side], [cc, cc, cc], u)
	var bk := KMold.snap(body, V(0, 0.64, 0.5), 0.035)
	m.ball(bk, V(0.075, 0.065, 0.03), P.bone, 8, 4)
	for s: float in [-1.0, 1.0]:
		m.disc(bk + V(s * 0.026, 0.008, 0.029), V(s * 0.2, 0, 1), 0.015, 0.017, P.dark, 5)
	# Brustriemen
	var strap := []
	for i in 11:
		var t := i / 10.0
		strap.append(V(lerpf(0.36, -0.36, t), lerpf(1.42, 0.78, t), 0.2 + 0.32 * sin(t * PI)))
	m.band(body, strap, 0.075, 0.02, P.leather.darkened(0.12))
	# Narben
	for q: Array in [[V(0.1, 1.05, 0.5), V(0.17, 0.95, 0.5), V(0.21, 0.83, 0.46)], [V(0.17, 1.03, 0.48), V(0.23, 0.95, 0.46), V(0.26, 0.86, 0.42)], [V(0.03, 1.77, 0.34), V(0.075, 1.72, 0.4), V(0.1, 1.655, 0.38)]]:
		m.band(body, q, 0.02 if q[0].y < 1.5 else 0.012, 0.006, soft.lightened(0.3).lerp(Color("d08070"), 0.3))
	# Schulterplatten mit Hornspitzen
	for s: float in [-1.0, 1.0]:
		var c := V(s * 0.475, 1.42, -0.02)
		var b := Basis(Vector3.BACK, -s * 0.45)
		var arm_l := Vector2(2, 1.36) if s < 0 else Vector2.ZERO
		k.limb = arm_l
		m.dome(c, V(0.215, 0.165, 0.215), P.dark.lightened(0.08), 10, 3, b, -0.1)
		var keep := k.xf
		k.xf = k.xf * Transform3D(b, c)
		m.loft([[V(0, -0.045, 0), 0.215, 0.215, P.dark], [V(0, -0.035, 0), 0.232, 0.232, P.steel2.darkened(0.25)], [V(0, 0.01, 0), 0.228, 0.228, P.steel2.darkened(0.15)]], 10, true, Vector3.BACK, 0, TAU, 0, false)
		m.horn(V(0, 0.14, 0), V(s * 0.06, 0.28, 0), V(s * 0.03, 0.42, 0), 0.055, P.bone, 6)
		m.horn(V(s * 0.13, 0.1, 0.03), V(s * 0.24, 0.17, 0.04), V(s * 0.3, 0.28, 0.05), 0.045, P.bone, 6)
		k.xf = keep
	k.limb = Vector2.ZERO
	# Struppiger Haarkranz und Zopf
	for i in 9:
		var a := lerpf(-1.9, 1.9, i / 8.0)
		var c := V(-sin(a) * 0.12, 1.755 - 0.05 * absf(sin(a)), 0.14 - cos(a) * 0.09)
		lock(c, V(-sin(a) * 0.8, 0.35, -cos(a)).normalized(), 0.13 + 0.03 * (i % 2), 0.045, Color("2a2230") if i % 2 else Color("45374c"))


func _big_fist(s: float, wr: Vector3, at: Vector3, r: float, col: Color, ax: Vector3) -> void:
	var d := (at - wr)
	d = (d - ax * d.dot(ax)).normalized()
	var out := d.cross(ax).normalized()
	m.loft([[wr - d * 0.05, r * 0.85, r * 0.95, col], [wr.lerp(at, 0.45), r * 0.82, r * 1.22, col], [at + d * r * 0.2, r * 0.78, r * 1.25, col], [at + d * r * 0.62, r * 0.4, r * 1.0, col.darkened(0.1)]], 9, false, ax)
	for i in 4:
		var a := at + ax * (i - 1.5) * r * 0.62 + d * r * 0.5 - out * s * r * 0.45
		m.tube([a - d * r * 0.3 - out * s * r * 0.15, a + d * r * 0.42, a + d * r * 0.45 + out * s * r * 0.75, a - d * r * 0.1 + out * s * r * 1.15], [r * 0.3, r * 0.34, r * 0.33, r * 0.2], [col, col.lightened(0.05), col, col.darkened(0.12)], 6)
	m.tube([wr.lerp(at, 0.5) + ax * r * 0.8, at + ax * r * 1.35 + d * r * 0.25, at + ax * r * 1.2 + d * r * 0.85 + out * s * r * 0.2], [r * 0.36, r * 0.38, r * 0.2], col, 6)


func _club(g: Vector3, ax: Vector3) -> void:
	var w: Color = P.wood
	var rings := []
	for q: Array in [[-0.3, 0.055], [-0.26, 0.065], [0.0, 0.055], [0.3, 0.072], [0.55, 0.115], [0.78, 0.155], [0.98, 0.165], [1.1, 0.13], [1.14, 0.05]]:
		rings.append([g + ax * q[0] + V(0.018 * sin(q[0] * 7.0), 0, 0.02 * cos(q[0] * 6.0)), q[1], q[1] * 0.94, w.lightened(0.05) if q[0] < 0.5 else w.darkened(0.05), 0.0, 0.05 if q[0] > 0.4 else 0.02])
	m.loft(rings, 10)
	for y: float in [0.5, 0.88]:
		var r := 0.125 if y < 0.6 else 0.178
		m.tube([g + ax * (y - 0.035), g + ax * (y + 0.035)], [r, r * 1.04], P.steel2.darkened(0.25), 10)
	var x := ax.cross(Vector3.BACK).normalized()
	var z := x.cross(ax).normalized()
	for i in 8:
		var a := i * 2.4
		var d := x * cos(a) + z * sin(a)
		var c := g + ax * (0.66 + 0.055 * i) + d * 0.13
		m.spike(c, c + d * 0.17 + ax * 0.03, 0.036, P.bone, 5)
	m.tube([g - ax * 0.05, g + ax * 0.2], [0.066, 0.07], P.leather, 7)
