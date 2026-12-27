class_name KTroops
extends RefCounted
## Spielfiguren im Stil K fuer den Handybildschirm: je Truppe eine Leitfarbe und ein uebergrosses Merkmal.
## Direkt mit wenigen Dreiecken geformt, keine Nachreduktion. Blick +z, rechte Hand bei -x, Fuesse y = 0.

const SIZE := {toad_a = 1.0, toad_b = 1.0, toad_c = 1.0, slinger = 1.0, guard = 1.0, spear = 1.0, hunter = 1.02, dwarf = 0.92, archer = 1.09, hare = 0.98, wolf = 1.06, cat = 1.0, rider = 1.0, captain = 1.5, hero = 1.2, hero_blaze = 1.2, healer = 1.04, engineer = 1.0, frost = 1.04, wolf_beast = 1.4,
	goblin = 1.0, darkelf = 1.08, orc = 1.2, undead = 1.0, imp = 0.92, ogre = 2.15, ysmeth = 1.3, sileth = 1.09, odrun = 1.06, merrowin = 1.34,
	urshka = 1.34, rauna = 1.12, rauna_beast = 1.5, qarrith = 1.3, vharoth = 1.5, vharoth_frei = 1.4, pikk = 1.0, hero_buch = 1.2, hero_sitzt = 1.2, glefe = 1.5}
## Leitfarben, auch fuer die Knoepfe
const LEAD := {guard = "2456e0", spear = "2fa8e6", hunter = "8f9a2a", dwarf = "f07a1a", archer = "17a548", hare = "f7c81c", wolf = "8f9bb0", cat = "0b8f98", rider = "4f8df5", captain = "d9a21c", hero = "d8343c", hero_blaze = "d8343c", healer = "f0709c", engineer = "8a5a30", frost = "62cdf5", wolf_beast = "5b6680",
	goblin = "8fcf1c", slinger = "f5b81e", darkelf = "6a22b8", orc = "b83a20", undead = "2fd8c8", imp = "ff6a14", ogre = "b88a98", ysmeth = "3a4fc0", odrun = "ff8a2a", merrowin = "18b8a8",
	urshka = "e8e0d0", rauna = "8fa6c8", rauna_beast = "8fa6c8", qarrith = "e0327c", vharoth = "8a6cff"}

## Diese Truppen gibt es zweimal: schlicht fuer Sparsam und Mittel, dazu "_fein" fuer Hoch und Ultra
const FINE := ["slinger", "guard", "orc", "spear", "hunter", "dwarf", "archer", "captain", "rider", "healer", "engineer", "frost", "hare", "wolf", "wolf_beast", "cat", "goblin", "darkelf", "undead", "imp", "ogre"]

const WHITE := Color("fbf7ea")
const GOLD := Color("f2b62c")
const STEEL := Color("d3dbe6")
const WOOD := Color("9a6632")
const LEATHER := Color("6e4322")
const SKIN := Color("e6a678")
# Dunkles Band
const IRON := Color("4a4660")
const EDGE := Color("a9a4c4")
const PURPLE := Color("7a28b0")
const NIGHT := Color("2c2440")
const BONE := Color("f3ead0")

var k: StyleKit
var m: KMold
## Gelenkhoehen von Bein und Waffenarm
var hip := 0.8
var sho := 1.4
## Feine Fassung: rundere Ringe und kleine Zutaten
var fine := false
## Ab welcher Ecke welches Kennzeichen gilt, siehe mixed.gdshaderinc
var _marks := []
## Miene fuer die Gespraechsbilder: "" ruhig, froh, zorn, trauer, staunt, denkt
var mien := ""
var _parts := []
var _part := REST
## Teile der Hauptfiguren fuer die eigenen Bewegungen (UV2.x, siehe stance.gdshaderinc)
const REST := 0
const HEAD := 1
const LEFT := 2
const CAPE := 3
const STILL := 4

# Faerbung je Mann
const PLAIN := 0
const FLESH := 1
const HAIR := 2
const CLOTH := 3
const METAL := 4
const HIDE := 5
const FUR := 6
const SOFT := 7


func _init(kit: StyleKit) -> void:
	k = kit
	m = KMold.new(kit)


## Fertiges Netz in Spielgroesse, Fuesse auf y = 0
static func bake(kind: String, detail: bool, look := "") -> ArrayMesh:
	var kit := StyleKit.new()
	var maker := KTroops.new(kit)
	maker.fine = detail
	maker.mien = look
	maker.build(kind)
	var s: float = SIZE[kind]
	var low := INF
	for p in kit.v:
		low = minf(low, p.y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var now := 0
	var next := 0
	for i in kit.v.size():
		st.set_normal(kit.n[i])
		st.set_color(kit.c[i])
		st.set_uv(Vector2(kit.uv[i].x, (kit.uv[i].y - low) * s if kit.uv[i].x != 0.0 else 0.0))
		if not maker._parts.is_empty():
			while next < maker._parts.size() and maker._parts[next][0] <= i:
				now = maker._parts[next][1]
				next += 1
			st.set_uv2(Vector2(now, (maker.sho - low) * s))
		st.add_vertex((kit.v[i] - Vector3(0, low, 0)) * s)
	st.index()
	return st.commit()


## Ab hier gehoert alles zu diesem Teil der Figur
func part(n: int) -> void:
	_part = n
	_parts.append([k.v.size(), n])


func build(kind: String) -> void:
	call("_" + kind)
	var now := 0
	var next := 0
	for i in k.uv.size():
		while next < _marks.size() and _marks[next][0] <= i:
			now = _marks[next][1]
			next += 1
		var x := k.uv[i].x
		k.uv[i].y = 0.0 if x == 0.0 else (sho if x >= 2.0 else hip)
		# Leichter Verlauf: unten dunkler, oben heller, Unterseiten satt
		var f := lerpf(0.74, 1.04, smoothstep(0.0, 1.25, k.v[i].y)) * (1.0 + 0.1 * minf(k.n[i].y, 0.0))
		var c := k.c[i]
		if c.a > 0.9:
			k.c[i] = Color(minf(c.r * f, 1), minf(c.g * f, 1), minf(c.b * f, 1))
		else:
			k.c[i] = Color(c.r, c.g, c.b)
		k.c[i].a = 1.0 - now / 255.0


## Ab hier gilt: Faerbung je Mann und welche Maenner das Teil tragen. mark() = fuer alle gleich.
## lot 0..2 = drei unabhaengige Lose. pick 0..3 = nur dieses Viertel, 4 = eine Haelfte, 5 = die andere.
func mark(tone := PLAIN, lot := -1, pick := 0) -> void:
	_marks.append([k.v.size(), tone + 8 * (0 if lot < 0 else 1 + lot * 6 + pick)])


## Seitenzahl: schlicht oder fein
func seg(few: int, many: int) -> int:
	return many if fine else few


func V(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


## Leuchtend: ohne Verlauf
func glow(c: Color) -> Color:
	return Color(c, 0.5)


func arm_on() -> void:
	k.limb = Vector2(2, sho)


func off() -> void:
	k.limb = Vector2.ZERO


# ---------- Bausteine ----------

## Aufrechter Koerper. Ring: [y, breit, tief, Farbe, z, Welle]
func up(list: Array, sides := 8, caps := false) -> void:
	# Hals schliessen, sonst sieht man von oben durch den Kragen
	var last: Array = list[-1]
	if last[1] > 0.03 and last[1] < 0.17:
		list.append([last[0] + 0.02, 0.0, 0.0, last[3], last[4] if last.size() > 4 else 0.0])
	for i in range(1, list.size()):
		if absf(list[i][0] - list[i - 1][0]) < 0.0025 and list[i][1] == list[i - 1][1]:
			list[i][0] = list[i - 1][0]
	m.loft(list.map(func(r: Array) -> Array: return [V(0, r[0], r[4] if r.size() > 4 else 0.0), r[1], r[2], r[3], 0.0, r[5] if r.size() > 5 else 0.0]), sides, true, Vector3.BACK, 0, TAU, 0, caps)


func leg(s: float, x: float, r: float, trouser: Color, boot: Color, z := 0.0, foot := 0.2, swing := 0.75) -> void:
	k.limb = Vector2(s * swing, hip)
	m.loft([[V(s * x * 0.85, hip + 0.04, 0), r, r, trouser], [V(s * x, hip * 0.52, 0.03 + z), r * 0.8, r * 0.85, trouser], [V(s * x, hip * 0.46, 0.03 + z), r * 0.88, r * 0.92, boot], [V(s * x * 1.05, 0.09, z), r * 0.6, r * 0.66, boot]], 5, false, Vector3.BACK, 0, TAU, 0, false)
	m.loft([[V(s * x * 1.05, 0.07, z - r * 0.8), r * 0.6, 0.07, boot], [V(s * x * 1.15, 0.05, z + foot), r * 0.62, 0.045, boot]], 4, false, Vector3.UP, PI / 4, TAU + PI / 4)
	off()


func arm(s: float, sh: Vector3, el: Vector3, hand: Vector3, r: float, sleeve: Color, fore: Color, palm: Color, swing := false) -> void:
	if swing:
		arm_on()
	m.loft([[sh + V(-s * r * 0.3, r * 0.6, 0), r * 0.6, r * 0.6, sleeve], [sh, r, r, sleeve], [el, r * 0.8, r * 0.8, sleeve], [el.lerp(hand, 0.12), r * 0.86, r * 0.86, fore], [hand, r * 0.6, r * 0.6, fore]], 5, false, Vector3.BACK, 0, TAU, 0, false)
	m.ball(hand, Vector3.ONE * r * 0.92, palm, 4, 3)


func hood(h: Vector3, r: float, col: Color, low: Array, open: float) -> void:
	var rim := [h + V(0, 0.45, -0.05) * r, 1.12 * r, 1.14 * r, col]
	m.loft([rim, [h + V(0, 0.95, -0.05) * r, 0.78 * r, 0.82 * r, col], [h + V(0, 1.22, -0.05) * r, 0, 0, col]], 8, true, Vector3.BACK, 0, TAU, 0, false)
	m.panel([rim] + low, open, TAU - open, 6, 0.0)


func eyes(at: Vector3, dx: float, w: float, h: float, col: Color, tilt := 0.0, side := 0.35) -> void:
	for s: float in [-1.0, 1.0]:
		m.disc(at + V(s * dx, 0, 0), V(s * side, 0.12, 1), w, h, col, 4, PI / 4 - s * tilt)


func head(at: Vector3, r: float, skin: Color, eye := Color("2a2026"), jaw := 1.0, bald := false) -> void:
	var rings := [[at + V(0, -1.0, 0.18) * r, 0.42 * r * jaw, 0.45 * r, skin.darkened(0.1)], [at + V(0, -0.45, 0.1) * r, 0.82 * r * jaw, 0.85 * r, skin, 0.05 * r], [at + V(0, 0.1, 0.04) * r, 0.96 * r, 0.96 * r, skin, 0.16 * r], [at + V(0, 0.65, 0) * r, 0.8 * r, 0.82 * r, skin], [at + V(0, 1.0, 0) * r, 0, 0, skin]]
	m.loft(rings if bald else rings.slice(0, 4), 8, true, Vector3.BACK, 0, TAU, 0, false)
	eyes(at + V(0, 0.14, 0.95) * r, 0.36 * r, 0.17 * r, 0.17 * r, eye)


func pads(x: float, y: float, r: Vector3, col: Color, rim: Color, tilt := 0.35, z := 0.0) -> void:
	for s: float in [-1.0, 1.0]:
		var b := Basis(Vector3.BACK, -s * tilt)
		m.loft([[V(s * x, y, z) + b * V(0, -r.y * 0.45, 0), r.x * 1.06, r.z * 1.06, rim], [V(s * x, y, z) + b * V(0, -r.y * 0.1, 0), r.x * 1.04, r.z * 1.04, rim], [V(s * x, y, z) + b * V(0, 0, 0), r.x * 0.98, r.z * 0.98, col], [V(s * x, y, z) + b * V(0, r.y * 0.65, 0), r.x * 0.66, r.z * 0.66, col], [V(s * x, y, z) + b * V(0, r.y, 0), 0, 0, col]], 6, false, Vector3.BACK, 0, TAU, 0, false)


## Umhang von Schulter bis Saum mit farbigem Rand, von beiden Seiten sichtbar
func cape(y0: float, y1: float, r0: float, r1: float, deep: float, col: Color, trim: Color, open := 0.6, segs := 7, z := 0.0, wave := 0.07) -> void:
	var yt := lerpf(y1, y0, 0.12)
	m.panel([[V(0, y0, z), r0 * 0.55, r0 * deep * 0.6, col], [V(0, y0 - 0.07, z), r0, r0 * deep, col], [V(0, yt, z - 0.02), r1 * 0.96, r1 * deep, col, 0, wave], [V(0, yt, z - 0.02), r1 * 0.96, r1 * deep, trim, 0, wave], [V(0, y1, z - 0.02), r1, r1 * deep * 1.05, trim, 0, wave]], PI * open, TAU - PI * open, segs, 0.02)


func pole(a: Vector3, b: Vector3, r: float, col: Color) -> void:
	m.tube([a, b], [r, r], col, 4, false)


func both(p: Array, n: Vector3, a: Color, b: Color) -> void:
	m._flat(p, n, a)
	m._flat(p, -n, b)


## Speerspitze als breites Blatt
func leaf(at: Vector3, d: Vector3, length: float, w: float, col: Color, fwd := Vector3.BACK) -> void:
	m.loft([[at, w * 0.25, 0.02, col.darkened(0.12)], [at + d * length * 0.35, w, 0.03, col], [at + d * length, 0, 0, col]], 4, false, fwd, 0, TAU, 0, false)


## Klinge: Rechteck mit Spitze, breite Seite entlang side
func sword(g: Vector3, d: Vector3, side: Vector3, length: float, w: float, col: Color, hilt: Color, grip: Color, cross := 0.14) -> void:
	m.tube([g - d * 0.13, g + d * 0.1], [0.03, 0.03], grip, 4)
	k.beam(g + d * 0.12 - side * cross, g + d * 0.12 + side * cross, 0.05, 0.05, hilt)
	m.loft([[g + d * 0.13, 0.025, w, col.darkened(0.1)], [g + d * (0.13 + length * 0.8), 0.02, w * 0.85, col], [g + d * (0.13 + length), 0, 0, col]], 4, false, side, 0, TAU, 0, false)


## Axtblatt in der Ebene von out (Schneide) und ax (Stiel)
func axe_head(at: Vector3, ax: Vector3, out: Vector3, w: float, h: float, col: Color, edge: Color, thick := 0.05) -> void:
	out = (out - ax * out.dot(ax)).normalized()
	var t := Transform3D(Basis(out, ax, out.cross(ax)), at)
	k.extrude([Vector2(0, -h * 0.18), Vector2(w * 0.72, -h * 0.42), Vector2(w * 0.8, 0), Vector2(w * 0.72, h * 0.42), Vector2(0, h * 0.18)], thick, col, t)
	k.extrude([Vector2(w * 0.7, -h * 0.42), Vector2(w * 0.86, -h * 0.5), Vector2(w, -h * 0.2), Vector2(w, h * 0.2), Vector2(w * 0.86, h * 0.5), Vector2(w * 0.7, h * 0.42)], thick * 0.7, edge, t)


func bow(g: Vector3, axis: Vector3, out: Vector3, h: float, col: Color, tip: Color, string: Color, r := 0.036) -> void:
	var pts := []
	var rad := []
	var cs := []
	for i in 7:
		var a := (i - 3) / 3.0
		pts.append(g + axis * a * h + out * (0.04 - 0.38 * a * a + (0.1 if absf(a) > 0.9 else 0.0)))
		rad.append(lerpf(r, r * 0.45, absf(a)))
		cs.append(tip if absf(a) > 0.6 else (LEATHER if i == 3 else col))
	m.tube(pts, rad, cs, 4, false)
	m.tube([pts[0], pts[6]], [0.009, 0.009], string, 3, false)


func lock(a: Vector3, b: Vector3, w: float, col: Color, tip: Color) -> void:
	m.loft([[a, w, w * 0.6, col], [b, 0, 0, tip]], 4, false, Vector3.BACK if absf((b - a).normalized().z) < 0.8 else Vector3.UP, 0, TAU, 0, false)


# ---------- Feine Bausteine ----------

## Bein mit Oberschenkel, Knie, Wade und Schuh. Mit Schiene aus Metall oder Fell.
func limb_leg(s: float, x: float, r: float, trouser: Color, shin: Color, shoe: Color, z := 0.0, foot := 0.2, swing := 0.75, knee := true) -> void:
	k.limb = Vector2(s * swing, hip)
	var kn := V(s * x, hip * 0.55, 0.035 + z)
	var sides := seg(5, 6)
	m.loft([[V(s * x * 0.85, hip + 0.04, 0), r * 1.05, r * 1.1, trouser], [kn, r * 0.84, r * 0.88, trouser]], sides, false, Vector3.BACK, 0, TAU, 0, false)
	m.loft([[kn + V(0, 0.04, 0.005), r * 0.9, r, shin], [V(s * x * 1.02, hip * 0.36, z - 0.015), r * 0.86, r * 0.92, shin], [V(s * x * 1.05, 0.1, z - 0.01), r * 0.56, r * 0.6, shin.darkened(0.1)]], sides, false, Vector3.BACK, 0, TAU, 0, false)
	if fine and knee:
		m.dome(kn + V(0, 0.01, r * 0.75), V(r * 0.55, r * 0.35, r * 0.6), shin.lightened(0.12), 5, 1, Basis(Vector3.RIGHT, PI / 2))
	# Schuh: Ferse, Spann, Spitze
	m.loft([[V(s * x * 1.05, 0.06, z - r * 0.85), r * 0.5, 0.055, shoe], [V(s * x * 1.07, 0.085, z + 0.02), r * 0.66, 0.085, shoe], [V(s * x * 1.15, 0.045, z + foot * 0.7), r * 0.72, 0.05, shoe], [V(s * x * 1.18, 0.03, z + foot * 1.05), r * 0.36, 0.028, shoe.lightened(0.08)]] if fine else [[V(s * x * 1.05, 0.07, z - r * 0.8), r * 0.62, 0.07, shoe], [V(s * x * 1.15, 0.045, z + foot), r * 0.62, 0.045, shoe]], 4, false, Vector3.UP, PI / 4, TAU + PI / 4)
	off()


## Arm mit Schulter, Oberarm, Ellbogen, Unterarm und Faust. axis = Richtung des Griffs in der Hand.
func limb_arm(s: float, sh: Vector3, el: Vector3, hand: Vector3, r: float, sleeve: Color, fore: Color, palm: Color, axis: Vector3, fist := 1.0, cuff := true) -> void:
	var sides := seg(5, 6)
	m.loft([[sh + V(-s * r * 0.3, r * 0.7, 0), r * 0.6, r * 0.6, sleeve], [sh, r * 1.08, r * 1.08, sleeve], [sh.lerp(el, 0.5), r * 0.98, r, sleeve], [el, r * 0.72, r * 0.74, sleeve]], sides, false, Vector3.BACK, 0, TAU, 0, false)
	m.loft([[el.lerp(hand, -0.06), r * 0.76, r * 0.78, fore], [el.lerp(hand, 0.3), r * 0.92, r * 0.92, fore], [el.lerp(hand, 0.88), r * 0.58, r * 0.58, fore]], sides, false, Vector3.UP, 0, TAU, 0, false)
	if fine and cuff: # Stulpe am Handgelenk
		m.loft([[el.lerp(hand, 0.72), r * 0.74, r * 0.74, palm.darkened(0.15)], [el.lerp(hand, 0.86), r * 0.66, r * 0.66, palm.darkened(0.15)]], sides, false, Vector3.UP, 0, TAU, 0, false)
	var a := axis.normalized()
	var way := (hand - el).normalized()
	way = (way - a * way.dot(a)).normalized()
	var f := r * fist
	m.loft([[hand - a * f * 0.95, f * 0.5, f * 0.62, palm], [hand - a * f * 0.5, f * 0.82, f * 0.98, palm], [hand + a * f * 0.5, f * 0.82, f * 0.98, palm], [hand + a * f * 0.95, f * 0.5, f * 0.62, palm]] if fine else [[hand - a * f * 0.85, f * 0.74, f * 0.88, palm], [hand + a * f * 0.85, f * 0.74, f * 0.88, palm]], 4, false, way)
	if fine: # Daumen liegt ueber den Fingern
		var side := a.cross(way) * -s
		lock(hand + side * f * 0.75 + a * f * 0.35, hand + side * f * 0.55 + way * f * 1.15 + a * f * 0.05, f * 0.36, palm.lightened(0.06), palm)


## Kopf mit Kinn, Wangen, Nase, Brauen und Augen in dunklen Hoehlen
func skull(at: Vector3, r: float, skin: Color, eye := Color("20182a"), jaw := 1.0) -> void:
	var shade := skin.darkened(0.28)
	m.bumps = [[at + V(0, -0.16, 1.0) * r, 0.2 * r, V(0, -0.04, 0.3) * r], [at + V(0, 0.42, 0.9) * r, 0.34 * r, V(0, 0, 0.12) * r], [at + V(0, -0.85, 0.85) * r, 0.34 * r, V(0, 0, 0.16) * r]]
	for s: float in [-1.0, 1.0]:
		m.bumps.append([at + V(s * 0.4, 0.14, 0.9) * r, 0.24 * r, V(0, 0, -0.12) * r, shade])
	var rings := [[at + V(0, -1.05, 0.3) * r, 0.34 * r * jaw, 0.42 * r, skin.darkened(0.15)], [at + V(0, -0.75, 0.18) * r, 0.66 * r * jaw, 0.7 * r, skin], [at + V(0, -0.35, 0.08) * r, 0.84 * r * jaw, 0.86 * r, skin], [at + V(0, -0.1, 0.04) * r, 0.92 * r, 0.92 * r, skin], [at + V(0, 0.15, 0.03) * r, 0.93 * r, 0.93 * r, skin], [at + V(0, 0.45, 0.02) * r, 0.9 * r, 0.9 * r, skin]]
	if not fine:
		rings.remove_at(3)
	# Der Hinterkopf steckt immer unter Helm, Haube oder Haar
	var from := k.v.size()
	m.loft(rings, seg(6, 8), true, Vector3.BACK, -1.9, 1.9, 0, false)
	m.bumps = []
	if mien != "": # Gespraechsbild: Augen und Mund etwas groesser, der Helm verdeckt genug
		var face := {"at": at, "r": r, "from": from, "to": k.v.size()}
		h_eyes(face, eye, Color("3a2418"), Color("a8743c"), 0.0, {"dx": 0.37, "y": 0.05, "w": 0.23, "h": 0.19, "by": 1.75, "bw": 1.2, "bl": 0.08})
		h_maw(face, -0.62, 0.36, Color("7a3428"), 0.1)
	elif fine:
		eyes(at + V(0, 0.06, 0.97) * r, 0.37 * r, 0.19 * r, 0.13 * r, Color("f6eee0"), 0.0, 0.45)
		eyes(at + V(0, 0.07, 0.99) * r, 0.34 * r, 0.09 * r, 0.12 * r, eye, 0.0, 0.45)
		m._flat([at + V(-0.26, -0.56, 1.0) * r, at + V(0.26, -0.56, 1.0) * r, at + V(0.18, -0.64, 0.98) * r, at + V(-0.18, -0.64, 0.98) * r], Vector3.BACK, skin.darkened(0.4))
	else:
		eyes(at + V(0, 0.06, 0.95) * r, 0.36 * r, 0.15 * r, 0.14 * r, eye, 0.0, 0.45)


## Kurzer Vollbart um Kinn und Wangen, long = wie weit er unter das Kinn reicht
func beard(at: Vector3, r: float, col: Color, long := 0.2) -> void:
	m.loft([[at + V(0, -1.0 * r - long, 0.75 * r), 0.0, 0.0, col.darkened(0.2)], [at + V(0, -0.95 * r - long * 0.35, 0.42 * r), 0.55 * r, 0.62 * r, col], [at + V(0, -0.66, 0.2) * r, 0.86 * r, 0.95 * r, col], [at + V(0, -0.38, 0.1) * r, 0.9 * r, 0.93 * r, col.darkened(0.12)]], seg(5, 6), true, Vector3.BACK, -1.5, 1.5, 0.0, false)
	m._flat([at + V(-0.2, -0.6, 1.14) * r, at + V(0.2, -0.6, 1.14) * r, at + V(0.13, -0.7, 1.16) * r, at + V(-0.13, -0.7, 1.16) * r], Vector3.BACK, Color("6a3028"))


func moustache(at: Vector3, r: float, col: Color) -> void:
	for s: float in [-1.0, 1.0]:
		lock(at + V(s * 0.04, -0.4, 1.08) * r, at + V(s * 0.62, -0.72, 0.82) * r, 0.14 * r, col, col.darkened(0.1))


## Schulterpanzer mit Rand. Zweite Farbe = darunter liegt noch eine Platte oder Tuch
func plated(s: float, at: Vector3, r: Vector3, cols: Array, rim: Color, tilt := 0.4) -> void:
	var b := Basis(Vector3.BACK, -s * tilt)
	var sides := seg(6, 8)
	var low := at + b * V(s * r.x * 0.12, -r.y * 0.55, 0)
	if cols.size() > 1:
		m.loft([[low + b * V(0, -r.y * 0.45, 0), r.x * 0.9, r.z * 0.92, cols[1]], [low, r.x * 0.9, r.z * 0.92, cols[1]]], sides, false, Vector3.BACK, 0, TAU, 0, false)
	var list := [[at + b * V(0, -r.y * 0.42, 0), r.x * 1.1, r.z * 1.08, rim], [at + b * V(0, -r.y * 0.16, 0), r.x * 1.08, r.z * 1.06, rim], [at + b * V(0, -r.y * 0.16, 0), r.x * 1.08, r.z * 1.06, cols[0]], [at + b * V(0, r.y * 0.45, 0), r.x * 0.82, r.z * 0.82, cols[0]], [at + b * V(0, r.y * 0.95, 0), 0, 0, cols[0]]]
	m.loft(list, sides, false, Vector3.BACK, 0, TAU, 0, false)


## Speerblatt mit Tuelle, Grat und Querknebel, zeigt nach oben
func blade_leaf(at: Vector3, length: float, w: float, col: Color, socket: Color) -> void:
	m.tube([at - V(0, 0.1, 0), at + V(0, 0.08, 0)], [0.036, 0.028], socket, 4, false)
	m.loft([[at + V(0, 0.05, 0), w * 0.25, 0.02, col.darkened(0.2)], [at + V(0, length * 0.36, 0), w, 0.032, col], [at + V(0, length * 0.7, 0), w * 0.62, 0.024, col.lightened(0.1)], [at + V(0, length, 0), 0, 0, WHITE]], 4, false, Vector3.BACK, 0, TAU, 0, false)
	if fine:
		k.beam(at + V(-0.085, 0.0, 0), at + V(0.085, 0.0, 0), 0.03, 0.03, socket)


## Kamm aus Haar laengs ueber den Kopf: Fusspunkte, Hoehe je Punkt, halbe Dicke
func crest(foot: Array, tall: Array, thick: float, col: Color, tip: Color) -> void:
	var ps := foot.map(func(p: Vector3) -> Vector3: return p)
	var c := foot.size()
	var mid: Vector3 = (foot[0] + foot[-1]) / 2.0 - V(0, 0.08, 0)
	var l := [k.limb, k.limb, k.limb]
	for i in c:
		ps[i] = foot[i] + (foot[i] - mid).normalized() * tall[i]
	for s: float in [-1.0, 1.0]:
		var out := V(s, 0.25, 0).normalized()
		for i in c - 1:
			var a: Vector3 = foot[i] + V(s * thick, 0, 0)
			var b: Vector3 = foot[i + 1] + V(s * thick, 0, 0)
			m.tri([a, b, ps[i + 1]], [out, out, out], [col, col, tip], l)
			m.tri([a, ps[i + 1], ps[i]], [out, out, out], [col, tip, tip], l)


func pouch(at: Vector3, s: float, col: Color) -> void:
	k.box(at, V(s, s * 0.95, s * 0.5), col, Basis(), Vector2(0.86, 0.8))
	k.box(at + V(0, s * 0.3, 0), V(s * 1.08, s * 0.42, s * 0.6), col.darkened(0.28))


# ---------- Licht ----------

## Ein Teil auch in der feinen Fassung schlicht bauen, weil man es kaum sieht
func plainly(what: Callable) -> void:
	var keep := fine
	fine = false
	what.call()
	fine = keep


## Haar hinter dem Gesicht, von Schlaefe zu Schlaefe, passt unter jeden Hut. low = wie tief es reicht (in Kopfradien)
func hair_back(h: Vector3, r: float, col: Color, low := -0.6, wide := 1.0, open := 1.1) -> void:
	m.panel([[h + V(0, 0.6, -0.04) * r, 1.0 * r, 1.06 * r, col], [h + V(0, -0.15, -0.06) * r, 1.05 * r, 1.12 * r, col], [h + V(0, low, -0.14) * r, wide * r, 1.05 * r, col.darkened(0.18)]], open, TAU - open, seg(4, 6), 0.0, false)


## Runder gewoelbter Schild. Gibt seine Lage zurueck, darauf malt patch() Zeichen.
func round_shield(at: Vector3, n: Vector3, r: float, rim: Color, field: Color, back: Color, bulge := 0.09) -> Transform3D:
	n = n.normalized()
	var x := Vector3.UP.cross(n).normalized()
	var c := seg(9, 11)
	var list := [[at, r, r, rim], [at + n * bulge * 0.3, r * 0.84, r * 0.84, rim], [at + n * bulge * 0.3, r * 0.84, r * 0.84, field], [at + n * bulge, 0, 0, field]]
	m.loft(list, c, false, Vector3.UP, 0, TAU, 0, false)
	m.disc(at - n * 0.035, -n, r, r, back, c)
	return Transform3D(Basis(x, n.cross(x), n), at)


## Aufgemaltes Feld auf einem Rundschild: Punkte in Schildradien
func patch(t: Transform3D, p: Array, r: float, col: Color, bulge := 0.09, lift := 0.014) -> void:
	var at := p.map(func(q: Vector2) -> Vector3: return t * V(q.x * r, q.y * r, bulge * (1.0 - q.length() * 0.84) + lift))
	m._flat(at, t.basis.z, col)


## Koecher von a (Boden) nach b (Oeffnung) mit Rand und gefiederten Pfeilen
func quiver(a: Vector3, b: Vector3, r: float, col: Color, rim: Color, feather: Color, many := 3) -> void:
	var d := (b - a).normalized()
	m.tube([a, b], [r * 0.78, r], col, seg(5, 6))
	if fine:
		m.tube([b - d * 0.07, b + d * 0.005], [r * 1.12, r * 1.14], rim, 6, false)
	var x := d.cross(Vector3.BACK).normalized()
	for i in many:
		var f := b + x * r * 0.62 * (i - (many - 1) / 2.0) + V(0, 0, r * 0.35 * (1 if i % 2 else -1))
		var e := f + d * (0.17 + 0.03 * (i % 2)) + x * 0.02 * (i - 1)
		lock(e, f - d * 0.02, 0.042, feather, feather)


## Schwert mit Grat, Knauf und geschweifter Parierstange
func blade(g: Vector3, d: Vector3, side: Vector3, length: float, w: float, col: Color, hilt: Color, grip: Color, cross := 0.14) -> void:
	m.tube([g - d * 0.13, g + d * 0.12], [0.026, 0.03], grip, 4, false)
	m.ball(g - d * 0.15, Vector3.ONE * 0.042, hilt, seg(4, 5), 2)
	var up_a := g + d * 0.12
	m.tube([up_a - side * cross + d * 0.04, up_a, up_a + side * cross + d * 0.04], [0.02, 0.036, 0.02], hilt, 4)
	m.loft([[g + d * 0.13, 0.026, w, col.darkened(0.14)], [g + d * (0.13 + length * 0.45), 0.024, w * 0.86, col], [g + d * (0.13 + length * 0.84), 0.018, w * 0.78, col], [g + d * (0.13 + length), 0, 0, WHITE]], 4, false, side, 0, TAU, 0, false)


## Pfeil in der Hand mit Spitze und Fiedern
func shaft(g: Vector3, d: Vector3, col: Color, tip: Color, w := 0.045) -> void:
	m.tube([g - d * 0.3, g + d * 0.5], [0.016, 0.016], col, 3 if not fine else 4, false)
	leaf(g + d * 0.48, d, 0.15, w, tip)
	if fine:
		lock(g - d * 0.32, g - d * 0.14, 0.035, WHITE, WHITE)


## Koenigsblau, riesiger Schild. Jeder Vierte traegt ein anderes Zeichen, Helm, Bart und Gepaeck wechseln.
func _guard() -> void:
	var blue := Color("1d4ee6")
	var deep := Color("16389e")
	var mail := Color("7d8798")
	var steel := Color("b9c5d6")
	hip = 0.82
	sho = 1.38
	mark(METAL)
	for s: float in [-1.0, 1.0]:
		limb_leg(s, 0.13, 0.115, deep, steel, LEATHER.darkened(0.15), 0.05 if s < 0 else -0.04)
	# Kettenhemd unter dem Waffenrock, der Rock faellt in Falten und ist hinten laenger
	if fine:
		up([[0.44, 0.27, 0.235, mail.darkened(0.2)], [0.56, 0.28, 0.24, mail]], 6)
	mark(CLOTH)
	up([[0.52, 0.325, 0.285, WHITE, 0, 0.06], [0.575, 0.315, 0.275, WHITE, 0, 0.06], [0.576, 0.315, 0.275, blue, 0, 0.06], [0.94, 0.2, 0.165, blue]], seg(8, 12))
	m.bumps = [[V(0.1, 1.24, 0.19), 0.12, V(0, 0, 0.025)], [V(-0.1, 1.24, 0.19), 0.12, V(0, 0, 0.025)], [V(0, 1.15, -0.19), 0.1, V(0, 0, 0.03)]]
	up([[0.94, 0.2, 0.165, blue], [1.08, 0.23, 0.18, blue], [1.27, 0.275, 0.195, blue], [1.4, 0.22, 0.165, blue], [1.47, 0.13, 0.125, blue]], seg(8, 10))
	m.bumps = []
	mark()
	up([[0.9, 0.225, 0.19, LEATHER.darkened(0.1)], [0.975, 0.222, 0.187, LEATHER]], seg(6, 8))
	k.box(V(0, 0.938, 0.195), V(0.1, 0.09, 0.03), GOLD)
	# Schildriemen quer ueber den Ruecken, darunter Tasche oder gerollte Decke
	m.strip([V(0.2, 1.4, -0.12), V(0.08, 1.24, -0.19), V(-0.08, 1.08, -0.185), V(-0.19, 0.95, -0.12)], [V(0.3, 0.3, -1), V(0.1, 0, -1), V(-0.1, 0, -1), V(-0.4, 0, -1)], 0.065, LEATHER)
	mark(CLOTH, 2, 4)
	m.tube([V(-0.2, 0.86, -0.24), V(0.2, 0.86, -0.24)], [0.07, 0.07], Color("b9a07a"), 5)
	mark(PLAIN, 2, 5)
	if fine:
		pouch(V(-0.13, 0.86, -0.21), 0.14, LEATHER.lightened(0.1))
	mark(METAL)
	arm_on()
	var g := V(-0.39, 1.08, 0.28)
	limb_arm(-1, V(-0.285, 1.36, 0), V(-0.43, 1.13, -0.02), g, 0.095, blue, steel, LEATHER.darkened(0.1), Vector3.UP)
	mark()
	m.tube([V(-0.39, 0.12, 0.3), V(-0.39, 2.06, 0.3)], [0.03, 0.026], WOOD, 4, false)
	if fine:
		m.tube([V(-0.39, 0.02, 0.3), V(-0.39, 0.16, 0.3)], [0.0, 0.036], mail, 4, false)
	m.tube([V(-0.39, 0.98, 0.3), V(-0.39, 1.2, 0.3)], [0.038, 0.038], LEATHER, 4, false)
	mark(METAL)
	blade_leaf(V(-0.39, 2.0, 0.3), 0.5, 0.095, STEEL, GOLD)
	off()
	limb_arm(1, V(0.285, 1.36, 0), V(0.42, 1.12, 0.0), V(0.33, 1.05, 0.26), 0.095, blue, steel, LEATHER, V(1, 0, 0), 1.0, false)
	for s: float in [-1.0, 1.0]:
		plated(s, V(s * 0.275, 1.45, 0), V(0.165, 0.125, 0.175), [blue], GOLD, 0.45)
	mark(FLESH)
	var h := V(0, 1.66, 0.02)
	skull(h, 0.155, SKIN)
	mark(HAIR, 1, 4)
	beard(h, 0.155, Color("d8a860"), 0.24)
	mark(HAIR, 1, 2)
	moustache(h, 0.155, Color("d8a860"))
	# Kettenhaube rahmt das Gesicht und liegt auf den Schultern
	mark(METAL)
	m.panel([[h + V(0, -0.27, -0.02), 0.235, 0.2, mail.darkened(0.15)], [h + V(0, -0.14, -0.01), 0.152, 0.168, mail], [h + V(0, 0.07, -0.01), 0.158, 0.172, mail]], 0.66, TAU - 0.66, seg(6, 9), 0.0, false)
	# Spangenhelm: Reif, vier goldene Spangen, Knauf und Nasenschutz
	var top := [[1.7, 0.186, 0.2, steel], [1.79, 0.182, 0.196, steel], [1.89, 0.142, 0.154, steel], [1.97, 0.076, 0.082, steel.lightened(0.2)], [2.02, 0.0, 0.0, WHITE]]
	up(top, seg(8, 10))
	mark()
	up([[1.704, 0.197, 0.211, GOLD.darkened(0.12)], [1.762, 0.196, 0.21, GOLD]], seg(8, 10))
	m.strip([V(0, 1.74, 0.215), V(0, 1.68, 0.222), V(0, 1.61, 0.215)], [V(0, 0, 1), V(0, 0, 1), V(0, 0.1, 1)], [0.05, 0.04, 0.06], GOLD)
	for i in (4 if fine else 2):
		var w := i * PI / 2 if fine else i * PI
		var q := V(sin(w), 0, cos(w))
		m.strip([V(0, 1.74, 0) + q * 0.212, V(0, 1.89, 0) + q * 0.163, V(0, 1.97, 0) + q * 0.092, V(0, 2.03, 0)], [q, (q + V(0, 0.5, 0)).normalized(), (q + V(0, 1, 0)).normalized(), Vector3.UP], [0.045, 0.045, 0.04, 0.02], GOLD)
	if fine:
		m.ball(V(0, 2.03, 0), V(0.03, 0.035, 0.03), GOLD, 4, 2)
	# Wangenklappen oder kurzer Kamm aus Rosshaar
	mark(METAL, 0, 5)
	for s: float in [-1.0, 1.0]:
		m._flat([V(s * 0.105, 1.71, 0.16), V(s * 0.176, 1.71, 0.03), V(s * 0.166, 1.56, 0.03), V(s * 0.1, 1.53, 0.165)], V(s, 0, 0.6).normalized(), steel.darkened(0.05))
	mark(CLOTH, 0, 1)
	crest([V(0, 1.86, 0.17), V(0, 2.0, 0.09), V(0, 2.05, -0.02), V(0, 1.97, -0.13), V(0, 1.8, -0.2)], [0.05, 0.12, 0.13, 0.12, 0.05], 0.045, WHITE, blue)
	mark()
	_guard_shield(Transform3D(Basis(Vector3.UP, 0.16) * Basis(Vector3.RIGHT, -0.24), V(0.27, 1.0, 0.44)), blue, deep)


## Gewoelbter Schild mit hellem Rand. Vier Zeichen: Kreuz, Strahlensonne, Sparren, geviertes Feld.
func _guard_shield(t: Transform3D, blue: Color, deep: Color) -> void:
	var line := [V(-0.43, 0.5, 0), V(0, 0.61, 0), V(0.43, 0.5, 0), V(0.45, 0.1, 0), V(0.4, -0.18, 0), V(0.24, -0.48, 0), V(0, -0.7, 0), V(-0.24, -0.48, 0), V(-0.4, -0.18, 0), V(-0.45, 0.1, 0)]
	if fine:
		line = [V(-0.43, 0.5, 0), V(-0.21, 0.575, 0), V(0, 0.61, 0), V(0.21, 0.575, 0), V(0.43, 0.5, 0), V(0.455, 0.12, 0), V(0.4, -0.2, 0), V(0.24, -0.49, 0), V(0, -0.7, 0), V(-0.24, -0.49, 0), V(-0.4, -0.2, 0), V(-0.455, 0.12, 0)]
	var round_z := func(p: Vector3, lift: float) -> Vector3: return t * V(p.x, p.y, lift - 0.6 * p.x * p.x)
	var face_n := func(p: Vector3) -> Vector3: return (t.basis * V(1.2 * p.x, 0, 1)).normalized()
	var c := line.size()
	mark(CLOTH)
	for i in c:
		var a: Vector3 = line[i]
		var b: Vector3 = line[(i + 1) % c]
		var na: Vector3 = face_n.call(a)
		var nb: Vector3 = face_n.call(b)
		var out := t.basis * V(a.y - b.y, b.x - a.x, 0).normalized()
		out = out if out.dot(t.basis * (a + b)) > 0.0 else -out
		var l := [k.limb, k.limb, k.limb]
		var quad := func(p: Array, ns: Array, col: Color) -> void:
			m.tri([p[0], p[1], p[2]], [ns[0], ns[1], ns[1]], [col, col, col], l)
			m.tri([p[0], p[2], p[3]], [ns[0], ns[1], ns[0]], [col, col, col], l)
		# Kante, heller Rand, Feld, Rueckseite
		quad.call([round_z.call(a, -0.03), round_z.call(b, -0.03), round_z.call(b, 0.035), round_z.call(a, 0.035)], [out, out], WHITE.darkened(0.12))
		quad.call([round_z.call(a, 0.035), round_z.call(b, 0.035), round_z.call(b * 0.87, 0.045), round_z.call(a * 0.87, 0.045)], [(na + out * 0.3).normalized(), (nb + out * 0.3).normalized()], WHITE)
		quad.call([round_z.call(a * 0.87, 0.045), round_z.call(b * 0.87, 0.045), round_z.call(b * 0.45, 0.045), round_z.call(a * 0.45, 0.045)], [na, nb], blue)
		var mid := t.basis.z
		m.tri([round_z.call(a * 0.45, 0.045), round_z.call(b * 0.45, 0.045), round_z.call(V(0, 0, 0), 0.045)], [na, nb, mid], [blue, blue, blue], l)
		m.tri([round_z.call(a, -0.03), round_z.call(b, -0.03), round_z.call(V(0, 0, 0), -0.03)], [-na, -nb, -mid], [blue, blue, deep], l)
	# Bahn auf dem Schild von p nach q
	var bar := func(p: Vector3, q: Vector3, w: float, cuts: int, col: Color) -> void:
		var ps := []
		var ns := []
		for i in cuts + 1:
			var e := p.lerp(q, float(i) / cuts)
			ps.append(round_z.call(e, 0.058))
			ns.append(face_n.call(e))
		m.strip(ps, ns, w, col)
	mark(PLAIN, 0, 4)
	bar.call(V(0, 0.53, 0), V(0, -0.6, 0), 0.13, 1, WHITE)
	mark(PLAIN, 0, 0)
	bar.call(V(-0.385, 0.12, 0), V(0.385, 0.12, 0), 0.13, 4, WHITE)
	mark(PLAIN, 0, 1)
	for s: float in [-1.0, 1.0]:
		for y: float in [0.06, -0.24]:
			bar.call(V(s * 0.06, y + 0.12, 0), V(s * (0.36 if y > 0 else 0.27), y - 0.05, 0), 0.1, 2, WHITE)
	mark(PLAIN, 0, 2)
	for i in 8:
		var d := V(sin(i * PI / 4), cos(i * PI / 4), 0)
		var side := V(d.y, -d.x, 0) * 0.065
		var far := V(0, 0.1, 0) + d * (0.34 if i % 2 == 0 else 0.26)
		m._flat([round_z.call(V(0, 0.1, 0) + d * 0.09 + side, 0.058), round_z.call(far, 0.058), round_z.call(V(0, 0.1, 0) + d * 0.09 - side, 0.058)], t.basis.z, WHITE if i % 2 == 0 else GOLD)
	mark(PLAIN, 0, 3)
	for f: Array in [[V(0, 0.1, 0), V(0, 0.52, 0), V(-0.19, 0.49, 0), V(-0.19, 0.1, 0)], [V(-0.19, 0.1, 0), V(-0.19, 0.49, 0), V(-0.373, 0.435, 0), V(-0.392, 0.1, 0)], [V(0, 0.1, 0), V(0, -0.6, 0), V(0.205, -0.425, 0), V(0.205, 0.1, 0)], [V(0.205, 0.1, 0), V(0.205, -0.425, 0), V(0.346, -0.175, 0), V(0.392, 0.1, 0)]]:
		var at := f.map(func(p: Vector3) -> Vector3: return round_z.call(p, 0.058))
		var ns := f.map(func(p: Vector3) -> Vector3: return face_n.call(p))
		for q: Array in [[0, 1, 2], [0, 2, 3]]:
			m.tri([at[q[0]], at[q[1]], at[q[2]]], [ns[q[0]], ns[q[1]], ns[q[2]]], [WHITE, WHITE, WHITE], [k.limb, k.limb, k.limb])
	# Buckel mit Kranz, feine Schilde haben Naegel im Rand
	mark()
	var turn := t.basis * Basis(Vector3.RIGHT, PI / 2)
	m.dome(t * V(0, 0.1, 0.064), V(0.125, 0.02, 0.125), GOLD.darkened(0.15), seg(5, 8), 1, turn)
	m.dome(t * V(0, 0.1, 0.066), V(0.085, 0.085, 0.085), GOLD, seg(5, 6), 2, turn)
	if fine:
		for p: Vector3 in [V(-0.38, 0.47, 0), V(0, 0.565, 0), V(0.38, 0.47, 0), V(0.42, 0.05, 0), V(0.27, -0.38, 0), V(-0.27, -0.38, 0), V(-0.42, 0.05, 0)]:
			m.dome(round_z.call(p, 0.035), V(0.026, 0.026, 0.026), GOLD, 4, 1, turn)


## Himmelblau, uebermannshoher Speer nach vorn, runder Schild, Eisenhut. Schildzeichen, Bart, Hutschmuck und Gepaeck wechseln.
func _spear() -> void:
	var sky := Color("35b4f0")
	var deep := Color("1b6fae")
	var quilt := Color("f3efe2")
	hip = 0.82
	mark(CLOTH)
	for s: float in [-1.0, 1.0]:
		limb_leg(s, 0.13, 0.1, deep, LEATHER, LEATHER.darkened(0.25), 0.1 if s < 0 else -0.08, 0.2, 0.75, false)
	up([[0.53, 0.315, 0.27, WHITE, 0, 0.05], [0.595, 0.305, 0.26, WHITE, 0, 0.05], [0.595, 0.305, 0.26, sky, 0, 0.05], [0.94, 0.2, 0.165, sky]], 8)
	m.bumps = [[V(0.1, 1.24, 0.19), 0.12, V(0, 0, 0.02)], [V(-0.1, 1.24, 0.19), 0.12, V(0, 0, 0.02)]]
	up([[0.94, 0.2, 0.165, sky], [1.25, 0.265, 0.19, sky], [1.41, 0.2, 0.155, sky], [1.41, 0.17, 0.15, quilt], [1.5, 0.12, 0.12, quilt]], 8)
	m.bumps = []
	mark()
	up([[0.915, 0.224, 0.19, LEATHER.darkened(0.1)], [0.985, 0.222, 0.187, LEATHER]], seg(6, 8))
	m.disc(V(0, 0.95, 0.2), Vector3.BACK, 0.055, 0.055, GOLD, 4, PI / 4)
	# Gelbe Schaerpe von der Schulter zur Huefte und ueber den Ruecken zurueck
	mark(SOFT)
	m.strip([V(0.21, 1.42, 0.13), V(0.1, 1.29, 0.225), V(-0.07, 1.11, 0.222), V(-0.19, 0.98, 0.15)], [V(0.2, 0.5, 1), V(0.1, 0.1, 1), V(-0.1, 0, 1), V(-0.4, 0, 1)], 0.095, GOLD)
	m.strip([V(0.21, 1.43, -0.1), V(0.09, 1.28, -0.2), V(-0.08, 1.1, -0.2), V(-0.2, 0.98, -0.13)], [V(0.2, 0.5, -1), V(0.1, 0.1, -1), V(-0.1, 0, -1), V(-0.4, 0, -1)], 0.095, GOLD.darkened(0.08))
	# Jeder Zweite traegt eine gerollte Decke
	mark(CLOTH, 2, 4)
	m.tube([V(-0.21, 0.87, -0.24), V(0.21, 0.87, -0.24)], [0.075, 0.075], Color("cbb489"), 5)
	mark(CLOTH)
	var hand := V(-0.36, 1.08, 0.28)
	var d := V(0.02, 0.82, 0.57).normalized()
	arm_on()
	limb_arm(-1, V(-0.28, 1.36, 0), V(-0.42, 1.12, 0.0), hand, 0.092, quilt, LEATHER, LEATHER.lightened(0.15), d, 1.0, false)
	mark()
	pole(hand - d * 1.15, hand + d * 1.55, 0.032, WOOD)
	m.tube([hand - d * 0.13, hand + d * 0.13], [0.04, 0.04], LEATHER, 4, false)
	leaf(hand + d * 1.5, d, 0.58, 0.135, WHITE, Vector3.RIGHT)
	m.tube([hand + d * 1.4, hand + d * 1.56], [0.05, 0.036], GOLD, 5, false)
	# Wimpel unter der Spitze, bei jedem Vierten zweizipflig
	mark(SOFT)
	var w := hand + d * 1.42
	both([w, w - d * 0.36, w - d * 0.18 + V(-0.4, -0.06, -0.13)], Vector3.BACK, GOLD, GOLD)
	if fine:
		both([w - d * 0.13, w - d * 0.23, w - d * 0.18 + V(-0.3, -0.05, -0.1)], V(0, 0, 1), sky, sky)
	off()
	mark(CLOTH)
	plainly(limb_arm.bind(1, V(0.28, 1.36, 0), V(0.42, 1.14, 0.02), V(0.36, 1.06, 0.24), 0.092, quilt, LEATHER, LEATHER.lightened(0.15), V(1, 0, 0))) # steckt hinter dem Schild
	# Rundschild mit vier Zeichen: Stern, Kreuz, geteilt, Bogen
	mark(CLOTH)
	var r := 0.39
	var t := round_shield(V(0.4, 1.04, 0.32), V(0.28, 0.16, 1.0), r, WHITE, sky, deep)
	mark(SOFT, 0, 0)
	for i in 6:
		var a := i * TAU / 6
		patch(t, [Vector2(sin(a - 0.5), cos(a - 0.5)) * 0.26, Vector2(sin(a), cos(a)) * 0.78, Vector2(sin(a + 0.5), cos(a + 0.5)) * 0.26], r, GOLD)
	mark(SOFT, 0, 1)
	for i in 4:
		var a := i * TAU / 4 + PI / 4
		var q := Vector2(sin(a), cos(a))
		var o := Vector2(q.y, -q.x)
		patch(t, [q * 0.2 - o * 0.09, q * 0.82 - o * 0.15, q * 0.82 + o * 0.15, q * 0.2 + o * 0.09], r, WHITE)
	mark(SOFT, 0, 2)
	for i in 3:
		var a := PI + i * PI / 3 - PI / 2
		var b := a + PI / 3
		patch(t, [Vector2.ZERO, Vector2(sin(a), cos(a)) * 0.82, Vector2(sin((a + b) / 2), cos((a + b) / 2)) * 0.82, Vector2(sin(b), cos(b)) * 0.82], r, WHITE)
	mark(SOFT, 0, 3)
	for y: float in [0.12, -0.38]:
		for s: float in [-1.0, 1.0]:
			patch(t, [Vector2(0, y + 0.3), Vector2(0, y + 0.08), Vector2(s * 0.72, y - 0.18), Vector2(s * 0.72, y + 0.04)], r, GOLD)
	mark()
	var turn := t.basis * Basis(Vector3.RIGHT, PI / 2)
	m.dome(t * V(0, 0, 0.07), V(0.115, 0.1, 0.115), GOLD, seg(5, 6), 2, turn)
	mark(FLESH)
	var h := V(0, 1.665, 0.02)
	skull(h, 0.155, SKIN)
	mark(HAIR)
	hair_back(h, 0.155, Color("d8a860"), -0.75)
	mark(HAIR, 1, 0)
	beard(h, 0.155, Color("d8a860"), 0.12)
	mark(HAIR, 1, 5)
	moustache(h, 0.155, Color("d8a860"))
	# Breiter Eisenhut mit Kehle und Grat
	mark(METAL)
	up([[1.715, 0.34, 0.34, STEEL.darkened(0.25), 0.02], [1.755, 0.325, 0.325, STEEL, 0.02], [1.805, 0.2, 0.21, STEEL, 0.02], [1.9, 0.172, 0.182, STEEL, 0.02], [1.985, 0.085, 0.09, STEEL.lightened(0.2), 0.02], [2.02, 0, 0, WHITE, 0.02]] if fine else [[1.72, 0.335, 0.335, STEEL.darkened(0.2), 0.02], [1.765, 0.3, 0.3, STEEL, 0.02], [1.81, 0.195, 0.205, STEEL, 0.02], [1.92, 0.16, 0.17, STEEL, 0.02], [2.02, 0, 0, WHITE, 0.02]], seg(8, 9))
	# Hutschmuck: Kamm aus Messing, blaues Band oder Feder
	mark(PLAIN, 0, 4)
	m.strip([V(0, 1.8, 0.24), V(0, 1.93, 0.19), V(0, 2.035, 0.02), V(0, 1.93, -0.15), V(0, 1.8, -0.2)], [V(0, 0.2, 1), V(0, 0.6, 1), Vector3.UP, V(0, 0.6, -1), V(0, 0.2, -1)], [0.05, 0.06, 0.06, 0.06, 0.05], GOLD)
	mark(SOFT, 0, 5)
	if fine:
		up([[1.812, 0.206, 0.216, deep, 0.02], [1.872, 0.188, 0.198, deep, 0.02]], 9)
	mark(SOFT, 0, 2)
	lock(V(0.17, 1.8, 0.03), V(0.3, 2.14, -0.2), 0.055, WHITE, sky)


## Moosgruen und Fell, Federhut, Kurzbogen. Hut, Bart, Feder und Beute wechseln.
func _hunter() -> void:
	var moss := Color("9db02e")
	var deep := Color("6f7d22")
	var fur := Color("a8682e")
	var pale := Color("e9c98c")
	var hide := Color("7d572e")
	hip = 0.8
	mark(CLOTH)
	for s: float in [-1.0, 1.0]:
		plainly(limb_leg.bind(s, 0.115, 0.1, hide, fur, Color("3f2a16"), 0.07 if s < 0 else -0.05))
	# Wams mit gezacktem Saum
	up([[0.56, 0.305, 0.26, deep, 0, 0.1], [0.66, 0.285, 0.235, deep, 0, 0.05], [0.66, 0.285, 0.235, moss, 0, 0.05], [0.96, 0.2, 0.17, moss]], seg(8, 10))
	m.bumps = [[V(0.09, 1.25, 0.18), 0.12, V(0, 0, 0.02)], [V(-0.09, 1.25, 0.18), 0.12, V(0, 0, 0.02)]]
	up([[0.96, 0.2, 0.17, moss], [1.27, 0.255, 0.185, moss], [1.42, 0.19, 0.15, moss], [1.5, 0.1, 0.1, moss]], 8)
	m.bumps = []
	mark()
	up([[0.94, 0.222, 0.19, LEATHER], [1.02, 0.218, 0.186, LEATHER]], seg(6, 8))
	m.disc(V(0, 0.98, 0.198), Vector3.BACK, 0.05, 0.05, GOLD, 4, PI / 4)
	m.strip([V(-0.2, 1.42, 0.12), V(-0.08, 1.27, 0.215), V(0.08, 1.12, 0.21), V(0.19, 1.0, 0.14)], [V(-0.2, 0.5, 1), V(-0.1, 0.1, 1), V(0.1, 0, 1), V(0.4, 0, 1)], 0.055, LEATHER)
	mark(CLOTH)
	cape(1.46, 0.74, 0.25, 0.34, 0.85, deep, fur, 0.6, 6, 0.0, 0.09)
	arm_on()
	var g := V(-0.33, 1.08, 0.27)
	var ad := V(0.1, 0.75, 0.55).normalized()
	limb_arm(-1, V(-0.27, 1.35, 0), V(-0.4, 1.12, -0.02), g, 0.085, moss, LEATHER, SKIN, ad, 1.0, false)
	mark()
	shaft(g, ad, WOOD, STEEL)
	off()
	mark(CLOTH)
	var bd := V(0.3, 0.92, 0.2).normalized()
	limb_arm(1, V(0.27, 1.35, 0), V(0.42, 1.2, 0.06), V(0.46, 1.12, 0.32), 0.085, moss, LEATHER, SKIN, bd, 1.0, false)
	mark()
	bow(V(0.47, 1.12, 0.35), bd, V(0.5, -0.35, 0.65).normalized(), 0.7, Color("8a4c20"), pale, WHITE, 0.052)
	# Fellkragen in Zotteln
	mark(FUR)
	up([[1.33, 0.24, 0.2, fur], [1.5, 0.13, 0.13, fur.lightened(0.1)]], 6)
	for i in seg(6, 7):
		var a := (i + 0.5) * TAU / seg(6, 7)
		var q := V(sin(a), 0, cos(a) * 0.8)
		lock(V(0, 1.46, 0) + q * 0.15, V(0, 1.22 - 0.04 * (i % 2), 0) + q * 0.36, 0.1, fur if i % 2 else pale, fur.darkened(0.2))
	mark()
	quiver(V(0.12, 0.92, -0.27), V(-0.12, 1.42, -0.29), 0.085, LEATHER, pale, Color("f4efe0"))
	# Beute: zwei Feldhuehner am Guertel
	if fine:
		mark(FUR, 2, 0)
		for x: float in [0.0, 0.07]:
			m.loft([[V(-0.2 - x, 0.96, -0.1), 0.012, 0.012, LEATHER], [V(-0.24 - x, 0.8, -0.1), 0.05, 0.05, Color("b08a5a")], [V(-0.25 - x, 0.62, -0.12), 0, 0, Color("efe2c4")]], 4, false, Vector3.BACK, 0, TAU, 0, false)
	mark(FLESH)
	var h := V(0, 1.68, 0.03)
	skull(h, 0.155, SKIN)
	mark(HAIR)
	hair_back(h, 0.155, Color("d8a860"), -0.9, 1.05)
	mark(HAIR, 1, 4)
	beard(h, 0.155, Color("d8a860"), 0.16)
	mark(HAIR, 1, 2)
	moustache(h, 0.155, Color("d8a860"))
	# Spitzhut nach vorn gezogen oder flache Lederkappe mit Fellrand, beide mit Feder
	mark(SOFT, 0, 4)
	m.loft([[h + V(0, 0.055, 0.04), 0.22, 0.32, deep], [h + V(0, 0.11, 0.02), 0.215, 0.27, moss], [h + V(0, 0.14, -0.01), 0.175, 0.19, moss.darkened(0.08)], [h + V(0, 0.27, -0.03), 0.115, 0.135, moss], [h + V(0, 0.36, -0.1), 0, 0, moss.lightened(0.15)]], 8, true, Vector3.BACK, 0, TAU, 0, false)
	mark(FUR, 0, 5)
	m.loft([[h + V(0, 0.05, 0.0), 0.2, 0.205, pale], [h + V(0, 0.12, 0.0), 0.205, 0.21, pale], [h + V(0, 0.12, 0.0), 0.18, 0.185, moss], [h + V(0, 0.24, -0.01), 0.15, 0.155, moss], [h + V(0, 0.28, -0.02), 0, 0, moss.lightened(0.1)]], 8, true, Vector3.BACK, 0, TAU, 0, false)
	mark(SOFT, 2, 4)
	lock(h + V(0.17, 0.09, 0.0), h + V(0.3, 0.56, -0.24), 0.07, Color("e8402c"), Color("ff7a4a"))
	mark(SOFT, 2, 5)
	lock(h + V(0.17, 0.09, 0.0), h + V(0.26, 0.46, -0.3), 0.07, Color("ff7a4a"), Color("e8402c"))
	lock(h + V(0.17, 0.09, -0.03), h + V(0.34, 0.34, -0.26), 0.05, Color("e8402c"), Color("ff7a4a"))
	mark()


## Orange, breiter Bart, riesige Doppelaxt. Helm, Bartzoepfe und Rueckenlast wechseln.
func _dwarf() -> void:
	var orange := Color("f06a10")
	var copper := Color("d2601c")
	var plate := Color("f2932f")
	var red := Color("ff9a36")
	var iron := Color("8a90a2")
	hip = 0.52
	sho = 1.08
	mark(CLOTH)
	for s: float in [-1.0, 1.0]:
		limb_leg(s, 0.19, 0.155, Color("6a3418"), copper, LEATHER.darkened(0.2), 0.05 if s < 0 else -0.03, 0.22)
	# Kettenrock, Waffenrock, breiter Guertel, geschichteter Brustpanzer
	if fine:
		up([[0.25, 0.39, 0.32, iron.darkened(0.25)], [0.34, 0.4, 0.33, iron]], 8)
	up([[0.31, 0.43, 0.355, GOLD, 0, 0.03], [0.375, 0.42, 0.345, GOLD, 0, 0.03], [0.375, 0.42, 0.345, orange, 0, 0.03], [0.64, 0.36, 0.3, orange]], seg(8, 10))
	mark()
	up([[0.62, 0.385, 0.325, LEATHER.darkened(0.1)], [0.725, 0.385, 0.325, LEATHER]], seg(8, 10))
	mark(SOFT)
	m.bumps = [[V(0.17, 0.98, 0.28), 0.16, V(0, 0, 0.035)], [V(-0.17, 0.98, 0.28), 0.16, V(0, 0, 0.035)]]
	up([[0.72, 0.36, 0.3, copper], [0.84, 0.405, 0.325, copper], [0.84, 0.385, 0.305, plate], [0.99, 0.415, 0.31, plate], [1.13, 0.3, 0.23, plate], [1.21, 0.14, 0.14, copper]], seg(8, 10))
	m.bumps = []
	mark()
	k.box(V(0, 0.672, 0.32), V(0.17, 0.13, 0.05), GOLD)
	m.disc(V(0, 0.672, 0.347), Vector3.BACK, 0.05, 0.05, Color("7a3a10"), 4, PI / 4)
	# Beide Haende am Stiel, alles schwingt gemeinsam
	var a := V(0.34, 0.5, 0.46)
	var b := V(-0.55, 1.62, 0.34)
	var d := (b - a).normalized()
	mark(CLOTH)
	arm_on()
	limb_arm(-1, V(-0.42, 1.04, 0), V(-0.58, 0.85, 0.12), a.lerp(b, 0.62), 0.13, orange, LEATHER, SKIN, d)
	limb_arm(1, V(0.42, 1.04, 0), V(0.54, 0.8, 0.12), a.lerp(b, 0.16), 0.13, orange, LEATHER, SKIN, d)
	mark()
	pole(a - d * 0.05, b + d * 0.16, 0.04, WOOD)
	m.ball(a - d * 0.08, Vector3.ONE * 0.06, GOLD, 5, 2)
	mark(METAL)
	var out := V(0.72, 0.62, 0.35)
	for q: float in [-1.0, 1.0]:
		_dwarf_axe(b, d, out * q)
	mark()
	m.tube([b - d * 0.15, b + d * 0.15], [0.07, 0.07], GOLD, seg(5, 6))
	leaf(b + d * 0.16, d, 0.16, 0.05, STEEL)
	off()
	mark(SOFT)
	for s: float in [-1.0, 1.0]:
		plated(s, V(s * 0.42, 1.13, 0), V(0.2, 0.15, 0.205), [plate, copper], GOLD, 0.4)
	# Ruecken: Fass mit Reifen oder Bergmannsrolle
	if fine:
		mark(PLAIN, 2, 0)
		m.loft([[V(-0.2, 0.95, -0.42), 0.12, 0.12, WOOD.darkened(0.15)], [V(0, 0.95, -0.42), 0.15, 0.15, WOOD.lightened(0.1)], [V(0.2, 0.95, -0.42), 0.12, 0.12, WOOD.darkened(0.15)]], 7, false, Vector3.UP)
		mark(CLOTH, 2, 5)
		m.tube([V(-0.26, 1.06, -0.36), V(0.26, 1.06, -0.36)], [0.085, 0.085], Color("a8462a"), 6)
	mark()
	for s: float in [-1.0, 1.0]:
		m.strip([V(s * 0.22, 1.14, -0.19), V(s * 0.2, 0.95, -0.335), V(s * 0.18, 0.74, -0.325)], [V(0, 0.6, -1), V(0, 0, -1), V(0, 0, -1)], 0.06, LEATHER)
	mark(FLESH)
	var h := V(0, 1.32, 0.08)
	skull(h, 0.18, SKIN.lerp(Color("d86a4a"), 0.15))
	m.ball(h + V(0, -0.02, 0.2), V(0.055, 0.05, 0.05), Color("e8845e"), 5, 2)
	mark(HAIR)
	hair_back(h, 0.18, red, -1.0, 1.15, 1.2)
	# Bart: in Straehnen gelegte Schuerze bis zum Guertel
	m.loft([[h + V(0, -0.05, 0.03), 0.195, 0.165, red.darkened(0.1)], [h + V(0, -0.15, 0.1), 0.25, 0.19, red, 0, 0.05], [h + V(0, -0.36, 0.16), 0.24, 0.165, red, 0, 0.09]], seg(6, 8), true, Vector3.BACK, -1.75, 1.75, 0, false)
	for s: float in [-1.0, 1.0]:
		lock(h + V(s * 0.02, -0.085, 0.25), h + V(s * 0.27, -0.2, 0.17), 0.058, red.lightened(0.2), red)
		if mien == "":
			m._flat([h + V(s * 0.03, 0.03, 0.19), h + V(s * 0.13, 0.055, 0.16), h + V(s * 0.12, 0.025, 0.165), h + V(s * 0.03, 0.005, 0.195)], V(s * 0.2, 0.2, 1), red.darkened(0.2))
	if mien in ["froh", "zorn", "staunt"]: # offener Mund im Bart
		m.disc(h + V(0, -0.135, 0.292), V(0, 0.1, 1), 0.075 if mien != "staunt" else 0.045, 0.034 if mien != "staunt" else 0.05, Color("5a1a18"), 8)
		if mien != "staunt":
			m._flat([h + V(-0.055, -0.115, 0.3), h + V(0.055, -0.115, 0.3), h + V(0.045, -0.135, 0.3), h + V(-0.045, -0.135, 0.3)], V(0, 0.1, 1), WHITE)
	mark(HAIR, 1, 4)
	m.loft([[h + V(0, -0.36, 0.16), 0.24, 0.165, red, 0, 0.09], [h + V(0, -0.6, 0.2), 0.11, 0.09, red.darkened(0.1), 0, 0.1], [h + V(0, -0.72, 0.21), 0, 0, red.darkened(0.15)]], seg(6, 8), true, Vector3.BACK, -1.75, 1.75, 0, false)
	mark(HAIR, 1, 5)
	for s: float in [-1.0, 1.0]:
		m.tube([h + V(s * 0.12, -0.3, 0.24), h + V(s * 0.13, -0.5, 0.29), h + V(s * 0.1, -0.68, 0.28)], [0.095, 0.075, 0.0], [red, red, red.darkened(0.2)], 5, false)
	mark(PLAIN, 1, 5)
	for s: float in [-1.0, 1.0]:
		m.tube([h + V(s * 0.128, -0.44, 0.28), h + V(s * 0.128, -0.5, 0.29)], [0.092, 0.088], GOLD, 5, false)
	# Kupferhelm: Reif und Nasenschutz fuer alle, dazu Grat oder Kantenhelm mit Ringen
	mark(SOFT)
	up([[1.42, 0.21, 0.22, plate, 0.05], [1.53, 0.165, 0.175, plate.lightened(0.05), 0.04], [1.62, 0, 0, plate.lightened(0.15), 0.04]], seg(8, 10))
	mark()
	up([[1.345, 0.228, 0.238, GOLD.darkened(0.1), 0.05], [1.425, 0.224, 0.234, GOLD, 0.05]], seg(8, 10))
	m.strip([V(0, 1.42, 0.292), V(0, 1.33, 0.305), V(0, 1.29, 0.3)], [Vector3.BACK, Vector3.BACK, Vector3.BACK], [0.06, 0.045, 0.06], GOLD)
	mark(PLAIN, 0, 4)
	m.tube([V(0, 1.42, 0.28), V(0, 1.58, 0.18), V(0, 1.67, 0.04), V(0, 1.58, -0.11), V(0, 1.4, -0.19)], [0.03, 0.045, 0.05, 0.045, 0.03], GOLD, 4, false)
	mark(SOFT, 0, 5)
	up([[1.6, 0.075, 0.075, GOLD, 0.04], [1.66, 0.06, 0.06, GOLD, 0.04], [1.8, 0, 0, STEEL, 0.03]], 5)
	for s: float in [-1.0, 1.0]:
		m._flat([V(s * 0.215, 1.37, 0.14), V(s * 0.24, 1.37, -0.02), V(s * 0.225, 1.2, 0.0), V(s * 0.21, 1.19, 0.12)], V(s, 0, 0.3), plate)


## Bartaxtblatt der Zwerge: geschweift, mit Ausschnitt am Stiel und heller Schneide
func _dwarf_axe(at: Vector3, ax: Vector3, out: Vector3) -> void:
	out = (out - ax * out.dot(ax)).normalized()
	var t := Transform3D(Basis(out, ax, out.cross(ax)), at)
	var dark := STEEL.darkened(0.12)
	for s: float in [-1.0, 1.0]:
		var n := t.basis.z * s
		var p := func(x: float, y: float, z := 0.0) -> Vector3: return t * V(x, y, s * z)
		# Wange zum Stiel hin dick, zur Schneide duenn
		m._flat([p.call(0.0, 0.11, 0.045), p.call(0.0, -0.11, 0.045), p.call(0.17, -0.12, 0.035), p.call(0.17, 0.12, 0.035)], n, dark.darkened(0.12))
		m._flat([p.call(0.17, 0.12, 0.035), p.call(0.17, -0.12, 0.035), p.call(0.3, -0.33, 0.02), p.call(0.35, 0.0, 0.022), p.call(0.3, 0.33, 0.02)], n, dark)
		var edge := [[0.3, 0.33, 0.35, 0.41], [0.345, 0.12, 0.445, 0.15], [0.345, -0.12, 0.445, -0.15], [0.3, -0.33, 0.35, -0.41]]
		for i in 3:
			m._flat([p.call(edge[i][0], edge[i][1], 0.02), p.call(edge[i][2], edge[i][3]), p.call(edge[i + 1][2], edge[i + 1][3]), p.call(edge[i + 1][0], edge[i + 1][1], 0.02)], (n + out * 0.25).normalized(), WHITE)
	if fine: # Oberkante schliesst das Blatt
		for y: float in [-1.0, 1.0]:
			var nn := t.basis * V(-0.3, y, 0)
			m._flat([t * V(0, y * 0.11, 0.045), t * V(0, y * 0.11, -0.045), t * V(0.17, y * 0.12, -0.035), t * V(0.17, y * 0.12, 0.035)], nn, dark)
			m._flat([t * V(0.17, y * 0.12, 0.035), t * V(0.17, y * 0.12, -0.035), t * V(0.3, y * 0.33, -0.02), t * V(0.3, y * 0.33, 0.02)], nn, dark)


## Blattgruen, Spitzkapuze, heller Langbogen
func _archer(hair := Color("ffd84a"), named := false) -> void:
	if not named: # die Bogenschuetzen selbst, hier unten steht nur noch Sileths Gestalt
		return _leaf_archer()
	var green := Color("1cbc48")
	var deep := Color("0c7a3a")
	var lime := Color("b8f060")
	var ivory := Color("fff3c0")
	hip = 0.86
	sho = 1.4
	leg(-1, 0.1, 0.085, deep, LEATHER, 0.06)
	leg(1, 0.1, 0.085, deep, LEATHER, -0.05)
	up([[0.56, 0.27, 0.23, ivory], [0.62, 0.26, 0.22, ivory], [0.621, 0.26, 0.22, green], [1.0, 0.155, 0.13, green], [1.02, 0.165, 0.14, GOLD], [1.07, 0.165, 0.14, GOLD], [1.071, 0.155, 0.13, green], [1.28, 0.2, 0.15, green], [1.42, 0.16, 0.12, green], [1.5, 0.08, 0.08, green]], 8)
	cape(1.5, 0.45, 0.25, 0.4, 0.85, green, ivory, 0.56, 7)
	arm(-1, V(-0.22, 1.36, 0), V(-0.36, 1.14, -0.02), V(-0.3, 1.1, 0.26), 0.07, ivory, LEATHER, SKIN, true)
	# Pfeil in der Hand
	var ad := V(0.1, 0.9, 0.42).normalized()
	pole(V(-0.3, 1.1, 0.28) - ad * 0.3, V(-0.3, 1.1, 0.28) + ad * 0.5, 0.016, WOOD)
	leaf(V(-0.3, 1.1, 0.28) + ad * 0.48, ad, 0.14, 0.04, WHITE)
	off()
	arm(1, V(0.22, 1.36, 0), V(0.38, 1.22, 0.06), V(0.46, 1.16, 0.32), 0.07, ivory, LEATHER, SKIN)
	bow(V(0.47, 1.16, 0.35), V(0.42, 0.86, 0.28).normalized(), V(0.55, -0.45, 0.6).normalized(), 0.98, ivory, GOLD, WHITE, 0.05)
	# Koecher mit weissen Federn
	m.tube([V(0.14, 1.0, -0.26), V(-0.1, 1.46, -0.25)], [0.07, 0.085], LEATHER, 5)
	for i in 3:
		var f := V(-0.12 - 0.05 * (i - 1), 1.5, -0.25 + 0.04 * (i % 2))
		lock(f + V(-0.05, 0.2, 0), f, 0.045, WHITE, WHITE)
	# Blattmantel: grosse Blaetter rund um die Schultern
	for i in 8:
		var w := (i + 0.5) * TAU / 8
		var q := V(sin(w), 0, cos(w) * 0.85)
		var x := V(cos(w), 0, -sin(w) * 0.85) * 0.13
		var c := green if i % 2 else ivory
		both([V(q.x * 0.1, 1.55, q.z * 0.1), V(q.x * 0.26, 1.44, q.z * 0.26) + x, V(q.x * 0.47, 1.23, q.z * 0.47), V(q.x * 0.26, 1.44, q.z * 0.26) - x], (q + V(0, 0.9, 0)).normalized(), c, deep)
	var h := V(0, 1.7, 0.03)
	head(h, 0.145, SKIN.lightened(0.18), SKIN.lightened(0.18) if named else Color("1d6a38"))
	if named:
		for q: Array in [[0.034, 0.038, 0.0, Color("fdfdff")], [0.022, 0.034, 0.004, Color("1f8a6a")], [0.01, 0.018, 0.008, Color("10261c")]]:
			for x: float in [-1.0, 1.0]:
				m.disc(h + V(x * 0.054, 0.008, 0.142 + q[2]), V(x * 0.3, 0.05, 1), q[0], q[1], q[3], 6)
		for x: float in [-1.0, 1.0]: # besorgte Brauen
			m._flat([h + V(x * 0.018, 0.066, 0.152), h + V(x * 0.09, 0.05, 0.134), h + V(x * 0.09, 0.036, 0.135), h + V(x * 0.018, 0.052, 0.154)], V(0, 0, 1), Color("8a93a8"))
		m._flat([h + V(-0.022, -0.078, 0.142), h + V(0.022, -0.078, 0.142), h + V(0.014, -0.09, 0.14), h + V(-0.014, -0.09, 0.14)], V(0, 0, 1), Color("a8564e"))
	hood(h, 0.145, hair, [[h + V(0, -0.25, -0.04), 0.18, 0.18, hair], [h + V(0, -0.75, -0.2), 0.1, 0.2, hair.darkened(0.15), 0, 0.12]], 0.8)
	for s: float in [-1.0, 1.0]:
		# lange spitze Ohren
		m.loft([[h + V(s * 0.12, -0.01, 0.03), 0.035, 0.05, SKIN], [h + V(s * 0.38, 0.13, -0.05), 0, 0, SKIN.lightened(0.15)]], 4, false, Vector3.BACK, 0, TAU, 0, false)
	# Krone aus aufrechten Blaettern
	for i in 5:
		var w := (i - 2) * 0.62
		var q := V(sin(w), 0, cos(w))
		var x := V(cos(w), 0, -sin(w)) * 0.065
		var f := h + V(0, 0.07, 0) + q * 0.165
		var top := 0.34 - 0.06 * absf(i - 2)
		both([f, f + x + V(0, top * 0.45, 0) + q * 0.03, f + V(0, top, 0) + q * 0.02, f - x + V(0, top * 0.45, 0) + q * 0.03], (q + V(0, 0.35, 0)).normalized(), green if i % 2 else lime, green)


## Blattgruen, Blattkrone, heller Langbogen. Krone, Kapuze oder Reif, dazu offenes Haar oder Zopf.
func _leaf_archer() -> void:
	var green := Color("1cbc48")
	var deep := Color("0c7a3a")
	var lime := Color("b8f060")
	var ivory := Color("fff3c0")
	var skin := SKIN.lightened(0.18)
	var hair := Color("ffdc6a")
	hip = 0.86
	sho = 1.4
	mark(CLOTH)
	for s: float in [-1.0, 1.0]:
		limb_leg(s, 0.1, 0.088, deep, LEATHER.lightened(0.08), LEATHER, 0.06 if s < 0 else -0.05)
	# Rock aus spitzen Blattbahnen ueber hellem Unterkleid
	up([[0.55, 0.265, 0.225, ivory], [0.8, 0.21, 0.175, ivory]], seg(6, 8))
	up([[0.6, 0.285, 0.245, green.lightened(0.1), 0, 0.13], [0.8, 0.225, 0.19, green, 0, 0.04], [1.01, 0.155, 0.13, green]], seg(8, 12))
	m.bumps = [[V(0.08, 1.26, 0.14), 0.1, V(0, 0, 0.025)], [V(-0.08, 1.26, 0.14), 0.1, V(0, 0, 0.025)]]
	up([[1.01, 0.155, 0.13, green], [1.28, 0.205, 0.155, green], [1.42, 0.16, 0.12, green], [1.5, 0.08, 0.08, green]], 8)
	m.bumps = []
	mark()
	up([[1.0, 0.172, 0.147, GOLD.darkened(0.1)], [1.06, 0.168, 0.143, GOLD]], seg(6, 8))
	m.disc(V(0, 1.03, 0.156), Vector3.BACK, 0.045, 0.045, Color("8dffc8"), 4)
	mark(CLOTH)
	cape(1.5, 0.45, 0.25, 0.4, 0.85, green, ivory, 0.56, seg(6, 8), 0.0, 0.1)
	arm_on()
	var g := V(-0.3, 1.1, 0.26)
	var ad := V(0.1, 0.9, 0.42).normalized()
	limb_arm(-1, V(-0.22, 1.36, 0), V(-0.36, 1.14, -0.02), g, 0.075, ivory, LEATHER, skin, ad)
	mark()
	shaft(g, ad, WOOD, WHITE)
	off()
	mark(CLOTH)
	var bd := V(0.42, 0.86, 0.28).normalized()
	limb_arm(1, V(0.22, 1.36, 0), V(0.38, 1.22, 0.06), V(0.46, 1.16, 0.32), 0.075, ivory, LEATHER, skin, bd)
	mark()
	bow(V(0.47, 1.16, 0.35), bd, V(0.55, -0.45, 0.6).normalized(), 0.98, ivory, GOLD, WHITE, 0.05)
	quiver(V(0.14, 0.98, -0.3), V(-0.12, 1.46, -0.31), 0.082, LEATHER, GOLD, WHITE, 3)
	# Blattmantel: grosse Blaetter mit Mittelrippe rund um die Schultern
	mark(CLOTH)
	for i in 8:
		var w := (i + 0.5) * TAU / 8
		var q := V(sin(w), 0, cos(w) * 0.85)
		var x := V(cos(w), 0, -sin(w) * 0.85) * 0.14
		var c := green if i % 2 else ivory
		var top := V(q.x * 0.1, 1.55, q.z * 0.1)
		var tip := V(q.x * 0.47, 1.21, q.z * 0.47)
		var mid := V(q.x * 0.27, 1.46, q.z * 0.27)
		for s: float in [-1.0, 1.0]:
			var e := V(q.x * 0.27, 1.415, q.z * 0.27) + x * s
			m._flat([top, e, tip, mid], (q + V(0, 0.9, 0) + x * s * 4.0).normalized(), c if s > 0 else c.darkened(0.09))
		if fine and i % 2 == 0:
			m._flat([top, mid + x, tip, mid - x], -(q + V(0, 0.9, 0)).normalized(), deep)
	mark(FLESH)
	var h := V(0, 1.7, 0.03)
	var r := 0.147
	skull(h, r, skin, Color("1d6a38"), 0.9)
	for s: float in [-1.0, 1.0]:
		# lange spitze Ohren
		m.loft([[h + V(s * 0.12, -0.02, 0.03), 0.035, 0.05, skin], [h + V(s * 0.25, 0.05, 0.0), 0.02, 0.04, skin], [h + V(s * 0.39, 0.15, -0.06), 0, 0, skin.lightened(0.1)]], 4, false, Vector3.BACK, 0, TAU, 0, false)
	mark(FUR)
	hood(h, r, hair, [[h + V(0, -0.2, -0.04), 0.165, 0.17, hair]], 0.85)
	for s: float in [-1.0, 1.0]: # Straehnen rahmen das Gesicht
		lock(h + V(s * 0.09, 0.1, 0.13), h + V(s * 0.15, -0.24, 0.12), 0.05, hair, hair.darkened(0.12))
	mark(FUR, 1, 4)
	m.panel([[h + V(0, -0.2, -0.04), 0.165, 0.17, hair], [h + V(0, -0.4, -0.1), 0.17, 0.19, hair.darkened(0.08), 0, 0.08], [h + V(0, -0.72, -0.2), 0.1, 0.17, hair.darkened(0.18), 0, 0.14]], 1.5, TAU - 1.5, seg(4, 6), 0.0, false)
	mark(FUR, 1, 5)
	m.tube([h + V(0, -0.1, -0.18), h + V(-0.05, -0.36, -0.3), h + V(-0.09, -0.7, -0.4)], [0.08, 0.07, 0.0], [hair, hair, hair.darkened(0.2)], 5, false)
	mark(PLAIN, 1, 5)
	m.tube([h + V(-0.045, -0.34, -0.29), h + V(-0.055, -0.4, -0.31)], [0.082, 0.078], GOLD, 5, false)
	# Krone aus aufrechten Blaettern, sie bleibt das Zeichen der Elfen
	mark(SOFT)
	for i in 5:
		var w := (i - 2) * 0.62
		var q := V(sin(w), 0, cos(w))
		var x := V(cos(w), 0, -sin(w)) * 0.065
		var f := h + V(0, 0.07, 0) + q * 0.165
		var top := 0.34 - 0.06 * absf(i - 2)
		var c := green if i % 2 else lime
		both([f, f + x + V(0, top * 0.45, 0) + q * 0.03, f + V(0, top, 0) + q * 0.02, f - x + V(0, top * 0.45, 0) + q * 0.03], (q + V(0, 0.35, 0)).normalized(), c, green)
	mark()
	m.panel([[h + V(0, 0.055, -0.005), 0.17, 0.174, GOLD], [h + V(0, 0.095, -0.005), 0.17, 0.174, GOLD]], -PI, PI, 8, 0.004, false)
	# Zweite Blattreihe am Hinterkopf oder rote Beeren
	mark(SOFT, 0, 4)
	for i in 3:
		var w := PI + (i - 1) * 0.6
		var q := V(sin(w), 0, cos(w))
		lock(h + V(0, 0.08, 0) + q * 0.16, h + V(0, 0.3, 0) + q * 0.25, 0.07, lime, green)
	mark(PLAIN, 0, 3)
	if fine:
		for s: float in [-1.0, 1.0]:
			m.ball(h + V(s * 0.09, 0.09, 0.155), Vector3.ONE * 0.03, Color("e83a3a"), 4, 2)
	mark()


func beast_leg(s: float, x: float, r: float, fur: Color, paw: Color, z := 0.0, cloth := Color(0, 0, 0, 0)) -> void:
	k.limb = Vector2(s, hip)
	var c := cloth if cloth.a > 0 else fur
	m.loft([[V(s * x * 0.8, hip + 0.04, -0.03), r, r * 1.15, c], [V(s * x, hip * 0.6, 0.11 + z), r * 0.72, r * 0.8, c], [V(s * x * 1.05, hip * 0.3, -0.08 + z), r * 0.45, r * 0.5, fur], [V(s * x * 1.1, 0.06, 0.0 + z), r * 0.45, r * 0.5, paw]], 5, false, Vector3.BACK, 0, TAU, 0, false)
	m.loft([[V(s * x * 1.1, 0.055, z - 0.06), r * 0.5, 0.055, paw], [V(s * x * 1.15, 0.045, z + 0.2), r * 0.55, 0.045, paw]], 4, false, Vector3.UP, PI / 4, TAU + PI / 4)
	off()


## Tierbein mit Keule, Sprunggelenk und Pfote mit Zehen. cloth = Hosenbein bis zum Knie.
func paw_leg(s: float, x: float, r: float, fur: Color, paw: Color, z := 0.0, cloth := Color(0, 0, 0, 0), claw := Color(0, 0, 0, 0)) -> void:
	k.limb = Vector2(s, hip)
	var c := cloth if cloth.a > 0 else fur
	var sides := seg(5, 6)
	var kn := V(s * x, hip * 0.58, hip * 0.14 + z)
	# Ein Stueck von der Huefte bis zur Fessel, damit das Knie nie aufklafft
	m.loft([[V(s * x * 0.8, hip + 0.05, -0.03), r * 1.05, r * 1.2, c], [V(s * x * 0.95, hip * 0.8, 0.02 + z * 0.5), r * 1.02, r * 1.12, c], [kn, r * 0.8, r * 0.88, c], [V(s * x * 1.02, hip * 0.46, z), r * 0.64, r * 0.7, fur], [V(s * x * 1.05, hip * 0.28, z - hip * 0.08), r * 0.46, r * 0.54, fur], [V(s * x * 1.1, 0.06, -0.01 + z), r * 0.46, r * 0.5, paw]], sides, false, Vector3.BACK, 0, TAU, 0, false)
	m.loft([[V(s * x * 1.1, 0.05, z - 0.07), r * 0.42, 0.05, paw], [V(s * x * 1.13, 0.06, z + 0.06), r * 0.62, 0.065, paw], [V(s * x * 1.16, 0.035, z + 0.2), r * 0.5, 0.036, paw]], 4, false, Vector3.UP, PI / 4, TAU + PI / 4)
	if fine and claw.a > 0:
		for i in 3:
			lock(V(s * x * 1.16 + (i - 1) * r * 0.38, 0.045, z + 0.18), V(s * x * 1.17 + (i - 1) * r * 0.45, 0.012, z + 0.28), 0.02, claw, claw)
	off()


## Ohr als gewoelbtes Blatt mit heller Innenseite. mid = Knick, tip = Spitze
func big_ear(p: Vector3, mid: Vector3, tip: Vector3, w: float, fur: Color, inner: Color, end: Color, fwd := Vector3.BACK) -> void:
	m.loft([[p, w * 0.5, w * 0.36, fur], [mid, w, w * 0.32, fur], [mid.lerp(tip, 0.55), w * 0.84, w * 0.28, fur], [tip, 0, 0, end]], seg(4, 5), false, fwd, 0, TAU, 0, false)
	var x := (tip - p).cross(fwd).normalized()
	var o := x.cross(tip - p).normalized()
	o = o if o.dot(fwd) > 0 else -o
	var up_f := w * 0.36 + 0.008
	m._flat([p.lerp(mid, 0.25) + o * up_f, mid + x * w * 0.55 + o * up_f, mid.lerp(tip, 0.75) + o * up_f * 0.9, mid - x * w * 0.55 + o * up_f], (o + V(0, 0.1, 0)).normalized(), inner)


## Sonnengelb, Riesenohren, sehr langer Speer mit Wimpel. Fell, Ohrhaltung und Ausruestung wechseln.
func _hare() -> void:
	var yellow := Color("ffc92a")
	var fur := Color("d8a868")
	var light := Color("fff0d0")
	var amber := Color("d87c10")
	hip = 0.78
	sho = 1.26
	mark(FUR)
	for s: float in [-1.0, 1.0]:
		paw_leg(s, 0.12, 0.125, fur, light, 0.06 if s < 0 else -0.05)
	# Wams mit Zackensaum, Weste mit Schnuerung
	mark(SOFT)
	up([[0.58, 0.275, 0.245, amber, 0, 0.09], [0.67, 0.255, 0.225, amber, 0, 0.05], [0.67, 0.255, 0.225, yellow, 0, 0.05], [0.9, 0.165, 0.145, yellow]], seg(8, 12))
	m.bumps = [[V(0, 1.14, 0.15), 0.12, V(0, 0, 0.03)]]
	up([[0.9, 0.165, 0.145, yellow], [1.16, 0.21, 0.16, yellow], [1.3, 0.14, 0.12, yellow], [1.38, 0.08, 0.08, light]], 8)
	m.bumps = []
	mark()
	up([[0.88, 0.186, 0.165, LEATHER], [0.955, 0.184, 0.163, LEATHER]], seg(6, 8))
	m.disc(V(0, 0.918, 0.176), Vector3.BACK, 0.045, 0.045, GOLD, 4, PI / 4)
	if fine:
		for y: float in [1.02, 1.09, 1.16]:
			m._flat([V(-0.035, y - 0.012, 0.193), V(0.035, y + 0.012, 0.193), V(0.035, y + 0.028, 0.193), V(-0.035, y + 0.004, 0.193)], Vector3.BACK, light)
	# Schultertasche mit Riemen oder Fernrohr am Guertel
	mark(PLAIN, 0, 4)
	m.strip([V(-0.15, 1.3, 0.1), V(-0.05, 1.15, 0.195), V(0.08, 1.0, 0.185), V(0.17, 0.88, 0.12)], [V(-0.2, 0.5, 1), V(0, 0.1, 1), V(0.2, 0, 1), V(0.6, 0, 1)], 0.045, LEATHER)
	pouch(V(0.2, 0.78, 0.06), 0.17, LEATHER.lightened(0.18))
	mark(PLAIN, 0, 5)
	m.tube([V(-0.17, 0.92, 0.1), V(-0.2, 0.78, 0.13), V(-0.2, 0.78, 0.13), V(-0.23, 0.64, 0.16)], [0.036, 0.036, 0.05, 0.05], [LEATHER, LEATHER, GOLD, GOLD], 5)
	# Halstuch mit Knoten und Zipfel im Nacken
	mark(SOFT)
	up([[1.2, 0.25, 0.21, amber, 0.01, 0.07], [1.32, 0.165, 0.145, Color("ff9a1a"), 0.01, 0.05], [1.38, 0.09, 0.09, amber, 0.01]], seg(8, 10))
	both([V(-0.05, 1.29, -0.14), V(0.05, 1.29, -0.14), V(0.1, 1.02, -0.26), V(-0.03, 1.08, -0.24)], V(0, 0.2, -1), Color("ff9a1a"), amber)
	mark(FUR)
	arm_on()
	var g := V(-0.32, 1.02, 0.28)
	var a := V(-0.32, 0.12, 0.2)
	var b := V(-0.32, 2.55, 0.42)
	limb_arm(-1, V(-0.21, 1.22, 0), V(-0.35, 1.02, 0), g, 0.075, yellow, fur, light, b - a, 1.0, false)
	mark()
	pole(a, b, 0.03, WOOD)
	leaf(b, (b - a).normalized(), 0.44, 0.09, WHITE)
	m.tube([b - (b - a).normalized() * 0.08, b + (b - a).normalized() * 0.05], [0.045, 0.036], GOLD, 5, false)
	mark(SOFT)
	for q: Array in [[0.0, yellow], [-0.17, amber]]:
		both([b + V(0, -0.04 + q[0], 0), b + V(0, -0.21 + q[0], -0.015), b + V(-0.36, -0.23 + q[0] * 0.8, -0.27), b + V(-0.27, -0.13 + q[0] * 0.85, -0.2), b + V(-0.38, -0.05 + q[0] * 0.8, -0.3)], V(-0.6, 0.3, 0.75).normalized(), q[1], q[1])
	off()
	mark(FUR)
	limb_arm(1, V(0.21, 1.22, 0), V(0.36, 1.02, -0.02), V(0.3, 0.98, 0.22), 0.075, yellow, fur, light, V(1, 0, 0), 1.0, false)
	mark()
	m.ball(V(0, 0.78, -0.25), Vector3.ONE * 0.105, WHITE, seg(5, 6), 3)
	var from := k.v.size()
	# Kopf mit Backen, Schnauze, Nase, Schneidezaehnen
	mark(FUR)
	var h := V(0, 1.53, 0.05)
	m.bumps = []
	for s: float in [-1.0, 1.0]:
		m.bumps.append([h + V(s * 0.075, -0.05, 0.15), 0.06, V(s * 0.018, 0, 0.03)])
	m.loft([[h + V(0, 0.0, -0.18), 0, 0, fur], [h + V(0, 0.03, -0.09), 0.145, 0.145, fur], [h + V(0, 0.03, 0.03), 0.157, 0.15, [fur, light]], [h + V(0, -0.01, 0.13), 0.118, 0.105, [fur, light]], [h + V(0, -0.04, 0.2), 0.06, 0.055, light], [h + V(0, -0.04, 0.225), 0, 0, light]], seg(8, 10), false, Vector3.UP, 0, TAU, 0, false)
	m.bumps = []
	mark()
	m._flat([h + V(-0.034, 0.0, 0.222), h + V(0.034, 0.0, 0.222), h + V(0, -0.035, 0.235)], V(0, 0.2, 1), Color("e0607a"))
	m._flat([h + V(-0.022, -0.075, 0.212), h + V(0.022, -0.075, 0.212), h + V(0.018, -0.12, 0.205), h + V(-0.018, -0.12, 0.205)], V(0, 0, 1), WHITE)
	var way: Array = MIENS[mien]
	eyes(h + V(0, 0.055, 0.142), 0.1, 0.036, 0.042 * way[0], Color("2a1a14"), 0.0, 1.0)
	if mien != "":
		var face := {"at": h, "r": 0.16, "from": from, "to": k.v.size()}
		h_brows(face, 0.5, 0.72, 0.24, Color("7a4a22"), 0.08)
	if fine:
		eyes(h + V(0, 0.07, 0.154), 0.1, 0.012, 0.013, WHITE, 0.0, 1.0)
		for s: float in [-1.0, 1.0]:
			lock(h + V(s * 0.12, 0.0, 0.05), h + V(s * 0.21, -0.09, -0.02), 0.05, light, light)
	mark(FUR)
	var pink := Color("ff9c98")
	var tip := Color("7a4a22")
	big_ear(h + V(-0.06, 0.1, -0.04), h + V(-0.19, 0.42, -0.1), h + V(-0.27, 0.8, -0.2), 0.1, fur, pink, tip)
	mark(FUR, 0, 4)
	big_ear(h + V(0.06, 0.1, -0.04), h + V(0.19, 0.42, -0.1), h + V(0.27, 0.8, -0.2), 0.1, fur, pink, tip)
	mark(FUR, 0, 5) # ein Ohr knickt nach vorn
	big_ear(h + V(0.06, 0.1, -0.04), h + V(0.2, 0.44, -0.08), h + V(0.42, 0.3, 0.14), 0.1, fur, pink, tip)
	mark()


## Silbergrau, weisse Maehne, zwei grosse Aexte. Fell, Schulterstueck, Kopfschmuck und Rueckenlast wechseln.
func _wolf() -> void:
	var fur := Color("8391ad")
	var mane := Color("f0f3f8")
	var dark := Color("48536c")
	var red := Color("dc323e")
	hip = 0.8
	sho = 1.34
	mark(FUR)
	for s: float in [-1.0, 1.0]:
		paw_leg(s, 0.17, 0.15, fur, dark, 0.07 if s < 0 else -0.05, LEATHER.lightened(0.08), BONE)
	# Oberkoerper: Brust, Bauch, breiter Ruecken
	m.bumps = [[V(0.13, 1.24, 0.24), 0.14, V(0, 0, 0.05)], [V(-0.13, 1.24, 0.24), 0.14, V(0, 0, 0.05)], [V(0, 1.02, 0.17), 0.07, V(0, 0, 0.025)]]
	up([[0.93, 0.205, 0.175, fur, -0.02], [1.05, 0.245, 0.195, [fur.lightened(0.22), fur], 0.0], [1.2, 0.32, 0.235, [fur.lightened(0.22), fur], 0.03], [1.38, 0.27, 0.21, fur, 0.07], [1.5, 0.12, 0.12, fur, 0.12]], seg(8, 10))
	m.bumps = []
	# Roter Schurz mit Zipfeln, Fell und Guertel mit Knochenschliesse
	mark(CLOTH)
	up([[0.58, 0.285, 0.255, red.darkened(0.1), -0.03, 0.12], [0.85, 0.22, 0.19, red, -0.03], [0.94, 0.21, 0.18, red, -0.02]], seg(8, 10))
	mark()
	up([[0.87, 0.24, 0.21, LEATHER, -0.025], [0.96, 0.236, 0.206, LEATHER, -0.02]], seg(6, 8))
	m.disc(V(0, 0.915, 0.196), Vector3.BACK, 0.07, 0.06, BONE, 5)
	m.strip([V(0.21, 1.3, 0.2), V(0.07, 1.16, 0.3), V(-0.1, 1.0, 0.225), V(-0.2, 0.92, 0.13)], [V(0.3, 0.4, 1), V(0.1, 0, 1), V(-0.2, -0.2, 1), V(-0.6, 0, 1)], 0.06, LEATHER)
	for s: float in [-1.0, 1.0]:
		mark(FUR)
		if s < 0:
			arm_on()
		var hand := V(s * 0.52, 0.98, 0.34)
		var d := V(s * 0.38, 0.72, 0.58).normalized()
		limb_arm(s, V(s * 0.34, 1.3, 0.04), V(s * 0.5, 1.02, 0.02), hand, 0.12, fur, fur, dark, d, 0.95, false)
		mark()
		var el := V(s * 0.5, 1.02, 0.02)
		m.loft([[el.lerp(hand, 0.2), 0.122, 0.122, LEATHER], [el.lerp(hand, 0.72), 0.096, 0.096, LEATHER.lightened(0.08)]], seg(5, 6), false, Vector3.UP, 0, TAU, 0, false)
		pole(hand - d * 0.22, hand + d * 0.68, 0.034, WOOD)
		mark(METAL)
		axe_head(hand + d * 0.55, d, V(s * 0.75, -0.6, 0.2), 0.37, 0.52, STEEL.darkened(0.12), WHITE, 0.05)
		if fine: # Dorn am Axtruecken
			var o := V(s * 0.75, -0.6, 0.2)
			o = (o - d * o.dot(d)).normalized()
			lock(hand + d * 0.55, hand + d * 0.57 - o * 0.16, 0.045, STEEL.darkened(0.12), WHITE)
		off()
	# Maehne: Kragen und zwei Kraenze heller Zotten
	mark(SOFT)
	up([[1.24, 0.3, 0.25, mane.darkened(0.12), 0.05], [1.42, 0.3, 0.25, mane, 0.07], [1.56, 0.14, 0.14, mane, 0.1]], seg(7, 9))
	for i in seg(10, 12):
		var t := (i + 0.5) * TAU / seg(10, 12)
		var q := V(sin(t), 0, cos(t))
		lock(V(q.x * 0.27, 1.38, 0.06 + q.z * 0.21), V(q.x * 0.5, 1.17 + 0.05 * (i % 2), 0.04 + q.z * 0.4), 0.115, mane, mane.darkened(0.2))
	for i in 7:
		var t := PI * 0.5 + (i + 0.5) * PI / 7
		var q := V(sin(t), 0, cos(t))
		lock(V(q.x * 0.13, 1.62, 0.1 + q.z * 0.1), V(q.x * 0.3, 1.5 + 0.04 * (i % 2), 0.02 + q.z * 0.3), 0.105, WHITE, mane)
	mark(FUR)
	var h := V(0, 1.66, 0.22)
	wolf_mask(h, 0.142, fur, mane, dark, glow(Color("ffd21e")))
	m.tube([V(0, 0.9, -0.16), V(0.05, 0.8, -0.38), V(0.1, 0.62, -0.54), V(0.13, 0.42, -0.56)], [0.06, 0.115, 0.1, 0.0], [fur, fur, fur, mane], 5, false)
	# Schulterstueck aus Eisen, sonst Zoepfe mit Perlen
	mark(METAL, 0, 4)
	plated(1.0, V(0.33, 1.42, 0.05), V(0.17, 0.13, 0.18), [Color("7c8398")], LEATHER, 0.45)
	m.spike(V(0.4, 1.5, 0.05), V(0.5, 1.7, 0.04), 0.045, BONE, 4)
	mark(SOFT, 0, 5)
	for s: float in [-1.0, 1.0]:
		m.tube([h + V(s * 0.12, 0.0, -0.02), h + V(s * 0.2, -0.24, 0.05), h + V(s * 0.2, -0.42, 0.09)], [0.04, 0.036, 0.0], [mane, mane, red], 4, false)
	# Hahnenkamm aus rotem Haar bei jedem Vierten, bei anderen Kriegsbemalung
	mark(SOFT, 1, 0)
	crest([h + V(0, 0.13, 0.06), h + V(0, 0.16, -0.04), h + V(0, 0.1, -0.14), h + V(0, -0.02, -0.2)], [0.05, 0.14, 0.15, 0.1], 0.035, red, red.lightened(0.15))
	mark(SOFT, 1, 5)
	m.strip([h + V(0, 0.118, 0.07), h + V(0, 0.054, 0.137), h + V(0, 0.03, 0.21)], [V(0, 0.8, 0.5), V(0, 0.9, 0.4), V(0, 1, 0.2)], [0.02, 0.05, 0.03], red)
	# Beutel und Trinkhorn hinten am Guertel
	if fine:
		mark(PLAIN, 2, 4)
		m.horn(V(-0.2, 0.9, -0.16), V(-0.26, 0.74, -0.2), V(-0.18, 0.62, -0.24), 0.055, BONE, 5)
	mark()


func wolf_head(h: Vector3, r: float, fur: Color, light: Color, dark: Color) -> void:
	m.loft([[h + V(0, 0, -0.9) * r, 0.5 * r, 0.6 * r, fur], [h + V(0, 0.05, -0.2) * r, 1.0 * r, 1.0 * r, fur], [h + V(0, -0.02, 0.6) * r, 0.75 * r, 0.75 * r, [fur, light]], [h + V(0, -0.2, 1.1) * r, 0.42 * r, 0.42 * r, [fur, light]], [h + V(0, -0.22, 1.85) * r, 0.28 * r, 0.28 * r, [Color("1c1a22"), light]]], 8, false, Vector3.UP)
	eyes(h + V(0, 0.32, 0.72) * r, 0.45 * r, 0.2 * r, 0.13 * r, glow(Color("ffd21e")), 0.3, 0.8)
	for s: float in [-1.0, 1.0]:
		m.loft([[h + V(s * 0.55, 0.6, -0.2) * r, 0.42 * r, 0.24 * r, fur], [h + V(s * 0.95, 1.95, -0.35) * r, 0, 0, dark]], 4, false, Vector3.BACK, PI / 4, TAU + PI / 4, 0, false)


## Wolfskopf: Stirn, Lefzen, Fang mit Zaehnen, Backenfell und Ohren mit dunklem Innern
func wolf_mask(h: Vector3, r: float, fur: Color, light: Color, dark: Color, eye: Color) -> void:
	m.bumps = [[h + V(0, 0.62, 0.45) * r, 0.5 * r, V(0, 0.1, 0.1) * r]]
	for s: float in [-1.0, 1.0]:
		m.bumps.append([h + V(s * 0.5, 0.28, 0.72) * r, 0.28 * r, V(-s * 0.06, -0.04, -0.12) * r, dark])
	m.loft([[h + V(0, 0.05, -0.95) * r, 0.5 * r, 0.55 * r, fur], [h + V(0, 0.08, -0.25) * r, 1.0 * r, 0.98 * r, fur], [h + V(0, 0.04, 0.45) * r, 0.86 * r, 0.82 * r, [fur, light]], [h + V(0, -0.14, 0.95) * r, 0.5 * r, 0.46 * r, [fur, light]], [h + V(0, -0.2, 1.75) * r, 0.3 * r, 0.28 * r, [fur, light]]], seg(8, 10), false, Vector3.UP)
	m.bumps = []
	m.ball(h + V(0, -0.06, 1.86) * r, V(0.19, 0.15, 0.16) * r, Color("1c1a22"), 5, 2)
	eyes(h + V(0, 0.27, 0.92) * r, 0.46 * r, 0.22 * r, 0.14 * r, eye, 0.35, 0.8)
	# Maulspalte und Reisszaehne
	for s: float in [-1.0, 1.0]:
		m.strip([h + V(s * 0.17, -0.42, 1.84) * r, h + V(s * 0.4, -0.38, 1.2) * r, h + V(s * 0.56, -0.26, 0.85) * r], [V(s, -0.3, 0.3), V(s, -0.3, 0), V(s, -0.3, 0)], 0.09 * r, Color("3a1a24"))
		if fine:
			lock(h + V(s * 0.24, -0.36, 1.66) * r, h + V(s * 0.27, -0.66, 1.68) * r, 0.075 * r, WHITE, WHITE)
		lock(h + V(s * 0.8, -0.05, 0.1) * r, h + V(s * 1.35, -0.75, -0.35) * r, 0.4 * r, light, fur)
		var a := h + V(s * 0.55, 0.65, -0.2) * r
		var t := h + V(s * 0.95, 1.95, -0.35) * r
		m.loft([[a, 0.44 * r, 0.26 * r, fur], [t, 0, 0, dark]], 4, false, Vector3.BACK, PI / 4, TAU + PI / 4, 0, false)
		m._flat([a + V(-s * 0.18, 0.2, 0.24) * r, a + V(s * 0.24, 0.2, 0.22) * r, a.lerp(t, 0.78) + V(0, 0, 0.08) * r], V(0, 0.2, 1), dark)


## Dunkles Tuerkis, Kapuze mit Ohren, zwei Dolche, Ringelschwanz. Fell, Maske, Kapuze und Wurfmesser wechseln.
func _cat() -> void:
	var teal := Color("0094a0")
	var deep := Color("045c70")
	var mint := Color("4af0dc")
	var fur := Color("f59a34")
	var stripe := Color("8a3e14")
	hip = 0.74
	sho = 1.2
	mark(FUR)
	for s: float in [-1.0, 1.0]:
		paw_leg(s, 0.14, 0.115, fur, WHITE, 0.1 if s < 0 else -0.08, deep)
	# Enger Anzug mit gekreuzten Riemen, breite Schaerpe mit Enden
	mark(CLOTH)
	m.bumps = [[V(0, 1.1, 0.16), 0.12, V(0, 0, 0.025)]]
	up([[0.62, 0.205, 0.185, deep], [0.86, 0.155, 0.14, deep], [1.12, 0.195, 0.155, deep.lightened(0.06), 0.04], [1.28, 0.12, 0.11, teal, 0.07]], seg(7, 8))
	m.bumps = []
	mark(SOFT)
	up([[0.82, 0.182, 0.167, mint.darkened(0.12)], [0.915, 0.18, 0.165, mint, 0.005]], seg(6, 8))
	both([V(0.06, 0.86, 0.17), V(0.14, 0.86, 0.14), V(0.17, 0.52, 0.24), V(0.11, 0.46, 0.27), V(0.05, 0.54, 0.26)], V(0.3, 0.1, 1), mint, teal)
	mark()
	for s: float in [-1.0, 1.0]:
		m.strip([V(s * 0.15, 1.25, 0.12), V(s * 0.02, 1.08, 0.228), V(-s * 0.14, 0.92, 0.13)], [V(s * 0.2, 0.5, 1), Vector3.BACK, V(-s * 0.5, 0, 1)], 0.04, LEATHER)
	m.disc(V(0, 1.075, 0.238), Vector3.BACK, 0.038, 0.038, GOLD, 4)
	mark(CLOTH)
	cape(1.34, 0.42, 0.25, 0.45, 0.95, teal, mint, 0.55, seg(7, 8), 0.05, 0.13)
	for s: float in [-1.0, 1.0]:
		mark(FUR)
		if s < 0:
			arm_on()
		var hand := V(s * 0.48, 1.06, 0.3)
		var el := V(s * 0.4, 1.0, 0.04)
		var d := V(s * 0.72, 0.42, 0.55).normalized()
		limb_arm(s, V(s * 0.21, 1.17, 0.05), el, hand, 0.072, deep, fur, WHITE, d, 1.0, false)
		mark()
		m.tube([el.lerp(hand, 0.35), el.lerp(hand, 0.72)], [0.072, 0.06], LEATHER, 5, false)
		blade(hand, d, d.cross(V(0, 1, 0)).normalized(), 0.5, 0.06, WHITE, GOLD, LEATHER, 0.08)
		off()
	# Kopf: Backen, kurze Schnauze, Schnurrhaare
	mark(FUR)
	var h := V(0, 1.48, 0.12)
	m.bumps = []
	for s: float in [-1.0, 1.0]:
		m.bumps.append([h + V(s * 0.05, -0.045, 0.13), 0.05, V(s * 0.012, 0, 0.03)])
	m.loft([[h + V(0, 0.0, -0.1), 0, 0, fur], [h + V(0, 0.005, 0.03), 0.158, 0.142, [fur, WHITE]], [h + V(0, -0.01, 0.1), 0.118, 0.105, [fur, WHITE]], [h + V(0, -0.035, 0.155), 0.05, 0.045, WHITE], [h + V(0, -0.035, 0.17), 0, 0, WHITE]], seg(8, 10), false, Vector3.UP, 0, TAU, 0, false)
	m.bumps = []
	mark()
	m._flat([h + V(-0.026, -0.008, 0.178), h + V(0.026, -0.008, 0.178), h + V(0, -0.038, 0.19)], V(0, 0.2, 1), Color("e05a6a"))
	var gleam := glow(Color("c8ff3a"))
	for s: float in [-1.0, 1.0]:
		m.disc(h + V(s * 0.072, 0.045, 0.14), V(s * 0.5, 0.15, 1), 0.044, 0.034, gleam, 4, PI / 4 - s * 0.3)
		if fine:
			m.disc(h + V(s * 0.07, 0.045, 0.149), V(s * 0.5, 0.15, 1), 0.011, 0.034, NIGHT, 4)
			for y: float in [-0.03, -0.055]:
				both([h + V(s * 0.05, y - 0.005, 0.155), h + V(s * 0.05, y + 0.005, 0.155), h + V(s * 0.21, y * 1.6 + 0.02, 0.1)], V(0, 0, 1), WHITE, WHITE)
	# Streifen auf der Stirn oder dunkle Augenbinde
	mark(FUR, 1, 4)
	for x: float in [-0.045, 0.0, 0.045]:
		m._flat([h + V(x - 0.013, 0.138, 0.045), h + V(x + 0.013, 0.138, 0.045), h + V(x * 0.8, 0.075, 0.122)], V(0, 0.8, 0.6), stripe)
	mark(PLAIN, 1, 2)
	m.panel([[h + V(0, 0.018, 0.0), 0.165, 0.133, deep], [h + V(0, -0.005, 0.0), 0.165, 0.15, deep]], -0.95, 0.95, 5, 0.012, false)
	# Kapuze mit zwei Ohrspitzen, im Nacken ein Zipfel
	mark(CLOTH)
	m.panel([[h + V(0, 0.2, -0.04), 0.0, 0.0, teal], [h + V(0, 0.145, -0.03), 0.13, 0.14, teal], [h + V(0, 0.0, -0.03), 0.192, 0.192, teal], [h + V(0, -0.12, -0.04), 0.17, 0.17, teal], [h + V(0, -0.24, -0.05), 0.275, 0.215, teal, 0, 0.05]], 0.75, TAU - 0.75, seg(7, 8), 0.0, false)
	for s: float in [-1.0, 1.0]:
		m.loft([[h + V(s * 0.11, 0.1, -0.03), 0.09, 0.055, teal], [h + V(s * 0.2, 0.36, -0.06), 0, 0, mint]], 4, false, Vector3.BACK, PI / 4, TAU + PI / 4, 0, false)
		m._flat([h + V(s * 0.06, 0.13, 0.02), h + V(s * 0.16, 0.12, 0.015), h + V(s * 0.175, 0.29, -0.02)], V(0, 0, 1), Color("ffa8a0"))
	mark(SOFT)
	m.strip([h + V(-0.15, -0.13, 0.07), h + V(-0.115, 0.02, 0.115), h + V(-0.1, 0.125, 0.07)], [V(-1, 0, 1), V(-1, 0, 1), V(-0.6, 0.6, 1)], 0.03, mint)
	m.strip([h + V(0.15, -0.13, 0.07), h + V(0.115, 0.02, 0.115), h + V(0.1, 0.125, 0.07)], [V(1, 0, 1), V(1, 0, 1), V(0.6, 0.6, 1)], 0.03, mint)
	mark()
	m.disc(h + V(0, -0.2, 0.13), V(0, 0.4, 1), 0.04, 0.04, GOLD, 5)
	# Wurfmesser oder Seil auf dem Ruecken
	mark(METAL, 2, 4)
	for x: float in [-0.08, 0.0, 0.08]:
		m._flat([V(x - 0.022, 1.18, -0.235), V(x + 0.022, 1.18, -0.235), V(x, 0.98, -0.3)], V(0, 0.2, -1), STEEL)
	mark(FUR)
	m.tube([V(0, 0.76, -0.14), V(0.14, 0.62, -0.44), V(0.36, 0.72, -0.6), V(0.5, 1.0, -0.62), V(0.44, 1.24, -0.6)], [0.05, 0.062, 0.062, 0.062, 0.03], [fur, stripe, fur, stripe, fur], 5)
	mark()


## Menschen-Reiter: Pferd mit blau-weisser Decke, Lanze. Fell, Blesse, Rossstirn, Helmbusch und Gepaeck wechseln.
func _rider() -> void:
	var blue := Color("2a6af2")
	var deep := Color("1a48b8")
	var coat := Color("96562a")
	var hair := Color("3a2018")
	hip = 1.7
	sho = 1.98
	# Vorder- und Hinterbeine schwingen gegenlaeufig, kleiner Winkel um einen hohen Drehpunkt
	mark(FUR)
	for s: float in [-1.0, 1.0]:
		for f: float in [-1.0, 1.0]:
			k.limb = Vector2(f * -0.4 - s * 0.06, hip)
			var z := 0.5 if f > 0 else -0.56
			var bend := 0.05 if f > 0 else -0.09
			m.loft([[V(s * 0.17, 1.0, z), 0.12, 0.17, coat], [V(s * 0.18, 0.56, z + bend), 0.062, 0.082, coat], [V(s * 0.18, 0.3, z + bend * 0.4), 0.044, 0.05, coat], [V(s * 0.18, 0.15, z - 0.02), 0.062, 0.07, WHITE]], seg(4, 5), false, Vector3.BACK, PI / 4, TAU + PI / 4, 0, false)
			m.loft([[V(s * 0.18, 0.15, z - 0.02), 0.064, 0.072, hair], [V(s * 0.18, 0.0, z + 0.05), 0.085, 0.1, hair]], seg(4, 5), false, Vector3.BACK, PI / 4, TAU + PI / 4, 0, false)
	off()
	# Rumpf mit Brust und Kruppe
	m.loft([[V(0, 1.02, -0.88), 0.1, 0.12, coat], [V(0, 1.08, -0.7), 0.27, 0.28, coat], [V(0, 1.03, -0.15), 0.27, 0.27, coat], [V(0, 1.06, 0.4), 0.28, 0.3, coat], [V(0, 1.14, 0.64), 0.2, 0.24, coat], [V(0, 1.2, 0.74), 0.08, 0.1, coat]], 8, false, Vector3.UP, 0, TAU, 0, false)
	# Decke: Dach aus blau-weissen Bahnen, unten in Spitzen, hinten und vorn herabhaengend
	mark(CLOTH)
	var zs := [-0.84, -0.5, -0.18, 0.14, 0.46, 0.68]
	for i in 5:
		var c: Color = blue if i % 2 == 0 else WHITE
		var mid: float = (zs[i] + zs[i + 1]) / 2.0
		for s: float in [-1.0, 1.0]:
			m._flat([V(0, 1.39, zs[i]), V(0, 1.39, zs[i + 1]), V(s * 0.31, 1.2, zs[i + 1]), V(s * 0.31, 1.2, zs[i])], V(s * 0.45, 1, 0).normalized(), c)
			var low := [V(s * 0.31, 1.2, zs[i]), V(s * 0.31, 1.2, zs[i + 1]), V(s * 0.4, 0.62, zs[i + 1]), V(s * 0.42, 0.5, mid), V(s * 0.4, 0.62, zs[i])]
			both(low, V(s, 0.1, 0).normalized(), c, c.darkened(0.4))
	for q: Array in [[-0.84, -1.0, 0.66], [0.68, 1.0, 0.82]]:
		var e: float = q[0] + q[1] * 0.07
		both([V(-0.31, 1.2, q[0]), V(0, 1.39, q[0]), V(0.31, 1.2, q[0]), V(0.36, q[2], e), V(0, q[2] - 0.12, e), V(-0.36, q[2], e)], V(0, 0.2, q[1]).normalized(), blue, blue.darkened(0.4))
	# Hals und Kopf mit Backen, Nuestern und Augen
	mark(FUR)
	m.loft([[V(0, 1.12, 0.5), 0.17, 0.29, coat], [V(0, 1.46, 0.78), 0.115, 0.185, coat], [V(0, 1.74, 0.94), 0.095, 0.13, coat]], seg(6, 7), false, V(0, 0.3, 1), 0, TAU, 0, false)
	m.loft([[V(0, 1.83, 0.86), 0.07, 0.07, coat], [V(0, 1.75, 1.0), 0.112, 0.14, coat], [V(0, 1.63, 1.17), 0.078, 0.09, coat], [V(0, 1.54, 1.3), 0.072, 0.075, coat.darkened(0.25)], [V(0, 1.5, 1.36), 0.045, 0.04, coat.darkened(0.45)]], seg(6, 7), false, Vector3.UP)
	for s: float in [-1.0, 1.0]:
		lock(V(s * 0.06, 1.84, 0.9), V(s * 0.09, 2.03, 0.92), 0.042, coat, hair)
	mark()
	for s: float in [-1.0, 1.0]:
		m.disc(V(s * 0.112, 1.77, 1.05), V(s, 0.2, 0.3), 0.028, 0.03, Color("1a1214"), 5)
	# Zaumzeug mit Zuegeln zur linken Hand
	m.tube([V(0, 1.63, 1.17), V(0, 1.595, 1.215)], [0.092, 0.09], LEATHER, seg(5, 6), false)
	for s: float in [-1.0, 1.0]:
		m.strip([V(s * 0.085, 1.6, 1.2), V(s * 0.15, 1.55, 0.7), V(s * 0.1, 1.6, 0.32)], [V(s, 0.4, 0), V(s, 0.4, 0), V(s, 0.4, 0)], 0.035, LEATHER)
	# Maehne als Kamm, Stirnhaar, Schweif
	mark(HAIR)
	var foot := [V(0, 1.84, 0.93), V(0, 1.74, 0.8), V(0, 1.58, 0.66), V(0, 1.42, 0.5), V(0, 1.36, 0.36)]
	for s: float in [-1.0, 1.0]:
		for i in 4:
			var a: Vector3 = foot[i]
			var b: Vector3 = foot[i + 1]
			var out := V(s, 0.35, -0.2).normalized()
			m._flat([a + V(s * 0.035, 0.09, 0), b + V(s * 0.035, 0.09, -0.02), b + V(s * 0.13, -0.16, 0.0), a + V(s * 0.12, -0.1, 0.02)], out, Color("7a5a3a") if i % 2 else Color("8a6844"))
	lock(V(0, 1.88, 0.92), V(0.02, 1.7, 1.12), 0.06, Color("8a6844"), Color("7a5a3a"))
	m.tube([V(0, 1.2, -0.84), V(0, 1.14, -1.02), V(0.02, 0.85, -1.12), V(0.04, 0.48, -1.08)], [0.05, 0.09, 0.105, 0.0], Color("7a5a3a"), 5, false)
	# Blesse oder staehlerne Rossstirn
	mark(PLAIN, 0, 4)
	m._flat([V(0, 1.915, 1.0), V(0.045, 1.86, 1.075), V(0.035, 1.665, 1.3), V(-0.035, 1.665, 1.3), V(-0.045, 1.86, 1.075)], V(0, 0.7, 0.7), WHITE)
	mark(METAL, 0, 5)
	for s: float in [-1.0, 1.0]:
		m._flat([V(0, 1.925, 0.98), V(0, 1.87, 1.08), V(0, 1.67, 1.305), V(s * 0.07, 1.62, 1.27), V(s * 0.115, 1.79, 1.07), V(s * 0.09, 1.86, 0.98)], V(s * 0.6, 0.7, 0.6), STEEL)
	m.spike(V(0, 1.86, 1.06), V(0, 2.02, 1.21), 0.03, GOLD, 4)
	# Sattel und Reiter mit Beinschienen
	mark()
	m.loft([[V(0, 1.42, -0.3), 0.2, 0.1, LEATHER], [V(0, 1.4, 0.0), 0.19, 0.06, LEATHER], [V(0, 1.44, 0.26), 0.13, 0.1, LEATHER]], 5, false, Vector3.UP)
	mark(METAL)
	for s: float in [-1.0, 1.0]:
		m.loft([[V(s * 0.15, 1.45, 0.0), 0.12, 0.13, deep], [V(s * 0.37, 1.22, 0.2), 0.092, 0.1, deep]], seg(5, 6), false, Vector3.BACK, 0, TAU, 0, false)
		m.loft([[V(s * 0.37, 1.27, 0.2), 0.095, 0.105, STEEL], [V(s * 0.42, 1.0, 0.12), 0.085, 0.09, STEEL], [V(s * 0.425, 0.8, 0.09), 0.055, 0.06, STEEL.darkened(0.15)]], seg(5, 6), false, Vector3.BACK, 0, TAU, 0, false)
		m.loft([[V(s * 0.43, 0.78, 0.02), 0.05, 0.05, STEEL.darkened(0.2)], [V(s * 0.435, 0.77, 0.27), 0.05, 0.03, STEEL.darkened(0.1)]], 4, false, Vector3.UP, PI / 4, TAU + PI / 4)
	mark(CLOTH)
	up([[1.34, 0.29, 0.27, WHITE, -0.02, 0.05], [1.4, 0.275, 0.25, blue, -0.02, 0.05], [1.53, 0.2, 0.17, blue, -0.02]], 8)
	m.bumps = [[V(0.1, 1.78, 0.18), 0.12, V(0, 0, 0.025)], [V(-0.1, 1.78, 0.18), 0.12, V(0, 0, 0.025)]]
	up([[1.53, 0.2, 0.17, blue, -0.02], [1.8, 0.265, 0.185, blue], [1.98, 0.19, 0.145, blue], [2.06, 0.1, 0.1, STEEL]], 8)
	m.bumps = []
	mark()
	up([[1.5, 0.218, 0.187, LEATHER, -0.02], [1.56, 0.216, 0.185, LEATHER, -0.02]], seg(6, 8))
	m._flat([V(0, 1.92, 0.185), V(0.07, 1.8, 0.222), V(0, 1.64, 0.2), V(-0.07, 1.8, 0.222)], V(0, 0.1, 1), WHITE)
	mark(METAL)
	arm_on()
	var g := V(-0.42, 1.62, 0.24)
	var a := V(-0.42, 1.0, 0.1)
	var b := V(-0.42, 3.15, 0.62)
	var d := (b - a).normalized()
	limb_arm(-1, V(-0.28, 1.94, 0), V(-0.42, 1.7, -0.04), g, 0.09, blue, STEEL, STEEL.darkened(0.15), d, 1.0, false)
	mark()
	m.tube([a, a.lerp(b, 0.24), a.lerp(b, 0.24), b], [0.04, 0.045, 0.045, 0.028], [WOOD, WOOD, WHITE, WHITE], 5, false)
	m.tube([a.lerp(b, 0.35), a.lerp(b, 0.42)], [0.125, 0.045], GOLD, seg(6, 7))
	leaf(b, d, 0.32, 0.08, WHITE)
	if fine: # blaues Band schraeg um den Schaft
		for i in 2:
			m.tube([a.lerp(b, 0.55 + 0.14 * i), a.lerp(b, 0.6 + 0.14 * i)], [0.041, 0.039], blue, 5, false)
	mark(SOFT)
	var ff := V(-0.6, 0.3, 0.7).normalized()
	both([b - d * 0.04, b - d * 0.36, b - d * 0.33 + V(-0.4, -0.02, -0.38), b - d * 0.2 + V(-0.28, 0, -0.27), b - d * 0.09 + V(-0.44, 0, -0.42)], ff, blue, blue)
	off()
	mark(METAL)
	limb_arm(1, V(0.28, 1.94, 0), V(0.42, 1.7, 0.02), V(0.2, 1.6, 0.3), 0.09, blue, STEEL, STEEL.darkened(0.15), V(0.4, 0, 1), 1.0, false)
	for s: float in [-1.0, 1.0]:
		plated(s, V(s * 0.285, 2.02, 0), V(0.155, 0.12, 0.16), [STEEL], GOLD, 0.42)
	# Ruecken: kurzer Umhang oder umgehaengter Schild
	mark(CLOTH, 2, 5)
	m.panel([[V(0, 2.03, 0), 0.17, 0.14, WHITE], [V(0, 1.9, 0), 0.26, 0.21, WHITE], [V(0, 1.45, -0.04), 0.31, 0.34, WHITE.darkened(0.06), 0, 0.07]], PI * 0.62, PI * 1.38, 5, 0.02, false)
	mark(METAL, 2, 4)
	m.disc(V(0, 1.76, -0.235), V(0, 0.1, -1), 0.24, 0.24, WHITE, 9)
	m.disc(V(0, 1.76, -0.245), V(0, 0.1, -1), 0.19, 0.19, blue, 9)
	m.disc(V(0, 1.76, -0.255), V(0, 0.1, -1), 0.09, 0.09, GOLD, 4)
	mark(FLESH)
	var h := V(0, 2.22, 0.02)
	skull(h, 0.147, SKIN)
	mark(HAIR, 1, 4)
	moustache(h, 0.147, Color("d8a860"))
	mark(HAIR, 1, 2)
	beard(h, 0.147, Color("d8a860"), 0.05)
	mark(METAL)
	m.panel([[h + V(0, -0.2, -0.03), 0.2, 0.185, STEEL.darkened(0.15)], [h + V(0, -0.1, -0.02), 0.158, 0.165, STEEL.darkened(0.1)], [h + V(0, 0.06, -0.01), 0.16, 0.165, STEEL]], 0.8, TAU - 0.8, seg(6, 7), 0.0, false)
	up([[2.29, 0.172, 0.185, STEEL], [2.4, 0.135, 0.147, STEEL], [2.49, 0.0, 0.0, STEEL.lightened(0.15)]], seg(8, 9))
	mark()
	up([[2.235, 0.184, 0.197, GOLD.darkened(0.1)], [2.3, 0.181, 0.194, GOLD]], seg(8, 9))
	# Federbusch nach hinten oder aufrechter Rosshaarkamm
	mark(SOFT, 0, 4)
	m.tube([V(0, 2.46, 0.02), V(0, 2.63, -0.1), V(0, 2.57, -0.32), V(0, 2.34, -0.44)], [0.03, 0.08, 0.075, 0.0], [blue, blue, blue, WHITE], 5, false)
	mark(SOFT, 0, 5)
	crest([V(0, 2.34, 0.18), V(0, 2.46, 0.08), V(0, 2.49, -0.02), V(0, 2.42, -0.13), V(0, 2.28, -0.2)], [0.05, 0.14, 0.16, 0.15, 0.08], 0.045, blue, WHITE)
	mark()


## Unterhauptmann in Gold und Weiss: riesiger Helmbusch, langer Umhang, breite Schulterplatten
func _captain() -> void:
	var gold := Color("f5b520")
	var deep := Color("b87810")
	var blue := Color("1d4ee6")
	var navy := Color("16389e")
	hip = 0.86
	sho = 1.42
	for s: float in [-1.0, 1.0]:
		limb_leg(s, 0.13, 0.115, navy, gold, deep, 0.06 if s < 0 else -0.05, 0.22)
	# Waffenrock in Falten, darueber Lederstreifen mit Beschlag
	mark(CLOTH)
	up([[0.54, 0.325, 0.285, gold, 0, 0.05], [0.61, 0.315, 0.275, gold, 0, 0.05], [0.61, 0.315, 0.275, WHITE, 0, 0.05], [0.97, 0.2, 0.17, WHITE]], seg(8, 12))
	mark()
	for i in seg(5, 7):
		var w := (i - (seg(5, 7) - 1) / 2.0) * 0.42
		var q := V(sin(w), 0, cos(w) * 0.87)
		var x := V(cos(w), 0, -sin(w) * 0.87) * 0.045
		m._flat([V(0, 0.98, 0) + q * 0.215 - x, V(0, 0.98, 0) + q * 0.215 + x, V(0, 0.74, 0) + q * 0.3 + x, V(0, 0.69, 0) + q * 0.315, V(0, 0.74, 0) + q * 0.3 - x], (q + V(0, 0.2, 0)).normalized(), blue if i % 2 else gold)
	# Brustpanzer mit Muskeln, blauer Guertel
	mark(SOFT)
	m.bumps = [[V(0.1, 1.3, 0.2), 0.12, V(0, 0, 0.04)], [V(-0.1, 1.3, 0.2), 0.12, V(0, 0, 0.04)], [V(0, 1.13, 0.19), 0.07, V(0, 0, 0.025)]]
	up([[1.03, 0.205, 0.175, gold], [1.15, 0.235, 0.19, gold], [1.29, 0.285, 0.215, gold], [1.43, 0.215, 0.165, gold.lightened(0.1)], [1.45, 0.17, 0.14, WHITE], [1.55, 0.11, 0.11, WHITE]], seg(8, 12))
	m.bumps = []
	mark()
	up([[0.955, 0.225, 0.195, blue], [1.045, 0.222, 0.192, blue]], seg(8, 10))
	k.box(V(0, 1.0, 0.2), V(0.11, 0.1, 0.03), gold)
	# Eidstern auf der Brust: weisse Raute mit blauem Kern
	for i in 4:
		var a := i * PI / 2
		var q := V(sin(a), cos(a), 0)
		var o := V(q.y, -q.x, 0)
		m._flat([V(0, 1.27, 0.262) + o * 0.03, V(0, 1.27, 0.25) + q * (0.13 if i % 2 == 0 else 0.1), V(0, 1.27, 0.262) - o * 0.03, V(0, 1.27, 0.27)], V(0, 0.1, 1), WHITE)
	m.disc(V(0, 1.27, 0.274), V(0, 0.1, 1), 0.035, 0.035, blue, 4)
	mark(CLOTH)
	cape(1.55, 0.16, 0.32, 0.56, 0.85, WHITE, gold, 0.54, seg(9, 12), 0.0, 0.07)
	# Kragen des Umhangs, blaues Feld auf dem Ruecken
	m.panel([[V(0, 1.42, -0.01), 0.3, 0.255, blue], [V(0, 1.55, -0.01), 0.17, 0.16, blue]], PI * 0.5, PI * 1.5, 6, 0.03, false)
	mark(METAL)
	arm_on()
	var g := V(-0.42, 1.12, 0.3)
	var d := V(-0.32, 0.88, 0.34).normalized()
	limb_arm(-1, V(-0.31, 1.4, 0), V(-0.45, 1.16, 0), g, 0.105, WHITE, gold, deep, d)
	mark()
	blade(g, d, d.cross(V(0, 0, 1)).normalized(), 1.14, 0.082, WHITE, gold, LEATHER, 0.18)
	if fine: # blaue Hohlkehle
		var n := d.cross(d.cross(V(0, 0, 1))).normalized()
		for s: float in [-1.0, 1.0]:
			m.strip([g + d * 0.16 + n * s * 0.028, g + d * 0.75 + n * s * 0.027], [n * s, n * s], [0.03, 0.012], Color("6fb0ff"))
	off()
	mark(METAL)
	limb_arm(1, V(0.31, 1.4, 0), V(0.47, 1.18, 0), V(0.34, 1.04, 0.24), 0.105, WHITE, gold, deep, V(1, 0, 0))
	mark(SOFT)
	for s: float in [-1.0, 1.0]:
		plated(s, V(s * 0.33, 1.5, 0), V(0.2, 0.15, 0.205), [gold, deep], WHITE, 0.42)
		if fine:
			m.dome(V(s * 0.38, 1.6, 0.0), V(0.05, 0.06, 0.05), blue, 5, 1, Basis(Vector3.BACK, -s * 0.42))
	mark(SOFT)
	var h := V(0, 1.7, 0.03)
	skull(h, 0.155, SKIN)
	mark()
	beard(h, 0.155, Color("7a4a22"), 0.06)
	moustache(h, 0.155, Color("7a4a22"))
	# Helm: Nackenschutz, Wangenklappen, Stirnreif und Glocke
	mark(SOFT)
	m.panel([[h + V(0, -0.2, -0.05), 0.225, 0.22, gold], [h + V(0, -0.1, -0.03), 0.185, 0.19, gold], [h + V(0, 0.06, -0.01), 0.18, 0.185, gold]], 1.25, TAU - 1.25, seg(6, 8), 0.0, false)
	for s: float in [-1.0, 1.0]:
		m._flat([h + V(s * 0.115, 0.06, 0.15), h + V(s * 0.175, 0.06, 0.03), h + V(s * 0.165, -0.11, 0.05), h + V(s * 0.105, -0.16, 0.135)], V(s, 0, 0.6).normalized(), gold.lightened(0.08))
	up([[1.79, 0.187, 0.197, gold], [1.9, 0.155, 0.165, gold], [2.0, 0, 0, gold.lightened(0.1)]], seg(8, 10))
	mark()
	up([[1.735, 0.2, 0.21, WHITE.darkened(0.08), 0.01], [1.795, 0.197, 0.207, WHITE, 0.01]], seg(8, 10))
	m.disc(V(0, 1.79, 0.225), V(0, 0.1, 1), 0.035, 0.05, Color("6fb0ff"), 4)
	# Helmbusch als hoher Faecher von der Stirn bis in den Nacken
	mark(SOFT)
	var n2 := seg(7, 9)
	for i in n2:
		var t := lerpf(-0.75, 2.0, i / (n2 - 1.0))
		var c := V(0, 1.78, 0)
		var a := c + V(0, cos(t) * 0.2, -sin(t) * 0.2)
		var b := c + V(0, cos(t) * 0.52, -sin(t) * 0.54)
		m.loft([[a, 0.045, 0.09, navy], [b.lerp(a, 0.4), 0.085, 0.13, blue], [b, 0.03, 0.07, WHITE]], 4, false, V(0, cos(t + PI / 2), -sin(t + PI / 2)), 0, TAU, 0, true)
	mark()


# ---------- Bausteine der Helden und Generaele ----------

## Haut und Fell ohne Unterschiede je Mann: Der Shader legt dort keine Maserung darueber
const SMOOTH := 200 # weit ueber allen anderen Kennzeichen, siehe STILL in mixed.gdshaderinc


## Netz aus Punktreihen. bands = je Zwischenraum eine Farbe oder [unten, oben]. Kanten ueber der Schwelle bleiben scharf.
func h_mesh(p: Array, bands: Array, closed := true, crease := 0.72, side := 0.28, tone := Callable(), lining: Variant = null) -> void:
	var rows := p.size()
	var cols: int = p[0].size()
	var segs := cols if closed else cols - 1
	var f := []
	for i in rows - 1:
		for j in segs:
			var a: Vector3 = p[i][j]
			var b: Vector3 = p[i][(j + 1) % cols]
			var c: Vector3 = p[i + 1][(j + 1) % cols]
			var d: Vector3 = p[i + 1][j]
			f.append((b - a).cross(c - a) + (c - a).cross(d - a))
	var unit := f.map(func(q: Vector3) -> Vector3: return q.normalized())
	var l := [k.limb, k.limb, k.limb]
	for i in rows - 1:
		for j in segs:
			var own: Vector3 = unit[i * segs + j]
			var pts := []
			var ns := []
			var cs := []
			for e: Array in [[0, 0], [0, 1], [1, 1], [1, 0]]:
				var row: int = i + (1 if e[0] else -1)
				var col: int = j + (1 if e[1] else -1)
				if closed:
					col = (col + segs) % segs
				var has_row: bool = row >= 0 and row < rows - 1 and unit[row * segs + j].dot(own) > crease
				var has_col: bool = col >= 0 and col < segs and unit[i * segs + col].dot(own) > side
				var sum: Vector3 = f[i * segs + j]
				if has_row:
					sum += f[row * segs + j]
				if has_col:
					sum += f[i * segs + col]
				if has_row and has_col:
					sum += f[row * segs + col]
				var at: Vector3 = p[i + e[0]][(j + e[1]) % cols]
				var cc: Color = bands[i][e[0]] if bands[i] is Array else bands[i]
				pts.append(at)
				ns.append(sum.normalized() if sum.length_squared() > 1e-14 else Vector3.UP)
				cs.append(tone.call(i + e[0], (j + e[1]) % cols, at, cc) if tone.is_valid() else cc)
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				m.tri([pts[t[0]], pts[t[1]], pts[t[2]]], [ns[t[0]], ns[t[1]], ns[t[2]]], [cs[t[0]], cs[t[1]], cs[t[2]]], l)
				if lining != null:
					var q := t.map(func(x: int) -> Vector3: return pts[x] - ns[x] * 0.008)
					m.tri(q, [-ns[t[0]], -ns[t[1]], -ns[t[2]]], [lining, lining, lining], l)


## Koerper aus Ringen [Mitte, Breite, Tiefe, Farbe des Bandes darueber, Falten]. o: up, fwd, a0, a1, turn, caps, crease, side, tone, lining
func h_form(rings: Array, sides: int, o := {}) -> void:
	var closed: bool = not o.has("a0")
	var a0: float = o.get("a0", 0.0) + o.get("turn", 0.0)
	var a1: float = o.get("a1", TAU) + o.get("turn", 0.0)
	var fwd: Vector3 = o.get("fwd", Vector3.BACK)
	var c := rings.size()
	var grid := []
	var axes := []
	for i in c:
		var r: Array = rings[i]
		var t := Vector3.UP
		if not o.get("up", false):
			t = ((rings[mini(i + 1, c - 1)][0] as Vector3) - (rings[maxi(i - 1, 0)][0] as Vector3)).normalized()
		var front := (fwd - t * fwd.dot(t)).normalized()
		var side := t.cross(front)
		axes.append(t)
		var row := []
		for j in (sides if closed else sides + 1):
			var a := lerpf(a0, a1, float(j) / sides)
			var w: float = 1.0 + (r[4] if r.size() > 4 else 0.0) * (1.0 if j % 2 else -1.0)
			var p: Vector3 = r[0] + front * cos(a) * r[2] * w + side * sin(a) * r[1] * w
			var rest := p
			for q: Array in m.bumps:
				p += (q[2] as Vector3) * exp(-rest.distance_squared_to(q[0]) / (q[1] * q[1]))
			row.append(p)
		grid.append(row)
	h_mesh(grid, rings.map(func(r: Array) -> Variant: return r[3]), closed, o.get("crease", 0.72), o.get("side", 0.28), o.get("tone", Callable()), o.get("lining"))
	if o.get("caps", false):
		for i: int in [0, c - 1]:
			if rings[i][1] < 0.012:
				continue
			var col: Variant = rings[mini(i, c - 2)][3]
			m._flat(grid[i], axes[i] * (-1.0 if i == 0 else 1.0), col[0 if i == 0 else 1] if col is Array else col)


## Aufrechter Koerper: [y, breit, tief, Farbe darueber, z, Falten]
func h_up(list: Array, sides: int, o := {}) -> void:
	o["up"] = true
	h_form(list.map(func(r: Array) -> Array: return [V(0, r[0], r[4] if r.size() > 4 else 0.0), r[1], r[2], r[3], r[5] if r.size() > 5 else 0.0]), sides, o)


## Kantige Straehne, Feder oder Blatt mit Grat: von a ueber b zur Spitze c. out = Seite, die man sieht
func h_lock(a: Vector3, b: Vector3, c: Vector3, w: float, col: Color, tip: Color, out := Vector3.BACK, flat := 0.5, root := 0.75) -> void:
	if absf(out.normalized().dot((c - a).normalized())) > 0.95:
		out = Vector3.UP
	h_form([[a, w * root, w * root * flat, [col.darkened(0.12), col]], [b, w, w * flat, [col, tip]], [c, 0.0, 0.0, tip]], 4, {"fwd": out})


## Bein: Oberschenkel, Knie, Wade, Stiefel mit Stulpe und geformter Schuh
func h_leg(s: float, x: float, r: float, trouser: Color, boot: Color, cuff: Color, z := 0.0, foot := 0.2, swing := 0.75, shoe := Color(0, 0, 0, 0), sides := 6) -> void:
	k.limb = Vector2(s * swing, hip)
	var kn := V(s * x, hip * 0.53, 0.035 + z)
	h_form([[V(s * x * 0.85, hip + 0.04, 0), r * 1.05, r * 1.1, trouser], [kn, r * 0.8, r * 0.84, trouser]], sides)
	h_form([[kn + V(0, 0.05, 0.0), r * 1.0, r * 1.04, cuff], [kn + V(0, -0.02, 0.0), r * 0.94, r * 1.0, boot], [V(s * x * 1.02, hip * 0.34, z - 0.02), r * 0.86, r * 0.96, boot], [V(s * x * 1.05, 0.11, z - 0.015), r * 0.6, r * 0.68, boot]], sides)
	var sole := boot.darkened(0.45)
	var c := shoe if shoe.a > 0.0 else boot
	# Ferse, Spann, Ballen, Spitze: unten flach mit dunkler Sohle
	h_form([[V(s * x * 1.05, 0.052, z - r * 0.95), r * 0.56, 0.06, c], [V(s * x * 1.07, 0.078, z + r * 0.35), r * 0.76, 0.09, c], [V(s * x * 1.13, 0.05, z + foot * 0.75), r * 0.84, 0.058, c], [V(s * x * 1.17, 0.034, z + foot * 1.12), r * 0.56, 0.036, c]], 6, {"fwd": Vector3.UP, "turn": PI / 6, "caps": true, "tone": func(_i: int, j: int, _p: Vector3, cc: Color) -> Color: return sole if j in [2, 3] else cc})
	off()


## Arm: Schulter, Oberarm, Ellbogen, Stulpe, Unterarm und Faust um den Griff axis
func h_arm(s: float, sh: Vector3, el: Vector3, hand: Vector3, r: float, sleeve: Color, fore: Color, trim: Color, palm: Color, axis: Vector3, sides := 6, fist := 1.0) -> void:
	h_form([[sh + V(-s * r * 0.35, r * 0.85, 0), r * 0.55, r * 0.55, sleeve], [sh, r * 1.12, r * 1.1, sleeve], [sh.lerp(el, 0.5), r * 0.98, r * 1.02, sleeve], [el, r * 0.74, r * 0.76, sleeve]], sides)
	h_form([[el.lerp(hand, -0.05), r * 0.98, r * 1.0, trim], [el.lerp(hand, 0.1), r * 0.98, r * 0.98, fore], [el.lerp(hand, 0.38), r * 0.92, r * 0.92, fore], [el.lerp(hand, 0.86), r * 0.6, r * 0.62, fore]], sides, {"fwd": Vector3.UP})
	h_fist(s, hand, axis, hand - el, r * fist, palm)


## Faust: vier Finger als Wuelste um den Griff, darueber der Daumen
func h_fist(s: float, hand: Vector3, axis: Vector3, way: Vector3, f: float, palm: Color) -> void:
	var a := axis.normalized()
	way = (way - a * way.dot(a)).normalized()
	var rs := []
	for i in 5:
		var e := (i - 2) / 2.0
		rs.append([hand + a * f * 0.95 * e, f * (0.84 - 0.16 * e * e), f * (1.02 - 0.2 * e * e), palm if i % 2 == 0 else palm.darkened(0.1)])
	h_form(rs, 4, {"fwd": way, "caps": true, "turn": PI / 4, "crease": 0.9})
	var side := a.cross(way) * -s
	h_lock(hand + side * f * 0.8 + a * f * 0.7 - way * f * 0.5, hand + side * f * 0.85 + a * f * 0.35 + way * f * 0.35, hand + side * f * 0.3 + way * f * 1.1 + a * f * 0.1, f * 0.3, palm.lightened(0.06), palm, side, 0.8)


## Gesicht aus Reihen von Kinn bis Stirn: Nase, Wangen, Augenhoehlen und Kiefer sind geformt.
## o: jaw, chin, nose, wide, cheek, brow, blush, lift (Stirn). Gibt zurueck, wo man Augen und Mund anlegt.
func h_face(at: Vector3, r: float, skin: Color, o := {}) -> Dictionary:
	var jaw: float = o.get("jaw", 1.0)
	var nose: float = o.get("nose", 1.0)
	var brow: float = o.get("brow", 0.0)
	var cheek: float = o.get("cheek", 0.0)
	var blush: Color = o.get("blush", skin.lerp(Color("e8604a"), 0.22))
	var chin: float = o.get("chin", 0.0)
	var way := [-1.8, -1.2, -0.78, -0.44, -0.16 * o.get("wide", 1.0), 0.0, 0.16 * o.get("wide", 1.0), 0.44, 0.78, 1.2, 1.8]
	# y, Breite, Tiefe vorn, Nase
	var long: float = o.get("long", 1.0) # laengeres Untergesicht macht aelter
	var list := [[-1.04, 0.34 * jaw, 0.52, 0.0], [-0.92, 0.46 * jaw, 0.86 + chin, 0.0], [-0.62, 0.7 * jaw, 0.9 + chin * 0.4, 0.0], [-0.36, 0.84 * lerpf(1.0, jaw, 0.5), 0.95, 0.0], [-0.24, 0.9, 0.96, 0.27 * nose], [0.08, 0.95, 0.96, 0.08 * nose], [0.36, 0.95, 1.0 + brow, 0.02], [0.74, 0.86, 0.9, 0.0]]
	var grid := []
	for q: Array in list:
		var row := []
		for j in 11:
			var a: float = way[j]
			var z: float = lerpf(0.0, q[2], cos(a)) if cos(a) > 0.0 else cos(a) * 0.9
			var x: float = sin(a) * q[1]
			if j == 5:
				z += q[3]
			if q[0] == 0.08 and j in [2, 3, 7, 8]:
				z -= 0.07 + brow * 0.3
			if q[0] in [-0.36, -0.24] and j in [2, 8]:
				z += cheek
				x *= 1.0 + cheek * 0.6
			row.append(at + V(x, q[0] * (long if q[0] < -0.3 else 1.0), z) * r)
		grid.append(row)
	var shade := skin.darkened(0.16)
	var tone := func(i: int, j: int, _p: Vector3, c: Color) -> Color:
		if i == 0:
			return skin.darkened(0.22)
		if o.has("stubble") and (i == 1 or (i == 2 and j not in [4, 5, 6])):
			return o["stubble"]
		if i in [3, 4] and j in [2, 8]:
			return blush
		if i == 5 and j in [2, 3, 7, 8]:
			return shade
		if i == 4 and j == 5:
			return c.lightened(0.08)
		return c
	var from := k.v.size()
	h_mesh(grid, list.map(func(_q: Array) -> Color: return skin), false, -0.3, 0.2, tone)
	return {"at": at, "r": r, "from": from, "to": k.v.size()}


## Punkt (x, y) in Kopfmassen auf die Gesichtsflaeche legen
func h_on(face: Dictionary, x: float, y: float, lift: float) -> Vector3:
	var at: Vector3 = face.at
	var r: float = face.r
	if face.has("eye"):
		return Vector3(at.x + x * r, at.y + y * r, face.eye.call(x, y) + lift * r)
	var best := -INF
	for i in range(face.from, face.to, 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(at.x + x * r, at.y + y * r, 9.0), Vector3(0, 0, -1), k.v[i], k.v[i + 1], k.v[i + 2])
		if hit != null:
			best = maxf(best, hit.z)
	return Vector3(at.x + x * r, at.y + y * r, (best if best > -9.0 else at.z + 0.5 * r) + lift * r)


## Flaches Stueck auf dem Gesicht, Punkte in Kopfmassen
func h_patch(face: Dictionary, line: Array, lift: float, col: Color) -> void:
	var p := line.map(func(q: Vector2) -> Vector3: return h_on(face, q.x, q.y, lift))
	m._flat(p, V(clampf(line[0].x * 0.4, -0.4, 0.4), 0.1, 1).normalized(), col)


## Strich auf dem Gesicht: Braue, Wimpern, Mund, Narbe
func h_line(face: Dictionary, line: Array, wide: Array, lift: float, col: Color) -> void:
	var a := []
	var b := []
	for i in line.size():
		var t: Vector2 = (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var n: Vector2 = Vector2(-t.y, t.x) * wide[i] / 2.0
		a.append(h_on(face, line[i].x + n.x, line[i].y + n.y, lift))
		b.append(h_on(face, line[i].x - n.x, line[i].y - n.y, lift))
	for i in line.size() - 1:
		m._flat([a[i], a[i + 1], b[i + 1], b[i]], V(clampf(line[i].x * 0.4, -0.4, 0.4), 0.15, 1).normalized(), col)


## Alles, was jetzt auf das Gesicht kommt, liegt in einer Ebene knapp ueber der Haut, bis face.erase("eye").
## So verschwindet keine Schicht eines Auges in der Augenhoehle.
func h_plane(face: Dictionary, c: Vector2, half: Vector2) -> void:
	face.erase("eye")
	var at := func(x: float, y: float) -> float: return h_on(face, c.x + x * half.x, c.y + y * half.y, 0.0).z
	var z: float = at.call(0.0, 0.0)
	var ax: float = (at.call(0.95, 0.0) - at.call(-0.95, 0.0)) / 1.9
	var ay: float = (at.call(0.0, 0.95) - at.call(0.0, -0.95)) / 1.9
	var up := 0.0
	for q: Vector2 in [Vector2(-0.95, 0), Vector2(0.95, 0), Vector2(-0.5, 0.8), Vector2(0.5, 0.8), Vector2(0.5, -0.8), Vector2(-0.5, -0.8)]:
		up = maxf(up, at.call(q.x, q.y) - z - ax * q.x - ay * q.y)
	face["eye"] = func(x: float, y: float) -> float: return z + up * 0.8 + ax * (x - c.x) / half.x + ay * (y - c.y) / half.y


## Zwei Augen: Weiss, Iris, Pupille, Lichtpunkt, Wimpernbogen und Braue. tilt > 0 = streng, < 0 = besorgt
func h_eyes(face: Dictionary, iris: Color, lash: Color, brow: Color, tilt := 0.0, o := {}) -> void:
	var dx: float = o.get("dx", 0.36)
	var y0: float = o.get("y", 0.08)
	var w: float = o.get("w", 0.22)
	var tall: float = o.get("h", 0.22)
	var way: Array = MIENS.get(mien, MIENS[""])
	var t: float = tall * way[0]
	var cant := tilt
	tilt += way[1] * 0.6
	for s: float in [-1.0, 1.0]:
		var pt := func(x: float, y: float) -> Vector2: return Vector2(s * (dx + x * w), y0 + y * t + x * w * tilt * 0.5)
		h_plane(face, Vector2(s * dx, y0), Vector2(w, t))
		h_patch(face, [pt.call(-1.0, -0.15), pt.call(-0.5, 0.75), pt.call(0.4, 0.95), pt.call(1.0, 0.25), pt.call(0.55, -0.8), pt.call(-0.45, -0.85)], 0.02, o.get("white", Color("fdfdff")))
		var ix: float = -0.06 + (s * 0.34 if mien == "denkt" else 0.0)
		h_patch(face, [pt.call(ix - 0.56, 0.0), pt.call(ix - 0.34, 0.78), pt.call(ix + 0.34, 0.86), pt.call(ix + 0.56, 0.1), pt.call(ix + 0.3, -0.76), pt.call(ix - 0.3, -0.78)], 0.035, iris)
		h_patch(face, [pt.call(ix - 0.26, 0.05), pt.call(ix, 0.58), pt.call(ix + 0.26, 0.05), pt.call(ix, -0.48)], 0.05, o.get("pupil", Color("1c1030")))
		h_patch(face, [pt.call(ix + 0.08, 0.35), pt.call(ix + 0.22, 0.62), pt.call(ix + 0.42, 0.4), pt.call(ix + 0.25, 0.14)], 0.062, o.get("glint", Color("ffffff")))
		h_line(face, [pt.call(-1.05, 0.12), pt.call(-0.45, 0.95), pt.call(0.45, 1.1), pt.call(1.25, 0.45)], [0.03, 0.07, 0.09, 0.03].map(func(b: float) -> float: return b * o.get("lw", 1.0)), 0.055, lash)
		var by: float = o.get("by", 1.75)
		face.erase("eye")
		var lift: float = way[2] if mien != "denkt" or s > 0.0 else -0.3
		var bend: float = cant + way[1]
		var high := func(x: float, y: float) -> Vector2: return Vector2(s * (dx + x * w), y0 + (y + lift) * tall + x * w * cant * 0.5)
		if mien == "froh": # Lid von unten hochgedrueckt
			h_line(face, [pt.call(-0.8, -0.95), pt.call(0.0, -1.25), pt.call(0.9, -0.85)], [0.02, 0.045, 0.02], 0.045, (k.c[face.from] as Color).darkened(0.25))
		h_line(face, [high.call(-0.95, by - bend * 0.6), high.call(0.2, by + 0.25 - 0.1 * way[1]), high.call(1.3, by - 0.1 + 0.35 * way[1])], [0.11, 0.12, 0.04].map(func(b: float) -> float: return b * o.get("bw", 1.0)), o.get("bl", 0.04), brow)


## Miene -> Oeffnung der Augen, Neigung der Brauen (+ streng, - besorgt), wie weit die Brauen steigen
const MIENS := {"": [1.0, 0.0, 0.0], "froh": [0.7, -0.25, 0.3], "zorn": [0.8, 0.85, -0.45], "trauer": [0.72, -1.05, 0.05], "staunt": [1.3, -0.35, 0.8], "denkt": [0.85, 0.1, 0.6]}


## Mund einer Miene. Falsch = die Figur zeigt ihren eigenen, ruhigen Mund.
func h_maw(face: Dictionary, y: float, w: float, line: Color, lift := 0.03) -> bool:
	var dark := line.darkened(0.45)
	var wide := maxf(w, 0.22) * 1.2
	var pts := func(e: float, q: float, mid: float) -> Array: return [Vector2(-wide * e, y + q), Vector2(-wide * 0.5 * e, y + q * 0.25 + mid * 0.75), Vector2(0, y + mid), Vector2(wide * 0.5 * e, y + q * 0.25 + mid * 0.75), Vector2(wide * e, y + q)]
	match mien:
		"froh":
			h_line(face, pts.call(1.0, 0.13, -0.05), [0.03, 0.17, 0.21, 0.17, 0.03], lift, dark)
			h_line(face, pts.call(0.86, 0.13, 0.0), [0.02, 0.07, 0.08, 0.07, 0.02], lift + 0.015, WHITE)
		"zorn":
			h_line(face, pts.call(0.95, -0.08, 0.03), [0.05, 0.17, 0.18, 0.17, 0.05], lift, dark)
			h_line(face, pts.call(0.84, -0.06, 0.03), [0.03, 0.11, 0.12, 0.11, 0.03], lift + 0.015, WHITE)
			h_line(face, pts.call(0.86, -0.06, 0.03), [0.02, 0.02, 0.02, 0.02, 0.02], lift + 0.03, dark)
		"trauer":
			h_line(face, pts.call(0.72, -0.07, 0.02), [0.025, 0.05, 0.06, 0.05, 0.025], lift, line)
		"staunt":
			h_patch(face, range(8).map(func(i: int) -> Vector2: return Vector2(sin(i * TAU / 8) * wide * 0.42, y - 0.03 + cos(i * TAU / 8) * 0.13)), lift, dark)
			h_patch(face, [Vector2(-wide * 0.24, y - 0.09), Vector2(wide * 0.24, y - 0.09), Vector2(wide * 0.12, y - 0.14), Vector2(-wide * 0.12, y - 0.14)], lift + 0.015, Color("b04a50"))
		"denkt":
			h_line(face, [Vector2(-wide * 0.35, y - 0.02), Vector2(wide * 0.15, y), Vector2(wide * 0.75, y + 0.06)], [0.03, 0.06, 0.03], lift, line)
		_:
			return false
	return true


## Brauen fuer Figuren, die sonst keine haben
func h_brows(face: Dictionary, dx: float, y: float, w: float, col: Color, lift := 0.05) -> void:
	if mien == "":
		return
	var way: Array = MIENS[mien]
	for s: float in [-1.0, 1.0]:
		var up_: float = (way[2] if mien != "denkt" or s > 0.0 else -0.3) * 0.16
		h_line(face, [Vector2(s * (dx - w), y + up_ - way[1] * 0.11), Vector2(s * dx, y + up_ + 0.05), Vector2(s * (dx + w), y + up_ + way[1] * 0.09)], [0.1, 0.11, 0.04], lift, col)


## Mund: dunkle Linie mit Unterlippe. curve > 0 = Laecheln, skew = schief
func h_mouth(face: Dictionary, y: float, w: float, curve: float, line: Color, lip: Color, skew := 0.0) -> void:
	if h_maw(face, y, w, line):
		return
	h_line(face, [Vector2(-w, y + curve - skew), Vector2(0, y), Vector2(w, y + curve + skew)], [0.03, 0.065, 0.03], 0.03, line)
	h_patch(face, [Vector2(-w * 0.6, y - 0.045 + curve * 0.4), Vector2(w * 0.6, y - 0.045 + curve * 0.4), Vector2(w * 0.35, y - 0.11), Vector2(-w * 0.35, y - 0.11)], 0.025, lip)


## Umhang mit tiefen Falten, Saum und dunklem Futter. a0/a1 = von wo bis wo er um den Koerper liegt
func h_cape(y0: float, y1: float, neck: Vector2, hem: Vector2, a0: float, a1: float, cols: int, col: Color, trim: Color, lining: Color, z := 0.0, deep := 0.07, torn := 0.0) -> void:
	var grid := []
	var steps := [[0.0, 0.0], [0.07, 0.42], [0.45, 0.72], [0.9, 0.97], [1.0, 1.0]]
	for q: Array in steps:
		var row := []
		for j in cols + 1:
			var a := lerpf(a0, a1, float(j) / cols)
			var fold: float = 1.0 + deep * q[0] * (1.0 if j % 2 else -1.0)
			var rr := neck.lerp(hem, q[1]) * fold
			var y := lerpf(y0, y1, q[0])
			if q[0] == 1.0:
				y += torn * (sin(j * 2.7) * 0.6 + (0.5 if j % 2 else -0.5))
			row.append(V(sin(a) * rr.x, y, cos(a) * rr.y + z - 0.03 * q[0]))
		grid.push_front(row)
	var was := _part
	part(CAPE)
	h_mesh(grid, [trim, [col.darkened(0.1), col], col, col.darkened(0.08)], false, 0.5, 0.75, Callable(), lining)
	part(was)


## Klinge mit Grat und Schneiden, Heft, umwickeltem Griff und Knauf
func h_sword(g: Vector3, d: Vector3, side: Vector3, length: float, w: float, steel: Color, edge: Color, hilt: Color, grip: Color, cross := 0.15) -> void:
	var out := side.cross(d).normalized()
	h_form([[g - d * 0.15, 0.03, 0.03, grip], [g - d * 0.02, 0.036, 0.036, grip.lightened(0.12)], [g + d * 0.1, 0.03, 0.03, grip]], 5, {"fwd": out})
	h_form([[g - d * 0.24, 0.018, 0.018, hilt], [g - d * 0.19, 0.05, 0.05, hilt], [g - d * 0.14, 0.022, 0.022, hilt]], 5, {"fwd": out, "caps": true})
	for s: float in [-1.0, 1.0]:
		h_form([[g + d * 0.125, 0.04, 0.034, hilt], [g + d * 0.125 + side * s * cross * 0.75, 0.024, 0.024, hilt], [g + d * 0.165 + side * s * cross * 1.15, 0.034, 0.03, hilt]], 4, {"fwd": out, "caps": true})
	# Hohlkehle in der Mitte hell, zu den Schneiden abgeschraegt
	for z: float in [-1.0, 1.0]:
		var rows := []
		for q: Array in [[0.14, 1.0, 0.02], [0.14 + length * 0.55, 0.9, 0.019], [0.13 + length * 0.86, 0.78, 0.014]]:
			var c: Vector3 = g + d * q[0]
			rows.append([c - side * w * q[1], c - side * w * q[1] * 0.42 + out * z * q[2], c + side * w * q[1] * 0.42 + out * z * q[2], c + side * w * q[1]])
		var tip := g + d * (0.13 + length)
		var l := [k.limb, k.limb, k.limb]
		for i in 2:
			for j in 3:
				var n := (out * z + side * (j - 1) * 0.9).normalized()
				var c: Color = edge if j != 1 else steel
				m._flat([rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j]], n, c)
		for j in 3:
			var n := (out * z + side * (j - 1) * 0.9).normalized()
			var c: Color = edge if j != 1 else steel
			m.tri([rows[2][j], rows[2][j + 1], tip], [n, n, n], [c, c, edge], l)


## Schulterplatte: Rand, Woelbung, Kante. b = Neigung
func h_plate(at: Vector3, r: Vector3, tilt: float, col: Color, rim: Color, sides := 7, ridge := 0.0) -> void:
	var b := Basis(Vector3.BACK, tilt)
	var pt := func(y: float) -> Vector3: return at + b * V(0, y * r.y, 0)
	m.bumps = [] if ridge == 0.0 else [[pt.call(0.9), r.x * 0.5, b * V(0, ridge, 0)]]
	h_form([[pt.call(-0.42), r.x * 1.08, r.z * 1.08, rim], [pt.call(-0.14), r.x * 1.07, r.z * 1.07, rim], [pt.call(-0.1), r.x * 0.98, r.z * 0.98, col], [pt.call(0.5), r.x * 0.8, r.z * 0.8, [col, col.lightened(0.06)]], [pt.call(1.0), 0.0, 0.0, col]], sides, {"crease": 0.5})
	m.bumps = []


## Spitzes Elfenohr mit dunkler Muschel
func h_ear(at: Vector3, tip: Vector3, w: float, skin: Color, inner: Color) -> void:
	var mid := at.lerp(tip, 0.38) + V(0, -w * 0.35, 0)
	h_form([[at, w * 0.8, w * 0.35, skin], [mid, w, w * 0.3, [skin, skin.lightened(0.12)]], [tip, 0.0, 0.0, skin]], 4, {"fwd": Vector3.BACK})
	m._flat([at + V(0, w * 0.2, w * 0.5), mid + V(0, w * 0.3, w * 0.42), at.lerp(tip, 0.75) + V(0, 0, w * 0.26), mid + V(0, -w * 0.45, w * 0.36)], V(0, 0.1, 1).normalized(), inner)


## Blatt oder Feder mit geknickter Mittelrippe. back = Farbe der Rueckseite, durchsichtig = keine
func h_leaf(at: Vector3, tip: Vector3, w: float, out: Vector3, col: Color, back: Color, wide_at := 0.4, bulge := 0.25) -> void:
	var d := (tip - at).normalized()
	out = (out - d * out.dot(d)).normalized()
	var x := out.cross(d) * w
	var mid := at.lerp(tip, wide_at)
	var rib := mid + out * w * bulge
	for s: float in [-1.0, 1.0]:
		var n := (out + out.cross(d) * s * 0.45).normalized()
		var c := col if s > 0.0 else col.darkened(0.13)
		m._flat([rib, at, mid + x * s, tip], n, c)
		if back.a > 0.0:
			m._flat([rib - out * 0.008, at - out * 0.004, mid + x * s - out * 0.006, tip], -n, back)


## Bogen mit geschwungenen Wurfarmen, umwickeltem Griff und Sehne
func h_bow(g: Vector3, axis: Vector3, out: Vector3, h: float, col: Color, tip: Color, string: Color, r: float) -> void:
	var rs := []
	for i in 8:
		var a: float = [-1.0, -0.86, -0.5, -0.12, 0.12, 0.5, 0.86, 1.0][i]
		var b := absf(a)
		var c: Variant = LEATHER if i == 3 else (tip if i in [0, 6] else [col, tip.lerp(col, 0.5)] if i == 5 else col)
		rs.append([g + axis * a * h + out * (0.04 - 0.38 * a * a + (0.16 if b > 0.9 else 0.0)), lerpf(r, r * 0.4, b), lerpf(r * 1.15, r * 0.35, b), c])
	h_form(rs, 4, {"fwd": out})
	m.tube([rs[0][0], rs[7][0]], [0.008, 0.008], string, 3, false)


## Pfeil in der Hand: Schaft, Spitze, Federn
func h_arrow(at: Vector3, d: Vector3, back: float, front: float, wood: Color, head: Color, feather: Color, big := 1.0) -> void:
	m.tube([at - d * back, at + d * front], [0.014, 0.014], wood, 3, false)
	h_form([[at + d * (front - 0.02), 0.012, 0.01, head.darkened(0.15)], [at + d * (front + 0.06 * big), 0.045 * big, 0.016, head], [at + d * (front + 0.2 * big), 0.0, 0.0, head]], 4, {"fwd": Vector3.RIGHT})
	for s: float in [-1.0, 1.0]:
		both([at - d * back, at - d * (back - 0.04) + V(s * 0.04, 0, 0), at - d * (back - 0.15) + V(s * 0.035, 0, 0), at - d * (back - 0.17)], V(0, 0, 1), feather, feather.darkened(0.15))


## Langes Haar: glatte Kappe mit Ansatz auf Hoehe line, hinten faellt es bis low (in Kopfmassen)
func h_mane(h: Vector3, r: float, col: Color, tip: Color, line: float, low: float, wide := 1.0, sides := 8) -> void:
	h_up([[h.y + line * r, 1.11 * r, 1.18 * r, col, h.z - 0.02 * r], [h.y + 0.92 * r, 0.86 * r, 0.9 * r, [col, col.lightened(0.05)], h.z - 0.03 * r], [h.y + 1.2 * r, 0.0, 0.0, col, h.z - 0.05 * r]], sides)
	h_up([[h.y + low * r, 0.75 * r * wide, 0.62 * r, [tip, col], h.z - 0.75 * r, 0.1], [h.y + minf(low * 0.45, -0.35) * r, 1.12 * r * wide, 0.9 * r, col, h.z - 0.35 * r, 0.05], [h.y + (line + 0.03) * r, 1.09 * r, 1.12 * r, col, h.z - 0.03 * r]], 8, {"a0": 1.15, "a1": TAU - 1.15, "side": 0.8, "lining": tip.darkened(0.3)})


## Digitigrades Bein mit Stoffbinde, Fell und Zehen
func h_paw_leg(s: float, x: float, r: float, cloth: Color, fur: Color, paw: Color, wrap: Color, z := 0.0) -> void:
	k.limb = Vector2(s, hip)
	h_form([[V(s * x * 0.8, hip + 0.04, -0.03), r, r * 1.15, cloth], [V(s * x * 0.95, hip * 0.76, 0.05 + z), r * 0.98, r * 1.08, cloth], [V(s * x, hip * 0.56, 0.11 + z), r * 0.74, r * 0.84, wrap], [V(s * x, hip * 0.5, 0.09 + z), r * 0.7, r * 0.78, fur], [V(s * x * 1.05, hip * 0.3, -0.08 + z), r * 0.42, r * 0.5, [paw, fur]], [V(s * x * 1.1, 0.07, 0.0 + z), r * 0.48, r * 0.5, paw]], 6)
	h_form([[V(s * x * 1.1, 0.05, z - 0.06), r * 0.5, 0.055, paw], [V(s * x * 1.12, 0.06, z + 0.06), r * 0.66, 0.062, paw], [V(s * x * 1.15, 0.04, z + 0.18), r * 0.7, 0.04, paw]], 6, {"fwd": Vector3.UP, "turn": PI / 6, "caps": true})
	for i in 3:
		var c := V(s * x * 1.15 + (i - 1) * r * 0.42, 0.036, z + 0.17)
		lock(c, c + V((i - 1) * 0.012, -0.02, 0.09), 0.026, paw.lightened(0.15), BONE)
	off()


## Tarin, die Hauptfigur: Klingenmeister mit Pferdeschwanz, schwerer Schulter an der Schwerthand,
## halbem rotem Umhang und Eidfeuer am Schwert. Flammen haben UV.x = 9, damit der Shader sie flackern laesst.
## Sileth vom Haus Silberlaub, nur fuer das Portraet: silbernes Haar, waches Gesicht
# ---------- Feinarbeit nur fuer die Hauptfiguren ----------

## Punkt und Aussenrichtung auf einem Rock oder Rumpf. rings: [Hoehe, breit, tief] von unten nach oben
func z_on(rings: Array, y: float, a: float, lift := 0.012) -> Array:
	var i := 0
	while i < rings.size() - 2 and y > rings[i + 1][0]:
		i += 1
	var t := clampf(inverse_lerp(rings[i][0], rings[i + 1][0], y), 0.0, 1.0)
	var x: float = lerpf(rings[i][1], rings[i + 1][1], t) + lift
	var z: float = lerpf(rings[i][2], rings[i + 1][2], t) + lift
	return [V(sin(a) * x, y, cos(a) * z), V(sin(a) / x, 0, cos(a) / z).normalized()]


## Kleiner Stein oder Niet: vierkantige Spitze
func z_gem(at: Vector3, n: Vector3, r: float, col: Color, tall := 1.0, sides := 4) -> void:
	var x := n.cross(Vector3.UP).normalized() if absf(n.y) < 0.9 else Vector3.RIGHT
	var y := x.cross(n)
	var ring := range(sides).map(func(i: int) -> Vector3: return at + (x * cos(i * TAU / sides) + y * sin(i * TAU / sides) * tall) * r)
	for i in sides:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % sides]
		m._flat([a, b, at + n * r * 0.6], ((a + b) * 0.5 - at).normalized() + n, col if i % 2 else col.lightened(0.18))


## Reihe von Steinen rund um einen Saum
func z_row(rings: Array, y: float, many: int, r: float, col: Color, lift := 0.02, a0 := 0.0, a1 := TAU, tall := 1.0) -> void:
	for i in many:
		var q := z_on(rings, y, lerpf(a0, a1, (i + 0.5) / many), lift)
		z_gem(q[0], q[1], r, col, tall)


## Schmales Zierband rundum, faltig wie der Stoff darunter
func z_band(rings: Array, y: float, high: float, sides: int, col: Color, fold := 0.0, lift := 0.008) -> void:
	var list := []
	for e: float in [0.0, high]:
		var q := z_on(rings, y + e, 0.0, lift)
		var w := z_on(rings, y + e, PI / 2, lift)
		list.append([y + e, w[0].x, q[0].z, col, 0, fold])
	h_up(list, sides, {"side": 0.8})


## Punkt auf einem Umhang aus h_cape, gleiche Werte wie dort. q = 0 oben, 1 am Saum
func z_cape_at(c: Array, q: float, a: float, fold: float, lift: float) -> Vector3:
	var steps := [[0.0, 0.0], [0.07, 0.42], [0.45, 0.72], [0.9, 0.97], [1.0, 1.0]]
	var i := 0
	while i < 3 and q > steps[i + 1][0]:
		i += 1
	var rr: Vector2 = (c[2] as Vector2).lerp(c[3], lerpf(steps[i][1], steps[i + 1][1], inverse_lerp(steps[i][0], steps[i + 1][0], q))) * (1.0 + c[8] * q * fold) + Vector2.ONE * lift
	return V(sin(a) * rr.x, lerpf(c[0], c[1], q), cos(a) * rr.y + c[7] - 0.03 * q)


## Gestickter Streifen auf dem Umhang. c: [oben, unten, Hals, Saum, Winkel von, bis, Bahnen, z, Faltentiefe]
func z_cape_line(c: Array, q0: float, q1: float, col: Color) -> void:
	part(CAPE)
	for j: int in c[6]:
		var p := []
		for e: Array in [[q0, 0], [q0, 1], [q1, 1], [q1, 0]]:
			p.append(z_cape_at(c, e[0], lerpf(c[4], c[5], float(j + e[1]) / c[6]), 1.0 if (j + e[1]) % 2 else -1.0, 0.007))
		var mid := lerpf(c[4], c[5], (j + 0.5) / c[6])
		m._flat(p, V(sin(mid), 0.2, cos(mid)).normalized(), col)
	part(REST)


## Wappen auf dem Ruecken. shape: Punkte in x (Meter) und y (Meter ueber der Mitte)
func z_cape_sign(c: Array, q: float, shape: Array, col: Color, lift := 0.0) -> void:
	part(CAPE)
	var high: float = c[0] - c[1]
	var p := shape.map(func(e: Vector2) -> Vector3:
		var at := z_cape_at(c, q - e.y / high, PI, 1.0, 0.014 + lift)
		return V(e.x, at.y, at.z))
	m._flat(p, V(0, 0.2, -1).normalized(), col)
	part(REST)


## Kette, die zwischen zwei Punkten durchhaengt, mit Anhaenger
func z_chain(a: Vector3, b: Vector3, sag: float, r: float, col: Color, out := Vector3.ZERO, links := 5) -> void:
	var pts := []
	for i in links + 1:
		var t := float(i) / links
		pts.append(a.lerp(b, t) + V(0, -sag * 4.0 * t * (1.0 - t), 0) + out * 4.0 * t * (1.0 - t))
	m.tube(pts, pts.map(func(_p: Vector3) -> float: return r), col, 3, false)


const FLAME: Array[Vector2] = [Vector2(0, -0.15), Vector2(0.09, -0.08), Vector2(0.11, 0.02), Vector2(0.055, 0.09), Vector2(0.05, 0.03), Vector2(0, 0.2), Vector2(-0.045, 0.08), Vector2(-0.07, 0.12), Vector2(-0.11, 0.0), Vector2(-0.09, -0.08)]


## Vieleck mit Einbuchtungen als Faecher um den Mittelpunkt
func z_cape_star(c: Array, q: float, shape: Array, size: float, col: Color, lift := 0.0) -> void:
	for i in shape.size():
		z_cape_sign(c, q, [Vector2.ZERO, shape[i] * size, shape[(i + 1) % shape.size()] * size], col, lift)


## Tarin: Lederstreifen mit Goldspitzen, Goldgrate auf dem Panzer, Knieplatten, Flamme auf dem Umhang
func _hero_finery(pose: String) -> void:
	var red := Color("e2303c")
	var skirt := [[0.54, 0.33, 0.29], [0.6, 0.318, 0.278], [0.95, 0.205, 0.172]]
	var chest := [[1.11, 0.23, 0.195], [1.3, 0.278, 0.206], [1.37, 0.255, 0.188]]
	part(REST)
	if pose != "sitzt":
		z_band(skirt, 0.635, 0.018, 10, GOLD, 0.05)
		for i in 9: # Streifen ueber dem Rock
			var a := (i - 4) * 0.36
			var top := z_on(skirt, 0.95, a, 0.022)
			var low := z_on(skirt, 0.75, a, 0.03)
			var side := V(cos(a), 0, -sin(a))
			var n: Vector3 = (top[1] + V(0, 0.3, 0)).normalized()
			m._flat([top[0] - side * 0.03, top[0] + side * 0.03, low[0] + side * 0.036, low[0] - side * 0.036], n, Color("f3ead8") if i % 2 else Color("dccfb8"))
			m._flat([low[0] - side * 0.036, low[0] + side * 0.036, low[0] - V(0, 0.05, 0) + top[1] * 0.012], n, GOLD)
			z_gem(low[0] + V(0, 0.035, 0) + n * 0.004, n, 0.016, GOLD)
		for s: float in [-1.0, 1.0]:
			var z := 0.07 if s < 0 else -0.06
			k.limb = Vector2(s * 0.75, hip)
			m.dome(V(s * 0.12, 0.5, z + 0.085), V(0.075, 0.04, 0.085), Color("eef0f4"), 6, 1, Basis(Vector3.RIGHT, PI / 2))
			z_gem(V(s * 0.12, 0.5, z + 0.122), Vector3.BACK, 0.03, GOLD, 1.4)
			off()
	for s: float in [-1.0, 1.0]: # Grate, die zur Flamme laufen, und Nieten am Kragen
		var p := []
		var ns := []
		for e: Array in [[1.13, 0.62], [1.2, 0.5], [1.29, 0.62], [1.35, 0.85]]:
			var q := z_on(chest, e[0], s * e[1], 0.03 if e[0] < 1.32 else 0.014)
			p.append(q[0])
			ns.append(q[1])
		m.strip(p, ns, 0.02, GOLD)
		z_row(chest, 1.385, 3, 0.014, WHITE, 0.012, s * 0.25, s * 1.1)
	z_row([[0.94, 0.224, 0.192], [1.02, 0.222, 0.19]], 0.982, 10, 0.017, WHITE, 0.006, 0.45, TAU - 0.45)
	pouch(V(-0.17, 0.93, 0.175), 0.085, LEATHER.lightened(0.12))
	z_gem(V(-0.17, 0.935, 0.206), Vector3.BACK, 0.014, GOLD)
	# Kettchen von der Brosche ueber die Brust
	z_chain(V(0.17, 1.46, 0.195), V(-0.17, 1.42, 0.185), 0.045, 0.009, GOLD, V(0, 0, 0.035))
	for i in 3: # Nieten auf den drei Schulterplatten
		z_gem(V(-0.43 - 0.055 * i, 1.545 - 0.095 * i, 0.12), V(-0.45, 0.45, 0.75).normalized(), 0.02, GOLD)
	# Umhang: zweite Goldkante und grosse Flamme. Gleiche Form wie der Umhang in _hero
	part(CAPE)
	var at := func(y: float, j: float, lift: float) -> Vector3:
		var t := inverse_lerp(1.15, 0.64, y)
		var a := lerpf(1.1, 3.85, j / 8.0)
		var sign_ := 1.0 if int(j) % 2 else -1.0
		var f := 1.0 + lerpf(0.03, 0.07, t) * sign_
		return V(sin(a) * (lerpf(0.375, 0.46, t) * f + lift) + 0.03 * (1.55 - y), y, cos(a) * (lerpf(0.31, 0.41, t) * f + lift) - 0.05 * (1.55 - y))
	for j in 8:
		var mid := lerpf(1.1, 3.85, (j + 0.5) / 8.0)
		m._flat([at.call(0.7, j, 0.008), at.call(0.7, j + 1, 0.008), at.call(0.675, j + 1, 0.008), at.call(0.675, j, 0.008)], V(sin(mid), 0.2, cos(mid)).normalized(), GOLD)
	var n := V(sin(2.65), 0.15, cos(2.65)).normalized()
	var x := V(cos(2.65), 0, -sin(2.65))
	for pair: Array in [[1.0, 0.035, GOLD], [0.55, 0.045, Color("fff0a0")]]:
		var pt := func(e: Vector2) -> Vector3:
			var y: float = 0.97 + e.y * pair[0] * 1.15
			var t := inverse_lerp(1.15, 0.64, y)
			return V(sin(2.65) * (lerpf(0.375, 0.46, t) + pair[1]) + 0.03 * (1.55 - y), y, cos(2.65) * (lerpf(0.31, 0.41, t) + pair[1]) - 0.05 * (1.55 - y)) + x * e.x * float(pair[0]) * 1.1
		for i in FLAME.size():
			m._flat([pt.call(Vector2.ZERO), pt.call(FLAME[i]), pt.call(FLAME[(i + 1) % FLAME.size()])], n, pair[2])
	part(REST)


## Sileth: Ranke auf dem Kleid, Blattguertel, Kette mit Tropfen, Blaetter auf dem Umhang
func _sileth_finery() -> void:
	var lime := Color("b8f060")
	var skirt := [[0.55, 0.285, 0.245], [0.615, 0.272, 0.232], [1.0, 0.158, 0.134]]
	part(REST)
	mark()
	z_band(skirt, 0.65, 0.014, 10, GOLD, 0.05)
	z_row(skirt, 0.583, 12, 0.016, lime, 0.022, 0.0, TAU, 1.5)
	var p := []
	var ns := []
	for i in 6: # Ranke vom Guertel zum Saum
		var q := z_on(skirt, 0.96 - i * 0.055, 0.09 * (1.0 if i % 2 else -1.0), 0.03)
		p.append(q[0])
		ns.append(q[1])
		if i > 0:
			h_leaf(q[0], q[0] + V(0.06 if i % 2 else -0.06, 0.035, 0.012), 0.022, V(0, 0.2, 1), lime, Color(0, 0, 0, 0), 0.45, 0.2)
	m.strip(p, ns, 0.013, GOLD)
	for i in 5: # Blaetter haengen vom Guertel
		var a := (i - 2) * 0.55 + (0.12 if i == 2 else 0.0)
		var q := z_on(skirt, 0.995, a, 0.02)
		h_leaf(q[0], q[0] + V(0, -0.12, 0) + q[1] * 0.035, 0.032, q[1], GOLD if i % 2 else lime, Color(0, 0, 0, 0), 0.5, 0.3)
	var c := [1.5, 0.45, Vector2(0.13, 0.12), Vector2(0.4, 0.34), PI * 0.56, TAU - PI * 0.56, 6, 0.0, 0.08]
	z_cape_line(c, 0.82, 0.845, GOLD)
	for i in 3: # drei Blaetter als Wappen
		var way := Vector2.from_angle(PI / 2 + (i - 1) * 0.85)
		var out := way.orthogonal()
		z_cape_sign(c, 0.62, [way * 0.03, way * 0.11 + out * 0.04, way * 0.21, way * 0.11 - out * 0.04], [lime, Color("fff3c0"), lime][i])


## Odrun: Nieten an den Schultern, glimmende Runen auf der Schuerze, Schluessel und Haemmerchen am Guertel
func _odrun_finery() -> void:
	var ember := glow(Color("ffb038"))
	var smock := [[0.35, 0.385, 0.315], [0.42, 0.372, 0.302], [0.69, 0.29, 0.24]]
	var belt := [[0.685, 0.322, 0.272], [0.77, 0.318, 0.268]]
	part(REST)
	mark()
	z_band(smock, 0.45, 0.014, 10, GOLD, 0.03)
	z_row(belt, 0.728, 14, 0.02, EDGE, 0.008, 0.45, TAU - 0.45)
	for s: float in [-1.0, 1.0]:
		for i in 4: # Nieten am Rand der Schulterplatten
			var a := -0.9 + i * 0.6
			z_gem(V(s * (0.365 + 0.15 * cos(a) * 0.9), 1.165, 0.165 * sin(a) + 0.02), V(s * cos(a), 0.4, sin(a)).normalized(), 0.02, GOLD)
	for i in 3: # Runen auf der Brust
		var x := (i - 1) * 0.105
		var at := V(x, 0.93, 0.352 - absf(x) * 0.28)
		var n := V(x * 1.4, 0, 1).normalized()
		for l: Array in [[V(0, -0.05, 0), V(0, 0.05, 0)], [V(0, 0.045, 0), V(0.035 if i != 1 else -0.035, 0.012, -0.002)], [V(0, 0.0, 0), V(0.035 if i == 2 else -0.035, -0.03, -0.002)]]:
			m.strip([at + l[0], at + l[1]], [n, n], 0.013, ember)
	# Ring mit Schluesseln links, kleiner Hammer rechts
	for i in 3:
		var a := V(0.27 + 0.03 * i, 0.68, 0.19 - 0.05 * i)
		pole(a, a + V(0.012 * (i - 1), -0.13 - 0.02 * (i % 2), 0.03), 0.009, GOLD if i % 2 else EDGE)
		k.box(a + V(0.012 * (i - 1) + 0.016, -0.12 - 0.02 * (i % 2), 0.03), V(0.034, 0.026, 0.01), GOLD if i % 2 else EDGE)
	pole(V(-0.31, 0.74, 0.12), V(-0.335, 0.52, 0.15), 0.016, WOOD)
	k.box(V(-0.312, 0.75, 0.12), V(0.05, 0.05, 0.12), EDGE)
	# Goldniet im Hammerkopf und Kerben am Goldband der Schuerze
	z_gem(V(0, 1.16, 0.205), V(0, 0.3, 1).normalized(), 0.032, ember, 1.3)
	z_chain(V(-0.13, 1.19, 0.15), V(0.13, 1.19, 0.15), 0.03, 0.012, GOLD, V(0, 0, 0.05))


## Rauna: Kette aus Zaehnen, Federn und Perlen am Guertel, gestickter Mond auf dem Umhang
func _rauna_finery() -> void:
	var light := Color("f4f7fb")
	var wrap := Color("c8a050")
	var ice := glow(Color("8ae8ff"))
	var skirt := [[0.55, 0.335, 0.32], [0.62, 0.322, 0.305], [0.8, 0.255, 0.235], [0.94, 0.182, 0.157]]
	part(REST)
	mark()
	z_band(skirt, 0.665, 0.02, 10, wrap, 0.04)
	for i in 10: # Zickzack ueber dem Saum
		var a := (i + 0.5) * TAU / 10
		var q := z_on(skirt, 0.70, a, 0.022)
		var side := V(cos(a), 0, -sin(a))
		m._flat([q[0] - side * 0.045, q[0] + side * 0.045, z_on(skirt, 0.765, a, 0.02)[0]], (q[1] + V(0, 0.4, 0)).normalized(), light)
	for i in 5: # Zaehne am Hals
		var x := (i - 2) * 0.062
		var at := V(x, 1.335 + absf(x) * 0.65, 0.262 - absf(x) * 0.35)
		h_lock(at, at + V(0, -0.04, 0.012), at + V(0, -0.1 - (0.03 if i == 2 else 0.0), 0.012), 0.022, BONE, WHITE, Vector3.BACK, 0.8, 0.9)
	z_chain(V(-0.15, 1.42, 0.16), V(0.15, 1.42, 0.16), 0.08, 0.01, LEATHER, V(0, 0, 0.09))
	for s: float in [-1.0, 1.0]: # Riemen mit Perlen und Federn an der Huefte
		var a := z_on(skirt, 0.92, s * 0.85, 0.03)
		var at: Vector3 = a[0]
		m.tube([at, at + V(s * 0.05, -0.13, 0.05)], [0.01, 0.01], LEATHER, 3, false)
		z_gem(at + V(s * 0.03, -0.07, 0.045), a[1], 0.024, ice if s > 0 else wrap)
		for i in 2:
			h_lock(at + V(s * 0.05, -0.12, 0.05), at + V(s * (0.075 + 0.03 * i), -0.2, 0.065 - 0.03 * i), at + V(s * (0.085 + 0.05 * i), -0.32, 0.07 - 0.04 * i), 0.032, light if i else Color("4a5a78"), Color("56657f"), V(s * 0.5, 0, 1), 0.2, 0.7)
	var c := [1.47, 0.36, Vector2(0.17, 0.15), Vector2(0.56, 0.48), PI * 0.55, TAU - PI * 0.55, 7, -0.02, 0.11]
	z_cape_line(c, 0.8, 0.825, wrap)
	for i in 6: # Mondsichel
		var a0 := -2.3 + i * 0.62
		var a1 := a0 + 0.62
		var thin := func(a: float) -> float: return 0.12 - 0.06 * cos((a + 0.44) / 1.9 * PI / 2)
		z_cape_sign(c, 0.33, [Vector2.from_angle(a0) * 0.12, Vector2.from_angle(a1) * 0.12, Vector2.from_angle(a1) * thin.call(a1), Vector2.from_angle(a0) * thin.call(a0)], light)


## Pikk: Perlenschnuere, Amulett, bunte Baender am Stab
func _pikk_finery() -> void:
	var sky := Color("4ad0c0")
	var pink := Color("ff6ab0")
	var skirt := [[0.33, 0.34, 0.31], [0.64, 0.21, 0.19]]
	part(REST)
	for i in 12: # Stickerei am Saum
		var q := z_on(skirt, 0.39, (i + 0.5) * TAU / 12, 0.02)
		z_gem(q[0] + V(0, 0, -0.02), q[1], 0.026, [GOLD, sky, pink][i % 3], 1.3)
	z_chain(V(-0.2, 0.67, 0.12), V(-0.02, 0.63, 0.21), 0.07, 0.014, sky, V(0, 0, 0.06))
	z_chain(V(-0.2, 0.67, 0.12), V(-0.02, 0.63, 0.21), 0.12, 0.012, GOLD, V(0, 0, 0.09))
	# Amulett: Eidflamme in Messing auf dem Bauch
	m.disc(V(0, 0.86, 0.252), V(0, 0.1, 1), 0.052, 0.052, GOLD, 8)
	z_gem(V(0, 0.862, 0.258), V(0, 0.1, 1).normalized(), 0.032, glow(Color("ff9a28")), 1.3)
	arm_on() # Baender am Stab
	for i in 3:
		h_lock(V(-0.41, 1.5, 0.33), V(-0.36 + 0.02 * i, 1.32 - 0.05 * i, 0.38 - 0.03 * i), V(-0.38 + 0.05 * i, 1.12 - 0.07 * i, 0.4 - 0.05 * i), 0.026, [sky, GOLD, pink][i], [sky, GOLD, pink][i], V(0.3, 0, 1), 0.2, 0.8)
	for y: float in [0.45, 0.6, 1.1]:
		m.tube([V(-0.44, y, 0.306), V(-0.44, y + 0.03, 0.306)], [0.046, 0.046], GOLD, 6, false)
	off()


## Ysmeth: Ranken und Mondsteine am Kleid, Huefketten, Mond und Sterne auf dem Umhang
func _ysmeth_finery() -> void:
	var silver := Color("c4cdea")
	var shine := WHITE
	var moon := glow(Color("bfe4ff"))
	var gown := [[0.41, 0.345, 0.295], [0.475, 0.33, 0.28], [1.0, 0.158, 0.134]]
	part(REST)
	mark()
	z_band(gown, 0.53, 0.012, 14, shine, 0.065)
	z_row(gown, 0.444, 14, 0.016, moon, 0.025, 0.0, TAU, 1.5)
	for s: float in [-1.0, 1.0]: # Ranken seitlich der Mitte
		var p := []
		var ns := []
		for i in 6:
			var q := z_on(gown, 0.94 - i * 0.07, s * (0.22 + 0.1 * sin(i * 1.4)), 0.022 + i * 0.003)
			p.append(q[0])
			ns.append(q[1])
			if i in [1, 2, 3, 4]:
				h_leaf(q[0], q[0] + V(s * (0.03 if i % 2 else -0.03), -0.028, 0.012), 0.008, q[1], shine, Color(0, 0, 0, 0))
		m.strip(p, ns, 0.01, silver)
		z_gem(p[5], ns[5], 0.022, moon, 1.6)
		# Huefketten
		z_chain(V(0, 1.02, 0.165), V(s * 0.18, 1.03, 0.03), 0.07, 0.006, shine, V(s * 0.05, 0, 0.055), 6)
		z_chain(V(0, 1.02, 0.165), V(s * 0.18, 1.03, 0.03), 0.12, 0.006, silver, V(s * 0.06, 0, 0.07), 6)
	# Halskette in zwei Boegen
	z_chain(V(-0.07, 1.478, 0.05), V(0.07, 1.478, 0.05), 0.03, 0.005, shine, V(0, 0, 0.075), 8)
	z_chain(V(-0.1, 1.455, 0.055), V(0.1, 1.455, 0.055), 0.045, 0.005, silver, V(0, 0, 0.095), 8)
	z_gem(V(0, 1.392, 0.157), V(0, 0.3, 1).normalized(), 0.02, moon, 1.7)
	var c := [1.485, 0.12, Vector2(0.2, 0.15), Vector2(0.62, 0.59), PI * 0.56, TAU - PI * 0.56, 8, 0.0, 0.12]
	z_cape_line(c, 0.84, 0.858, silver)
	z_cape_line(c, 0.875, 0.882, silver)
	for i in 10:
		var a0 := -1.2 + i * 0.42
		var a1 := a0 + 0.42
		var thin := func(a: float) -> float: return 0.17 - 0.085 * sin((a + 1.2) / 4.2 * PI)
		z_cape_sign(c, 0.56, [Vector2.from_angle(a0) * 0.17, Vector2.from_angle(a1) * 0.17, Vector2.from_angle(a1) * thin.call(a1), Vector2.from_angle(a0) * thin.call(a0)], silver)
	for e: Array in [[Vector2(-0.03, 0.0), 0.05], [Vector2(-0.13, -0.2), 0.035], [Vector2(0.14, -0.22), 0.04], [Vector2(-0.2, 0.06), 0.028]]:
		for i in 4: # Sterne mit vier Spitzen
			var way := Vector2.from_angle(i * PI / 2)
			var out := way.orthogonal()
			z_cape_sign(c, 0.56, [e[0], e[0] + (way + out) * e[1] * 0.22, e[0] + way * e[1], e[0] + (way - out) * e[1] * 0.22], moon)


## Merrowin: Zahlen in Seelenlicht am Saum, Schluesselbund, Schriftrolle, Siegel auf dem Umhang
func _merrowin_finery() -> void:
	var soul := glow(Color("18e8d0"))
	var robe := [[0.1, 0.43, 0.37], [0.175, 0.415, 0.355], [0.98, 0.175, 0.15]]
	part(REST)
	mark()
	z_band(robe, 0.29, 0.016, 12, GOLD, 0.055)
	for i in 14: # Strichlisten rund um den Saum: vier Striche und ein Querstrich
		var a := 0.62 + i * (TAU - 1.24) / 13.0
		var q := z_on(robe, 0.235, a, 0.028)
		var side := V(cos(a), 0, -sin(a))
		for x: float in [-1.0, 0.0, 1.0]:
			m.strip([q[0] + side * x * 0.018 - V(0, 0.026, 0), q[0] + side * x * 0.018 + V(0, 0.026, 0)], [q[1], q[1]], 0.007, soul)
		m.strip([q[0] - side * 0.03 - V(0, 0.018, 0) + q[1] * 0.002, q[0] + side * 0.03 + V(0, 0.018, 0) + q[1] * 0.002], [q[1], q[1]], 0.007, soul)
	# Schluesselbund an der Schaerpe, Schriftrolle auf der anderen Seite
	for i in 3:
		var a := V(-0.17 - 0.015 * i, 1.0, 0.13 - 0.035 * i)
		pole(a, a + V(-0.02, -0.17 + 0.03 * i, 0.035), 0.009, GOLD)
		k.box(a + V(-0.035, -0.155 + 0.03 * i, 0.035), V(0.036, 0.028, 0.01), GOLD)
	m.tube([V(0.2, 1.02, 0.13), V(0.25, 0.8, 0.16)], [0.036, 0.036], Color("e8dcb8"), 6)
	m.tube([V(0.222, 0.925, 0.144), V(0.23, 0.89, 0.149)], [0.041, 0.041], Color("a02a4a"), 6, false)
	for s: float in [-1.0, 1.0]: # Quasten auf den Schultern
		z_gem(V(s * 0.255, 1.465, 0.05), V(s * 0.6, 0.6, 0.5).normalized(), 0.036, GOLD)
		for i in 3:
			h_lock(V(s * 0.27, 1.445, 0.02 + 0.04 * i), V(s * 0.315, 1.39, 0.03 + 0.045 * i), V(s * 0.325, 1.29, 0.03 + 0.05 * i), 0.018, GOLD, GOLD.lightened(0.3), V(s, 0, 0.4), 0.5, 0.8)
	m.disc(V(0, 1.462, 0.142), V(0, 0.2, 1), 0.03, 0.036, GOLD, 8)
	z_gem(V(0, 1.462, 0.146), V(0, 0.2, 1).normalized(), 0.023, soul, 1.4, 6)
	var c := [1.52, 0.14, Vector2(0.15, 0.13), Vector2(0.57, 0.51), PI * 0.62, TAU - PI * 0.62, 7, -0.02, 0.1]
	z_cape_line(c, 0.83, 0.85, GOLD)
	for i in 8: # Siegel: offenes Auge, das zaehlt
		var a0 := i * TAU / 8
		var a1 := a0 + TAU / 8
		var e := func(a: float, r: float) -> Vector2: return Vector2(cos(a) * r * 1.5, sin(a) * r * (0.62 + 0.3 * absf(sin(a))))
		z_cape_sign(c, 0.55, [e.call(a0, 0.12), e.call(a1, 0.12), e.call(a1, 0.095), e.call(a0, 0.095)], GOLD, 0.02)
	z_cape_sign(c, 0.55, range(6).map(func(i: int) -> Vector2: return Vector2.from_angle(i * TAU / 6) * 0.05), soul, 0.02)


## Urshka: Borten, Niete, Hauer am Guertel, Bemalung am Arm, Trommel auf dem Umhang
func _urshka_finery() -> void:
	var pelt := Color("f0e6d8")
	var chest := [[1.13, 0.272, 0.236], [1.24, 0.31, 0.25], [1.36, 0.325, 0.25], [1.46, 0.27, 0.205]]
	var belt := [[0.905, 0.262, 0.232], [0.935, 0.27, 0.24], [1.0, 0.262, 0.232]]
	part(REST)
	mark()
	z_row(chest, 1.165, 12, 0.015, GOLD, 0.02, 0.2, TAU - 0.2)
	z_row(belt, 0.96, 14, 0.019, Color("ffe9a8"), 0.004, 0.45, TAU - 0.45)
	for s: float in [-1.0, 1.0]: # Grate auf der Brust
		for w: Array in [[0.0, 0.022, GOLD]]:
			var p := []
			var ns := []
			for e: Array in [[1.16, 0.08], [1.24, 0.3], [1.31, 0.52], [1.39, 0.8]]:
				var q := z_on(chest, e[0] - w[0] * 0.35, s * (e[1] + w[0]), 0.05 - 0.02 * absf(e[1] - 0.45))
				p.append(q[0])
				ns.append(q[1])
			m.strip(p, ns, w[1], w[2])
		for i in 3: # Hauer an der Huefte
			var q := z_on(belt, 0.92, s * (0.78 + i * 0.52), 0.05)
			var at: Vector3 = q[0]
			h_lock(at, at + V(0, -0.06, 0) + q[1] * 0.02, at + V(0, -0.15 - 0.03 * (i % 2), 0) + q[1] * 0.02, 0.026, BONE, WHITE, q[1], 0.7, 0.9)
			z_gem(at + V(0, 0.01, 0), q[1], 0.026, GOLD, 1.0, 5)
	part(LEFT) # drei Streifen Bemalung am freien Oberarm, Reif darunter
	for i in 3:
		var at := V(0.455 + 0.035 * i, 1.33 - 0.05 * i, 0.182 - 0.006 * i)
		m.strip([at + V(-0.075, -0.045, -0.035), at + V(0, 0, 0.004), at + V(0.07, 0.03, -0.05)], [V(-0.4, 0, 1).normalized(), V(0, 0, 1), V(0.5, 0, 1).normalized()], [0.006, 0.02, 0.004], pelt)
	part(REST)
	var c := [1.52, 0.2, Vector2(0.2, 0.16), Vector2(0.63, 0.5), PI * 0.66, TAU - PI * 0.66, 6, -0.05, 0.1]
	z_cape_line(c, 0.8, 0.825, GOLD)
	z_cape_line(c, 0.84, 0.848, GOLD)
	for i in 12: # Trommel mit zwei Kloeppeln
		var a0 := i * TAU / 12
		var a1 := a0 + TAU / 12
		z_cape_sign(c, 0.55, [Vector2.from_angle(a0) * 0.17, Vector2.from_angle(a1) * 0.17, Vector2.from_angle(a1) * 0.135, Vector2.from_angle(a0) * 0.135], pelt, 0.02)
	for s: float in [-1.0, 1.0]:
		var way := Vector2(s * 0.7, 0.72)
		var out := way.orthogonal() * 0.016
		z_cape_sign(c, 0.55, [way * -0.23 - out, way * -0.23 + out, way * 0.23 + out, way * 0.23 - out], GOLD, 0.026 + 0.004 * s)


## Qarrith: Stickerei auf dem Frack, Taschenuhr, Einstecktuch, Nelke am Revers, Schulterstuecke
func _qarrith_finery(suit := Color("6a1a5c"), vest := Color("f0b434")) -> void:
	var ember := glow(Color("ffd23c"))
	part(REST)
	mark()
	# Uhrkette mit Taschenuhr
	z_chain(V(0.005, 1.1, 0.2), V(0.125, 1.03, 0.165), 0.06, 0.006, GOLD.lightened(0.25), V(0, 0, 0.022), 8)
	m.disc(V(0.075, 0.99, 0.205), V(0.2, 0, 1).normalized(), 0.036, 0.036, GOLD.darkened(0.15), 10)
	m.disc(V(0.076, 0.99, 0.21), V(0.2, 0, 1).normalized(), 0.027, 0.027, WHITE, 8)
	m.strip([V(0.077, 0.99, 0.214), V(0.08, 1.01, 0.214)], [Vector3.BACK, Vector3.BACK], 0.006, NIGHT)
	m.strip([V(0.077, 0.99, 0.214), V(0.092, 0.985, 0.212)], [Vector3.BACK, Vector3.BACK], 0.006, NIGHT)
	# Nelke am Revers mit Blatt
	var pin := _qarrith_brust(0.165, 1.35, 0.05)
	var pn := V(0.35, 0.1, 1).normalized()
	h_leaf(pin, pin + V(0.02, -0.07, 0.0), 0.014, pn, Color("2f8a4a"), Color(0, 0, 0, 0), 0.5, 0.2)
	h_bloom(pin, pn, 0.042, Color("ff3a50"), ember)
	h_bloom(pin + pn * 0.012 + V(0.002, 0.002, 0), pn.rotated(Vector3.BACK, 0.3), 0.026, Color("ff7080"), ember)
	# Einstecktuch in drei Spitzen
	for i in 3:
		var a := _qarrith_brust(0.182 + 0.018 * i, 1.232, 0.012)
		m._flat([a - V(0.014, 0, 0), a + V(0.018, 0, -0.008), a + V(0.012 + 0.006 * i, 0.055 - 0.008 * absf(i - 1), 0.0)], V(0.5, 0.1, 1).normalized(), WHITE if i % 2 else Color("ffe3ec"))
	m.strip([_qarrith_brust(0.162, 1.228, 0.016), _qarrith_brust(0.218, 1.24, 0.018)], [V(0.5, 0, 1).normalized(), V(0.8, 0, 0.7).normalized()], 0.014, GOLD)
	for x: float in [-1.0, 1.0]:
		# Ranke auf dem Vorderteil
		var p := []
		var ns := []
		for i in 6:
			var y := 1.24 - i * 0.05
			var a := _qarrith_brust(x * (0.148 - 0.004 * i + 0.012 * sin(i * 2.2)), y, 0.006)
			var n := V(x * 0.9, 0, 0.75).normalized()
			p.append(a + n * 0.005)
			ns.append(n)
			if i > 0 and i < 5:
				h_leaf(p[i], p[i] + V(x * (0.016 if i % 2 else -0.016), 0.03, 0.0), 0.007, n, GOLD.lightened(0.15), Color(0, 0, 0, 0))
		if x < 0.0:
			m.strip(p, ns, 0.007, GOLD)
		else:
			m.strip(p.slice(1), ns.slice(1), 0.007, GOLD)
		# Goldborte und Flammenzungen auf den Schoessen
		var b := V(x * 0.25, 0.1, -1).normalized()
		m.strip([V(x * 0.03, 0.96, -0.185), V(x * 0.075, 0.44, -0.368), V(x * 0.255, 0.29, -0.342)], [b, b, b], 0.018, GOLD)
		m.strip([V(x * 0.055, 0.9, -0.21), V(x * 0.098, 0.47, -0.362), V(x * 0.225, 0.365, -0.335)], [b, b, b], 0.007, GOLD)
		for i in 3:
			var at := V(x * (0.125 + 0.022 * i), 0.76 - i * 0.13, -0.254 - i * 0.047)
			m._flat([at + V(-0.026, 0, 0), at + V(0, -0.035, -0.008), at + V(0.026, 0, 0), at + V(0, 0.07, 0.018)], b, GOLD if i % 2 else ember)
		# Schulterstueck mit Fransen
		var tilt := -x * 0.42
		var turn := Basis(Vector3.BACK, tilt)
		var c := V(x * 0.262, 1.468, 0.0)
		h_plate(c, V(0.094, 0.062, 0.1), tilt, suit.lightened(0.13), GOLD, 10)
		z_gem(c + turn * V(0, 0.058, 0.02), turn * V(0, 1, 0.3).normalized(), 0.024, ember, 1.0, 5)
		for i in 7:
			var a := x * PI / 2 + (i - 3) * 0.36
			var o: Vector3 = turn * V(sin(a), 0, cos(a))
			var f: Vector3 = c + turn * V(sin(a) * 0.108, -0.012, cos(a) * 0.114)
			h_lock(f, f + o * 0.012 - V(0, 0.035, 0), f + o * 0.01 - V(0, 0.082, 0), 0.0125, GOLD, GOLD.lightened(0.3), o, 0.6, 0.8)
	for i in 3: # Westenknoepfe in zwei Reihen, dazwischen Rauten
		for x: float in [-0.034, 0.034]:
			z_gem(V(x, 1.13 - i * 0.075, 0.189 - 0.004 * i), Vector3.BACK, 0.013, ember, 1.0, 5)
		m._flat([V(-0.014, 1.09 - i * 0.075, 0.1875), V(0, 1.068 - i * 0.075, 0.1865), V(0.014, 1.09 - i * 0.075, 0.1875), V(0, 1.112 - i * 0.075, 0.189)], Vector3.BACK, vest.darkened(0.3))
	part(HEAD) # Ohrringe
	var h := V(0, 1.81, 0.04)
	var r := 0.182
	for x: float in [-1.0, 1.0]:
		var a := h + V(x * 1.14, 0.02, -0.06) * r
		m.tube([a, a - V(0, 0.022, 0)], [0.004, 0.004], GOLD, 3, false)
		h_form([[a - V(0, 0.018, 0), 0.0, 0.0, GOLD], [a - V(0, 0.034, 0), 0.013, 0.013, GOLD.darkened(0.15)], [a - V(0, 0.05, 0), 0.015, 0.015, ember], [a - V(0, 0.085, 0), 0.0, 0.0, ember]], 5)


## Vharoth: Eidrunen auf den Platten, Nieten, Ketten ueber der Brust, verblasste Flamme auf dem Umhang
func _vharoth_finery(armed: bool) -> void:
	var rim := Color("8d7fc0") if armed else Color("c4cce4")
	var soul := glow(Color("c9a8ff")) if armed else GOLD
	var old := GOLD.darkened(0.3) if armed else GOLD
	var coat := [[0.47, 0.375, 0.335], [0.76, 0.325, 0.285], [0.99, 0.24, 0.21]]
	var belt := [[0.985, 0.258, 0.222], [1.075, 0.255, 0.22]]
	part(REST)
	mark()
	z_row(belt, 1.03, 12, 0.022, old, 0.008, 0.45, TAU - 0.45)
	z_band(coat, 0.57, 0.018, 10, old, 0.07)
	for s: float in [-1.0, 1.0]:
		for i in 2: # Zeichen seitlich auf dem Harnisch
			_vharoth_zeichen(V(s * (0.222 + 0.02 * i), 1.265 + 0.11 * i, 0.212 - 0.006 * i), V(s * 0.75, 0, 1).normalized(), Vector3.UP, 0.04, 1 if i == 0 else 0, soul)
	if not armed: # Risse, mit Gold geflickt
		var hull := [[1.222, 0.276, 0.228], [1.36, 0.33, 0.24], [1.49, 0.27, 0.2]]
		for w: Array in [[[1.0, 1.485], [1.08, 1.44], [0.96, 1.4], [1.1, 1.35], [1.0, 1.31]], [[0.96, 1.4], [0.8, 1.375]], [[-1.0, 1.485], [-0.92, 1.43], [-1.06, 1.39], [-0.95, 1.33]], [[-1.06, 1.39], [-1.25, 1.36]], [[-0.62, 1.235], [-0.52, 1.28], [-0.66, 1.32]]]:
			var p := w.map(func(q: Array) -> Array: return z_on(hull, q[1], q[0], 0.014))
			m.strip(p.map(func(q: Array) -> Vector3: return q[0]), p.map(func(q: Array) -> Vector3: return q[1]), 0.008, soul)
	z_chain(V(-0.27, 1.5, 0.2), V(0.27, 1.5, 0.2), 0.09, 0.014, rim, V(0, 0, 0.1), 6)
	z_chain(V(-0.25, 1.05, 0.13), V(-0.05, 1.01, 0.25), 0.1, 0.012, rim.darkened(0.2), V(0, 0, 0.07))
	# Schluessel des Turms am Guertel
	pole(V(-0.2, 1.0, 0.2), V(-0.215, 0.8, 0.25), 0.013, old)
	k.box(V(-0.235, 0.815, 0.25), V(0.05, 0.04, 0.014), old)
	var c := [1.6, 0.1, Vector2(0.22, 0.18), Vector2(0.73, 0.59), PI * 0.58, TAU - PI * 0.58, 14, -0.03, 0.075]
	z_cape_line(c, 0.76, 0.768, old)
	z_cape_line(c, 0.8, 0.818, old)
	z_cape_star(c, 0.5, FLAME, 1.6, old)
	z_cape_star(c, 0.5, FLAME, 0.8, soul.lightened(0.2) if not armed else soul, 0.012)


## Feines, weiches Gesicht mit mehr Punkten: schmales Kinn, hohe Wangen, kleine Nase.
## o: jaw = Breite des Untergesichts, nose = Hoehe, wide = Breite der Nase, chin = Kinn nach vorn, brow = Brauenwulst,
## edge = Kieferkante und gerades Kinn, cheek = Wangenknochen, long = Laenge des Untergesichts, red = wie kraeftig die Wangen gefaerbt sind
func h_fair(at: Vector3, r: float, skin: Color, blush: Color, o := {}) -> Dictionary:
	# Hoehe, Breite, Tiefe vorn
	var list := [[-1.1, 0.2, 0.62], [-1.04, 0.29, 0.82], [-0.93, 0.39, 0.9], [-0.8, 0.49, 0.9], [-0.62, 0.62, 0.92], [-0.45, 0.735, 0.94], [-0.3, 0.83, 0.95], [-0.14, 0.915, 0.95], [0.04, 0.94, 0.945], [0.22, 0.95, 0.96], [0.44, 0.94, 0.97], [0.76, 0.86, 0.88]]
	var way := [-1.8, -1.35, -1.02, -0.76, -0.54, -0.36, -0.2, -0.09, 0.0, 0.09, 0.2, 0.36, 0.54, 0.76, 1.02, 1.35, 1.8]
	var hill := func(x: float, y: float, cx: float, cy: float, wx: float, wy: float) -> float: return exp(-pow((x - cx) / wx, 2) - pow((y - cy) / wy, 2))
	var grid := []
	for q: Array in list:
		var row := []
		for a: float in way:
			var x: float = sin(a) * q[1] * lerpf(1.0, o.get("jaw", 1.0), smoothstep(0.0, -0.6, q[0]))
			x += signf(x) * o.get("edge", 0.0) * hill.call(0.0, q[0], 0.0, -0.68, 1.0, 0.22) * smoothstep(0.15, 0.75, absf(sin(a)))
			var z: float = cos(a) * (q[2] if cos(a) > 0.0 else 0.9)
			var y: float = q[0] if q[0] > -0.4 else -0.4 + (q[0] + 0.4) * 0.9 * o.get("long", 1.0)
			z += o.get("nose", 1.0) * (0.17 * hill.call(x, y, 0.0, -0.27, 0.11 * o.get("wide", 1.0), 0.13) + 0.07 * hill.call(x, y, 0.0, -0.02, 0.09 * o.get("wide", 1.0), 0.26)) # Nase
			z += 0.045 * hill.call(x, y, 0.0, -0.57, 0.2, 0.12) + (0.03 + o.get("chin", 0.0)) * hill.call(x, y, 0.0, -0.9, 0.2, 0.12) # Lippen, Kinn
			for s: float in [-1.0, 1.0]:
				z += o.get("brow", 0.0) * hill.call(x, y, s * 0.36, 0.38, 0.3, 0.1) + (0.035 + o.get("cheek", 0.0)) * hill.call(x, y, s * 0.52, -0.3, 0.24, 0.2) - 0.045 * hill.call(x, y, s * 0.34, 0.1, 0.24, 0.16)
			row.append(at + V(x, y, z) * r)
		grid.append(row)
	var tone := func(_i: int, _j: int, p: Vector3, c: Color) -> Color:
		var q := (p - at) / r
		var red: float = hill.call(absf(q.x), q.y, 0.56, -0.32, 0.24, 0.17)
		c = c.lerp(blush, 0.75 * red * float(o.get("red", 1.0)))
		if q.y < -1.0:
			return c.darkened(0.1)
		return c.lightened(0.25 * float(hill.call(q.x, q.y, 0.0, -0.22, 0.06, 0.12)))
	var from := k.v.size()
	h_mesh(grid, list.map(func(_q: Array) -> Color: return skin), false, -0.6, 0.12, tone)
	return {"at": at, "r": r, "from": from, "to": k.v.size()}


## Grosse, runde Augen mit zweifarbiger Iris, Lidfalte, Wimpern und zwei Lichtpunkten
func h_fair_eyes(face: Dictionary, iris: Color, shine: Color, lash: Color, brow: Color, o := {}) -> void:
	var dx: float = o.get("dx", 0.37)
	var y0: float = o.get("y", 0.05)
	var w: float = o.get("w", 0.245)
	var way: Array = MIENS.get(mien, MIENS[""])
	var t: float = o.get("h", 0.23) * lerpf(1.0, way[0], 0.8)
	var cant: float = o.get("tilt", 0.35) + way[1] * 0.35
	var skin: Color = k.c[face.from]
	var look := 0.0
	for s: float in [-1.0, 1.0]:
		look = s * 0.26 if mien == "denkt" else -0.03
		var pt := func(x: float, y: float) -> Vector2: return Vector2(s * (dx + x * w), y0 + y * t + x * w * cant * 0.4)
		var egg := func(cx: float, cy: float, rx: float, ry: float) -> Array: return range(10).map(func(i: int) -> Vector2: return pt.call(cx + cos(i * TAU / 10) * rx, cy + sin(i * TAU / 10) * ry))
		h_plane(face, Vector2(s * dx, y0), Vector2(w, t))
		h_patch(face, [pt.call(-1.0, -0.25), pt.call(-0.65, 0.45), pt.call(-0.05, 0.88), pt.call(0.55, 0.8), pt.call(1.0, 0.3), pt.call(0.62, -0.5), pt.call(0.0, -0.82), pt.call(-0.62, -0.68)], 0.02, o.get("white", Color("f8f6ff")))
		h_patch(face, egg.call(look, 0.06, 0.7, 0.86), 0.03, iris.darkened(0.45))
		h_patch(face, egg.call(look, 0.0, 0.59, 0.76), 0.036, iris)
		h_patch(face, egg.call(look, -0.34, 0.42, 0.36), 0.041, shine)
		h_patch(face, egg.call(look, 0.08, 0.28, 0.42), 0.047, o.get("pupil", Color("10182a")))
		h_patch(face, egg.call(look + 0.24, 0.36 - 0.6 * float(o.get("lid", 0.0)), 0.17, 0.24), 0.05, WHITE)
		h_patch(face, egg.call(look - 0.22, -0.32, 0.09, 0.12), 0.066, WHITE)
		var lid: float = o.get("lid", 0.0) * clampf(1.6 - way[0] * 0.6, 0.5, 1.2) # gesenktes Lid
		if lid > 0.0:
			var skin2 := skin.darkened(0.13).lerp(Color("b07a90"), 0.18)
			var xs := [-1.0, -0.62, -0.05, 0.55, 1.02]
			var top := [0.0, 0.72, 1.16, 1.08, 0.5]
			var low := [-0.2, 0.5 - lid * 0.6, 0.96 - lid, 0.88 - lid, 0.36]
			h_line(face, range(5).map(func(i: int) -> Vector2: return pt.call(xs[i], (top[i] + low[i]) * 0.5)), range(5).map(func(i: int) -> float: return (top[i] - low[i]) * t), 0.052, skin2)
		# Oberlid mit Schwung nach aussen, feine Unterwimpern, Lidfalte
		h_line(face, [pt.call(-1.06, -0.2), pt.call(-0.65, 0.5 - lid * 0.6), pt.call(-0.05, 0.96 - lid), pt.call(0.58, 0.88 - lid), pt.call(1.08, 0.4), pt.call(lerpf(1.1, 1.42, o.get("wing", 1.0)), lerpf(0.12, 0.62, o.get("wing", 1.0)))], [0.02, 0.045, 0.07, 0.08, 0.075, 0.0].map(func(b: float) -> float: return b * o.get("lw", 1.0)), 0.055, lash)
		if o.get("lashes", true):
			for e: Array in [[0.82, 0.68, 1.22, 1.02]]:
				h_line(face, [pt.call(e[0], e[1]), pt.call(e[2], e[3])], [0.05, 0.0], 0.055, lash)
			h_line(face, [pt.call(0.15, -0.84), pt.call(0.65, -0.52), pt.call(1.0, 0.2)], [0.01, 0.022, 0.03], 0.05, lash)
			h_line(face, [pt.call(-0.6, 0.95), pt.call(0.1, 1.38), pt.call(0.8, 1.2)], [0.01, 0.026, 0.01], 0.03, skin.darkened(0.3))
		face.erase("eye")
		var lift: float = (way[2] if mien != "denkt" or s > 0.0 else -0.25) * 0.8
		var bend: float = way[1]
		var by: float = o.get("by", 1.95)
		var tall: float = o.get("h", 0.23)
		var high := func(x: float, y: float) -> Vector2: return Vector2(s * (dx + x * w), y0 + (y + lift) * tall + x * w * 0.1)
		h_line(face, [high.call(-0.85, by - 0.1 - bend * 0.55), high.call(-0.1, by + 0.22 - bend * 0.12), high.call(0.6, by + 0.3 + 0.12 * bend), high.call(1.25, by - 0.05 + 0.3 * bend)], [0.05, 0.07, 0.055, 0.0].map(func(b: float) -> float: return b * o.get("bw", 1.0)), o.get("bl", 0.04), brow)


## Geschwungene Lippen, je Miene andere Mundwinkel und Oeffnung
func h_fair_mouth(face: Dictionary, y: float, w: float, lip: Color, gloss := true) -> void:
	# Mundwinkel, Oeffnung, Breite, schief
	var way: Array = {"": [0.02, 0.0, 1.0, 0.0], "froh": [0.085, 0.13, 1.3, 0.0], "zorn": [-0.045, 0.03, 0.95, 0.0], "trauer": [-0.05, 0.0, 0.9, 0.0], "staunt": [0.0, 0.14, 0.62, 0.0], "denkt": [0.015, 0.0, 0.85, 0.035]}[mien]
	w *= way[2]
	var gap: float = way[1]
	var side := func(e: float) -> float: return way[0] * absf(e) * absf(e) + way[3] * e
	var up := []
	var low := []
	var mid := []
	for e: float in [-1.0, -0.5, -0.2, 0.0, 0.2, 0.5, 1.0]:
		var bow: float = 1.0 - absf(e)
		up.append(Vector2(e * w, y + side.call(e) + 0.03 * bow - (0.012 if e == 0.0 else 0.0)))
		mid.append(Vector2(e * w, y + side.call(e) - gap * 0.5 * sqrt(bow)))
		low.append(Vector2(e * w * 0.92, y + side.call(e) - gap * sqrt(bow) - 0.05 * bow))
	if gap > 0.0:
		h_line(face, mid, [0.01, gap * 0.8, gap, gap, gap, gap * 0.8, 0.01], 0.03, Color("5a1626"))
		if mien != "staunt":
			h_line(face, mid.slice(1, 6).map(func(q: Vector2) -> Vector2: return q + Vector2(0, gap * 0.25)), [0.01, gap * 0.4, gap * 0.45, gap * 0.4, 0.01], 0.04, WHITE)
	h_line(face, low, [0.01, 0.06, 0.082, 0.085, 0.082, 0.06, 0.01], 0.035, lip.lightened(0.14))
	h_line(face, up, [0.012, 0.045, 0.06, 0.045, 0.06, 0.045, 0.012], 0.04, lip)
	if gap == 0.0:
		h_line(face, mid, [0.012, 0.018, 0.02, 0.02, 0.02, 0.018, 0.012], 0.05, lip.darkened(0.45))
	if gloss:
		h_line(face, [Vector2(-w * 0.32, low[3].y - 0.012), Vector2(w * 0.32, low[3].y - 0.012)], [0.012, 0.012], 0.05, lip.lightened(0.5))


## Weiche Haarstraehne durch mehrere Punkte, in der Mitte am breitesten
func h_wave(pts: Array, w: float, col: Color, tip: Color, out: Vector3, flat := 0.42, fine_ := 2) -> void:
	var n := pts.size() - 1
	var rings := []
	for i in n * fine_ + 1:
		var a := mini(i / fine_, n - 1)
		var f := float(i) / fine_ - a
		var p: Vector3 = (pts[a] as Vector3).cubic_interpolate(pts[a + 1], pts[maxi(a - 1, 0)], pts[mini(a + 2, n)], f)
		var t := float(i) / (n * fine_)
		var b := w * lerpf(0.75, 1.0, minf(t * 4.0, 1.0)) * sqrt(maxf(1.0 - pow(t, 2.4), 0.0))
		rings.append([p, b, b * flat, col.lerp(tip, t * t)])
	h_form(rings, 6, {"fwd": out, "crease": -0.2, "side": 0.25})


## Kleine Bluete
func h_bloom(at: Vector3, n: Vector3, r: float, col: Color, heart: Color) -> void:
	var x := n.cross(Vector3.UP).normalized()
	var y := x.cross(n)
	for i in 5:
		var d := x * cos(i * TAU / 5 + 0.3) + y * sin(i * TAU / 5 + 0.3)
		var e := x * -sin(i * TAU / 5 + 0.3) + y * cos(i * TAU / 5 + 0.3)
		m._flat([at, at + (d * 0.6 - e * 0.45) * r + n * r * 0.2, at + d * r + n * r * 0.12, at + (d * 0.6 + e * 0.45) * r + n * r * 0.2], (n + d * 0.35).normalized(), col.darkened(0.06 * (i % 2)))
	z_gem(at + n * r * 0.12, n, r * 0.3, heart, 1.0, 5)


func _sileth() -> void:
	var green := Color("17924c")
	var deep := Color("0b4f33")
	var lime := Color("a9dc62")
	var ivory := Color("f0e6c8")
	var lace := Color("0a3427")
	var hair := Color("d2cdde")
	var silver := Color("a9a5c4")
	var skin := SKIN.lightened(0.24)
	var gem := glow(Color("a0ffd0"))
	hip = 0.86
	sho = 1.4
	for s: float in [-1.0, 1.0]:
		h_leg(s, 0.1, 0.09, deep, LEATHER, LEATHER.lightened(0.18), 0.06 if s < 0 else -0.05, 0.19, 0.75, LEATHER.darkened(0.12), 5)
	# Kleid, Mieder mit Spitze und Schnuerung, freie Schultern
	h_up([[0.55, 0.285, 0.245, ivory, 0, 0.05], [0.615, 0.272, 0.232, green, 0, 0.05], [1.0, 0.15, 0.128, green]], 10, {"side": 0.8})
	m.bumps = [[V(0.072, 1.27, 0.14), 0.08, V(0, 0, 0.03)], [V(-0.072, 1.27, 0.14), 0.08, V(0, 0, 0.03)]]
	h_up([[1.0, 0.166, 0.142, GOLD], [1.05, 0.152, 0.13, deep], [1.17, 0.168, 0.136, deep], [1.29, 0.192, 0.145, deep], [1.335, 0.186, 0.138, skin], [1.395, 0.172, 0.112, skin], [1.445, 0.115, 0.088, skin], [1.485, 0.062, 0.064, skin], [1.6, 0.05, 0.054, skin]], 12, {"crease": 0.3})
	m.bumps = []
	var bust := [[1.17, 0.168, 0.136], [1.29, 0.192, 0.145], [1.335, 0.186, 0.138]]
	for i in 12: # Spitze am Ausschnitt, vorn herzfoermig
		var a := (i + 0.5) * TAU / 12
		var front := maxf(cos(a), 0.0)
		var q := z_on(bust, 1.3, a, 0.012 + 0.024 * front)
		var side: Vector3 = V(cos(a), 0, -sin(a)) * 0.052
		var top: Vector3 = V(0, 0.04 + 0.018 * (1.0 if absf(sin(a)) > 0.3 else 0.0), 0) - q[1] * 0.006
		m._flat([q[0] - side - V(0, 0.022, 0), q[0] + side - V(0, 0.022, 0), q[0] + side * 0.8 + top * 0.6, q[0] + top, q[0] - side * 0.8 + top * 0.6], q[1], lace)
		z_gem(q[0] + V(0, 0.012, 0) + q[1] * 0.003, q[1], 0.011, GOLD)
	for i in 5: # Schnuerung
		var y := 1.075 + i * 0.038
		var z := 0.142 + i * 0.0035
		for s: float in [-1.0, 1.0]:
			m.strip([V(-s * 0.022, y, z), V(s * 0.022, y + 0.032, z + 0.002)], [Vector3.BACK, Vector3.BACK], 0.008, GOLD)
	for s: float in [-1.0, 1.0]:
		m.strip([V(s * 0.03, 1.06, 0.141), V(s * 0.036, 1.18, 0.15), V(s * 0.05, 1.262, 0.176)], [V(s * 0.2, 0, 1), V(s * 0.2, 0, 1), V(s * 0.2, 0, 1)], 0.012, green)
	m.disc(V(0, 1.025, 0.15), V(0, 0, 1), 0.036, 0.04, lime, 6)
	# Halskette mit Blattanhaenger
	mark()
	z_chain(V(-0.062, 1.485, 0.045), V(0.062, 1.485, 0.045), 0.05, 0.0055, silver.darkened(0.25), V(0, 0, 0.088), 8)
	z_gem(V(0, 1.42, 0.135), V(0, 0.35, 1).normalized(), 0.02, gem, 1.5)
	for s: float in [-1.0, 1.0]:
		h_leaf(V(s * 0.008, 1.425, 0.134), V(s * 0.046, 1.434, 0.127), 0.011, V(0, 0.3, 1).normalized(), silver, Color(0, 0, 0, 0), 0.5, 0.2)
	h_cape(1.43, 0.45, Vector2(0.15, 0.1), Vector2(0.4, 0.34), PI * 0.58, TAU - PI * 0.58, 6, green, ivory, deep, 0.0, 0.08)
	# Puffaermel unter der freien Schulter, mit Spitze und Blattsaum
	var puff := func(s: float, sh: Vector3, el: Vector3) -> void:
		var d := (el - sh).normalized()
		h_form([[sh + d * 0.045, 0.074, 0.074, lace], [sh + d * 0.06, 0.082, 0.082, [lace, green]], [sh + d * 0.12, 0.112, 0.108, green, 0.05], [sh + d * 0.19, 0.098, 0.096, green, 0.05], [sh + d * 0.225, 0.07, 0.07, GOLD], [sh + d * 0.24, 0.068, 0.068, GOLD]], 8, {"fwd": Vector3.BACK})
		for i in 5:
			var a := i * TAU / 5
			var u := d.cross(Vector3.BACK).normalized()
			var o := u * sin(a) + u.cross(d) * cos(a)
			h_leaf(sh + d * 0.055 + o * 0.082, sh + d * 0.16 + o * 0.122, 0.03, o, lime if i % 2 else ivory, Color(0, 0, 0, 0), 0.5, 0.25)
	arm_on()
	var hand := V(-0.32, 1.08, 0.26)
	var ad := V(-0.42, 0.85, 0.32).normalized()
	h_arm(-1, V(-0.205, 1.355, 0), V(-0.36, 1.14, -0.02), hand, 0.064, skin, LEATHER, GOLD, skin, ad, 6)
	puff.call(-1.0, V(-0.205, 1.355, 0), V(-0.36, 1.14, -0.02))
	h_arrow(V(-0.32, 1.08, 0.28), ad, 0.32, 0.4, WOOD, WHITE, lime)
	off()
	part(LEFT)
	h_arm(1, V(0.205, 1.355, 0), V(0.38, 1.22, 0.06), V(0.46, 1.16, 0.32), 0.064, skin, LEATHER, GOLD, skin, V(0.42, 0.86, 0.28), 6)
	puff.call(1.0, V(0.205, 1.355, 0), V(0.38, 1.22, 0.06))
	h_bow(V(0.47, 1.16, 0.35), V(0.42, 0.86, 0.28).normalized(), V(0.55, -0.45, 0.6).normalized(), 0.98, ivory, GOLD, WHITE, 0.045)
	part(REST)
	# Koecher mit Goldrand und weissen Federn
	h_form([[V(0.14, 0.98, -0.27), 0.06, 0.05, LEATHER], [V(-0.075, 1.34, -0.26), 0.075, 0.065, GOLD], [V(-0.1, 1.385, -0.26), 0.08, 0.07, GOLD]], 5, {"caps": true})
	for i in 3:
		var f := V(-0.12 - 0.045 * (i - 1), 1.37, -0.26 + 0.04 * (i % 2))
		both([f + V(0.02, 0, 0), f + V(0.01, 0.1, 0), f + V(-0.04, 0.2, 0), f + V(-0.06, 0.09, 0)], V(0, 0.1, -1), WHITE, WHITE)
	part(HEAD)
	var h := V(0, 1.7, 0.03)
	var r := 0.142
	mark(SMOOTH)
	var face := h_fair(h, r, skin, Color("e8a090"))
	h_fair_eyes(face, Color("5fa88a"), Color("c4ecd0"), Color("3a2f38"), Color("6f6070"), {"dx": 0.355, "y": 0.07, "w": 0.235, "h": 0.2, "tilt": 0.3, "lw": 0.72, "by": 2.0, "bw": 1.0, "lid": 0.4})
	h_fair_mouth(face, -0.545, 0.185, Color("c0626a"))
	for s: float in [-1.0, 1.0]:
		h_ear(h + V(s * 0.12, -0.005, 0.0), h + V(s * 0.245, 0.135, -0.06), 0.032, skin, skin.lerp(Color("e8a090"), 0.4).darkened(0.14))
		m.tube([h + V(s * 0.14, -0.035, 0.012), h + V(s * 0.141, -0.07, 0.014)], [0.004, 0.004], silver, 3, false)
		z_gem(h + V(s * 0.141, -0.086, 0.018), V(s * 0.5, 0, 1).normalized(), 0.013, gem, 1.7)
	# Haar: Mittelscheitel, weicher Ansatz, hinten lang
	h_up([[h.y - 0.75 * r, 0.78 * r, 0.6 * r, silver, h.z - 0.5 * r], [h.y - 0.1 * r, 1.02 * r, 0.86 * r, hair, h.z - 0.24 * r], [h.y + 0.5 * r, 1.07 * r, 1.0 * r, hair, h.z - 0.12 * r]], 12, {"a0": 1.35, "a1": TAU - 1.35, "crease": -0.2, "side": 0.4, "lining": silver.darkened(0.3)})
	h_up([[h.y + 0.5 * r, 1.07 * r, 1.0 * r, hair, h.z - 0.12 * r], [h.y + 0.84 * r, 0.92 * r, 0.94 * r, hair, h.z - 0.08 * r], [h.y + 1.08 * r, 0.56 * r, 0.62 * r, hair, h.z - 0.06 * r], [h.y + 1.17 * r, 0.0, 0.0, hair, h.z - 0.06 * r]], 14, {"crease": -0.2, "side": 0.3})
	for i in 7:
		var a := PI + (i - 3) * 0.33
		var q := V(sin(a), 0, cos(a))
		var x := V(cos(a), 0, -sin(a)) * (0.028 if i % 2 else -0.028)
		h_wave([h + V(0, 0.4 * r, -0.01) + q * 0.95 * r, h + V(0, -0.6 * r, -0.03) + q * 1.05 * r + x, h + V(0, -1.4 * r, -0.03) + q * 0.2 - x, V(q.x * 0.24, 1.34, q.z * 0.22 - 0.05) + x, V(q.x * 0.28, 1.18 - 0.02 * absf(i - 3), q.z * 0.29 - 0.05) - x, V(q.x * 0.28, 1.02 - 0.05 * (i % 2), q.z * 0.33 - 0.05)], 0.066, hair if i % 2 else hair.lerp(silver, 0.4), silver, q, 0.42)
	for s: float in [-1.0, 1.0]:
		var at := func(x: float, y: float, z: float) -> Vector3: return h + V(s * x, y, z) * r
		# vom Scheitel in zwei Bahnen ueber die Schlaefe nach hinten
		h_wave([at.call(0.0, 1.06, 0.55), at.call(0.2, 0.92, 0.88), at.call(0.6, 0.62, 0.86), at.call(0.93, 0.22, 0.6), at.call(1.04, -0.35, 0.34)], 0.25 * r, hair, hair.lerp(silver, 0.5), V(s * 0.6, 0.4, 1), 0.32)
		h_wave([at.call(0.02, 1.14, 0.3), at.call(0.4, 1.02, 0.6), at.call(0.82, 0.68, 0.5), at.call(1.06, 0.2, 0.2), at.call(1.02, -0.4, 0.05)], 0.27 * r, hair.lightened(0.15), silver, V(s * 0.7, 0.6, 0.5), 0.35)
		# feine lose Straehnen am Gesicht
		h_wave([at.call(0.5, 0.78, 0.86), at.call(0.9, 0.4, 0.68), at.call(1.06, -0.15, 0.5), at.call(0.95, -0.75, 0.52), at.call(1.06, -1.3, 0.7), at.call(0.9, -1.85, 0.95)], 0.062 * r, hair.lightened(0.3), hair, V(s * 0.6, 0.2, 1), 0.7)
		h_wave([at.call(0.94, 0.2, 0.62), at.call(1.08, -0.5, 0.6), at.call(1.0, -1.1, 0.72), at.call(1.2, -1.7, 0.86)], 0.07 * r, hair, silver, V(s, 0.2, 0.7), 0.7)
		# lockerer Zopf vor der Schulter: Straenge, die sich abwechselnd ueberkreuzen
		var way := [at.call(1.0, -0.2, 0.22), at.call(1.08, -0.95, 0.42), at.call(1.12, -1.75, 0.92), at.call(1.06, -2.6, 1.22), at.call(0.98, -3.5, 1.3), at.call(1.06, -4.3, 1.22)]
		var on := func(t: float) -> Vector3:
			var i := mini(int(t * 5.0), 4)
			return (way[i] as Vector3).cubic_interpolate(way[i + 1], way[maxi(i - 1, 0)], way[mini(i + 2, 5)], t * 5.0 - i)
		for i in 15:
			var t := i / 15.0
			var fat := lerpf(0.29, 0.17, t) * r * (1.0 if i > 0 else 0.8)
			var dir := 1.0 if i % 2 else -1.0
			var c: Vector3 = on.call(t)
			var e: Vector3 = on.call(minf(t + 0.2, 1.0))
			var side := V(1, 0, -0.25 * s) * dir * fat * 0.55
			var lift := V(s * 0.15, 0, 1) * fat * 0.28
			h_form([[c + side * 1.1, fat * 0.3, fat * 0.25, silver], [c.lerp(e, 0.35) + side * 0.95 + lift, fat * 0.62, fat * 0.5, hair], [c.lerp(e, 0.7) + side * 0.2 + lift, fat * 0.6, fat * 0.48, hair.lightened(0.2)], [e - side * 0.55, 0.0, 0.0, silver]], 6, {"fwd": V(s * 0.3, 0, 1), "crease": -0.1, "side": 0.25})
		var tail: Vector3 = on.call(1.0)
		h_form([[tail + V(0, 0.022, 0), 0.026, 0.026, GOLD], [tail - V(0, 0.012, 0), 0.026, 0.026, GOLD]], 6)
		for i in 3: # Quaste in Locken
			var x := (i - 1) * 0.022
			h_wave([tail, tail + V(x * 1.4, -0.05, 0.012), tail + V(x * 0.5 + s * 0.012, -0.1, 0.02), tail + V(x * 1.6 - s * 0.01, -0.16 - 0.02 * (i % 2), 0.012)], 0.022, hair, silver, V(0, 0, 1), 0.6)
	mark()
	# Haarschmuck: zwei Silberzweige, die am Scheitel beginnen und sich an die Schlaefen legen
	for s: float in [-1.0, 1.0]:
		var twig := []
		for i in 7:
			var t := i / 6.0
			var a := s * lerpf(0.3, 1.5, t)
			var y := lerpf(0.9, 0.44, t)
			var rr := sqrt(maxf(1.0 - pow(y * 0.76, 2.0), 0.0)) * 1.33
			twig.append(h + V(sin(a) * rr, y, cos(a) * rr * 0.96 - 0.06) * r)
		m.tube(twig, twig.map(func(_p: Vector3) -> float: return 0.006), GOLD, 4, false)
		for i in 6:
			var c: Vector3 = twig[i]
			var n: Vector3 = (c - h).normalized()
			var along := ((twig[i + 1] as Vector3) - c).normalized()
			var up_ := n.cross(along).normalized() * -s
			if up_.y < 0.0:
				up_ = -up_
			for e: Array in [[1.0, 0.052], [-0.8, 0.034]]:
				h_leaf(c + n * 0.004, c + (along * 0.55 + up_ * e[0]).normalized() * e[1] + n * 0.014, 0.0125, n, lime if i % 2 else ivory, Color(0, 0, 0, 0), 0.5, 0.25)
			z_gem(c + n * 0.008, n, 0.012 if i % 2 else 0.009, gem if i % 2 else GOLD)
		h_bloom(twig[4] + (twig[4] - h).normalized() * 0.012, ((twig[4] as Vector3) - h).normalized(), 0.036, WHITE, GOLD)
	_sileth_finery()


## pose: leer = Schwert in der Hand, "buch" = liest vor, "sitzt" = auf einer Stufe, Laterne daneben
func _hero(wild := 1.0, pose := "") -> void:
	var red := Color("e2303c")
	var wine := Color("96182c")
	var navy := Color("2b4796")
	var hair := Color("2e2446")
	var dark := Color("191226")
	var steel := Color("eef0f4")
	hip = 0.86
	sho = 1.42
	if pose == "sitzt":
		part(STILL)
		_hero_lap(red, navy)
		part(REST)
	else:
		for s: float in [-1.0, 1.0]:
			h_leg(s, 0.12, 0.105, navy, WHITE, GOLD, 0.07 if s < 0 else -0.06, 0.21, 0.75)
	# Rock in Falten mit Goldsaum, Guertel, Brustpanzer mit zwei Woelbungen ueber blauem Wams
	if pose == "sitzt":
		h_up([[0.84, 0.3, 0.27, red.darkened(0.1)], [0.95, 0.205, 0.172, red]], 10)
	else:
		h_up([[0.54, 0.33, 0.29, GOLD, 0, 0.05], [0.6, 0.318, 0.278, red, 0, 0.05], [0.95, 0.205, 0.172, red]], 10, {"side": 0.8, "tone": func(_i: int, j: int, _p: Vector3, c: Color) -> Color: return c if j % 2 else c.darkened(0.14)})
	h_up([[0.945, 0.224, 0.192, GOLD], [1.02, 0.222, 0.19, GOLD.darkened(0.12)], [1.02, 0.2, 0.168, navy], [1.1, 0.21, 0.175, navy]], 10)
	m.bumps = [[V(0.1, 1.27, 0.2), 0.12, V(0, 0, 0.035)], [V(-0.1, 1.27, 0.2), 0.12, V(0, 0, 0.035)], [V(0, 1.14, 0.2), 0.07, V(0, 0, 0.02)], [V(0, 1.2, -0.2), 0.08, V(0, 0, 0.025)]]
	h_up([[1.085, 0.225, 0.19, GOLD], [1.11, 0.23, 0.195, WHITE], [1.3, 0.278, 0.206, WHITE], [1.37, 0.255, 0.188, GOLD], [1.405, 0.236, 0.172, GOLD], [1.41, 0.2, 0.15, navy], [1.48, 0.12, 0.12, navy]], 10, {"crease": 0.8})
	m.bumps = []
	# Halstuch
	mark(SMOOTH)
	for i in 3:
		var y := 1.452 + i * 0.032
		var b := 0.165 - i * 0.018
		h_up([[y - 0.014, b * 0.94, b * 0.88, wine], [y + 0.004, b * 1.04, b, red], [y + 0.026, b * 1.0, b * 0.95, red.lightened(0.06)], [y + 0.036, b * 0.84, b * 0.8, wine]], 12, {"tone": func(_i: int, j: int, _p: Vector3, c: Color) -> Color: return c.darkened(0.16) if (j + i * 2) % 5 == 0 else c})
	mark()
	# Schnalle
	h_form([[V(0, 0.985, 0.19), 0.062, 0.05, WHITE], [V(0, 0.985, 0.215), 0.045, 0.036, GOLD], [V(0, 0.985, 0.222), 0.0, 0.0, GOLD]], 4, {"fwd": Vector3.UP, "turn": PI / 4})
	# Eidflamme auf der Brust
	m._flat([V(0, 1.12, 0.232), V(0.055, 1.17, 0.236), V(0.06, 1.24, 0.24), V(0, 1.36, 0.224), V(-0.06, 1.24, 0.24), V(-0.055, 1.17, 0.236)], V(0, 0.05, 1), Color("ff8a1e"))
	m._flat([V(0, 1.135, 0.243), V(0.032, 1.18, 0.248), V(0, 1.28, 0.248), V(-0.032, 1.18, 0.248)], V(0, 0.05, 1), glow(Color("fff0a0")))
	# halber Umhang ueber der linken Seite, mit Brosche gehalten
	var grid := []
	for q: Array in [[1.55, 0.15, 0.14, 0.0], [1.46, 0.31, 0.25, 0.01], [1.15, 0.375, 0.31, 0.03], [0.64, 0.46, 0.41, 0.07], [0.56, 0.475, 0.425, 0.075]]:
		var row := []
		for j in 9:
			var a := lerpf(1.1, 3.85, j / 8.0)
			var f: float = 1.0 + q[3] * (1.0 if j % 2 else -1.0)
			var t: float = (1.55 - q[0])
			row.append(V(sin(a) * q[1] * f + 0.03 * t, q[0], cos(a) * q[2] * f - 0.05 * t))
		grid.push_front(row)
	part(CAPE)
	h_mesh(grid, [GOLD, [red.darkened(0.08), red], red, red], false, 0.5, 0.8, Callable(), wine)
	part(REST)
	var clasp := V(0.17, 1.455, 0.175)
	var cn := V(0.3, 0.25, 1).normalized()
	h_form([[clasp - cn * 0.02, 0.05, 0.05, GOLD.darkened(0.2)], [clasp + cn * 0.008, 0.052, 0.052, GOLD], [clasp + cn * 0.012, 0.036, 0.036, wine], [clasp + cn * 0.008, 0.0, 0.0, wine]], 10, {"fwd": Vector3.UP})
	z_gem(clasp + cn * 0.012, cn, 0.024, glow(Color("ffb040")), 1.3)
	if pose == "":
		# Schwertarm mit dreifacher Schulterplatte
		arm_on()
		var g := V(-0.4, 1.1, 0.31)
		var d := V(-0.3, 0.9, 0.3).normalized()
		var side := d.cross(V(0, 0, 1)).normalized()
		h_arm(-1, V(-0.29, 1.38, 0), V(-0.43, 1.14, 0), V(-0.4, 1.1, 0.29), 0.095, navy, WHITE, GOLD, LEATHER, d, 5)
		var long := 1.18
		h_sword(g, d, side, long, 0.085, Color("fff6d8"), Color("ffe08a"), GOLD, LEATHER, 0.16)
		k.limb = Vector2(9, sho)
		var out := side.cross(d)
		var cols := [Color("ff7a14"), Color("ffb020"), Color("f0441c")]
		for i in 13:
			var t := 0.22 + i * long * 0.074
			var a := i * 2.4
			var q := (side * sin(a) + out * cos(a) * 0.6) * 0.06
			var w := (0.075 - 0.0022 * i) * lerpf(1.0, wild, 0.5)
			m.loft([[g + d * t + q * 0.5, w, w * 0.6, glow(cols[(i + 1) % 3])], [g + d * (t + 0.14 * wild) + q * 1.7 * wild, w * 0.62, w * 0.4, glow(cols[i % 3])], [g + d * (t + 0.3 * wild) + q * 1.3 * wild + V(0, 0.05, 0), 0, 0, glow(Color("ffd84a"))]], 3, false, out, 0, TAU, 0, false)
		off()
	else:
		_hero_reads(navy, pose == "buch")
	for i in 3:
		_hero_schulter(V(-0.325 - 0.05 * i, 1.5 - 0.09 * i, 0), V(0.19 - 0.006 * i, 0.13, 0.195), 0.45 + 0.06 * i, steel, i == 0)
	if pose == "":
		part(LEFT)
		h_arm(1, V(0.28, 1.38, 0), V(0.43, 1.16, 0), V(0.33, 1.03, 0.22), 0.092, navy, WHITE, GOLD, LEATHER, V(1, 0.1, 0.2), 5)
	_hero_finery(pose)
	# Kopf: gleiche Groesse wie bei den Trupps, wildes Haar, rotes Stirnband
	var h := V(0, 1.745, 0.03)
	var r := 0.152
	mark(SMOOTH)
	part(HEAD)
	var from := k.v.size()
	_hero_head(h, r, hair, dark, red, wine)
	for i in range(from, k.v.size()): # schmaler Kopf
		k.v[i].x *= 0.955
	if pose == "sitzt":
		for i in k.v.size():
			if i >= _seat: # alles ueber der Huefte sinkt auf die Stufe
				k.v[i] += V(0, -0.42, 0)
		sho -= 0.42


## Tarins Kopf: Mitte zwanzig, laengeres Gesicht mit klarer Kinnlinie, ruhige Augen
## Gewoelbte Schulterplatte mit Goldrand und Rippen, oben mit Eidflamme
func _hero_schulter(at: Vector3, r: Vector3, tilt: float, col: Color, crest: bool) -> void:
	var b := Basis(Vector3.BACK, tilt)
	var on := func(y: float, wide: float, a: float) -> Vector3: return at + b * V(sin(a) * wide * r.x, y * r.y, cos(a) * wide * r.z)
	var pt := func(y: float) -> Vector3: return at + b * V(0, y * r.y, 0)
	mark(SMOOTH)
	h_form([[pt.call(-0.42), r.x * 1.06, r.z * 1.06, GOLD.darkened(0.15)], [pt.call(-0.3), r.x * 1.1, r.z * 1.1, GOLD], [pt.call(-0.14), r.x * 1.05, r.z * 1.05, GOLD], [pt.call(-0.12), r.x * 0.98, r.z * 0.98, col.darkened(0.12)], [pt.call(0.2), r.x * 0.95, r.z * 0.95, col], [pt.call(0.62), r.x * 0.74, r.z * 0.74, col], [pt.call(0.9), r.x * 0.38, r.z * 0.38, col], [pt.call(1.0), 0.0, 0.0, col]], 12)
	mark()
	for i in 5: # Rippen
		var a := -PI / 2 + (i - 2) * 0.62
		var way := [on.call(-0.14, 1.04, a), on.call(0.2, 0.985, a), on.call(0.6, 0.79, a)]
		m.strip(way, way.map(func(q: Vector3) -> Vector3: return (q - at).normalized()), 0.016, GOLD)
	if crest:
		var n: Vector3 = (b * V(-0.35, 0.62, 0.8)).normalized()
		var c := at + b * V(-0.28 * r.x, 0.66 * r.y, 0.55 * r.z) + n * 0.016
		var x := n.cross(Vector3.UP).normalized()
		var y := x.cross(n)
		for q: Array in [[0.058, GOLD, 0.0], [0.034, Color("f0501c"), 0.004]]:
			var pts := []
			for f: Vector2 in [Vector2(0, -0.8), Vector2(0.62, -0.25), Vector2(0.5, 0.4), Vector2(0.22, 0.2), Vector2(0, 1.35), Vector2(-0.22, 0.2), Vector2(-0.5, 0.4), Vector2(-0.62, -0.25)]:
				pts.append(c + n * q[2] + (x * f.x + y * f.y) * q[0])
			for i in 8:
				m._flat([c + n * q[2], pts[i], pts[(i + 1) % 8]], n, q[1])


## Geflochtener Zopf entlang way: Straenge, die sich abwechselnd ueberkreuzen
func h_plait(way: Array, fat0: float, fat1: float, links: int, hair: Color, dark: Color, out: Vector3) -> Vector3:
	var n := way.size() - 1
	var on := func(t: float) -> Vector3:
		var i := mini(int(t * n), n - 1)
		return (way[i] as Vector3).cubic_interpolate(way[i + 1], way[maxi(i - 1, 0)], way[mini(i + 2, n)], t * n - i)
	for i in links:
		var t := float(i) / links
		var fat := lerpf(fat0, fat1, t) * (1.0 if i > 0 else 0.8)
		var c: Vector3 = on.call(t)
		var e: Vector3 = on.call(minf(t + 3.0 / links, 1.0))
		var side := (e - c).cross(out).normalized() * (1.0 if i % 2 else -1.0) * fat * 0.55
		var lift := out * fat * 0.28
		h_form([[c + side * 1.1, fat * 0.3, fat * 0.25, dark], [c.lerp(e, 0.35) + side * 0.95 + lift, fat * 0.62, fat * 0.5, hair], [c.lerp(e, 0.7) + side * 0.2 + lift, fat * 0.6, fat * 0.48, hair.lightened(0.12)], [e - side * 0.55, 0.0, 0.0, dark]], 6, {"fwd": out, "crease": -0.1, "side": 0.25})
	return on.call(1.0)


func _hero_head(h: Vector3, r: float, hair: Color, dark: Color, red: Color, wine: Color) -> void:
	mark(SMOOTH)
	var skin := SKIN.lightened(0.1)
	# schlanker Hals
	h_form([[h + V(0, -1.75, -0.12) * r, 0.5 * r, 0.48 * r, skin.darkened(0.1)], [h + V(0, -1.2, -0.12) * r, 0.44 * r, 0.44 * r, skin.darkened(0.06)], [h + V(0, -0.7, -0.1) * r, 0.5 * r, 0.5 * r, skin.darkened(0.06)]], 10)
	var face := h_fair(h, r, skin, Color("c88064"), {"jaw": 1.075, "edge": 0.122, "nose": 1.1, "wide": 0.95, "chin": 0.05, "brow": 0.045, "cheek": 0.045, "long": 1.2, "red": 0.1})
	h_fair_eyes(face, glow(Color("9a84ff")), glow(Color("f4eeff")), Color("120c1c"), dark, {"dx": 0.37, "y": 0.02, "w": 0.215, "h": 0.105, "tilt": 0.42, "lw": 0.72, "by": 2.0, "bw": 1.05, "bl": 0.06, "lid": 0.4, "wing": 0.5, "lashes": false, "pupil": Color("3a2090")})
	h_fair_mouth(face, -0.68, 0.19, skin.lerp(Color("8a4438"), 0.42), false)
	for s: float in [-1.0, 1.0]: # Ohren
		h_form([[h + V(s * 0.9, -0.42, -0.02) * r, 0.03 * r, 0.06 * r, skin.darkened(0.08)], [h + V(s * 1.0, -0.14, -0.04) * r, 0.07 * r, 0.16 * r, skin], [h + V(s * 1.07, 0.16, -0.08) * r, 0.06 * r, 0.17 * r, skin], [h + V(s * 1.02, 0.34, -0.08) * r, 0.0, 0.0, skin]], 6)
	var under := k.v.size()
	# Kurzes, dichtes Haar: Kappe, darueber spitze Straehnen vom Wirbel aus
	h_up([[h.y - 0.62 * r, 0.62 * r, 0.6 * r, dark, h.z - 0.05], [h.y - 0.1 * r, 0.96 * r, 0.9 * r, dark, h.z - 0.036], [h.y + 0.5 * r, 1.05 * r, 1.02 * r, dark, h.z - 0.016]], 12, {"a0": 1.55, "a1": TAU - 1.55, "crease": -0.2, "side": 0.3, "lining": dark.darkened(0.3)})
	h_up([[h.y + 0.5 * r, 1.05 * r, 1.02 * r, dark, h.z - 0.016], [h.y + 0.86 * r, 0.98 * r, 0.99 * r, hair, h.z - 0.01], [h.y + 1.16 * r, 0.66 * r, 0.7 * r, hair, h.z - 0.01], [h.y + 1.3 * r, 0.0, 0.0, hair, h.z - 0.01]], 14, {"crease": -0.2, "side": 0.25})
	var turn := [0]
	var spike := func(pts: Array, w: float, flat := 0.36) -> void:
		turn[0] += 1
		var col: Color = [hair, dark, hair.lightened(0.07)][turn[0] % 3]
		var mid: Vector3 = pts[pts.size() / 2]
		var n := pts.size() - 1
		var rings := []
		for i in n * 2 + 1: # laeuft gerade und spitz aus
			var a := mini(i / 2, n - 1)
			var q: Vector3 = (pts[a] as Vector3).cubic_interpolate(pts[a + 1], pts[maxi(a - 1, 0)], pts[mini(a + 2, n)], i / 2.0 - a)
			var t := i / (n * 2.0)
			var b := w * r * (1.0 if t < 0.5 else (1.0 - t) * 2.0)
			rings.append([h + q * r, b, b * flat, col.lerp(dark, t)])
		h_form(rings, 6, {"fwd": V(mid.x, mid.y * 0.4, mid.z), "crease": -0.2, "side": 0.25})
	# Fransen: ungleich lang, die laengsten bis an die Augen
	for q: Array in [[-0.94, -0.12, -0.08], [-0.78, 0.08, -0.12], [-0.6, -0.02, 0.1], [-0.42, 0.24, -0.14], [-0.24, 0.0, 0.1], [-0.05, 0.2, 0.12], [0.1, -0.08, -0.06], [0.28, 0.24, 0.14], [0.44, 0.04, 0.12], [0.62, 0.22, -0.08], [0.78, -0.02, 0.1], [0.94, -0.16, 0.06]]:
		var x: float = q[0]
		var z := sqrt(maxf(1.0 - x * x * 0.86, 0.05)) * 1.1
		spike.call([V(x * 0.25, 1.24, 0.25), V(x * 0.72, 1.12, 0.45 + z * 0.4), V(x * 1.02, 0.76, z + 0.05), V(x * 1.06 + q[2] * 0.4, 0.46, z + 0.06), V(x * 1.02 + q[2], q[1], z + 0.02)], 0.23)
	for s: float in [-1.0, 1.0]:
		# Seiten, vor und ueber den Ohren
		spike.call([V(s * 0.3, 1.24, 0.1), V(s * 0.86, 0.98, 0.3), V(s * 1.1, 0.5, 0.36), V(s * 1.06, 0.05, 0.42), V(s * 0.96, -0.32, 0.5)], 0.22)
		spike.call([V(s * 0.3, 1.26, -0.05), V(s * 0.9, 1.0, 0.0), V(s * 1.14, 0.55, 0.02), V(s * 1.2, 0.2, 0.0)], 0.26)
		spike.call([V(s * 0.25, 1.26, -0.2), V(s * 0.86, 0.96, -0.36), V(s * 1.1, 0.42, -0.4), V(s * 1.08, -0.05, -0.38), V(s * 1.14, -0.42, -0.36)], 0.28)
		spike.call([V(s * 0.15, 1.26, -0.3), V(s * 0.6, 0.92, -0.76), V(s * 0.82, 0.3, -0.86), V(s * 0.74, -0.25, -0.76), V(s * 0.86, -0.7, -0.74)], 0.3)
		spike.call([V(s * 0.05, 1.24, -0.36), V(s * 0.26, 0.86, -0.98), V(s * 0.36, 0.15, -1.08), V(s * 0.3, -0.4, -0.88), V(s * 0.36, -0.88, -0.86)], 0.3)
		# abstehende Spitzen am Wirbel
		spike.call([V(s * 0.1, 1.2, -0.1), V(s * 0.45, 1.32, -0.3), V(s * 0.95, 1.12, -0.5)], 0.22, 0.5)
		spike.call([V(s * 0.4, 1.0, -0.5), V(s * 0.85, 1.0, -0.72), V(s * 1.2, 0.76, -0.82)], 0.17, 0.5)
	spike.call([V(0.05, 1.2, 0.1), V(-0.15, 1.36, -0.15), V(-0.4, 1.36, -0.5)], 0.22, 0.5)
	spike.call([V(0.0, 1.24, -0.3), V(0.0, 0.9, -1.0), V(0.0, 0.1, -1.14), V(0.0, -0.45, -0.92), V(-0.06, -0.95, -0.9)], 0.28)
	mark()
	_wreath(h, r, under)


## Goldener Kranz, liegt auf den Haaren auf (Punkte ab under): Blaetter laufen von hinten nach vorn zur Eidflamme
func _wreath(h: Vector3, r: float, under: int) -> void:
	var hull := k.v.slice(under)
	var on := func(a: float, y: float, lift: float) -> Vector3:
		var dir := V(sin(a), 0, cos(a))
		var far := 0.9 * r
		for p: Vector3 in hull:
			var q := p - h
			if absf(q.y - y * r) < 0.2 * r and V(q.x, 0, q.z).normalized().dot(dir) > 0.94:
				far = maxf(far, V(q.x, 0, q.z).dot(dir))
		return h + dir * (far + lift * r) + V(0, y * r, 0)
	var rise := func(a: float) -> float: return 0.8 + 0.12 * cos(a)
	var deep := GOLD.darkened(0.22)
	var pale := GOLD.lightened(0.3)
	for e: float in [-1.0, 1.0]:
		var stem := []
		for n in 9:
			var a := lerpf(2.75, 0.2, n / 8.0) * e
			stem.append(on.call(a, rise.call(a), 0.02))
		m.tube(stem, stem.map(func(_p: Vector3) -> float: return 0.035 * r), deep, 4, false)
		for n in 8:
			var a := lerpf(2.6, 0.42, n / 7.0) * e
			var big := lerpf(0.55, 0.78, n / 7.0)
			for up: float in [1.0, -1.0]:
				var b := a - e * (0.3 if up > 0 else 0.34) * big
				var at: Vector3 = on.call(a, rise.call(a), 0.04)
				var y: float = rise.call(b) + (0.36 if up > 0 else -0.12) * big
				var tip: Vector3 = on.call(b, y, 0.1 if up > 0 else 0.06)
				h_leaf(at, tip, 0.14 * r * big, V(sin(a), 0.25 * up, cos(a)), pale if up > 0 else GOLD, deep, 0.45, 0.2)
	var f := r * 0.8
	var c: Vector3 = on.call(0.0, 0.88, 0.08)
	h_form([[c + V(0, -0.2, 0) * f, 0.0, 0.0, GOLD], [c + V(0, 0.02, 0) * f, 0.2 * f, 0.07 * f, GOLD], [c + V(0, 0.22, 0) * f, 0.15 * f, 0.06 * f, pale], [c + V(0.03, 0.54, 0) * f, 0.0, 0.0, pale]], 6)
	m._flat([c + V(0, -0.13, 0.1) * f, c + V(0.12, 0.05, 0.1) * f, c + V(0.09, 0.18, 0.1) * f, c + V(0.02, 0.4, 0.08) * f, c + V(-0.09, 0.18, 0.1) * f, c + V(-0.12, 0.05, 0.1) * f], V(0, 0, 1), Color("f0501c"))
	m._flat([c + V(0, -0.07, 0.115) * f, c + V(0.055, 0.05, 0.115) * f, c + V(0.01, 0.22, 0.11) * f, c + V(-0.055, 0.05, 0.115) * f], V(0, 0, 1), glow(Color("ffd060")))


var _seat := 0


## Stufe, gebeugte Beine und Laterne, der Rest folgt eine halbe Koerperlaenge tiefer
func _hero_lap(red: Color, navy: Color) -> void:
	var stone := Color("6f6a94")
	var snow := Color("e8f0ff")
	h_up([[0.0, 0.74, 0.46, stone.darkened(0.2), -0.32], [0.36, 0.72, 0.44, stone, -0.32]], 4, {"turn": PI / 4})
	h_up([[0.355, 0.73, 0.45, snow.darkened(0.12), -0.32], [0.4, 0.68, 0.4, snow, -0.32], [0.402, 0.0, 0.0, snow, -0.32]], 4, {"turn": PI / 4})
	for s: float in [-1.0, 1.0]:
		var knee := V(s * 0.17, 0.57, 0.4)
		var sole := V(s * 0.16, 0.0, 0.42 + 0.06 * s)
		h_form([[V(s * 0.11, 0.5, -0.02), 0.125, 0.115, red.darkened(0.08)], [knee.lerp(V(s * 0.11, 0.5, 0), 0.35), 0.12, 0.112, red], [knee.lerp(V(s * 0.11, 0.5, 0), 0.3), 0.125, 0.118, GOLD], [knee.lerp(V(s * 0.11, 0.5, 0), 0.22), 0.1, 0.1, navy], [knee + V(0, 0, 0.05), 0.09, 0.09, navy], [knee + V(0, -0.02, 0.09), 0.0, 0.0, navy]], 6, {"fwd": Vector3.UP})
		h_form([[sole + V(0, 0.05, 0), 0.085, 0.09, WHITE.darkened(0.06)], [sole + V(0, 0.34, 0.0), 0.098, 0.1, WHITE], [sole + V(0, 0.4, 0.0), 0.112, 0.112, GOLD], [knee + V(0, 0.02, 0.0), 0.088, 0.09, navy]], 6)
		h_form([[sole + V(0, 0.055, -0.1), 0.07, 0.055, WHITE.darkened(0.1)], [sole + V(0, 0.06, 0.06), 0.085, 0.06, WHITE.darkened(0.05)], [sole + V(0, 0.04, 0.2), 0.06, 0.035, WHITE.darkened(0.08)]], 6, {"fwd": Vector3.UP, "caps": true})
	# Laterne neben ihm auf der Stufe, frisch gefuellt
	var l := V(0.52, 0.57, -0.02)
	h_form([[l + V(0, -0.17, 0), 0.1, 0.1, GOLD], [l + V(0, -0.12, 0), 0.096, 0.096, GOLD.darkened(0.15)], [l + V(0, -0.115, 0), 0.074, 0.074, glow(Color("ffd060"))], [l + V(0, 0.06, 0), 0.074, 0.074, glow(Color("ffe890"))], [l + V(0, 0.065, 0), 0.11, 0.11, GOLD], [l + V(0, 0.15, 0), 0.03, 0.03, GOLD]], 6, {"up": true, "caps": true})
	m.tube([l + V(-0.05, 0.14, 0), l + V(-0.05, 0.24, 0), l + V(0.05, 0.24, 0), l + V(0.05, 0.14, 0)], [0.012, 0.012, 0.012, 0.012], GOLD.darkened(0.2), 3, false)
	_seat = k.v.size()


## Beide Haende am offenen Buch. Das Schwert steckt ohne Flamme auf dem Ruecken.
func _hero_reads(navy: Color, high: bool) -> void:
	var c := V(0, 1.13, 0.42) if high else V(0, 1.06, 0.42)
	for s: float in [-1.0, 1.0]:
		h_arm(s, V(s * 0.285, 1.38, 0), V(s * 0.42, 1.12, 0.1), c + V(s * 0.17, -0.05, 0.0), 0.093, navy, WHITE, GOLD, LEATHER, V(1, 0.1 * s, 0.2), 5)
	var lean := V(0, 0.72, 0.69) # die Seiten zeigen schraeg nach oben zu ihm
	var up := V(0, 0.69, 0.72)
	for s: float in [-1.0, 1.0]:
		var o := V(s * 0.215, 0, 0)
		var n := V(0, 0.62, -0.7)
		var top := c + up * 0.13
		var low := c - up * 0.13
		both([low + V(0, 0, 0.03), low + o * 1.06 + V(0, 0.035, 0.03), top + o * 1.06 + V(0, 0.035, 0.03), top + V(0, 0, 0.03)], -n, Color("7a2a30"), Color("7a2a30"))
		both([low + V(0, 0.012, 0), low + o * 0.5 + V(0, 0.045, 0), top + o * 0.5 + V(0, 0.045, 0), top + V(0, 0.012, 0)], n, Color("fff3d4"), Color("d9c69a"))
		both([low + o * 0.5 + V(0, 0.045, 0), low + o + V(0, 0.035, 0), top + o + V(0, 0.035, 0), top + o * 0.5 + V(0, 0.045, 0)], n, Color("f4e4bc"), Color("d9c69a"))
	var a := V(0.2, 0.66, -0.31)
	var d := (V(-0.27, 1.56, -0.27) - a).normalized()
	h_form([[a - d * 0.03, 0.0, 0.0, GOLD], [a + d * 0.06, 0.05, 0.026, GOLD], [a + d * 0.08, 0.05, 0.026, LEATHER], [a + d * 0.88, 0.062, 0.03, LEATHER.lightened(0.08)], [a + d * 0.94, 0.066, 0.034, GOLD]], 6)
	h_form([[a + d * 0.97, 0.03, 0.03, LEATHER], [a + d * 1.14, 0.03, 0.03, LEATHER], [a + d * 1.15, 0.05, 0.05, GOLD], [a + d * 1.21, 0.0, 0.0, GOLD]], 6)
	var side := d.cross(Vector3.BACK).normalized()
	m.tube([a + d * 0.955 - side * 0.15, a + d * 0.955 + side * 0.15], [0.024, 0.024], GOLD, 4)


func _hero_buch() -> void:
	_hero(1.0, "buch")


func _hero_sitzt() -> void:
	_hero(1.0, "sitzt")


## Waehrend der Eidflamme schlaegt das Feuer hoch
func _hero_blaze() -> void:
	_hero(1.7)


## Weiss mit Rosa, Stab mit leuchtendem Ring, Heilbuch und Kraeuter am Guertel
func _healer() -> void:
	var rose := Color("f5528c")
	var pale := Color("fff4f2")
	var mint := glow(Color("7dffc0"))
	hip = 0.8
	for s: float in [-1.0, 1.0]:
		limb_leg(s, 0.1, 0.085, rose, LEATHER, LEATHER, 0.05 if s < 0 else -0.04, 0.2, 0.25, false)
	# Kleid in tiefen Falten mit Saum und Goldfaden, vorn eine Stola
	up([[0.19, 0.365, 0.335, rose, 0, 0.06], [0.285, 0.35, 0.32, rose, 0, 0.06], [0.285, 0.35, 0.32, GOLD, 0, 0.06], [0.32, 0.345, 0.315, GOLD, 0, 0.06], [0.32, 0.345, 0.315, pale, 0, 0.06], [0.91, 0.2, 0.175, pale]], seg(8, 14))
	m.bumps = [[V(0, 1.26, 0.17), 0.14, V(0, 0, 0.025)]]
	up([[0.97, 0.195, 0.17, pale], [1.24, 0.235, 0.17, pale], [1.42, 0.17, 0.13, pale], [1.5, 0.08, 0.08, pale]], 8)
	m.bumps = []
	up([[0.9, 0.218, 0.193, rose], [0.975, 0.215, 0.19, rose]], seg(8, 10))
	m.panel([[V(0, 1.3, 0.0), 0.2, 0.205, rose], [V(0, 0.98, 0.0), 0.2, 0.205, rose], [V(0, 0.45, 0.0), 0.32, 0.325, rose], [V(0, 0.45, 0.0), 0.32, 0.325, GOLD], [V(0, 0.39, 0.0), 0.335, 0.34, GOLD]], -0.3, 0.3, 2, 0.012, false)
	k.box(V(0, 0.94, 0.205), V(0.1, 0.09, 0.03), GOLD)
	# Heilzeichen auf der Stola: Tropfen in hellem Gruen
	m._flat([V(0, 0.84, 0.243), V(0.045, 0.74, 0.262), V(0, 0.69, 0.27), V(-0.045, 0.74, 0.262)], V(0, 0.15, 1), mint)
	# Buch und Kraeuterbuendel am Guertel
	k.box(V(0.2, 0.8, 0.14), V(0.13, 0.17, 0.07), LEATHER.lightened(0.1), Basis(Vector3.UP, 0.7))
	if fine:
		k.box(V(0.207, 0.8, 0.146), V(0.11, 0.145, 0.075), Color("fff0c8"), Basis(Vector3.UP, 0.7))
		for i in 3:
			lock(V(-0.19, 0.9, 0.12), V(-0.25 + 0.05 * i, 0.68, 0.2), 0.045, Color("6fae3c"), Color("b8e05a"))
	# Breiter Schulterkragen in Zacken mit Goldkante
	up([[1.21, 0.38, 0.32, WHITE, 0, 0.05], [1.265, 0.36, 0.3, WHITE, 0, 0.05], [1.265, 0.36, 0.3, rose, 0, 0.05], [1.44, 0.21, 0.18, rose], [1.55, 0.13, 0.13, rose]], seg(8, 14))
	m.disc(V(0, 1.4, 0.235), V(0, 0.4, 1), 0.055, 0.055, GOLD, 6)
	m.disc(V(0, 1.404, 0.246), V(0, 0.4, 1), 0.035, 0.035, mint, 6)
	# Zipfel auf dem Ruecken
	both([V(-0.09, 1.3, -0.3), V(0.09, 1.3, -0.3), V(0.05, 0.86, -0.27), V(0, 0.78, -0.28), V(-0.05, 0.86, -0.27)], V(0, 0.1, -1), rose, rose.darkened(0.2))
	arm_on()
	var g := V(-0.42, 1.08, 0.28)
	limb_arm(-1, V(-0.24, 1.32, 0), V(-0.4, 1.1, 0.02), g, 0.088, pale, pale, SKIN, Vector3.UP, 0.95, false)
	# weite Aermel
	m.loft([[V(-0.4, 1.12, 0.03), 0.09, 0.09, pale], [V(-0.415, 1.06, 0.2), 0.125, 0.145, pale], [V(-0.415, 1.06, 0.2), 0.125, 0.145, rose], [V(-0.417, 1.055, 0.235), 0.13, 0.15, rose]], seg(6, 8), false, Vector3.UP, 0, TAU, 0, false)
	pole(V(-0.42, 0.1, 0.3), V(-0.42, 1.98, 0.3), 0.032, WHITE.darkened(0.08))
	m.tube([V(-0.42, 1.88, 0.3), V(-0.42, 1.98, 0.3)], [0.05, 0.06], GOLD, 5, false)
	pole(V(-0.42, 1.94, 0.3), V(-0.42, 2.05, 0.47), 0.034, GOLD)
	# Grosser Ring, nach oben geneigt, darin ein geschliffener Lichtstein
	var c := V(-0.42, 2.24, 0.3)
	var bz := Basis(Vector3.RIGHT, -0.75)
	var pr := []
	var many := seg(10, 12)
	for i in many + 1:
		var a := i * TAU / many
		pr.append(c + bz * V(sin(a) * 0.27, -cos(a) * 0.27, 0))
	m.tube(pr, pr.map(func(_q: Vector3) -> float: return 0.042), GOLD, 4, false)
	m.loft([[c + bz * V(0, -0.17, 0), 0, 0, mint], [c + bz * V(0, 0.02, 0), 0.11, 0.11, mint], [c + bz * V(0, 0.17, 0), 0, 0, glow(Color("d8fff0"))]], seg(5, 6), false, bz * Vector3.BACK, 0, TAU, 0, false)
	for i in 4:
		var a := (i + 0.5) * TAU / 4
		lock(c + bz * V(sin(a) * 0.29, cos(a) * 0.29, 0), c + bz * V(sin(a) * 0.46, cos(a) * 0.46, 0), 0.05, GOLD, WHITE)
	off()
	limb_arm(1, V(0.24, 1.32, 0), V(0.4, 1.12, 0.04), V(0.36, 1.18, 0.32), 0.088, pale, pale, SKIN, V(1, 0, 0.2), 0.95, false)
	m.loft([[V(0.4, 1.13, 0.06), 0.09, 0.09, pale], [V(0.375, 1.13, 0.23), 0.125, 0.145, pale], [V(0.375, 1.13, 0.23), 0.125, 0.145, rose], [V(0.372, 1.135, 0.265), 0.13, 0.15, rose]], seg(6, 8), false, Vector3.UP, 0, TAU, 0, false)
	m.ball(V(0.36, 1.33, 0.36), Vector3.ONE * 0.085, mint, seg(5, 6), 3)
	mark(SOFT)
	var h := V(0, 1.69, 0.03)
	skull(h, 0.15, SKIN.lightened(0.08), Color("20483a"), 0.9)
	mark()
	var hair := Color("8a4a24")
	for s: float in [-1.0, 1.0]:
		lock(h + V(s * 0.1, 0.05, 0.13), h + V(s * 0.145, -0.08, 0.1), 0.05, hair, hair)
		lock(h + V(s * 0.12, 0.0, 0.11), h + V(s * 0.13, -0.26, 0.15), 0.045, hair, hair.darkened(0.2))
	hood(h, 0.158, rose, [[h + V(0, -0.02, -0.02), 0.185, 0.19, rose], [h + V(0, -0.2, -0.03), 0.18, 0.17, rose]], 0.78)
	m.panel([[h + V(0, 0.13, 0.01), 0.15, 0.155, WHITE], [h + V(0, 0.065, 0.0), 0.18, 0.183, WHITE]], -1.2, 1.2, 5, 0.012, false)
	m.disc(h + V(0, 0.1, 0.2), V(0, 0.3, 1), 0.028, 0.035, GOLD, 4)


## Lederbraun, Hammer, Rueckenkiepe mit Balken, breiter Hut. Hut oder Kappe mit Schutzbrille, Bart und Last wechseln.
func _engineer() -> void:
	var brown := Color("8a4c1e")
	var dark := Color("52300f")
	var tan := Color("c08040")
	var linen := Color("d8c096")
	hip = 0.76
	mark(CLOTH)
	for s: float in [-1.0, 1.0]:
		plainly(limb_leg.bind(s, 0.13, 0.11, dark, dark.lightened(0.12), Color("3a2212"), 0.05 if s < 0 else -0.04, 0.22))
	up([[0.52, 0.31, 0.27, brown, 0, 0.04], [0.92, 0.24, 0.2, brown]], 8)
	m.bumps = []
	up([[0.92, 0.24, 0.2, brown], [1.24, 0.28, 0.21, brown], [1.42, 0.2, 0.16, brown], [1.5, 0.11, 0.11, linen]], 8)
	m.bumps = []
	# helle Lederschuerze mit Latz und Tasche
	m.panel([[V(0, 1.38, 0), 0.2, 0.175, tan], [V(0, 1.0, 0), 0.25, 0.225, tan], [V(0, 0.46, 0), 0.33, 0.3, tan]], -0.75, 0.75, 3, 0.02, false)
	mark()
	up([[0.92, 0.285, 0.262, LEATHER.darkened(0.15)], [0.995, 0.282, 0.258, LEATHER]], 8)
	m.disc(V(0, 0.96, 0.27), Vector3.BACK, 0.055, 0.055, GOLD, 4, PI / 4)
	# Werkzeug im Guertel: Meissel und Zange
	if fine:
		for x: float in [-0.13, -0.08]:
			m.strip([V(x, 1.06, 0.262), V(x - 0.01, 0.78, 0.29)], [V(-0.2, 0, 1), V(-0.2, 0, 1)], [0.035, 0.02], STEEL)
		m._flat([V(0.05, 0.88, 0.283), V(0.19, 0.88, 0.25), V(0.19, 0.7, 0.275), V(0.05, 0.7, 0.306)], V(0.2, 0, 1), brown)
	mark(CLOTH)
	var hand := V(-0.44, 1.06, 0.3)
	var pa := V(-0.42, 0.55, 0.34)
	var pb := V(-0.5, 1.95, 0.24)
	arm_on()
	limb_arm(-1, V(-0.31, 1.34, 0), V(-0.46, 1.1, 0), hand, 0.105, linen, SKIN.darkened(0.06), LEATHER.lightened(0.15), pb - pa, 1.0, false)
	mark(METAL)
	pole(pa, pb, 0.04, WOOD)
	# Zimmermannshammer: Kopf mit Fasen und Goldringen
	var turn := Basis(Vector3.UP, 0.5)
	var hc := V(-0.5, 1.92, 0.24)
	var ax := turn * Vector3.BACK
	var steel := STEEL.darkened(0.12)
	m.loft([[hc - ax * 0.36, 0.18, 0.18, GOLD], [hc - ax * 0.32, 0.235, 0.235, GOLD], [hc - ax * 0.2, 0.235, 0.235, GOLD], [hc - ax * 0.2, 0.2, 0.2, steel], [hc + ax * 0.2, 0.2, 0.2, steel], [hc + ax * 0.2, 0.235, 0.235, GOLD], [hc + ax * 0.32, 0.235, 0.235, GOLD], [hc + ax * 0.36, 0.18, 0.18, GOLD]], 4, false, Vector3.UP, PI / 4, TAU + PI / 4)
	off()
	mark(CLOTH)
	limb_arm(1, V(0.31, 1.34, 0), V(0.46, 1.1, 0), V(0.36, 1.0, 0.26), 0.105, linen, SKIN.darkened(0.06), LEATHER.lightened(0.15), V(1, 0, 0), 1.0, false)
	# Kiepe aus Weidenstreifen
	mark(SOFT)
	var wick := Color("c08544")
	m.loft([[V(0, 0.8, -0.36), 0.31, 0.19, wick.darkened(0.15)], [V(0, 1.42, -0.39), 0.42, 0.25, wick]], 4, true, Vector3.BACK, PI / 4, TAU + PI / 4)
	mark()
	for y: float in ([0.93, 1.14, 1.38] if fine else [1.1]):
		var u := (y - 0.8) / 0.62
		var w := lerpf(0.31, 0.42, u) + 0.018
		var dd := lerpf(0.19, 0.25, u) + 0.018
		var z := lerpf(-0.36, -0.39, u)
		m.loft([[V(0, y - 0.035, z), w, dd, dark], [V(0, y + 0.035, z), w + 0.012, dd + 0.008, dark]], 4, true, Vector3.BACK, PI / 4, TAU + PI / 4, 0, false)
	for s: float in [-1.0, 1.0]: # Tragriemen
		m.strip([V(s * 0.2, 1.0, 0.2), V(s * 0.19, 1.3, 0.2), V(s * 0.19, 1.47, 0.02), V(s * 0.2, 1.4, -0.2)], [V(s * 0.3, 0, 1), V(s * 0.2, 0.3, 1), Vector3.UP, V(0, 1, -0.5)], 0.055, LEATHER)
	# Last: quer liegende Balken, dazu Schaufel oder Seilrolle
	mark(SOFT)
	for i in 3:
		var y := 1.49 + 0.07 * (i % 2)
		m.tube([V(-0.7 + i * 0.06, y, -0.28 - i * 0.1), V(0.66 + i * 0.05, y + 0.05, -0.28 - i * 0.1)], [0.065, 0.065], Color("ffdc98") if i % 2 == 0 else Color("e8bc74"), 5)
	mark(METAL, 2, 0)
	pole(V(0.2, 0.7, -0.5), V(0.3, 1.8, -0.44), 0.026, WOOD)
	both([V(0.2, 1.8, -0.43), V(0.4, 1.8, -0.43), V(0.42, 2.02, -0.42), V(0.32, 2.12, -0.41), V(0.22, 2.03, -0.42)], V(0, 0, -1), STEEL, STEEL.darkened(0.2))
	mark(SOFT, 2, 5)
	if fine:
		m.loft([[V(0, 1.12, -0.6), 0.17, 0.17, Color("e8cf96")], [V(0, 1.12, -0.69), 0.17, 0.17, Color("d8b878")], [V(0, 1.12, -0.69), 0.09, 0.09, Color("d8b878")], [V(0, 1.12, -0.6), 0.09, 0.09, Color("8a6a3a")]], 8, false, Vector3.UP, 0, TAU, 0, false)
	mark(FLESH)
	var h := V(0, 1.68, 0.05)
	skull(h, 0.157, SKIN)
	mark(HAIR)
	hair_back(h, 0.157, Color("d8a860"), -0.8)
	mark(HAIR, 1, 4)
	beard(h, 0.157, Color("d8a860"), 0.1)
	mark(HAIR, 1, 2)
	moustache(h, 0.157, Color("d8a860"))
	# Breiter Lederhut mit Band und Kniff
	mark(SOFT, 0, 4)
	up([[1.73, 0.37, 0.37, dark, 0.03], [1.775, 0.35, 0.35, brown, 0.03], [1.8, 0.195, 0.2, brown, 0.03], [1.8, 0.2, 0.205, GOLD, 0.03], [1.86, 0.188, 0.193, GOLD, 0.03], [1.86, 0.178, 0.183, brown.lightened(0.08), 0.03], [1.98, 0.135, 0.14, brown.lightened(0.12), 0.03], [1.95, 0, 0, brown, 0.03]], seg(8, 9))
	mark(SOFT, 0, 2)
	up([[1.735, 0.36, 0.36, dark, 0.03], [1.775, 0.34, 0.34, tan.darkened(0.12), 0.03], [1.8, 0.2, 0.205, tan, 0.03], [1.88, 0.18, 0.185, tan, 0.03], [2.02, 0, 0, tan, 0.03]], 8)
	mark(SOFT, 0, 3)
	up([[1.73, 0.18, 0.19, tan, 0.02], [1.85, 0.17, 0.18, tan, 0.02], [1.95, 0, 0, tan.lightened(0.1), 0.01]], 8)
	for s: float in [-1.0, 1.0]:
		m.tube([V(s * 0.075, 1.8, 0.18), V(s * 0.08, 1.815, 0.235)], [0.055, 0.05], [GOLD, Color("8fdcf0")], 5)
	mark()


## Eisblau, hoher Spitzhut, Kristallstab. Bart, Hutspitze und Mantelfell wechseln.
func _frost() -> void:
	var ice := Color("5cc8fa")
	var pale := Color("e4faff")
	var deep := Color("2a7cc8")
	var glass := glow(Color("a8f4ff"))
	hip = 0.8
	for s: float in [-1.0, 1.0]:
		plainly(limb_leg.bind(s, 0.1, 0.08, deep, deep, deep.darkened(0.2), 0.05 if s < 0 else -0.04, 0.2, 0.25))
	mark(CLOTH)
	up([[0.17, 0.385, 0.355, pale, 0, 0.05], [0.28, 0.365, 0.335, pale, 0, 0.05], [0.28, 0.365, 0.335, ice, 0, 0.05], [0.9, 0.2, 0.175, ice]], seg(8, 12))
	up([[0.9, 0.2, 0.175, ice], [1.24, 0.24, 0.17, ice], [1.42, 0.17, 0.13, ice]], 7)
	up([[0.89, 0.218, 0.193, deep], [0.975, 0.215, 0.19, deep]], seg(6, 8))
	# dunkle Mittelbahn mit Frostzeichen
	m.panel([[V(0, 0.92, 0.0), 0.2, 0.185, deep], [V(0, 0.2, 0.0), 0.37, 0.35, deep]], -0.24, 0.24, 2, 0.015, false)
	mark()
	for i in 3:
		m._flat([V(0, 0.8 - i * 0.17, 0.222 + i * 0.038), V(0.035, 0.74 - i * 0.17, 0.235 + i * 0.038), V(0, 0.66 - i * 0.17, 0.254 + i * 0.038), V(-0.035, 0.74 - i * 0.17, 0.235 + i * 0.038)], V(0, 0.2, 1), pale)
	# Fellkragen mit Eiszapfen
	up([[1.24, 0.35, 0.3, pale, 0, 0.06], [1.36, 0.32, 0.27, WHITE, 0, 0.06], [1.5, 0.16, 0.15, WHITE]], seg(8, 10))
	if fine:
		for i in 5:
			var a := PI + (i - 2) * 0.55
			lock(V(sin(a) * 0.32, 1.27, cos(a) * 0.27), V(sin(a) * 0.35, 1.02 + 0.04 * (i % 2), cos(a) * 0.3), 0.05, glass, glow(WHITE))
	mark(CLOTH)
	arm_on()
	limb_arm(-1, V(-0.24, 1.32, 0), V(-0.4, 1.1, 0.02), V(-0.42, 1.1, 0.28), 0.088, ice, deep, pale, Vector3.UP, 1.0, false)
	mark()
	pole(V(-0.42, 0.1, 0.3), V(-0.42, 1.95, 0.3), 0.034, deep)
	m.tube([V(-0.42, 1.78, 0.3), V(-0.42, 1.95, 0.3)], [0.04, 0.075], pale, 5, false)
	var c := V(-0.42, 1.95, 0.3)
	for q: Array in [[V(0, 1, 0), 0.62, 0.12], [V(-0.7, 0.75, 0.1), 0.4, 0.085], [V(0.7, 0.75, -0.1), 0.4, 0.085], [V(0.05, 0.75, 0.7), 0.36, 0.08], [V(-0.05, 0.75, -0.7), 0.36, 0.08]]:
		var d: Vector3 = (q[0] as Vector3).normalized()
		m.loft([[c, 0.02, 0.02, deep], [c + d * q[1] * 0.45, q[2], q[2], glass], [c + d * q[1], 0, 0, glow(WHITE)]], 4, false, Vector3.BACK if absf(d.z) < 0.6 else Vector3.RIGHT, 0, TAU, 0, false)
	off()
	mark(CLOTH)
	limb_arm(1, V(0.24, 1.32, 0), V(0.42, 1.14, 0.04), V(0.42, 1.2, 0.3), 0.088, ice, deep, pale, V(1, 0, 0.2), 1.0, false)
	mark()
	m.loft([[V(0.42, 1.27, 0.33), 0, 0, glass], [V(0.42, 1.38, 0.34), 0.08, 0.08, glass], [V(0.42, 1.6, 0.36), 0, 0, glow(WHITE)]], 4, false, Vector3.BACK, 0, TAU, 0, false)
	mark(FLESH)
	var h := V(0, 1.68, 0.04)
	skull(h, 0.152, SKIN.lightened(0.2), Color("2a6cb0"))
	mark()
	hair_back(h, 0.152, WHITE, -1.1, 1.15)
	moustache(h, 0.152, WHITE)
	for s: float in [-1.0, 1.0]:
		lock(h + V(s * 0.02, 0.05, 0.165), h + V(s * 0.13, 0.075, 0.12), 0.028, WHITE, WHITE)
	# Bart spitz und lang oder breit in zwei Zipfeln
	m.loft([[h + V(0, -0.05, 0.03), 0.14, 0.13, WHITE], [h + V(0, -0.17, 0.09), 0.135, 0.11, WHITE, 0, 0.05]], 6, true, Vector3.BACK, -1.6, 1.6, 0, false)
	mark(PLAIN, 1, 4)
	m.loft([[h + V(0, -0.17, 0.09), 0.135, 0.11, WHITE], [h + V(0, -0.36, 0.13), 0.085, 0.07, WHITE], [h + V(0, -0.56, 0.16), 0, 0, pale]], 6, true, Vector3.BACK, -1.6, 1.6, 0, false)
	mark(PLAIN, 1, 5)
	for s: float in [-1.0, 1.0]:
		lock(h + V(s * 0.06, -0.15, 0.13), h + V(s * 0.13, -0.46, 0.2), 0.1, WHITE, pale)
	# Spitzhut mit breiter Krempe, die Spitze faellt nach hinten oder zur Seite
	mark(CLOTH)
	m.loft([[V(0, 1.7, 0.03), 0.37, 0.37, pale, 0, -0.1], [V(0, 1.8, 0.03), 0.2, 0.2, pale, 0, 0.0], [V(0, 1.8, 0.03), 0.2, 0.2, deep], [V(0, 1.87, 0.02), 0.18, 0.18, deep], [V(0, 1.87, 0.02), 0.18, 0.18, ice], [V(0, 2.1, -0.02), 0.11, 0.11, ice]], 10, true, Vector3.BACK, 0, TAU, 0, false)
	mark(CLOTH, 0, 4)
	m.loft([[V(0, 2.095, -0.018), 0.114, 0.114, ice], [V(0.03, 2.34, -0.12), 0.05, 0.05, ice], [V(0.05, 2.48, -0.24), 0, 0, pale]], 10, true, Vector3.BACK, 0, TAU, 0, false)
	mark(CLOTH, 0, 5)
	m.loft([[V(0, 2.095, -0.018), 0.114, 0.114, ice], [V(0.06, 2.26, -0.04), 0.065, 0.065, ice], [V(0.26, 2.28, -0.06), 0, 0, pale]], 10, true, Vector3.BACK, 0, TAU, 0, false)
	mark()
	m.disc(V(0, 1.85, 0.217), V(0, 0.3, 1), 0.045, 0.055, glass, 4)


## Werwolfform: massig, Buckelmaehne, lange Krallenarme
func _wolf_beast(fur := Color("5c6a8c"), dark := Color("343d58"), mane := Color("dfe6f2"), red := Color("d62f3a"), chest := Color("8a97b4")) -> void:
	if fur == Color("5c6a8c"): # das Wolfsvolk selbst, hier unten steht nur noch Raunas Tierform
		return _moon_wolf()
	var claw := Color("fff2d0")
	hip = 0.8
	sho = 1.26
	for s: float in [-1.0, 1.0]:
		var z := 0.08 if s < 0 else -0.06
		k.limb = Vector2(s, hip)
		m.loft([[V(s * 0.12, 0.92, -0.18), 0.14, 0.17, fur], [V(s * 0.18, 0.76, -0.1), 0.18, 0.2, fur], [V(s * 0.24, 0.5, 0.06 + z), 0.125, 0.14, fur], [V(s * 0.24, 0.4, -0.04 + z), 0.085, 0.1, fur], [V(s * 0.24, 0.26, -0.18 + z), 0.058, 0.065, dark], [V(s * 0.25, 0.1, -0.08 + z), 0.065, 0.07, dark]], 8, false, Vector3.BACK)
		m.loft([[V(s * 0.25, 0.06, -0.12 + z), 0.06, 0.05, dark], [V(s * 0.255, 0.07, 0.0 + z), 0.09, 0.065, dark], [V(s * 0.265, 0.05, 0.14 + z), 0.1, 0.05, dark]], 7, false, Vector3.UP)
		for i in 3:
			lock(V(s * 0.265 + (i - 1) * 0.06, 0.05, 0.12 + z), V(s * 0.27 + (i - 1) * 0.07, 0.02, 0.26 + z), 0.03, claw, claw)
	off()
	# Rumpf: vorgebeugt mit Buckel
	m.loft([[V(0, 0.68, -0.22), 0.12, 0.12, fur], [V(0, 0.78, -0.2), 0.22, 0.2, fur], [V(0, 0.95, -0.14), 0.21, 0.19, [chest, fur]], [V(0, 1.12, -0.02), 0.3, 0.25, [chest, fur]], [V(0, 1.28, 0.08), 0.35, 0.28, [chest, fur]], [V(0, 1.4, 0.18), 0.28, 0.24, fur], [V(0, 1.46, 0.32), 0.17, 0.17, fur], [V(0, 1.47, 0.42), 0.1, 0.1, fur]], 12, false, Vector3.BACK)
	for s: float in [-1.0, 1.0]:
		if s < 0:
			arm_on()
		var w := V(s * 0.6, 0.66, 0.34)
		m.loft([[V(s * 0.2, 1.36, 0.08), 0.14, 0.16, fur], [V(s * 0.37, 1.32, 0.09), 0.18, 0.18, fur], [V(s * 0.5, 1.12, 0.07), 0.14, 0.14, fur], [V(s * 0.6, 0.93, 0.07), 0.1, 0.105, fur], [V(s * 0.62, 0.82, 0.18), 0.115, 0.115, fur], [w + V(0, 0.04, -0.03), 0.075, 0.075, dark]], 9, false, Vector3.BACK)
		m.loft([[w + V(0, 0.05, -0.04), 0.07, 0.07, dark], [w + V(0, -0.02, 0.03), 0.115, 0.075, dark], [w + V(0, -0.1, 0.07), 0.1, 0.05, dark]], 7, false, Vector3.BACK)
		for i in 4:
			var b := w + V((i - 1.5) * 0.055, -0.08, 0.07)
			m.tube([b, b + V((i - 1.5) * 0.02, -0.09, 0.05)], [0.034, 0.03], dark, 4, false)
			lock(b + V((i - 1.5) * 0.02, -0.08, 0.05), b + V((i - 1.5) * 0.02, -0.25, 0.04), 0.035, claw, claw)
		# Schulterfell
		for i in 3:
			lock(V(s * (0.36 + 0.06 * i), 1.42 - 0.08 * i, 0.02), V(s * (0.52 + 0.08 * i), 1.42 - 0.16 * i, -0.22), 0.11, mane, mane.darkened(0.2))
		off()
	# Maehne ueber Nacken und Buckel in drei Reihen
	for i in 7:
		var t := i / 6.0
		var c := V(0, 1.62, 0.38).lerp(V(0, 1.5, 0.02), minf(t * 1.7, 1.0)) if t < 0.6 else V(0, 1.5, 0.02).lerp(V(0, 1.12, -0.22), (t - 0.6) / 0.4)
		for x: float in [-0.13, 0.0, 0.13]:
			lock(c + V(x * (1 + 0.4 * t), -absf(x) * 0.5, 0.04), c + V(x * 2.3, 0.14 - t * 0.2 - absf(x) * 0.9, -0.28), 0.12, mane, mane.darkened(0.12) if x == 0 else mane.darkened(0.25))
	for i in 7:
		var t := -PI * 0.55 + i * PI * 1.1 / 6
		lock(V(sin(t) * 0.17, 1.36, 0.32 + cos(t) * 0.1), V(sin(t) * 0.27, 1.12, 0.3 + cos(t) * 0.2), 0.09, mane, mane.darkened(0.15))
	m.loft([[V(0, 1.3, 0.36), 0.24, 0.13, red], [V(0, 1.42, 0.3), 0.24, 0.2, red], [V(0, 1.52, 0.2), 0.2, 0.2, red]], 9, false, Vector3.BACK, 0, TAU, 0, false)
	# Kopf mit offenem Maul
	var h := V(0, 1.54, 0.5)
	var r := 0.165
	m.loft([[h + V(0, 0, -0.95) * r, 0.5 * r, 0.55 * r, fur], [h + V(0, 0.05, -0.35) * r, 1.0 * r, 1.0 * r, fur], [h + V(0, 0.02, 0.3) * r, 0.95 * r, 0.85 * r, fur], [h + V(0, -0.06, 0.8) * r, 0.62 * r, 0.52 * r, [fur, Color("7a2430")]], [h + V(0, -0.1, 1.3) * r, 0.42 * r, 0.34 * r, [fur, Color("7a2430")]], [h + V(0, -0.08, 1.85) * r, 0.3 * r, 0.24 * r, Color("1c1a22")]], 9, false, Vector3.UP)
	m.loft([[h + V(0, -0.6, 0.2) * r, 0.55 * r, 0.35 * r, mane], [h + V(0, -0.82, 0.9) * r, 0.4 * r, 0.2 * r, [Color("e05060"), mane]], [h + V(0, -0.95, 1.5) * r, 0.22 * r, 0.12 * r, [Color("e05060"), mane]]], 7, false, Vector3.UP)
	eyes(h + V(0, 0.4, 0.72) * r, 0.44 * r, 0.24 * r, 0.15 * r, glow(Color("ffe01e")), 0.35, 0.7)
	for s: float in [-1.0, 1.0]:
		lock(h + V(s * 0.28, -0.3, 1.6) * r, h + V(s * 0.28, -0.75, 1.65) * r, 0.1 * r, WHITE, WHITE)
		lock(h + V(s * 0.3, -0.3, 1.1) * r, h + V(s * 0.32, -0.6, 1.12) * r, 0.08 * r, WHITE, WHITE)
		m.loft([[h + V(s * 0.55, 0.6, -0.3) * r, 0.42 * r, 0.24 * r, fur], [h + V(s * 0.8, 1.25, -0.6) * r, 0.3 * r, 0.15 * r, fur], [h + V(s * 1.05, 1.9, -1.0) * r, 0, 0, dark]], 5, false, Vector3.BACK, 0, TAU, 0, false)
	# Fetzen des roten Tuchs
	m.loft([[V(0, 0.84, -0.17), 0.235, 0.215, red], [V(0, 0.92, -0.15), 0.23, 0.21, red]], 12, true, Vector3.BACK, 0, TAU, 0, false)
	for i in 6:
		var t := [-0.5, 0.0, 0.5, PI - 0.5, PI, PI + 0.5][i] as float
		var q := V(sin(t), 0, cos(t))
		var c := V(q.x * 0.24, 0.87, -0.17 + q.z * 0.22)
		var x := V(q.z, 0, -q.x) * 0.075
		both([c - x, c + x, c + x * 0.6 + q * 0.09 + V(0, -0.3, 0), c + q * 0.1 + V(0, -0.38 + 0.06 * (i % 2), 0)], (q + V(0, 0.2, 0)).normalized(), red, red.darkened(0.4))
	m.tube([V(0, 0.86, -0.36), V(0.05, 0.86, -0.58), V(0.12, 0.68, -0.8), V(0.16, 0.42, -0.9)], [0.07, 0.14, 0.13, 0.0], [fur, fur, fur, mane], 7, false)


## Werwolfform des Wolfsvolks: massig, Buckelmaehne, lange Krallenarme. Fell, Narben, Kette und Haarkamm wechseln.
func _moon_wolf() -> void:
	var fur := Color("65749a")
	var dark := Color("39435f")
	var mane := Color("dfe6f2")
	var red := Color("d62f3a")
	var chest := Color("96a4c2")
	var claw := Color("fff2d0")
	hip = 0.8
	sho = 1.26
	mark(FUR)
	for s: float in [-1.0, 1.0]:
		var z := 0.08 if s < 0 else -0.06
		k.limb = Vector2(s, hip)
		m.loft([[V(s * 0.12, 0.92, -0.18), 0.14, 0.17, fur], [V(s * 0.18, 0.76, -0.1), 0.19, 0.215, fur], [V(s * 0.24, 0.5, 0.06 + z), 0.125, 0.14, fur], [V(s * 0.24, 0.4, -0.04 + z), 0.085, 0.1, fur], [V(s * 0.24, 0.26, -0.18 + z), 0.056, 0.065, dark], [V(s * 0.25, 0.1, -0.08 + z), 0.065, 0.07, dark]], 8, false, Vector3.BACK, 0, TAU, 0, false)
		m.loft([[V(s * 0.25, 0.06, -0.12 + z), 0.06, 0.05, dark], [V(s * 0.255, 0.075, 0.0 + z), 0.095, 0.07, dark], [V(s * 0.265, 0.05, 0.14 + z), 0.105, 0.05, dark]], seg(6, 7), false, Vector3.UP)
		if fine: # Fellbueschel an der Ferse
			lock(V(s * 0.24, 0.44, -0.1 + z), V(s * 0.25, 0.28, -0.34 + z), 0.075, mane.darkened(0.1), fur)
		for i in 3:
			lock(V(s * 0.265 + (i - 1) * 0.06, 0.055, 0.12 + z), V(s * 0.27 + (i - 1) * 0.07, 0.02, 0.27 + z), 0.03, claw, claw)
	off()
	# Rumpf: vorgebeugt mit Buckel, Brust und Rippen
	m.bumps = []
	for s: float in [-1.0, 1.0]:
		m.bumps.append([V(s * 0.15, 1.22, 0.32), 0.14, V(0, -0.01, 0.06)])
		m.bumps.append([V(s * 0.2, 1.32, -0.18), 0.14, V(0, 0.03, -0.05)])
		m.bumps.append([V(s * 0.09, 1.0, 0.1), 0.07, V(0, 0, 0.03)])
	m.loft([[V(0, 0.68, -0.22), 0.12, 0.12, fur], [V(0, 0.78, -0.2), 0.22, 0.2, fur], [V(0, 0.95, -0.14), 0.21, 0.19, [chest, fur]], [V(0, 1.12, -0.02), 0.3, 0.25, [chest, fur]], [V(0, 1.28, 0.08), 0.35, 0.28, [chest, fur]], [V(0, 1.4, 0.18), 0.28, 0.24, fur], [V(0, 1.46, 0.32), 0.17, 0.17, fur], [V(0, 1.47, 0.42), 0.1, 0.1, fur]], seg(11, 13), false, Vector3.BACK, 0, TAU, 0, false)
	m.bumps = []
	for s: float in [-1.0, 1.0]:
		mark(FUR)
		if s < 0:
			arm_on()
		var w := V(s * 0.6, 0.66, 0.34)
		m.loft([[V(s * 0.2, 1.36, 0.08), 0.14, 0.16, fur], [V(s * 0.37, 1.33, 0.09), 0.19, 0.19, fur], [V(s * 0.5, 1.12, 0.07), 0.145, 0.15, fur], [V(s * 0.6, 0.93, 0.07), 0.098, 0.105, fur], [V(s * 0.62, 0.82, 0.18), 0.125, 0.125, fur], [w + V(0, 0.04, -0.03), 0.07, 0.075, dark]], seg(8, 9), false, Vector3.BACK, 0, TAU, 0, false)
		m.loft([[w + V(0, 0.05, -0.04), 0.07, 0.07, dark], [w + V(0, -0.02, 0.03), 0.118, 0.078, dark], [w + V(0, -0.1, 0.07), 0.1, 0.05, dark]], seg(6, 7), false, Vector3.BACK)
		for i in 4:
			var b := w + V((i - 1.5) * 0.055, -0.08, 0.07)
			m.tube([b, b + V((i - 1.5) * 0.02, -0.09, 0.05)], [0.036, 0.03], dark, 4, false)
			lock(b + V((i - 1.5) * 0.02, -0.08, 0.05), b + V((i - 1.5) * 0.02, -0.26, 0.03), 0.036, claw, claw)
		if fine:
			lock(w + V(-s * 0.09, -0.01, 0.06), w + V(-s * 0.13, -0.14, 0.15), 0.036, dark, claw)
			lock(V(s * 0.64, 0.92, 0.04), V(s * 0.72, 0.76, -0.14), 0.09, fur.lightened(0.15), mane)
		# Rote Binden aus den Tagen als Krieger, bei der Haelfte ein gesprengter Eisenring
		mark(SOFT, 2, 4)
		m.tube([V(s * 0.617, 0.86, 0.14), V(s * 0.61, 0.76, 0.24)], [0.142, 0.128], red, 7, false)
		mark(METAL, 2, 5)
		m.tube([V(s * 0.61, 0.76, 0.24), V(s * 0.605, 0.71, 0.29)], [0.112, 0.1], Color("8a90a6"), 6, false)
		# Schulterfell
		mark(SOFT)
		for i in 3:
			lock(V(s * (0.36 + 0.06 * i), 1.43 - 0.08 * i, 0.02), V(s * (0.52 + 0.08 * i), 1.42 - 0.16 * i, -0.22), 0.115, mane, mane.darkened(0.2))
		off()
	# Maehne ueber Nacken und Buckel in drei Reihen
	for i in 7:
		var t := i / 6.0
		var c := V(0, 1.62, 0.38).lerp(V(0, 1.5, 0.02), minf(t * 1.7, 1.0)) if t < 0.6 else V(0, 1.5, 0.02).lerp(V(0, 1.12, -0.22), (t - 0.6) / 0.4)
		for x: float in [-0.13, 0.0, 0.13]:
			lock(c + V(x * (1 + 0.4 * t), -absf(x) * 0.5, 0.04), c + V(x * 2.3, 0.15 - t * 0.2 - absf(x) * 0.9, -0.3 - 0.04 * (i % 2)), 0.12, mane, mane.darkened(0.12) if x == 0 else mane.darkened(0.25))
	for i in 7:
		var t := -PI * 0.55 + i * PI * 1.1 / 6
		lock(V(sin(t) * 0.17, 1.36, 0.32 + cos(t) * 0.1), V(sin(t) * 0.27, 1.1, 0.3 + cos(t) * 0.21), 0.095, mane, mane.darkened(0.15))
	mark(CLOTH)
	m.loft([[V(0, 1.3, 0.36), 0.24, 0.13, red], [V(0, 1.42, 0.3), 0.24, 0.2, red], [V(0, 1.52, 0.2), 0.2, 0.2, red]], 8, false, Vector3.BACK, 0, TAU, 0, false)
	# Kopf mit offenem Maul
	mark(FUR)
	var h := V(0, 1.54, 0.5)
	var r := 0.168
	var gum := Color("7a2430")
	m.bumps = [[h + V(0, 0.7, 0.4) * r, 0.5 * r, V(0, 0.12, 0.1) * r]]
	for s: float in [-1.0, 1.0]:
		m.bumps.append([h + V(s * 0.5, 0.36, 0.66) * r, 0.26 * r, V(-s * 0.08, -0.05, -0.14) * r, dark])
	m.loft([[h + V(0, 0, -0.95) * r, 0.5 * r, 0.55 * r, fur], [h + V(0, 0.05, -0.35) * r, 1.0 * r, 1.0 * r, fur], [h + V(0, 0.02, 0.3) * r, 0.95 * r, 0.85 * r, fur], [h + V(0, -0.04, 0.8) * r, 0.62 * r, 0.52 * r, [fur, gum]], [h + V(0, -0.1, 1.3) * r, 0.42 * r, 0.34 * r, [fur, gum]], [h + V(0, -0.08, 1.8) * r, 0.31 * r, 0.25 * r, [fur, gum]]], seg(8, 10), false, Vector3.UP)
	m.bumps = []
	m.ball(h + V(0, 0.08, 1.86) * r, V(0.2, 0.14, 0.14) * r, Color("1c1a22"), 5, 2)
	m.loft([[h + V(0, -0.6, 0.2) * r, 0.55 * r, 0.35 * r, mane], [h + V(0, -0.82, 0.9) * r, 0.4 * r, 0.2 * r, [Color("e05060"), mane]], [h + V(0, -0.98, 1.5) * r, 0.22 * r, 0.12 * r, [Color("e05060"), mane]]], seg(6, 7), false, Vector3.UP)
	mark()
	eyes(h + V(0, 0.36, 0.78) * r, 0.46 * r, 0.25 * r, 0.14 * r, glow(Color("ffe01e")), 0.35, 0.7)
	for s: float in [-1.0, 1.0]:
		lock(h + V(s * 0.28, -0.3, 1.6) * r, h + V(s * 0.28, -0.78, 1.65) * r, 0.11 * r, WHITE, WHITE)
		lock(h + V(s * 0.3, -0.3, 1.1) * r, h + V(s * 0.32, -0.6, 1.12) * r, 0.08 * r, WHITE, WHITE)
		if fine:
			lock(h + V(s * 0.17, -0.9, 1.42) * r, h + V(s * 0.2, -0.5, 1.5) * r, 0.08 * r, WHITE, WHITE)
	mark(FUR)
	for s: float in [-1.0, 1.0]:
		m.loft([[h + V(s * 0.55, 0.6, -0.3) * r, 0.42 * r, 0.24 * r, fur], [h + V(s * 0.8, 1.25, -0.6) * r, 0.3 * r, 0.15 * r, fur], [h + V(s * 1.05, 1.9, -1.0) * r, 0, 0, dark]], 5, false, Vector3.BACK, 0, TAU, 0, false)
	# Narben auf der Brust oder roter Haarkamm
	mark(SOFT, 0, 4)
	for i in 3:
		m.strip([V(0.02 + 0.055 * i, 1.24, 0.405 - 0.012 * i), V(-0.04 + 0.055 * i, 1.12, 0.31 - 0.006 * i)], [V(0.1, 0, 1), V(0.1, -0.3, 1)], [0.024, 0.008], Color("ffb0a8"))
	mark(SOFT, 0, 3)
	crest([h + V(0, 0.18, 0.0), h + V(0, 0.18, -0.12), h + V(0, 0.08, -0.26)], [0.12, 0.2, 0.14], 0.05, red, red.lightened(0.15))
	# Fetzen des roten Tuchs
	mark(CLOTH)
	m.loft([[V(0, 0.84, -0.17), 0.238, 0.218, red], [V(0, 0.93, -0.15), 0.233, 0.213, red]], 10, true, Vector3.BACK, 0, TAU, 0, false)
	for i in 6:
		var t := [-0.5, 0.0, 0.5, PI - 0.5, PI, PI + 0.5][i] as float
		var q := V(sin(t), 0, cos(t))
		var c := V(q.x * 0.24, 0.87, -0.17 + q.z * 0.22)
		var x := V(q.z, 0, -q.x) * 0.075
		both([c - x, c + x, c + x * 0.6 + q * 0.09 + V(0, -0.3, 0), c + q * 0.1 + V(0, -0.38 + 0.06 * (i % 2), 0)], (q + V(0, 0.2, 0)).normalized(), red, red.darkened(0.4))
	mark(FUR)
	m.tube([V(0, 0.86, -0.36), V(0.05, 0.86, -0.58), V(0.12, 0.68, -0.8), V(0.16, 0.42, -0.9)], [0.07, 0.145, 0.135, 0.0], [fur, fur, fur, mane], seg(6, 7), false)
	mark()


## Raunas Tierform: silberweiss, groesser, mit dem Petrol ihres Umhangs
func _rauna_beast() -> void:
	var fur := Color("aab8cc")
	var dark := Color("56657f")
	var white := Color("ffffff")
	var teal := Color("127a86")
	var pale := Color("e6edf6")
	var claw := Color("fff2d0")
	hip = 0.8
	sho = 1.26
	mark(SMOOTH)
	for s: float in [-1.0, 1.0]:
		var z := 0.08 if s < 0 else -0.06
		k.limb = Vector2(s, hip)
		m.bumps = [[V(s * 0.3, 0.72, -0.02), 0.12, V(s * 0.03, 0, 0.03)]]
		h_form([[V(s * 0.12, 0.93, -0.18), 0.14, 0.17, fur], [V(s * 0.18, 0.76, -0.1), 0.185, 0.21, fur], [V(s * 0.24, 0.5, 0.06 + z), 0.13, 0.145, fur], [V(s * 0.24, 0.39, -0.05 + z), 0.082, 0.1, [dark, fur]], [V(s * 0.24, 0.26, -0.18 + z), 0.056, 0.07, dark], [V(s * 0.25, 0.1, -0.08 + z), 0.066, 0.07, dark]], 8, {"side": 0.1})
		m.bumps = []
		h_lock(V(s * 0.24, 0.42, -0.1 + z), V(s * 0.25, 0.33, -0.26 + z), V(s * 0.26, 0.2, -0.34 + z), 0.055, fur, white, Vector3.RIGHT, 0.6, 1.0)
		h_form([[V(s * 0.25, 0.05, -0.12 + z), 0.055, 0.05, dark], [V(s * 0.255, 0.075, 0.0 + z), 0.09, 0.075, dark], [V(s * 0.265, 0.045, 0.13 + z), 0.1, 0.045, dark]], 6, {"fwd": Vector3.UP, "caps": true, "turn": PI / 6})
		for i in 3:
			var x := s * 0.265 + (i - 1) * 0.066
			h_form([[V(x, 0.045, 0.08 + z), 0.034, 0.04, dark.lightened(0.08)], [V(x * 1.03, 0.04, 0.17 + z), 0.032, 0.036, dark.lightened(0.08)]], 4, {"fwd": Vector3.UP, "turn": PI / 4, "caps": true})
			lock(V(x * 1.03, 0.045, 0.16 + z), V(x * 1.06, 0.015, 0.28 + z), 0.026, claw, claw)
	off()
	# Rumpf: vorgebeugt mit Buckel, Brustmuskeln, Rippen und Bauch
	var tone := func(i: int, j: int, _p: Vector3, _c: Color) -> Color: return pale if j in [0, 1, 11] and i < 6 and i > 0 else (fur.lerp(pale, 0.4) if j in [2, 10] and i < 6 else fur)
	m.bumps = [[V(0.13, 1.24, 0.3), 0.13, V(0.01, 0, 0.06)], [V(-0.13, 1.24, 0.3), 0.13, V(-0.01, 0, 0.06)], [V(0, 1.02, 0.12), 0.1, V(0, 0, 0.03)], [V(0, 1.2, -0.2), 0.12, V(0, 0, 0.05)]]
	h_form([[V(0, 0.68, -0.22), 0.12, 0.12, fur], [V(0, 0.78, -0.2), 0.22, 0.2, fur], [V(0, 0.95, -0.14), 0.205, 0.185, fur], [V(0, 1.12, -0.02), 0.3, 0.25, fur], [V(0, 1.28, 0.08), 0.36, 0.28, fur], [V(0, 1.4, 0.18), 0.28, 0.24, fur], [V(0, 1.46, 0.32), 0.17, 0.17, fur], [V(0, 1.47, 0.42), 0.1, 0.1, fur]], 12, {"side": 0.1, "crease": 0.3, "tone": tone})
	m.bumps = []
	for s: float in [-1.0, 1.0]:
		if s < 0:
			arm_on()
		else:
			part(LEFT)
		var w := V(s * 0.6, 0.66, 0.34)
		m.bumps = [[V(s * 0.52, 1.18, 0.2), 0.1, V(0, 0, 0.035)]]
		h_form([[V(s * 0.2, 1.36, 0.08), 0.14, 0.16, fur], [V(s * 0.37, 1.32, 0.09), 0.18, 0.18, fur], [V(s * 0.5, 1.12, 0.07), 0.135, 0.14, fur], [V(s * 0.6, 0.93, 0.07), 0.095, 0.1, fur], [V(s * 0.625, 0.82, 0.18), 0.125, 0.12, [fur, dark]], [w + V(0, 0.04, -0.03), 0.072, 0.075, dark]], 8, {"side": 0.1, "crease": 0.4})
		m.bumps = []
		# Zottiges Fell an Ellbogen und Unterarm
		h_lock(V(s * 0.6, 0.98, 0.02), V(s * 0.68, 0.86, -0.08), V(s * 0.7, 0.66, -0.12), 0.07, fur, white, V(s, 0, -1), 0.6, 1.0)
		h_lock(V(s * 0.63, 0.86, 0.12), V(s * 0.71, 0.73, 0.08), V(s * 0.71, 0.55, 0.1), 0.06, fur, white, V(s, 0, -1), 0.6, 1.0)
		h_form([[w + V(0, 0.05, -0.04), 0.07, 0.07, dark], [w + V(0, -0.03, 0.03), 0.12, 0.08, dark], [w + V(0, -0.11, 0.075), 0.1, 0.05, dark]], 6, {"caps": true})
		for i in 4:
			var b := w + V((i - 1.5) * 0.058, -0.09, 0.07)
			var kn := b + V((i - 1.5) * 0.02, -0.07, 0.065)
			h_form([[b, 0.036, 0.034, dark], [kn, 0.036, 0.034, dark.lightened(0.1)], [b + V((i - 1.5) * 0.024, -0.13, 0.06), 0.026, 0.026, dark.lightened(0.1)]], 4)
			lock(b + V((i - 1.5) * 0.024, -0.12, 0.06), b + V((i - 1.5) * 0.02, -0.27, 0.03), 0.032, claw, claw)
		# Schulterfell
		for i in 3:
			h_lock(V(s * (0.33 + 0.06 * i), 1.44 - 0.08 * i, 0.04), V(s * (0.47 + 0.07 * i), 1.47 - 0.12 * i, -0.08), V(s * (0.55 + 0.07 * i), 1.38 - 0.16 * i, -0.27), 0.11, white, white.darkened(0.2), V(s, 1, 0), 0.45, 0.9)
		off()
		part(REST)
	# Maehne ueber Nacken und Buckel in Reihen, die sich ueberdecken
	for i in 6:
		var t := i / 5.0
		var c := V(0, 1.62, 0.38).lerp(V(0, 1.52, 0.02), t / 0.6) if t < 0.6 else V(0, 1.52, 0.02).lerp(V(0, 1.12, -0.24), (t - 0.6) / 0.4)
		for x: float in [-1.0, 0.0, 1.0]:
			var a := c + V(x * 0.13 * (1 + 0.4 * t), -absf(x) * 0.06, 0.06)
			h_lock(a, a + V(x * 0.09, 0.11 - t * 0.06 - absf(x) * 0.05, -0.15), a + V(x * 0.17, 0.08 - t * 0.22 - absf(x) * 0.12, -0.34), 0.115, white, white.darkened(0.12) if x == 0 else white.darkened(0.25), V(x * 0.6, 1, -t), 0.4, 0.9)
	for i in 7:
		var t := -PI * 0.55 + i * PI * 1.1 / 6
		lock(V(sin(t) * 0.17, 1.36, 0.32 + cos(t) * 0.1), V(sin(t) * 0.27, 1.12 - 0.03 * (i % 2), 0.3 + cos(t) * 0.2), 0.09, white, white.darkened(0.15))
	mark()
	h_form([[V(0, 1.3, 0.37), 0.24, 0.13, teal.darkened(0.15)], [V(0, 1.4, 0.32), 0.255, 0.2, teal], [V(0, 1.47, 0.25), 0.225, 0.2, teal], [V(0, 1.53, 0.18), 0.19, 0.19, teal]], 9, {"crease": 0.4})
	mark(SMOOTH)
	# Kopf mit offenem Maul: Stirn, Brauen, Wangen, Nasenruecken
	part(HEAD)
	var h := V(0, 1.54, 0.5)
	var r := 0.165
	var gum := Color("7a2430")
	m.bumps = [[h + V(0.5, 0.42, 0.62) * r, 0.3 * r, V(0.02, 0.12, 0.1) * r], [h + V(-0.5, 0.42, 0.62) * r, 0.3 * r, V(-0.02, 0.12, 0.1) * r]]
	var snout := func(_i: int, j: int, p: Vector3, c: Color) -> Color: return gum if p.y < h.y - 0.3 * r and p.z > h.z + 0.7 * r else (pale if j in [3, 4, 5, 6, 7] and p.z > h.z - 0.5 * r else c)
	h_form([[h + V(0, 0, -0.95) * r, 0.5 * r, 0.55 * r, fur], [h + V(0, 0.05, -0.35) * r, 1.0 * r, 1.0 * r, fur], [h + V(0, 0.04, 0.28) * r, 0.98 * r, 0.86 * r, fur], [h + V(0, -0.04, 0.72) * r, 0.66 * r, 0.56 * r, fur], [h + V(0, -0.1, 1.2) * r, 0.44 * r, 0.36 * r, fur], [h + V(0, -0.08, 1.75) * r, 0.34 * r, 0.27 * r, fur], [h + V(0, -0.06, 1.88) * r, 0.2 * r, 0.16 * r, fur]], 10, {"fwd": Vector3.UP, "caps": true, "tone": snout, "side": 0.1, "crease": 0.3})
	m.bumps = []
	m.ball(h + V(0, 0.08, 1.86) * r, V(0.17, 0.13, 0.13) * r, Color("1c1a22"), 6, 3)
	h_form([[h + V(0, -0.6, 0.2) * r, 0.55 * r, 0.35 * r, pale], [h + V(0, -0.84, 0.9) * r, 0.42 * r, 0.2 * r, pale], [h + V(0, -0.98, 1.5) * r, 0.24 * r, 0.12 * r, pale]], 7, {"fwd": Vector3.UP, "caps": true, "tone": func(_i: int, j: int, p: Vector3, c: Color) -> Color: return gum if j in [0, 1, 6] else c})
	h_leaf(h + V(0, -0.62, 0.55) * r, h + V(0, -0.86, 1.85) * r, 0.24 * r, V(0, 1, 0.2), Color("e05060"), Color("b03848"), 0.6, 0.1)
	for s: float in [-1.0, 1.0]:
		# Gelbe Augen in dunklen Hoehlen unter strengen Brauen
		var e := h + V(s * 0.45, 0.4, 0.74) * r
		var n := V(s * 0.6, 0.4, 1).normalized()
		m.disc(e - n * 0.05 * r, n, 0.34 * r, 0.2 * r, dark.darkened(0.45), 6, PI / 6 - s * 0.35)
		m.disc(e + n * 0.07 * r, n, 0.24 * r, 0.14 * r, glow(Color("ffe01e")), 6, PI / 6 - s * 0.35)
		m.disc(e + n * 0.1 * r, n, 0.06 * r, 0.12 * r, Color("2a1a10"), 4)
		h_lock(h + V(s * 0.12, 0.42, 1.02) * r, h + V(s * 0.5, 0.72, 0.78) * r, h + V(s * 1.0, 0.95, 0.4) * r, 0.13 * r, fur.darkened(0.15), fur, n, 0.8, 0.8)
		for q: Array in [[0.24, 1.62, 0.5, 0.1], [0.3, 1.1, 0.34, 0.08], [0.34, 0.85, 0.26, 0.07]]:
			lock(h + V(s * q[0], -0.28, q[1]) * r, h + V(s * q[0], -0.28 - q[2], q[1] + 0.05) * r, q[3] * r, WHITE, WHITE)
		lock(h + V(s * 0.2, -0.86, 1.4) * r, h + V(s * 0.24, -0.5, 1.5) * r, 0.07 * r, WHITE, WHITE)
		# Backenfell und Ohren mit dunkler Muschel
		for i in 2:
			h_lock(h + V(s * 0.75, -0.1 - 0.25 * i, 0.2) * r, h + V(s * 1.15, -0.35 - 0.3 * i, -0.05) * r, h + V(s * 1.4, -0.75 - 0.35 * i, -0.4) * r, 0.3 * r, pale, white, V(s, 0, 0.5), 0.45, 0.9)
		h_form([[h + V(s * 0.55, 0.6, -0.3) * r, 0.42 * r, 0.24 * r, fur], [h + V(s * 0.8, 1.25, -0.55) * r, 0.32 * r, 0.16 * r, [fur, dark]], [h + V(s * 1.05, 1.95, -0.95) * r, 0, 0, dark]], 5)
		m._flat([h + V(s * 0.4, 0.8, 0.02) * r, h + V(s * 0.72, 0.75, 0.0) * r, h + V(s * 1.0, 1.75, -0.72) * r], V(s * 0.1, 0.3, 1).normalized(), dark.darkened(0.2))
	mark()
	part(REST)
	# Fetzen des Tuchs mit Guertel
	h_up([[0.83, 0.24, 0.22, LEATHER, -0.17], [0.88, 0.242, 0.222, teal, -0.16], [0.94, 0.23, 0.21, teal, -0.145]], 10)
	for i in 6:
		var t := [-0.5, 0.0, 0.5, PI - 0.5, PI, PI + 0.5][i] as float
		var q := V(sin(t), 0, cos(t))
		var c := V(q.x * 0.24, 0.87, -0.17 + q.z * 0.22)
		var x := V(q.z, 0, -q.x) * 0.075
		both([c - x, c + x, c + x * 0.7 + q * 0.09 + V(0, -0.27, 0), c + x * 0.25 + q * 0.09 + V(0, -0.22, 0), c + q * 0.1 - x * 0.2 + V(0, -0.4 + 0.06 * (i % 2), 0), c - x * 0.8 + q * 0.06 + V(0, -0.24, 0)], (q + V(0, 0.2, 0)).normalized(), teal if i % 2 else teal.darkened(0.1), teal.darkened(0.4))
	mark(SMOOTH)
	h_form([[V(0, 0.86, -0.36), 0.07, 0.07, fur], [V(0.03, 0.9, -0.5), 0.12, 0.12, fur], [V(0.09, 0.8, -0.7), 0.15, 0.15, [fur, white]], [V(0.14, 0.58, -0.86), 0.1, 0.1, white], [V(0.17, 0.4, -0.9), 0.0, 0.0, white]], 6, {"side": 0.6})
	mark()


## Rauna Grauwind: schmale silbergraue Woelfin, weiter Umhang, zwei Sichelklingen,
## Binden an den Armen, mit denen sie sich selbst zurueckhaelt
func _rauna(cloth := Color("127a86"), hooded := true) -> void:
	var fur := Color("93a7c6")
	var light := Color("f4f7fb")
	var dark := Color("56657f")
	var deep := cloth.darkened(0.35)
	var wrap := Color("c8a050")
	hip = 0.84
	sho = 1.36
	for s: float in [-1.0, 1.0]:
		h_paw_leg(s, 0.14, 0.125, deep, fur, dark, wrap, 0.07 if s < 0 else -0.05)
	h_up([[0.55, 0.335, 0.32, light, 0, 0.05], [0.62, 0.322, 0.305, cloth, 0, 0.05], [0.8, 0.255, 0.235, cloth], [0.94, 0.182, 0.157, cloth]], 10, {"side": 0.8})
	m.bumps = [[V(0.09, 1.24, 0.18), 0.1, V(0, 0, 0.03)], [V(-0.09, 1.24, 0.18), 0.1, V(0, 0, 0.03)]]
	h_up([[0.935, 0.205, 0.178, LEATHER], [1.02, 0.202, 0.175, LEATHER.darkened(0.15)], [1.025, 0.182, 0.16, cloth], [1.24, 0.25, 0.19, cloth, 0.02], [1.38, 0.2, 0.16, cloth, 0.03], [1.5, 0.1, 0.1, fur, 0.07]], 9)
	m.bumps = []
	h_form([[V(0, 0.978, 0.165), 0.062, 0.062, GOLD.darkened(0.15)], [V(0, 0.978, 0.195), 0.045, 0.045, WHITE], [V(0, 0.978, 0.21), 0.0, 0.0, WHITE]], 6, {"fwd": Vector3.UP})
	mark(SMOOTH)
	for i in 5: # helles Brustfell in zwei Lagen
		var x := (i - 2) * 0.075
		h_lock(V(x, 1.42 - absf(x) * 0.3, 0.16), V(x * 1.05, 1.28, 0.225), V(x * 0.7, 1.1 + absf(x) * 0.7, 0.25), 0.07, light, light.darkened(0.14), Vector3.BACK, 0.5, 0.9)
	mark()
	h_cape(1.47, 0.36, Vector2(0.17, 0.15), Vector2(0.56, 0.48), PI * 0.55, TAU - PI * 0.55, 7, cloth, light, deep.darkened(0.25), -0.02, 0.11, 0.05)
	for s: float in [-1.0, 1.0]:
		if s < 0:
			arm_on()
		else:
			part(LEFT)
		var hand := V(s * 0.46, 0.98, 0.33)
		var el := V(s * 0.44, 1.08, 0.0)
		mark(SMOOTH)
		h_form([[V(s * 0.24, 1.4, 0.02), 0.055, 0.055, fur], [V(s * 0.27, 1.33, 0.02), 0.098, 0.096, fur], [V(s * 0.36, 1.2, 0.015), 0.084, 0.088, fur], [el, 0.066, 0.068, fur]], 6)
		h_form([[el.lerp(hand, -0.06), 0.072, 0.076, light], [el.lerp(hand, 0.3), 0.086, 0.086, light], [el.lerp(hand, 0.92), 0.05, 0.052, light]], 6, {"fwd": Vector3.UP})
		h_fist(s, hand, V(0, 1, 0.12), hand - el, 0.08, dark)
		mark()
		# Binden mit losem Ende
		for i in 2:
			var c := el.lerp(hand, 0.36 + 0.3 * i)
			var ax := (hand - el).normalized()
			h_form([[c - ax * 0.04, 0.09 - 0.012 * i, 0.09 - 0.012 * i, wrap], [c + ax * 0.04, 0.084 - 0.012 * i, 0.084 - 0.012 * i, wrap]], 6, {"fwd": Vector3.UP})
		h_lock(el.lerp(hand, 0.4), el.lerp(hand, 0.4) + V(s * 0.07, -0.13, 0.0), el.lerp(hand, 0.4) + V(s * 0.1, -0.27, -0.06), 0.035, wrap, wrap.lightened(0.1), V(s, 0, 0), 0.25, 0.9)
		if hooded:
			# Sichelklinge nach vorn: heller Grat und Schneide
			var pts := []
			for i in 5:
				var a := -0.5 + i * 0.52
				pts.append(hand + V(s * 0.1 * sin(a * 0.9), 0.02 + 0.5 * sin(a) * 0.62, 0.12 + 0.36 * (1.0 - cos(a))))
			h_form([[hand - V(0, 0.17, 0.02), 0.02, 0.02, GOLD], [hand - V(0, 0.13, 0.01), 0.034, 0.034, LEATHER], [hand + V(0, 0.1, 0.03), 0.03, 0.03, LEATHER]], 5)
			h_form(range(5).map(func(i: int) -> Array: return [pts[i], [0.014, 0.022, 0.022, 0.016, 0.0][i], [0.035, 0.064, 0.07, 0.052, 0.0][i], [STEEL.darkened(0.12), STEEL, WHITE, WHITE, WHITE][i]]), 4, {"fwd": V(0, -0.3, 1)})
			m.dome(hand + V(0, 0.1, 0.05), V(0.045, 0.035, 0.045), GOLD, 5, 1)
		off()
		part(REST)
	mark(SMOOTH)
	# Kragen aus hellem Fell
	for i in 8:
		var t := (i + 0.5) * TAU / 8
		var q := V(sin(t), 0, cos(t))
		h_lock(V(q.x * 0.17, 1.48, 0.02 + q.z * 0.13), V(q.x * 0.31, 1.45, 0.0 + q.z * 0.28), V(q.x * 0.43, 1.33 - 0.03 * (i % 2), q.z * 0.42), 0.09, light, light.darkened(0.17), q + V(0, 0.8, 0), 0.45, 0.9)
	part(HEAD)
	var h := V(0, 1.7, 0.15)
	var r := 0.178
	# Kopf: rund, kurze Schnauze, helle Wangen, grosse Augen
	var from := k.v.size()
	var nose := Color("2a2230")
	var rose := Color("f0a4b4")
	var snout := func(i: int, j: int, _p: Vector3, c: Color) -> Color: return light if (j in [5, 6, 7] and i > 0) or (j in [4, 8] and i > 1) or (j in [3, 9] and i in [3, 4, 5]) or i > 4 else c
	h_form([[h + V(0, 0, -0.95) * r, 0.55 * r, 0.62 * r, fur], [h + V(0, 0.04, -0.35) * r, 1.02 * r, 1.0 * r, fur], [h + V(0, 0.02, 0.25) * r, 1.03 * r, 0.96 * r, fur], [h + V(0, -0.05, 0.68) * r, 0.82 * r, 0.76 * r, fur], [h + V(0, -0.17, 0.96) * r, 0.52 * r, 0.48 * r, fur], [h + V(0, -0.24, 1.2) * r, 0.36 * r, 0.32 * r, light], [h + V(0, -0.23, 1.42) * r, 0.28 * r, 0.25 * r, light], [h + V(0, -0.2, 1.53) * r, 0.14 * r, 0.15 * r, light]], 12, {"fwd": Vector3.UP, "caps": true, "tone": snout, "side": 0.1, "crease": -0.2})
	var face := {"at": h, "r": r, "from": from, "to": k.v.size()}
	m.ball(h + V(0, -0.07, 1.52) * r, V(0.15, 0.11, 0.1) * r, nose, 8, 4)
	z_gem(h + V(-0.04, -0.01, 1.6) * r, V(-0.2, 0.6, 1).normalized(), 0.03 * r, Color("b8b0c8"))
	var grin: float = {"froh": 0.24, "trauer": -0.14, "zorn": -0.06, "staunt": 0.02}.get(mien, 0.13)
	h_fair_eyes(face, Color("2ea8e0"), Color("a8f4ff"), Color("2a3350"), light, {"dx": 0.45, "y": 0.24, "w": 0.25, "h": 0.285, "tilt": 0.02, "lw": 0.8, "by": 1.72, "bw": 1.5, "bl": 0.06, "lashes": false})
	for s: float in [-1.0, 1.0]:
		var line := [h + V(0, -0.32, 1.52) * r, h + V(s * 0.16, -0.43, 1.4) * r, h + V(s * 0.32, -0.42 + grin * 0.4, 1.17) * r, h + V(s * 0.5, -0.36 + grin, 0.98) * r]
		var ns := [V(0, -0.2, 1), V(s * 0.5, -0.3, 0.8), V(s, -0.2, 0.4), V(s, 0, 0.7)]
		m.strip(line.map(func(p: Vector3) -> Vector3: return p + V(s * 0.03, -0.015, 0.02) * r), ns, [0.03 * r, 0.05 * r, 0.05 * r, 0.02 * r], dark.darkened(0.35))
		if mien == "zorn": # Zaehnchen
			for i in 2:
				lock(line[1 + i] + V(s * 0.03, 0, 0.04) * r, line[1 + i] + V(s * 0.03, -0.15 + 0.04 * i, 0.04) * r, 0.05 * r, WHITE, WHITE)
		else: # ein kleiner Fangzahn
			lock(line[1] + V(s * 0.09, 0.0, -0.02) * r, line[1] + V(s * 0.1, -0.09, -0.02) * r, 0.035 * r, WHITE, WHITE)
		h_patch(face, range(8).map(func(i: int) -> Vector2: return Vector2(s * 0.62 + cos(i * TAU / 8) * 0.13, -0.17 + sin(i * TAU / 8) * 0.07)), 0.025, light.lerp(rose, 0.6))
		# grosse Ohren, innen rosa mit hellem Flaum
		h_form([[h + V(s * 0.56, 0.55, -0.2) * r, 0.44 * r, 0.24 * r, fur], [h + V(s * 0.74, 1.05, -0.22) * r, 0.42 * r, 0.19 * r, fur], [h + V(s * 0.88, 1.5, -0.27) * r, 0.24 * r, 0.12 * r, [fur, dark]], [h + V(s * 0.95, 1.82, -0.32) * r, 0, 0, dark]], 6, {"crease": 0.2})
		m._flat([h + V(s * 0.42, 0.78, 0.02) * r, h + V(s * 0.84, 0.72, 0.0) * r, h + V(s * 1.02, 1.08, -0.05) * r, h + V(s * 0.95, 1.52, -0.14) * r, h + V(s * 0.8, 1.5, -0.13) * r, h + V(s * 0.54, 1.12, -0.03) * r], V(s * 0.1, 0.2, 1).normalized(), rose)
		h_lock(h + V(s * 0.52, 0.72, 0.1) * r, h + V(s * 0.62, 0.98, 0.1) * r, h + V(s * 0.76, 1.3, 0.0) * r, 0.11 * r, light, WHITE, V(0, 0.2, 1), 0.4, 0.9)
		# flauschige Wangen
		for e: Array in [[0.12, 1.28, -0.28, 0.27], [-0.2, 1.24, -0.72, 0.27], [-0.45, 0.98, -1.05, 0.23]]:
			h_lock(h + V(s * 0.78, e[0], 0.3) * r, h + V(s * 1.05, (e[0] + e[2]) * 0.5, 0.28) * r, h + V(s * e[1], e[2], 0.2) * r, e[3] * r, light, light.darkened(0.1), V(s * 0.6, 0, 1), 0.45, 0.9)
	for e: Array in [[-0.16, 1.28, 0.62], [0.14, 1.36, 0.7], [0.0, 1.16, 0.86]]: # Schopf auf der Stirn
		h_lock(h + V(e[0] * 0.6, 0.92, 0.2) * r, h + V(e[0] * 1.2, e[1], e[2] * 0.75) * r, h + V(e[0] * 2.2, e[1] - 0.42, e[2] + 0.25) * r, 0.17 * r, WHITE, light.darkened(0.08), V(0, 0.6, 1), 0.45, 0.9)
	mark()
	if hooded: # Kapuze, zurueckgeschoben, mit hellem Saum
		h_up([[h.y - 0.25, 0.235, 0.2, cloth.darkened(0.12), h.z - 0.11], [h.y, 0.235, 0.215, cloth, h.z - 0.11], [h.y + 0.13, 0.18, 0.17, cloth, h.z - 0.14], [h.y + 0.19, 0.0, 0.0, cloth, h.z - 0.19]], 8, {"a0": 1.35, "a1": TAU - 1.35, "lining": deep})
	mark(SMOOTH)
	# langes Haar, zwei duenne Zoepfe hinter den Wangen
	for q: Array in [[0.0, 0.14, -0.02, 0.0, 0.17, -0.12, 0.0, 0.1, -0.26], [-0.08, 0.12, -0.02, -0.17, 0.05, -0.14, -0.21, -0.14, -0.2], [0.08, 0.12, -0.02, 0.17, 0.05, -0.14, 0.21, -0.14, -0.2]]:
		h_lock(h + V(q[0], q[1], q[2]), h + V(q[3], q[4], q[5]), h + V(q[6], q[7], q[8]), 0.1, WHITE, fur, V(q[3], 1, 0), 0.45, 0.9)
	for x: float in [-1.0, 1.0]:
		var a := h + V(x * 0.17, 0.0, -0.05)
		h_form([[a, 0.034, 0.034, WHITE], [h + V(x * 0.225, -0.09, 0.0), 0.044, 0.04, light.darkened(0.12)], [h + V(x * 0.24, -0.13, 0.01), 0.032, 0.03, WHITE], [h + V(x * 0.25, -0.2, 0.02), 0.044, 0.04, WHITE]], 5)
		h_lock(h + V(x * 0.25, -0.26, 0.03), h + V(x * 0.255, -0.36, 0.05), h + V(x * 0.25, -0.51, 0.08), 0.042, WHITE, fur, V(0, 0, 1), 0.8)
	mark()
	for x: float in [-1.0, 1.0]:
		m.tube([h + V(x * 0.25, -0.2, 0.022), h + V(x * 0.25, -0.265, 0.032)], [0.052, 0.05], GOLD, 6)
	mark(SMOOTH)
	# Der Schwanz haengt unter dem Umhang und schaut erst am Saum hervor
	h_form([[V(0, 0.9, -0.1), 0.05, 0.05, fur], [V(0.02, 0.62, -0.22), 0.09, 0.09, fur], [V(0.05, 0.36, -0.31), 0.12, 0.11, fur], [V(0.1, 0.2, -0.48), 0.13, 0.12, [fur, light]], [V(0.16, 0.2, -0.8), 0.0, 0.0, light]], 7, {"side": 0.6})
	mark()
	if hooded:
		_rauna_finery()


## Geflochtener Zopf entlang way: Straenge, die sich abwechselnd ueberkreuzen
func _urshka_zopf(way: Array, many: int, thick: float, thin: float, col: Color, tip: Color, face: Vector3) -> void:
	var n := way.size() - 1
	var on := func(t: float) -> Vector3:
		var i := mini(int(t * n), n - 1)
		return (way[i] as Vector3).cubic_interpolate(way[i + 1], way[maxi(i - 1, 0)], way[mini(i + 2, n)], t * n - i)
	for i in many:
		var t := float(i) / many
		var fat := lerpf(thick, thin, t)
		var c: Vector3 = on.call(t)
		var e: Vector3 = on.call(minf(t + 2.6 / many, 1.0))
		var side := (e - c).cross(face).normalized() * (fat * 0.55 if i % 2 else -fat * 0.55)
		var lift := face.normalized() * fat * 0.28
		h_form([[c + side, fat * 0.45, fat * 0.4, tip], [c.lerp(e, 0.4) + side * 0.9 + lift, fat * 0.64, fat * 0.52, col], [e - side * 0.6, 0.0, 0.0, tip]], 4, {"fwd": face, "crease": -0.1, "side": 0.25})


## Goldring um eine Straehne
func _urshka_ring(at: Vector3, d: Vector3, r: float) -> void:
	d = d.normalized()
	h_form([[at - d * r * 0.55, r * 0.92, r * 0.92, GOLD.darkened(0.15)], [at - d * r * 0.25, r * 1.08, r * 1.08, GOLD], [at + d * r * 0.25, r * 1.08, r * 1.08, GOLD.darkened(0.15)], [at + d * r * 0.55, r * 0.92, r * 0.92, GOLD]], 7, {"fwd": Vector3.RIGHT if absf(d.x) < 0.8 else Vector3.UP})


## Haar: enge Flechten ueber den Kopf, hoher Zopf mit Goldringen, Schlaefenzoepfe
func _urshka_haar(h: Vector3, r: float, hair: Color) -> void:
	var lit := Color("3f3052")
	var mid := Color("2c2138")
	var at := func(x: float, y: float, z: float) -> Vector3: return h + V(x, y, z) * r
	mark(SMOOTH)
	# Haaransatz: Spitze in der Stirn, Ecken an den Schlaefen, hinten tief
	var rim := func(a: float) -> float:
		var e := absf(wrapf(a, -PI, PI))
		return 0.7 - 0.12 * exp(-pow(e / 0.2, 2.0)) - 0.27 * smoothstep(0.75, 1.15, e) - 0.1 * smoothstep(1.4, 2.6, e)
	var on := func(a: float, y: float, lift: float) -> Vector3:
		var q := sqrt(maxf(1.0 - pow(maxf(y - 0.76, 0.0) / 0.37, 2.0), 0.0))
		var w := (lerpf(0.95, 0.86, smoothstep(0.35, 0.76, y)) + lift) * q
		return at.call(sin(a) * w, y, cos(a) * (w + 0.02 * q + 0.07 * maxf(-cos(a), 0.0)))
	var grid := []
	for e: Array in [[0.0, 0.015], [0.18, 0.05], [0.5, 0.055], [0.8, 0.05], [1.0, 0.0]]:
		grid.append(range(24).map(func(j: int) -> Vector3: return on.call(j * TAU / 24, lerpf(rim.call(j * TAU / 24), 1.13, e[0]), e[1])))
	h_mesh(grid, [mid, mid, mid, mid, mid], true, -0.2, 0.0)
	for i in 13: # flache Flechten vom Ansatz zum Knoten
		var a := (i - 6) * 0.27
		var y: float = rim.call(a)
		h_wave([on.call(a, y + 0.01, -0.02), on.call(a, lerpf(y, 1.1, 0.35), 0.055), on.call(a, lerpf(y, 1.1, 0.75), 0.05), at.call(sin(a) * 0.15, 1.18, -0.25 + 0.1 * cos(a))], 0.085 * r, lit, lit, V(sin(a), 0.5, cos(a)), 0.6, 1)
	for s: float in [-1.0, 1.0]:
		# Schlaefenzopf mit zwei Goldringen
		var way := [at.call(s * 0.9, 0.48, 0.46), at.call(s * 1.06, 0.05, 0.42), at.call(s * 1.1, -0.45, 0.44), at.call(s * 1.1, -0.85, 0.56)]
		_urshka_zopf(way, 9, 0.13 * r, 0.11 * r, lit, mid, V(s * 0.6, 0, 1))
		h_wave([at.call(s * 1.1, -0.84, 0.56), at.call(s * 1.14, -1.0, 0.68), at.call(s * 1.08, -1.24, 0.95)], 0.1 * r, lit, hair, V(s * 0.6, 0, 1), 0.7, 1)
	# Zopf: dicker Kern, darueber einzelne Straehnen
	var path := [V(0, 1.38, -0.46), V(0.02, 1.95, -0.95), V(0.12, 1.6, -1.95), V(0.3, 0.2, -2.6), V(0.35, -1.5, -2.72), V(0.35, -1.95, -2.7), V(0.3, -2.6, -2.55), V(0.2, -3.5, -2.3)]
	var fat := [0.066, 0.1, 0.108, 0.09, 0.074, 0.07, 0.074, 0.0]
	h_form(range(8).map(func(i: int) -> Array: return [h + path[i] * r, fat[i] * 1.02, fat[i] * 0.95, mid if i < 4 else hair]), 8, {"side": 0.3, "crease": 0.0, "fwd": Vector3.RIGHT})
	for i in 6:
		var a := i * TAU / 6
		var pts := []
		for j in 5:
			var d: Vector3 = (path[mini(j + 1, 7)] - path[maxi(j - 1, 0)]).normalized()
			var u := Vector3.RIGHT
			var w := u.cross(d).normalized()
			pts.append(h + path[j] * r + (u * cos(a + j * 0.18) + w * sin(a + j * 0.18)) * fat[j] * (0.98 if j else 0.7))
		h_wave(pts, 0.052, lit if i % 2 else mid, hair, (pts[1] - h - path[1] * r).normalized(), 0.55, 1)
	for i in 3: # offene Spitze unter der Spange
		var x := (i - 1) * 0.05
		h_wave([h + path[5] * r + V(x * 0.6, 0, 0), h + path[6] * r + V(x * 1.3, 0, -0.03), h + path[7] * r + V(x * 1.7, 0.05 - 0.04 * (i % 2), 0)], 0.05, mid, hair, V(x * 6.0, 0, -1), 0.6)
	mark()
	# Goldfassung am Ansatz und Spange am Ende
	h_form([[at.call(0, 0.98, -0.27), 0.074, 0.074, GOLD.darkened(0.2)], [at.call(0, 1.04, -0.3), 0.088, 0.088, GOLD], [at.call(0, 1.14, -0.34), 0.082, 0.082, GOLD.darkened(0.15)], [at.call(0, 1.3, -0.42), 0.08, 0.08, GOLD], [at.call(0, 1.4, -0.47), 0.092, 0.092, GOLD.darkened(0.2)], [at.call(0, 1.45, -0.49), 0.084, 0.084, GOLD]], 10, {"caps": true, "crease": 0.5})
	z_gem(at.call(0, 1.2, 0.11), V(0, 0.5, 1).normalized(), 0.028, Color("d8283a"), 1.25, 6)
	h_form([[h + path[4] * r, 0.092, 0.092, GOLD.darkened(0.15)], [h + path[4] * r - V(0, 0.018, 0), 0.104, 0.104, GOLD], [h + path[5] * r + V(0, 0.018, 0), 0.1, 0.1, GOLD.darkened(0.15)], [h + path[5] * r, 0.088, 0.088, GOLD]], 9)
	for s: float in [-1.0, 1.0]:
		_urshka_ring(at.call(s * 1.09, -0.3, 0.42), V(0, 1, 0), 0.026)
		_urshka_ring(at.call(s * 1.1, -0.86, 0.57), V(0, 1, -0.25), 0.026)


## Urshka Breitnarbe: Orkkriegerin mit Fellkragen, Narbe quer ueber dem Gesicht, langem Zopf und Gleve
func _urshka(glaive := true) -> void:
	var skin := Color("c0583a")
	var deep := Color("8a2c1a")
	var steel := Color("5a5f78") if glaive else Color("7a4a2c")
	var cloth := Color("c9202e") if glaive else Color("1f6f86")
	var pelt := Color("e2d8ca")
	var ash := Color("8c7a70")
	var fur := Color("c2b4a6")
	var hair := Color("231a2c")
	hip = 0.86
	sho = 1.42
	for s: float in [-1.0, 1.0]:
		var z := 0.07 if s < 0 else -0.05
		h_leg(s, 0.17, 0.14, Color("4a2c3a"), steel, GOLD.darkened(0.1), z, 0.27, 0.6, steel.darkened(0.12), 6)
		k.limb = Vector2(s * 0.6, hip)
		m.dome(V(s * 0.172, 0.47, z + 0.13), V(0.088, 0.055, 0.1), steel.lightened(0.14), 8, 2, Basis(Vector3.RIGHT, PI / 2))
		z_gem(V(s * 0.172, 0.47, z + 0.182), Vector3.BACK, 0.022, GOLD, 1.5)
		off()
	# Huefte, Guertel, Bauch, Brustpanzer
	h_up([[0.7, 0.265, 0.235, cloth.darkened(0.15)], [0.93, 0.232, 0.202, cloth]], 10)
	mark(SMOOTH)
	m.bumps = [[V(0.055, 1.06, 0.2), 0.05, V(0, 0, 0.018)], [V(-0.055, 1.06, 0.2), 0.05, V(0, 0, 0.018)]]
	h_up([[0.98, 0.215, 0.185, skin], [1.06, 0.218, 0.19, skin], [1.13, 0.232, 0.2, skin]], 14)
	mark()
	h_up([[0.905, 0.262, 0.232, GOLD.darkened(0.25)], [0.92, 0.272, 0.242, GOLD], [0.935, 0.27, 0.24, LEATHER], [0.985, 0.262, 0.232, GOLD], [1.0, 0.262, 0.232, GOLD.darkened(0.1)], [1.012, 0.245, 0.215, GOLD]], 14, {"crease": 0.5})
	m.bumps = [[V(0.12, 1.29, 0.27), 0.12, V(0, 0, 0.05)], [V(-0.12, 1.29, 0.27), 0.12, V(0, 0, 0.05)], [V(0, 1.28, -0.24), 0.1, V(0, 0, 0.03)]]
	h_up([[1.095, 0.268, 0.232, GOLD.darkened(0.2)], [1.105, 0.278, 0.242, GOLD], [1.13, 0.272, 0.236, steel], [1.24, 0.31, 0.25, [steel, steel.lightened(0.06)], 0.01], [1.36, 0.325, 0.25, steel, 0.02], [1.46, 0.27, 0.205, steel, 0.03], [1.53, 0.13, 0.13, skin, 0.05], [1.62, 0.112, 0.12, skin, 0.07], [1.7, 0.11, 0.115, skin, 0.09]], 14, {"crease": 0.6})
	m.bumps = []
	# Schurz vorn und hinten in Falten mit Fellsaum, Salzornament als Raute
	for q: float in [0.0, PI]:
		h_form([[V(0, 0.25, 0), 0.355, 0.405, pelt, 0.03], [V(0, 0.32, 0), 0.342, 0.387, GOLD, 0.02], [V(0, 0.338, 0), 0.342, 0.385, [cloth.darkened(0.2), cloth], 0.02], [V(0, 0.62, 0), 0.32, 0.32, cloth, 0.02], [V(0, 0.93, 0), 0.25, 0.22, cloth]], 8, {"up": true, "a0": q - 0.82, "a1": q + 0.82, "side": 0.9, "lining": cloth.darkened(0.5)})
	for y: Array in [[0.1, 0.18, GOLD.darkened(0.1), 0.004], [0.082, 0.152, cloth.darkened(0.35), 0.01], [0.062, 0.118, pelt, 0.016]]:
		m._flat([V(0, 0.6 - y[1], 0.4 + y[3]), V(y[0], 0.6, 0.35 + y[3]), V(0, 0.6 + y[1], 0.305 + y[3]), V(-y[0], 0.6, 0.35 + y[3])], V(0, 0.2, 1), y[2])
	# Panzerlaschen an den Huefen
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var a := s * (1.05 + 0.52 * i)
			var o := V(sin(a), 0, cos(a))
			var x := V(cos(a), 0, -sin(a))
			for e in 2:
				var at := V(o.x * (0.275 + 0.035 * e), 0.92 - 0.13 * e, o.z * (0.245 + 0.035 * e))
				var w := 0.066 + 0.008 * e
				var down := V(0, -0.17, 0) + o * 0.045
				m._flat([at - x * w, at + x * w, at + x * w * 1.05 + down, at + down * 1.22, at - x * w * 1.05 + down], (o + V(0, 0.2, 0)).normalized(), GOLD.darkened(0.12))
				var u := at + o * 0.006
				m._flat([u - x * w * 0.8, u + x * w * 0.8, u + x * w * 0.84 + down * 0.94, u + down * 1.12, u - x * w * 0.84 + down * 0.94], (o + V(0, 0.2, 0)).normalized(), steel.lightened(0.05 * (i % 2)))
				m._flat([at - x * w, at + x * w, at + x * w * 1.05 + down, at + down * 1.22, at - x * w * 1.05 + down], -o, steel.darkened(0.4))
	h_form([[V(0, 0.965, 0.21), 0.09, 0.09, GOLD.darkened(0.2)], [V(0, 0.965, 0.255), 0.082, 0.082, GOLD], [V(0, 0.965, 0.262), 0.062, 0.062, pelt], [V(0, 0.965, 0.285), 0.0, 0.0, WHITE]], 8, {"fwd": Vector3.UP})
	h_cape(1.52, 0.2, Vector2(0.2, 0.16), Vector2(0.63, 0.5), PI * 0.66, TAU - PI * 0.66, 6, cloth.darkened(0.25), pelt, cloth.darkened(0.6), -0.05, 0.1)
	# Kraeftige Arme mit Muskeln und Eisenschienen
	var strong := func(s: float, sh: Vector3, el: Vector3, hand: Vector3, axis: Vector3) -> void:
		mark(SMOOTH)
		m.bumps = [[sh.lerp(el, 0.45) + V(s * 0.02, 0, 0.13), 0.09, V(0, 0, 0.03)]]
		h_form([[sh + V(-s * 0.05, 0.11, 0), 0.075, 0.08, skin], [sh, 0.15, 0.148, skin], [sh.lerp(el, 0.5), 0.128, 0.132, skin], [sh.lerp(el, 0.8), 0.104, 0.108, skin], [el, 0.094, 0.098, skin]], 9, {"crease": 0.0})
		m.bumps = []
		h_fist(s, hand, axis, hand - el, 0.128, skin)
		mark()
		h_form([[el.lerp(hand, -0.01), 0.088, 0.088, LEATHER], [el.lerp(hand, 0.03), 0.138, 0.138, GOLD], [el.lerp(hand, 0.12), 0.13, 0.13, steel], [el.lerp(hand, 0.34), 0.122, 0.122, LEATHER], [el.lerp(hand, 0.42), 0.12, 0.12, steel], [el.lerp(hand, 0.62), 0.108, 0.108, GOLD], [el.lerp(hand, 0.72), 0.106, 0.106, GOLD.darkened(0.2)], [el.lerp(hand, 0.76), 0.09, 0.09, skin]], 8, {"fwd": Vector3.UP, "caps": true})
	var g := V(-0.54, 1.12, 0.36)
	var d := V(-0.28, 0.95, 0.06).normalized()
	arm_on()
	strong.call(-1.0, V(-0.37, 1.4, 0.03), V(-0.58, 1.14, 0.0), g, d)
	if glaive:
		m.tube([g - d * 0.98, g + d * 0.86], [0.038, 0.042], LEATHER, 6, false)
		h_form([[g - d * 1.08, 0.0, 0.0, STEEL], [g - d * 0.96, 0.05, 0.05, GOLD], [g - d * 0.9, 0.045, 0.045, GOLD]], 5)
		m.tube([g - d * 0.2, g + d * 0.22], [0.05, 0.05], cloth.darkened(0.35), 6, false)
		for e: float in [-0.2, 0.22, 0.5]:
			h_form([[g + d * (e - 0.014), 0.054, 0.054, GOLD], [g + d * (e + 0.014), 0.054, 0.054, GOLD]], 6)
		h_form([[g + d * 0.7, 0.05, 0.05, GOLD.darkened(0.15)], [g + d * 0.73, 0.07, 0.07, GOLD], [g + d * 0.76, 0.055, 0.055, GOLD.darkened(0.15)], [g + d * 0.79, 0.07, 0.07, GOLD], [g + d * 0.85, 0.066, 0.066, GOLD], [g + d * 0.9, 0.04, 0.04, GOLD]], 8)
		# breite, geschwungene Klinge mit geschliffener Schneide und Dorn
		var o := V(-0.8, 0.12, 0.55)
		cleaver(g + d * 0.84, d, o, [Vector2(-0.05, 0.02), Vector2(0.09, 0.0), Vector2(0.2, 0.02), Vector2(0.31, 0.32), Vector2(0.24, 0.68), Vector2(0.0, 0.98), Vector2(-0.05, 0.5)], 5, STEEL.darkened(0.12), WHITE)
		h_lock(g + d * 0.84, g + d * 0.92 - V(-0.13, 0, 0.09), g + d * 1.1 - V(-0.2, 0, 0.14), 0.05, STEEL.darkened(0.2), WHITE, V(0.5, 0, 0.8), 0.4)
		for i in 3:
			h_lock(g + d * 0.72, g + d * (0.64 - 0.05 * i) + V(-0.09, -0.03, -0.1), g + d * (0.5 - 0.1 * i) + V(-0.18 + 0.07 * i, -0.05, -0.17), 0.045, cloth, cloth.darkened(0.3), V(1, 0.2, -1), 0.35)
	else:
		pole(g - d * 0.62, g + d * 0.9, 0.058, LEATHER)
		var top := g + d * 0.96
		var o := V(0.75, 0.1, 0.62).normalized()
		m.tube([top - o * 0.36, top - o * 0.3, top + o * 0.3, top + o * 0.36], [0.2, 0.24, 0.24, 0.2], [pelt, Color("b9c4d8"), Color("b9c4d8"), pelt], 6)
		m.tube([top - o * 0.07, top + o * 0.07], [0.26, 0.26], GOLD, 6)
	off()
	part(LEFT)
	strong.call(1.0, V(0.37, 1.4, 0.03), V(0.6, 1.16, -0.02), V(0.5, 0.96, 0.26), V(1, 0.3, 0.1))
	part(REST)
	if glaive:
		# Fellkragen in zwei Lagen, vorn mit goldener Spange
		mark(SMOOTH)
		for e: Array in [[16, 0.2, 0.38, 0.5, 1.545, 1.5, 1.35, 0.088], [13, 0.15, 0.27, 0.38, 1.6, 1.59, 1.45, 0.074]]:
			for i: int in e[0]:
				var t: float = (i + (0.5 if e[0] == 16 else 0.0)) * TAU / e[0]
				var q := V(sin(t), 0, cos(t))
				var low := 0.025 * (i * 5 % 3) - 0.04 * maxf(cos(t), 0.0)
				var c := fur if i % 2 else fur.lerp(ash, 0.35)
				h_lock(V(q.x * e[1], e[4], 0.03 + q.z * e[1] * 0.75), V(q.x * e[2], e[5], 0.02 + q.z * e[2] * 0.8), V(q.x * e[3] + 0.02 * sin(i * 2.3), e[6] + low, q.z * e[3] * 0.85), e[7], c, c.lerp(ash, 0.6), q + V(0, 1, 0), 0.42, 0.9)
		mark()
		# rechts eine geschobene Schulter mit Hauern
		var tilt := 0.35
		var fall := Basis(Vector3.BACK, tilt) * V(-0.01, -0.06, 0)
		for i in [2, 1, 0]:
			h_plate(V(-0.45, 1.47, 0.02) + fall * i, V(0.218 + 0.004 * i, 0.18, 0.228 + 0.004 * i), tilt, steel.lightened(0.07 * (2 - i)), GOLD if i != 1 else GOLD.darkened(0.18), 10)
		for i in 5:
			var a := -PI / 2 + (i - 1.0) * 0.5
			var at := V(-0.45, 1.47, 0.02) + Basis(Vector3.BACK, tilt) * V(sin(a) * 0.232, -0.05, cos(a) * 0.242)
			z_gem(at, V(sin(a), 0.2, cos(a)).normalized(), 0.017, BONE)
		for i in 3:
			var a := V(-0.44 - 0.09 * i, 1.625 - 0.055 * i, 0.03)
			h_form([[a + V(0.01, -0.03, 0), 0.05, 0.05, GOLD], [a + V(-0.005, 0.0, 0), 0.046, 0.046, BONE.darkened(0.2)], [a + V(-0.05 - 0.03 * i, 0.09, 0), 0.036, 0.036, BONE], [a + V(-0.06 - 0.055 * i, 0.22 - 0.02 * i, 0.0), 0.0, 0.0, WHITE]], 6)
	else:
		pads(0.42, 1.48, V(0.24, 0.17, 0.23), steel, pelt, 0.4, 0.03)
	part(HEAD)
	var h := V(0, 1.76, 0.12)
	var r := 0.18
	mark(SMOOTH)
	var face := h_fair(h, r, skin, deep.lerp(skin, 0.35), {"jaw": 1.34, "nose": 0.88, "wide": 1.6, "chin": 0.07, "cheek": 0.04, "brow": 0.05, "long": 1.03, "red": 0.6})
	# Kriegsbemalung: dunkle Lidstreifen zur Schlaefe, Striche auf Wange und Kinn
	var paint := Color("4a1420")
	var open: float = MIENS[mien][0]
	for x: float in [-1.0, 1.0]:
		h_line(face, [Vector2(x * 0.13, 0.02), Vector2(x * 0.24, 0.12 + 0.03 * open), Vector2(x * 0.42, 0.16 + 0.05 * open), Vector2(x * 0.64, 0.17 + 0.03 * open), Vector2(x * 0.86, 0.26)], [0.02, 0.09, 0.12, 0.13, 0.0], 0.018, skin.lerp(paint, 0.7))
		for i in 2:
			h_line(face, [Vector2(x * (0.55 + 0.13 * i), -0.3 + 0.03 * i), Vector2(x * (0.5 + 0.12 * i), -0.45 + 0.03 * i), Vector2(x * (0.42 + 0.1 * i), -0.6 + 0.06 * i)], [0.055, 0.05, 0.0], 0.02, paint)
		h_line(face, [Vector2(x * 0.11, -0.8), Vector2(x * 0.105, -0.88), Vector2(x * 0.09, -0.96)], [0.04, 0.035, 0.0], 0.03, pelt)
	h_line(face, [Vector2(0, -0.8), Vector2(0, -0.9), Vector2(0, -1.02)], [0.05, 0.045, 0.0], 0.03, pelt)
	h_fair_eyes(face, Color("e8a010"), Color("ffe08a"), Color("22101a"), hair, {"dx": 0.37, "y": 0.06, "w": 0.225, "h": 0.142, "tilt": 0.42, "lw": 0.85, "by": 2.1, "bw": 1.9, "lid": 0.36, "white": Color("fff4e4"), "pupil": Color("241018")})
	h_fair_mouth(face, -0.58, 0.23, Color("8a2a22"))
	# Die breite Narbe quer ueber Nase und Wangen, mit alten Stichen
	var scar := [Vector2(-0.74, -0.1), Vector2(-0.5, -0.13), Vector2(-0.26, -0.13), Vector2(-0.1, -0.16), Vector2(0.0, -0.15), Vector2(0.1, -0.18), Vector2(0.28, -0.18), Vector2(0.5, -0.22), Vector2(0.72, -0.27)]
	h_line(face, scar, [0.0, 0.06, 0.082, 0.072, 0.085, 0.072, 0.082, 0.062, 0.0], 0.03, Color("ffcbb0"))
	for i: int in [2, 6]:
		var q: Vector2 = scar[i] + Vector2(-0.08 if i == 2 else 0.1, 0.0)
		h_line(face, [q + Vector2(-0.025, 0.075), q + Vector2(0.025, -0.075)], [0.026, 0.026], 0.036, Color("ffcbb0"))
	# kleine Hauer aus der Unterlippe
	var drop := {"froh": -0.07, "staunt": -0.06}.get(mien, 0.0) as float
	for x: float in [-1.0, 1.0]:
		var t0 := h_on(face, x * 0.2, -0.64 + drop, -0.01)
		h_form([[t0, 0.05 * r, 0.05 * r, BONE.darkened(0.1)], [t0 + V(x * 0.035, 0.1, 0.075) * r, 0.046 * r, 0.046 * r, BONE], [t0 + V(x * 0.055, 0.25, 0.07) * r, 0.0, 0.0, WHITE]], 6, {"crease": 0.0})
		h_ear(h + V(x * 0.85, 0.05, -0.05) * r, h + V(x * 1.72, 0.38, -0.45) * r, 0.045, skin, deep.lerp(skin, 0.3))
	# Schaedel mit rasierten Seiten, zum Scheitel hin Stoppeln
	var stub := skin.lerp(hair, 0.55)
	h_up([[h.y - 0.75 * r, 0.8 * r, 0.62 * r, skin.darkened(0.1), h.z - 0.35 * r], [h.y - 0.2 * r, 0.95 * r, 0.85 * r, skin, h.z - 0.16 * r], [h.y + 0.25 * r, 0.985 * r, 0.96 * r, [skin, stub], h.z - 0.08 * r], [h.y + 0.55 * r, 0.96 * r, 0.96 * r, stub, h.z - 0.05 * r], [h.y + 0.78 * r, 0.875 * r, 0.89 * r, stub, h.z]], 12, {"a0": 1.32, "a1": TAU - 1.32, "crease": -0.2, "side": 0.3, "lining": deep.darkened(0.4)})
	mark()
	for x: float in [-1.0, 1.0]: # Ohrringe
		for i in 2:
			var e := h + V(x * (1.2 + 0.2 * i), -0.1 + 0.1 * i, -0.2 - 0.08 * i) * r
			var big := 1.0 - 0.35 * i
			m.tube(range(7).map(func(j: int) -> Vector3: return e + V(x * sin(j * TAU / 6) * 0.012, cos(j * TAU / 6) * 0.036, sin(j * TAU / 6) * 0.034) * big), range(7).map(func(_j: int) -> float: return 0.0075), GOLD, 3, false)
	if glaive:
		_urshka_haar(h, r, hair)
		_urshka_finery()
	else:
		hood(h, r * 1.13, hair, [[h + V(0, -0.4, -0.4) * r, 1.1 * r, 1.0 * r, hair], [h + V(0, -2.0, -0.8) * r, 1.3 * r, 0.8 * r, Color("3c2c4c")]], 1.0)


## Punkt vorn auf dem Frack: x und y in Metern, lift nach vorn
func _qarrith_brust(x: float, y: float, lift: float) -> Vector3:
	var list := [[0.84, 0.19, 0.155], [0.97, 0.165, 0.14], [1.12, 0.178, 0.15], [1.36, 0.26, 0.18], [1.47, 0.2, 0.14], [1.53, 0.12, 0.11]]
	var i := 0
	while i < 4 and y > list[i + 1][0]:
		i += 1
	var t := inverse_lerp(list[i][0], list[i + 1][0], y)
	var w := lerpf(list[i][1], list[i + 1][1], t)
	return V(x, y, lerpf(list[i][2], list[i + 1][2], t) * sqrt(maxf(1.0 - x * x / (w * w), 0.02)) + lift)


## Flaeche im Gesicht zwischen zwei Linien, spaltenweise auf die Haut gelegt
func _qarrith_feld(face: Dictionary, x0: float, x1: float, many: int, top: Callable, low: Callable, lift: float, col: Color) -> void:
	for i in many:
		var a := lerpf(x0, x1, float(i) / many)
		var b := lerpf(x0, x1, float(i + 1) / many)
		var p := [Vector2(a, top.call(a)), Vector2(b, top.call(b)), Vector2(b, low.call(b)), Vector2(a, low.call(a))].map(func(q: Vector2) -> Vector3: return h_on(face, q.x, q.y, lift))
		m._flat(p, V(clampf((a + b) * 0.2, -0.4, 0.4), 0.1, 1).normalized(), col)


## Das breite Laecheln: obere und untere Zahnreihe, spitze Eckzaehne, einer davon aus Gold
func _qarrith_mund(face: Dictionary, lip: Color) -> void:
	# Mitte oben, Mundwinkel, Mitte unten, halbe Breite, Spalt zwischen den Reihen
	var way: Array = {"": [-0.5, -0.33, -0.7, 0.53, 0.012], "froh": [-0.48, -0.28, -0.8, 0.56, 0.1], "zorn": [-0.47, -0.62, -0.68, 0.38, 0.014]}.get(mien, [])
	if mien == "trauer":
		h_line(face, [Vector2(-0.13, -0.655), Vector2(0, -0.66), Vector2(0.13, -0.655)], [0.01, 0.06, 0.01], 0.035, lip.lightened(0.15))
		h_line(face, [Vector2(-0.29, -0.66), Vector2(-0.15, -0.59), Vector2(0, -0.585), Vector2(0.15, -0.59), Vector2(0.29, -0.66)], [0.01, 0.055, 0.05, 0.055, 0.01], 0.042, lip)
		h_line(face, [Vector2(-0.3, -0.68), Vector2(-0.15, -0.615), Vector2(0, -0.605), Vector2(0.15, -0.615), Vector2(0.3, -0.68)], [0.012, 0.02, 0.022, 0.02, 0.012], 0.055, lip.darkened(0.5))
		return
	if way.is_empty():
		h_fair_mouth(face, -0.57, 0.27, lip)
		return
	var w: float = way[3]
	var top := func(x: float) -> float: return lerpf(way[0], way[1], pow(absf(x / w), 2.0))
	var low := func(x: float) -> float: return lerpf(way[2], way[1], pow(absf(x / w), 2.6 if way[1] > way[0] else 4.0))
	var bite := func(x: float) -> float: return lerpf(top.call(x), low.call(x), 0.58 if way[4] < 0.05 else 0.48)
	# Alle Schichten liegen auf einer glatten Woelbung ueber der Haut, sonst taucht mal ein Zahn unter
	var bend := range(15).map(func(i: int) -> float:
		var x := lerpf(-w - 0.01, w + 0.01, i / 14.0)
		var best := -9.0
		for e in 6:
			best = maxf(best, h_on(face, x, lerpf(top.call(x), low.call(x), e / 5.0), 0.0).z)
		return best)
	face["eye"] = func(x: float, _y: float) -> float:
		var t := clampf((x + w + 0.01) / (2.0 * w + 0.02), 0.0, 0.9999) * 14.0
		return lerpf(bend[int(t)], bend[int(t) + 1], t - int(t))
	_qarrith_feld(face, -w, w, 14, func(x: float) -> float: return top.call(x) + 0.022, func(x: float) -> float: return low.call(x) - 0.024, 0.012, lip)
	_qarrith_feld(face, -w * 0.97, w * 0.97, 14, top, low, 0.022, Color("3c0a22"))
	if way[4] > 0.05: # Zunge
		_qarrith_feld(face, -0.2, 0.2, 4, func(x: float) -> float: return low.call(x) + 0.09 - x * x, func(x: float) -> float: return low.call(x) + 0.012, 0.034, Color("c23a5a"))
	var n := 10
	for i in n: # obere Reihe, zu den Winkeln hin schmaler
		var ed := func(j: float) -> float: return w * 0.94 * sin((j / n * 2.0 - 1.0) * 1.35) / sin(1.35)
		var a: float = ed.call(i + 0.05)
		var b: float = ed.call(i + 0.95)
		var fang := i in [2, 7]
		var gold := i == 7
		var end := func(x: float) -> float: return bite.call(x) + 0.006 - (0.09 * (1.0 - absf(x - (a + b) * 0.5) / absf(b - a) * 1.9) if fang else 0.0)
		_qarrith_feld(face, a, b, 2, func(x: float) -> float: return top.call(x) - 0.008, end, 0.06 if fang else 0.05, GOLD if gold else Color("fffaf0"))
		if way[4] < 0.05 and i > 0 and i < 9: # untere Reihe, etwas dunkler
			_qarrith_feld(face, a, b, 1, func(x: float) -> float: return bite.call(x) - way[4], func(x: float) -> float: return low.call(x) + 0.008, 0.04, Color("e6dcd8"))
	face.erase("eye")
	for x: float in [-1.0, 1.0]: # Gruebchen
		h_line(face, [Vector2(x * (w + 0.03), way[1] + 0.02), Vector2(x * (w + 0.04), way[1] - 0.03), Vector2(x * (w + 0.015), way[1] - 0.1)], [0.012, 0.026, 0.0], 0.03, lip)


## Schmale Katzenaugen mit dunklem Lidstrich, geschwungene Brauen
func _qarrith_augen(face: Dictionary, skin: Color, dark: Color) -> void:
	var way: Array = MIENS[mien]
	var ember := glow(Color("ffd23c"))
	for s: float in [-1.0, 1.0]:
		var c := Vector2(s * 0.37, 0.07)
		var t: float = 0.165 * lerpf(1.0, way[0], 0.85)
		var cant: float = 0.24 + 0.16 * way[1]
		var pt := func(x: float, y: float) -> Vector2: return Vector2(c.x + s * x * 0.25, c.y + y * t + x * 0.25 * cant)
		h_line(face, [pt.call(-0.9, 0.35), pt.call(-0.3, 1.25), pt.call(0.5, 1.45), pt.call(1.45, 1.2)], [0.02, 0.1, 0.12, 0.0], 0.034, skin.lerp(dark, 0.42))
		h_plane(face, c, Vector2(0.25, t))
		h_patch(face, [pt.call(-1.02, -0.35), pt.call(-0.62, 0.42), pt.call(-0.1, 0.86), pt.call(0.45, 0.85), pt.call(1.02, 0.3), pt.call(0.6, -0.5), pt.call(0.05, -0.85), pt.call(-0.55, -0.75)], 0.02, glow(Color("e87a1a")))
		h_patch(face, [pt.call(-0.82, -0.3), pt.call(-0.5, 0.4), pt.call(-0.08, 0.76), pt.call(0.4, 0.74), pt.call(0.82, 0.25), pt.call(0.48, -0.42), pt.call(0.04, -0.68), pt.call(-0.45, -0.6)], 0.03, ember)
		h_patch(face, [pt.call(-0.45, -0.25), pt.call(0.0, -0.05), pt.call(0.45, -0.2), pt.call(0.05, -0.62)], 0.036, glow(Color("fff0a0")))
		var ix: float = s * 0.3 if mien == "denkt" else -0.02
		var fat := 0.17 if mien == "staunt" else 0.125
		h_patch(face, [pt.call(ix, 0.86), pt.call(ix + fat, 0.3), pt.call(ix + fat, -0.25), pt.call(ix, -0.78), pt.call(ix - fat, -0.25), pt.call(ix - fat, 0.3)], 0.043, NIGHT)
		h_patch(face, [pt.call(ix + 0.12, 0.58), pt.call(ix + 0.3, 0.52), pt.call(ix + 0.32, 0.2), pt.call(ix + 0.14, 0.22)], 0.05, WHITE)
		h_line(face, [pt.call(-1.18, -0.55), pt.call(-0.68, 0.42), pt.call(-0.1, 0.9), pt.call(0.5, 0.9), pt.call(1.08, 0.42), pt.call(1.6, 0.75)], [0.0, 0.045, 0.062, 0.07, 0.065, 0.0], 0.055, dark)
		h_line(face, [pt.call(-0.5, -0.82), pt.call(0.1, -0.95), pt.call(0.68, -0.56), pt.call(1.05, 0.2)], [0.0, 0.022, 0.03, 0.03], 0.05, dark)
		face.erase("eye")
		var up_: float = (way[2] if mien != "denkt" or s > 0.0 else -0.3) * 0.13
		var bend: float = way[1]
		h_line(face, [Vector2(s * 0.13, 0.3 + up_ - bend * 0.09), Vector2(s * 0.3, 0.4 + up_ - bend * 0.03), Vector2(s * 0.5, 0.53 + up_ + bend * 0.02), Vector2(s * 0.66, 0.52 + up_ + bend * 0.05), Vector2(s * 0.84, 0.4 + up_ + bend * 0.08)], [0.055, 0.085, 0.075, 0.05, 0.0], 0.04, dark)


## Gelegtes Haar: Spitze in der Stirn, Tolle nach hinten, im Nacken nach aussen gedreht
func _qarrith_haar(h: Vector3, r: float, hair: Color) -> void:
	var lit := hair.lerp(Color("8a4a9a"), 0.32)
	var at := func(x: float, y: float, z: float) -> Vector3: return h + V(x, y, z) * r
	var rim := func(a: float) -> float:
		var e := absf(wrapf(a, -PI, PI))
		return 0.74 - 0.2 * exp(-pow(e / 0.18, 2.0)) - 0.86 * smoothstep(0.85, 1.2, e) - 0.55 * smoothstep(1.35, 1.9, e)
	var on := func(a: float, y: float, lift: float) -> Vector3:
		var q := sqrt(maxf(1.0 - pow(maxf(y - 0.76, 0.0) / 0.38, 2.0), 0.0))
		var w := (lerpf(0.95, 0.86, smoothstep(0.35, 0.76, y)) * lerpf(1.0, 0.82, smoothstep(-0.1, -0.8, y)) + lift) * q
		return at.call(sin(a) * w, y, cos(a) * (w + 0.02 * q + 0.05 * maxf(-cos(a), 0.0)))
	var grid := []
	for e: Array in [[0.0, 0.04], [0.2, 0.075], [0.5, 0.08], [0.8, 0.05], [1.0, 0.0]]:
		grid.append(range(26).map(func(j: int) -> Vector3: return on.call(j * TAU / 26, lerpf(rim.call(j * TAU / 26), 1.14, e[0]), e[1])))
	h_mesh(grid, [hair, hair, hair, hair, hair], true, -0.2, 0.0)
	for i in 9:
		var x := (i - 4) * 0.19
		var e := absf(x)
		var high := 1.2 - 0.42 * e * e
		var a := asin(clampf(x / 0.95, -0.95, 0.95))
		var foot: Vector3 = on.call(a, float(rim.call(a)) + 0.06, 0.02)
		var tall := 0.13 * exp(-pow((x - 0.1) / 0.35, 2.0))
		h_wave([foot, at.call(x * 1.04 + 0.03, high - 0.14 + tall, 0.82 - 0.25 * e), at.call(x * 1.05, high + 0.02 + tall * 0.6, 0.2), at.call(x * 0.98, high - 0.1, -0.5), at.call(x * 0.85, 0.35, -1.04), at.call(x * 0.75, -0.35, -1.02), at.call(x * 0.85, -0.78, -1.2 + 0.1 * (i % 2))], 0.135 * r, lit if i % 2 else hair.lerp(lit, 0.4), hair, V(x * 0.7, 0.8, 0.1 if e < 0.9 else 0.0), 0.5, 1)
	for s: float in [-1.0, 1.0]:
		h_wave([at.call(s * 0.84, 0.66, 0.48), at.call(s * 0.98, 0.66, 0.12), at.call(s * 1.02, 0.42, -0.35), at.call(s * 0.82, 0.0, -0.75), at.call(s * 0.75, -0.5, -0.92), at.call(s * 0.95, -0.7, -1.08)], 0.23 * r, lit, hair, V(s, 0.3, 0), 0.4, 1)
		h_wave([at.call(s * 0.93, 0.3, 0.3), at.call(s * 0.97, -0.1, 0.27), at.call(s * 0.9, -0.42, 0.36)], 0.085 * r, hair, hair, V(s, 0.0, 0.6), 0.5, 1)
	h_wave([at.call(0.06, 0.82, 0.84), at.call(0.17, 0.8, 1.02), at.call(0.18, 0.63, 1.08), at.call(0.09, 0.56, 1.05)], 0.05 * r, lit, hair, V(0.2, 0.2, 1), 0.7)


## Gewundene Hoerner mit Rillen, Goldringen und Kettchen
func _qarrith_hoerner(h: Vector3, r: float, horn: Color) -> void:
	var way := [V(0.4, 0.66, 0.2), V(0.62, 1.1, 0.05), V(0.88, 1.52, -0.22), V(1.14, 1.76, -0.58), V(1.38, 1.98, -0.88), V(1.58, 2.36, -0.76), V(1.56, 2.72, -0.38), V(1.35, 3.02, 0.02)]
	var fat := [0.37, 0.335, 0.3, 0.265, 0.225, 0.17, 0.1, 0.0]
	for s: float in [-1.0, 1.0]:
		var on := func(t: float) -> Vector3:
			var i := mini(int(t * 7.0), 6)
			var p: Vector3 = (way[i] as Vector3).cubic_interpolate(way[i + 1], way[maxi(i - 1, 0)], way[mini(i + 2, 7)], t * 7.0 - i)
			return h + V(s * p.x, p.y, p.z) * r
		var thick := func(t: float) -> float:
			var i := mini(int(t * 7.0), 6)
			return lerpf(fat[i], fat[i + 1], t * 7.0 - i) * r
		var rings := []
		for i in 27:
			var t := i / 26.0
			var groove := 1.0 if i % 2 else lerpf(0.84, 1.0, smoothstep(0.55, 0.85, t))
			var c := horn.lightened(0.08).lerp(BONE, smoothstep(0.5, 0.78, t))
			rings.append([on.call(t), thick.call(t) * groove, thick.call(t) * groove, c if i % 2 else c.darkened(0.12)])
		h_form(rings, 7, {"crease": 0.55})
		for t: float in [0.2, 0.47]:
			var c: Vector3 = on.call(t)
			var d: Vector3 = ((on.call(t + 0.02) as Vector3) - c).normalized()
			var b: float = thick.call(t) * 1.08
			h_form([[c - d * 0.017, b * 0.98, b * 0.98, GOLD.darkened(0.2)], [c - d * 0.009, b * 1.08, b * 1.08, GOLD], [c + d * 0.009, b * 1.06, b * 1.06, GOLD.darkened(0.2)], [c + d * 0.017, b * 0.94, b * 0.94, GOLD]], 9)
		var a: Vector3 = on.call(0.2)
		z_gem(a + V(s * 0.012, 0.03, 0.068), V(s * 0.2, 0.4, 1).normalized(), 0.017, glow(Color("ffd23c")), 1.4)


## Aermelaufschlag mit Goldborte und Manschettenknopf
func _qarrith_aufschlag(el: Vector3, hand: Vector3) -> void:
	var d := (hand - el).normalized()
	for e: Array in [[0.012, 0.084], [0.05, 0.081]]:
		var c: Vector3 = el + d * e[0]
		h_form([[c - d * 0.006, e[1], e[1], GOLD], [c + d * 0.006, e[1], e[1], GOLD]], 8, {"fwd": Vector3.UP})


## Qarrith: schlanker, eleganter Daemon mit breitem Laecheln, Frack, gewundenen Hoernern und Gehstock
func _qarrith(suit := Color("6a1a5c"), skin := Color("f25583"), vest := Color("f0b434")) -> void:
	var deep := suit.darkened(0.35)
	var satin := suit.lightened(0.13)
	var horn := Color("33203c")
	var ember := glow(Color("ffd23c"))
	hip = 0.9
	sho = 1.46
	for s: float in [-1.0, 1.0]:
		h_leg(s, 0.11, 0.088, deep, NIGHT, GOLD.darkened(0.1), 0.07 if s < 0 else -0.05, 0.26, 0.75, NIGHT, 6)
	# Taillierter Frack
	h_up([[0.84, 0.19, 0.155, deep], [0.97, 0.165, 0.14, suit], [1.12, 0.178, 0.15, suit], [1.36, 0.26, 0.18, suit], [1.47, 0.2, 0.14, suit], [1.53, 0.088, 0.09, WHITE], [1.585, 0.083, 0.087, WHITE], [1.59, 0.072, 0.076, skin], [1.7, 0.068, 0.072, skin]], 14, {"crease": 0.55})
	# Weste mit Spitzen, Hemdbrust in Falten
	h_form([[V(0, 0.9, 0.012), 0.17, 0.168, vest.darkened(0.12)], [V(0, 1.12, 0.012), 0.17, 0.175, vest], [V(0, 1.3, 0.012), 0.175, 0.2, vest]], 8, {"up": true, "a0": -0.62, "a1": 0.62})
	h_form([[V(0, 1.18, 0.022), 0.012, 0.19, WHITE, 0.0], [V(0, 1.38, 0.014), 0.13, 0.192, WHITE, 0.012], [V(0, 1.47, 0.0), 0.11, 0.165, WHITE]], 8, {"up": true, "a0": -0.6, "a1": 0.6, "side": 0.99})
	for x: float in [-1.0, 1.0]:
		var n := V(x * 0.45, 0.1, 1).normalized()
		m._flat([V(x * 0.004, 0.94, 0.186), V(x * 0.12, 0.92, 0.16), V(x * 0.05, 0.82, 0.185)], V(x * 0.2, 0, 1), vest.darkened(0.15))
		# Westenkragen
		m._flat([V(x * 0.125, 1.33, 0.182), V(x * 0.088, 1.33, 0.198), V(x * 0.01, 1.185, 0.2), V(x * 0.055, 1.17, 0.196)], V(x * 0.2, 0.1, 1).normalized(), vest.lightened(0.2))
		# Spitzes Revers mit Kerbe und Goldpaspel
		var low := [_qarrith_brust(x * 0.092, 1.11, 0.062), _qarrith_brust(x * 0.108, 1.3, 0.035), _qarrith_brust(x * 0.118, 1.425, 0.03), _qarrith_brust(x * 0.236, 1.405, 0.04), _qarrith_brust(x * 0.2, 1.3, 0.02), _qarrith_brust(x * 0.15, 1.2, 0.02)]
		m._flat(low, n, satin)
		var high := [_qarrith_brust(x * 0.118, 1.42, 0.034), _qarrith_brust(x * 0.092, 1.5, 0.05), _qarrith_brust(x * 0.15, 1.5, 0.05), _qarrith_brust(x * 0.19, 1.43, 0.034)]
		m._flat(high, n, satin.lightened(0.07))
		var hem := [low[0], low[5], low[4], low[3], low[2]].map(func(p: Vector3) -> Vector3: return p + V(x * 0.002, 0, 0.004))
		m.strip(hem, hem.map(func(_p: Vector3) -> Vector3: return n), 0.011, GOLD)
		m.strip([high[3] + n * 0.003, high[2] + n * 0.003], [n, n], 0.011, GOLD)
		# Schleife: gefaltete Fluegel, haengende Enden
		var o := V(x * 0.2, 0.15, 1)
		h_leaf(V(0, 1.49, 0.196), V(x * 0.125, 1.478, 0.188), 0.05, o, Color("a81430"), Color("6a0c1e"), 0.8, 0.35)
		h_leaf(V(0, 1.488, 0.202), V(x * 0.142, 1.525, 0.19), 0.044, o, Color("e2263c"), Color("8a1626"), 0.8, 0.45)
		h_leaf(V(0, 1.485, 0.205), V(x * 0.062, 1.392, 0.212), 0.022, o, Color("c41c34"), Color("6a0c1e"), 0.8, 0.2)
		# Hemdkragen mit umgelegten Ecken
		m._flat([V(x * 0.012, 1.588, 0.092), V(x * 0.078, 1.594, 0.056), V(x * 0.082, 1.55, 0.066), V(x * 0.05, 1.525, 0.11)], V(x * 0.4, 0.2, 1).normalized(), WHITE)
		# Frackschoesse mit goldenem Futter und Falte
		var a := V(x * 0.17, 1.0, -0.06)
		var tip := V(x * 0.27, 0.26, -0.33)
		both([a, V(0.02 * x, 1.0, -0.17), V(x * 0.06, 0.42, -0.36), tip], V(x * 0.25, 0.1, -1).normalized(), suit, vest.darkened(0.2))
		both([a, tip, V(x * 0.35, 0.48, -0.17)], V(x * 0.8, 0.1, -0.7).normalized(), suit.darkened(0.08), vest.darkened(0.25))
		both([a + V(0, 0, 0.06), a, V(x * 0.35, 0.48, -0.17), V(x * 0.33, 0.66, 0.02)], V(x, 0.1, 0.1).normalized(), suit, vest.darkened(0.2))
		m.disc(V(x * 0.05, 0.985, -0.17), V(0, 0, -1), 0.018, 0.018, GOLD, 7)
	h_form([[V(0, 1.49, 0.185), 0.03, 0.034, Color("b01a30")], [V(0, 1.49, 0.222), 0.024, 0.028, Color("d8223a")]], 6, {"fwd": Vector3.UP, "caps": true})
	z_gem(V(0, 1.49, 0.224), Vector3.BACK, 0.014, ember, 1.3)
	# Hoher Kragen mit Goldkante
	h_form([[V(0, 1.47, -0.02), 0.145, 0.13, suit], [V(0, 1.62, -0.06), 0.196, 0.166, suit], [V(0, 1.76, -0.093), 0.262, 0.212, GOLD], [V(0, 1.778, -0.096), 0.27, 0.218, GOLD]], 12, {"up": true, "a0": PI * 0.4, "a1": TAU - PI * 0.4, "lining": deep})
	# Gehstock mit Glut am Knauf, in der Rechten
	var g := V(-0.44, 1.1, 0.34)
	arm_on()
	h_arm(-1, V(-0.26, 1.42, 0), V(-0.46, 1.2, -0.02), g, 0.078, suit, WHITE, satin, skin, Vector3.UP, 8, 0.9)
	_qarrith_aufschlag(V(-0.46, 1.2, -0.02), g)
	m.tube([g + V(-0.02, -1.06, 0.06), g + V(0, 0.18, 0)], [0.02, 0.026], horn, 7, false)
	for y: float in [-1.02, -0.2]:
		var c := g + V(0.02 * y / 1.06, y, -0.06 * y / 1.06)
		h_form([[c - V(0, 0.03, 0), 0.029, 0.029, GOLD], [c + V(0, 0.03, 0), 0.031, 0.031, GOLD]], 7, {"caps": true})
	h_form([[g + V(0, 0.13, 0), 0.03, 0.03, GOLD.darkened(0.15)], [g + V(0, 0.15, 0), 0.055, 0.055, GOLD], [g + V(0, 0.175, 0), 0.042, 0.042, GOLD.darkened(0.15)], [g + V(0, 0.2, 0), 0.066, 0.066, GOLD], [g + V(0, 0.225, 0), 0.06, 0.06, GOLD.darkened(0.2)], [g + V(0, 0.23, 0), 0.03, 0.03, GOLD]], 8)
	var blaze := glow(Color("ff7a1e"))
	h_form([[g + V(0, 0.22, 0), 0.045, 0.045, ember], [g + V(0, 0.27, 0), 0.082, 0.082, ember], [g + V(-0.004, 0.33, 0), 0.084, 0.084, [ember, glow(Color("ff9a28"))]], [g + V(0.016, 0.4, 0.006), 0.056, 0.056, [glow(Color("ff9a28")), blaze]], [g + V(0.004, 0.47, 0.004), 0.028, 0.028, blaze], [g + V(-0.022, 0.55, 0), 0, 0, blaze]], 7, {"side": 0.4, "crease": 0.3})
	for i in 4: # Krallen der Fassung und kleine Flammenzungen
		var a := i * TAU / 4 + 0.6
		var o := V(sin(a), 0, cos(a))
		h_lock(g + V(0, 0.2, 0) + o * 0.058, g + V(0, 0.27, 0) + o * 0.098, g + V(0, 0.345, 0) + o * 0.08, 0.017, GOLD, GOLD.lightened(0.2), o, 0.7)
		h_lock(g + V(0, 0.31, 0) + o * 0.055, g + V(0, 0.38, 0) + o * 0.076, g + V(0.0, 0.45 + 0.025 * (i % 2), 0) + o * 0.055, 0.03, glow(Color("ffa82c")), blaze, o, 0.5)
	off()
	part(LEFT)
	# Linke: einladend geoeffnete Hand
	var w := V(0.56, 1.22, 0.32)
	h_form([[V(0.235, 1.485, 0), 0.045, 0.045, suit], [V(0.26, 1.42, 0), 0.088, 0.086, suit], [V(0.38, 1.29, 0.01), 0.076, 0.08, suit], [V(0.5, 1.16, 0.02), 0.058, 0.06, suit]], 8)
	h_form([[V(0.49, 1.155, 0.0), 0.075, 0.078, satin], [V(0.505, 1.166, 0.05), 0.074, 0.076, WHITE], [V(0.545, 1.2, 0.24), 0.05, 0.052, WHITE], [V(0.55, 1.21, 0.27), 0.058, 0.058, WHITE]], 8, {"fwd": Vector3.UP, "caps": true})
	_qarrith_aufschlag(V(0.49, 1.155, 0.0), V(0.55, 1.21, 0.3))
	h_form([[w + V(-0.005, -0.01, -0.05), 0.035, 0.025, skin], [w + V(0.01, 0.01, 0.03), 0.06, 0.026, skin], [w + V(0.025, 0.035, 0.075), 0.05, 0.02, skin]], 6, {"fwd": Vector3.UP, "caps": true})
	for i in 4:
		var a := w + V(0.022 + 0.03 * (i - 1.5), 0.03, 0.065)
		h_form([[a, 0.018, 0.018, skin], [a + V(0.02 * (i - 1.0), 0.05, 0.055), 0.015, 0.015, [skin, horn]], [a + V(0.045 * (i - 0.8), 0.13, 0.085), 0, 0, horn]], 5)
	h_lock(w + V(-0.04, 0.0, -0.01), w + V(-0.085, 0.04, 0.02), w + V(-0.1, 0.1, 0.03), 0.02, skin, horn, Vector3.BACK, 0.9)
	part(HEAD)
	var h := V(0, 1.81, 0.04)
	var r := 0.182
	mark(SMOOTH)
	var plum := Color("4a1040")
	var face := h_fair(h, r, skin, skin.lerp(Color("b01a5a"), 0.55), {"jaw": 0.8, "nose": 1.2, "wide": 0.72, "chin": 0.09, "cheek": 0.07, "brow": 0.035, "long": 1.06, "red": 0.8})
	_qarrith_augen(face, skin, Color("2a1430"))
	_qarrith_mund(face, skin.lerp(plum, 0.6))
	for x: float in [-1.0, 1.0]:
		# Schatten unter den Wangenknochen
		h_line(face, [Vector2(x * 0.7, -0.38), Vector2(x * 0.62, -0.5), Vector2(x * 0.55, -0.66)], [0.0, 0.045, 0.0], 0.025, skin.darkened(0.2))
		h_ear(h + V(x * 0.82, 0.05, 0) * r, h + V(x * 1.78, 0.52, -0.45) * r, 0.045, skin, skin.lerp(plum, 0.5))
	_qarrith_haar(h, r, horn)
	mark()
	_qarrith_hoerner(h, r, horn)
	part(REST)
	# Schwanz mit Spatenspitze
	mark(SMOOTH)
	h_wave([V(0, 0.94, -0.12), V(-0.06, 0.74, -0.33), V(-0.18, 0.56, -0.5), V(-0.34, 0.5, -0.56), V(-0.47, 0.58, -0.54), V(-0.53, 0.76, -0.49), V(-0.54, 0.86, -0.47)], 0.042, skin, skin.darkened(0.2), Vector3.UP, 1.0)
	mark()
	for x: float in [-1.0, 1.0]:
		h_leaf(V(-0.52, 0.72, -0.5), V(-0.64, 0.98, -0.46), 0.085, V(0.2, 0, x), horn.lightened(0.08), Color(0, 0, 0, 0), 0.25, 0.3)
	_qarrith_finery(suit, vest)


## Der vergessene Waechter: Hoernerhelm und schwarzer Panzer, darunter noch der Mantel des Bundes.
## Am Guertel haengt die Wachlaterne, die niemand mehr angezuendet hat. Ohne Helm und Waffe steht ein alter Mann da.
func _vharoth(armed := true) -> void:
	var plate := Color("2f2a48") if armed else Color("55608a")
	var rim := Color("8d7fc0") if armed else Color("c4cce4")
	var cloak := Color("33467e") if armed else Color("4f72c4")
	var worn := Color("7f8bb0")
	var soul := glow(Color("c9a8ff"))
	var hot := glow(Color("f4ecff"))
	var lit := plate.lightened(0.07)
	hip = 0.92
	sho = 1.52
	for s: float in [-1.0, 1.0]:
		var z := 0.08 if s < 0 else -0.06
		h_leg(s, 0.16, 0.13, NIGHT, plate, rim, z, 0.3, 0.75, plate.darkened(0.1))
		k.limb = Vector2(s * 0.75, hip)
		m.dome(V(s * 0.165, 0.5, z + 0.12), V(0.085, 0.07 if armed else 0.045, 0.11), rim, 5, 1, Basis(Vector3.RIGHT, PI / 2))
		off()
	# Waffenrock mit Rissen, Lederguertel, Brustharnisch mit Grat
	h_up([[0.47, 0.375, 0.335, cloak.darkened(0.12), 0, 0.09], [0.76, 0.325, 0.285, cloak, 0, 0.04], [0.99, 0.24, 0.21, cloak]], 10, {"side": 0.85, "lining": NIGHT})
	m.bumps = [[V(0, 1.3, 0.25), 0.1, V(0, 0, 0.035)], [V(0.15, 1.38, 0.2), 0.12, V(0, 0, 0.025)], [V(-0.15, 1.38, 0.2), 0.12, V(0, 0, 0.025)]]
	h_up([[0.985, 0.258, 0.222, LEATHER.darkened(0.15)], [1.075, 0.255, 0.22, LEATHER], [1.08, 0.236, 0.206, plate], [1.118, 0.252, 0.216, rim.darkened(0.35)], [1.126, 0.245, 0.21, lit], [1.166, 0.264, 0.224, rim.darkened(0.35)], [1.174, 0.258, 0.218, plate], [1.21, 0.28, 0.232, rim.darkened(0.2)], [1.222, 0.276, 0.228, plate], [1.36, 0.33, 0.24, [plate, lit]], [1.49, 0.27, 0.2, rim.darkened(0.15)], [1.515, 0.255, 0.19, NIGHT], [1.64, 0.12, 0.12, NIGHT], [1.72, 0.1, 0.1, NIGHT]], 14, {"crease": 0.6})
	_vharoth_kragen(plate, lit, rim, armed)
	m.bumps = []
	h_form([[V(0, 1.03, 0.2), 0.075, 0.06, GOLD.darkened(0.25)], [V(0, 1.03, 0.24), 0.055, 0.042, GOLD.darkened(0.1)], [V(0, 1.03, 0.245), 0.0, 0.0, LEATHER.darkened(0.3)]], 4, {"fwd": Vector3.UP, "turn": PI / 4})
	# Wappenrock mit dem Eidfeuer, ausgeblichen und eingerissen
	h_form([[V(0, 0.52, 0.02), 0.31, 0.3, worn.darkened(0.12), 0.03], [V(0, 0.78, 0.02), 0.31, 0.3, worn, 0.03], [V(0, 1.06, 0.01), 0.25, 0.236, worn]], 4, {"up": true, "a0": -0.42, "a1": 0.42, "side": 0.9, "lining": worn.darkened(0.5)})
	for i in 3: # Fransen
		var x := (i - 1) * 0.08
		both([V(x - 0.042, 0.525, 0.325 - absf(x) * 0.25), V(x + 0.042, 0.525, 0.325 - absf(x) * 0.25), V(x + 0.012, [0.4, 0.33, 0.44][i], 0.345), V(x - 0.02, [0.43, 0.38, 0.42][i], 0.345)], V(x, 0.1, 1).normalized(), worn.darkened(0.12), worn.darkened(0.5))
	h_form([[V(0, 1.12, 0.01), 0.16, 0.24, rim.darkened(0.4)], [V(0, 1.32, 0.015), 0.23, 0.275, rim.darkened(0.18)], [V(0, 1.51, 0.0), 0.2, 0.225, rim]], 4, {"up": true, "a0": -0.56, "a1": 0.56, "side": 0.9})
	var gold := GOLD if not armed else GOLD.darkened(0.35)
	m._flat([V(0, 1.2, 0.283), V(0.075, 1.24, 0.292), V(0.062, 1.34, 0.296), V(0.0, 1.5, 0.262), V(-0.035, 1.42, 0.285), V(-0.07, 1.34, 0.296), V(-0.075, 1.24, 0.292)], V(0, 0.1, 1), gold)
	m._flat([V(0, 1.215, 0.3), V(0.035, 1.25, 0.306), V(0.0, 1.38, 0.306), V(-0.035, 1.25, 0.306)], V(0, 0.1, 1), gold.lightened(0.35) if not armed else gold.darkened(0.3))
	if armed: # der Riss durch das Wappen
		m._flat([V(-0.014, 1.18, 0.31), V(0.014, 1.18, 0.31), V(0.05, 1.33, 0.318), V(0.012, 1.36, 0.312), V(0.02, 1.52, 0.27), V(-0.016, 1.4, 0.3), V(0.01, 1.32, 0.316)], V(0, 0.1, 1), NIGHT)
	h_cape(1.6, 0.1, Vector2(0.22, 0.18), Vector2(0.73, 0.59), PI * 0.58, TAU - PI * 0.58, 14, cloak, worn, cloak.darkened(0.6), -0.03, 0.075, 0.11 if armed else 0.05)
	_vharoth_schultern(plate, lit, rim, armed)
	# Laterne am Guertel: kalt. Kette, Dach, vier Streben, Boden
	var l := V(0.3, 0.8, 0.2)
	var glass := Color("39405c") if armed else glow(Color("ffd060"))
	m.tube([V(0.24, 1.04, 0.2), l + V(-0.02, 0.17, 0.01), l + V(0, 0.12, 0)], [0.01, 0.01, 0.016], GOLD.darkened(0.2), 3, false)
	h_form([[l + V(0, -0.15, 0), 0.092, 0.092, GOLD], [l + V(0, -0.105, 0), 0.088, 0.088, GOLD.darkened(0.15)], [l + V(0, -0.1, 0), 0.066, 0.066, glass], [l + V(0, 0.05, 0), 0.066, 0.066, GOLD.darkened(0.2)], [l + V(0, 0.055, 0), 0.1, 0.1, GOLD], [l + V(0, 0.125, 0), 0.028, 0.028, GOLD]], 6, {"up": true, "caps": true})
	for i in 3:
		var a := i * TAU / 6 - TAU / 6
		m.strip([l + V(sin(a) * 0.076, -0.11, cos(a) * 0.076), l + V(sin(a) * 0.076, 0.06, cos(a) * 0.076)], [V(sin(a), 0, cos(a)), V(sin(a), 0, cos(a))], 0.02, GOLD.darkened(0.1))
	if armed:
		# Rechte: Wachglefe, laenger als er selbst
		var g := V(-0.78, 1.16, 0.3)
		var d := V(-0.2, 0.97, 0.06).normalized()
		arm_on()
		h_arm(-1, V(-0.36, 1.48, 0), V(-0.68, 1.22, -0.04), g, 0.115, plate, plate, rim, NIGHT, d)
		_glaive(g, d, plate, rim, soul, hot)
		off()
		part(LEFT)
		# Linke: Klauenhandschuh, aus dem kaltes Licht steigt
		var w := V(0.6, 1.2, 0.36)
		h_form([[V(0.32, 1.57, 0), 0.06, 0.06, plate], [V(0.36, 1.48, 0), 0.126, 0.124, plate], [V(0.5, 1.34, 0), 0.11, 0.114, plate], [V(0.64, 1.2, 0.0), 0.084, 0.086, plate]], 6)
		h_form([[V(0.642, 1.2, -0.02), 0.115, 0.115, rim], [V(0.638, 1.2, 0.05), 0.112, 0.112, plate], [V(0.61, 1.2, 0.29), 0.068, 0.07, plate]], 6, {"fwd": Vector3.UP})
		h_form([[w + V(0, -0.02, -0.06), 0.055, 0.045, NIGHT], [w + V(0, 0.0, 0.03), 0.09, 0.045, NIGHT], [w + V(0, 0.03, 0.08), 0.07, 0.03, NIGHT]], 6, {"fwd": Vector3.UP, "caps": true})
		for i in 4:
			var b := w + V(0.042 * (i - 1.5), 0.03, 0.06)
			h_lock(b, b + V(0.025 * (i - 1.5), 0.06, 0.07), b + V(0.045 * (i - 1.5), 0.18, 0.055), 0.026, plate, rim, V(0, 0.3, 1), 0.8, 1.0)
		h_lock(w + V(-0.07, 0.01, 0.0), w + V(-0.13, 0.07, 0.03), w + V(-0.12, 0.16, 0.05), 0.028, plate, rim, V(0, 0.3, 1), 0.8, 1.0)
		h_form([[w + V(0, 0.08, 0.06), 0.02, 0.02, [hot, soul]], [w + V(0, 0.21, 0.08), 0.09, 0.09, soul], [w + V(0.025, 0.32, 0.08), 0.052, 0.052, soul], [w + V(-0.01, 0.48, 0.07), 0, 0, soul]], 6, {"up": true, "side": 0.6})
	else:
		for x: float in [-1.0, 1.0]:
			if x < 0.0:
				arm_on()
			else:
				off()
				part(LEFT)
			h_arm(x, V(x * 0.34, 1.48, 0), V(x * 0.5, 1.16, 0.0), V(x * 0.36, 0.94, 0.28), 0.105, plate, rim, rim.darkened(0.2), SKIN.lightened(0.25), V(1, 0.15 * x, 0), 6, 0.85)
	part(HEAD)
	var h := V(0, 1.86, 0.06)
	var r := 0.215
	if armed:
		_vharoth_helm(h, r, plate, lit, rim, soul, hot)
	else:
		_vharoth_antlitz(h, r)
	_vharoth_finery(armed)


## Eingelegtes Zeichen aus eigenen Strichen (keine echten Runen). way = 0 Fackel, 1 Doppelwinkel, 2 offene Raute mit Kern
func _vharoth_zeichen(c: Vector3, n: Vector3, up_: Vector3, big: float, way: int, col: Color) -> void:
	up_ = (up_ - n * up_.dot(n)).normalized()
	var x := up_.cross(n)
	var lines: Array = [
		[[0.0, -0.95, 0.0, -0.4], [0.0, -0.4, 0.48, 0.1], [0.48, 0.1, 0.14, 0.9], [0.0, -0.4, -0.48, 0.1], [-0.48, 0.1, -0.14, 0.9], [0.0, 0.0, 0.0, 0.42]],
		[[-0.45, 0.2, 0.0, 0.75], [0.0, 0.75, 0.45, 0.2], [-0.45, -0.35, 0.0, 0.2], [0.0, 0.2, 0.45, -0.35], [0.0, -0.45, 0.0, -0.8]],
		[[-0.12, 0.85, -0.5, 0.0], [-0.5, 0.0, -0.12, -0.85], [0.12, 0.85, 0.5, 0.0], [0.5, 0.0, 0.12, -0.85], [0.0, 0.28, 0.0, -0.28]]][way]
	for q: Array in lines:
		m.strip([c + (x * float(q[0]) + up_ * float(q[1])) * big, c + (x * float(q[2]) + up_ * float(q[3])) * big], [n, n], big * 0.2, col)


## Halsberge aus zwei Lagen
func _vharoth_kragen(plate: Color, lit: Color, rim: Color, armed: bool) -> void:
	h_up([[1.5, 0.245, 0.215, rim.darkened(0.1), 0.005], [1.518, 0.24, 0.212, plate, 0.005], [1.57, 0.18, 0.172, rim, 0.01], [1.585, 0.175, 0.168, lit, 0.01], [1.63 if armed else 1.61, 0.152, 0.15, rim, 0.012], [1.645 if armed else 1.625, 0.148, 0.146, rim, 0.012], [1.64 if armed else 1.62, 0.12, 0.12, NIGHT, 0.012]], 14, {"crease": 0.6})


## Schultern: drei Lagen mit Rand und Grat. Bewaffnet mit geriffelten Dornen, erloest mit geflickten Rissen
func _vharoth_schultern(plate: Color, lit: Color, rim: Color, armed: bool) -> void:
	for s: float in [-1.0, 1.0]:
		var b := Basis(Vector3.BACK, -s * 0.55)
		var c := V(s * 0.41, 1.44, 0.0)
		for i in 3:
			var o := c + b * V(-s * 0.012 * i, 0.085 * i, 0)
			var w := [0.185, 0.215, 0.235][i] as float
			var grid := []
			for q: Array in [[-0.055, 1.0], [-0.02, 1.02], [-0.014, 0.965], [0.07, 0.86], [0.125, 0.6], [0.15, 0.0]]:
				grid.append(range(12).map(func(j: int) -> Vector3:
					var a := j * TAU / 12
					var beak: float = 0.03 * maxf(sin(a) * s, 0.0) * (1.0 if q[0] < 0.0 else 0.0) # aussen gezogene Kante
					return o + b * V(sin(a) * w * float(q[1]) * (1.0 + beak * 3.0), float(q[0]) - beak, cos(a) * w * 0.97 * float(q[1]))))
			var tone := [rim, rim.darkened(0.25), [lit.darkened(0.12), lit] if i else plate, lit, lit]
			if i == 2 and not armed and s < 0.0: # vorn weggebrochen, zackige Bruchkante
				var left := range(6).map(func(e: int) -> Array: return range(5, 12).map(func(j: int) -> Vector3: return grid[e][j]))
				for e in 6:
					left[e][6] = (left[e][6] as Vector3).lerp(left[e][5], 0.45 if e % 2 else -0.25)
					left[e][0] = (left[e][0] as Vector3).lerp(left[e][1], -0.2 if e % 2 else 0.5)
				h_mesh(left, tone, false, 0.6, 0.3, Callable(), plate.darkened(0.4))
				m.strip(left.map(func(q: Array) -> Vector3: return q[6] + b * V(0, 0.004, 0.006)), left.map(func(_q: Array) -> Vector3: return b * V(0, 0.55, 0.85)), 0.012, GOLD)
				continue
			h_mesh(grid, tone, true, 0.6, 0.3)
			for e: float in [-1.0, 0.0, 1.0]: # Nieten
				var a := s * PI / 2 + e * 0.8
				z_gem(o + b * V(sin(a) * w * 1.08, -0.045, cos(a) * w * 1.0), b * V(sin(a), 0, cos(a)), 0.016, rim.lightened(0.2))
		var top := c + b * V(-s * 0.024, 0.17 if armed or s > 0.0 else 0.085, 0)
		var wide := 0.235 if armed or s > 0.0 else 0.215
		var turn := s * 0.3
		_vharoth_zeichen(top + b * V(sin(turn) * wide * 0.74, 0.106, cos(turn) * wide * 0.75), b * V(sin(turn), 0.95, cos(turn)).normalized(), V(0, 1, -0.4), 0.05, 0 if s < 0.0 else 2, glow(Color("c9a8ff")) if armed else GOLD)
		if armed:
			for q: Array in [[0.05, 0.0, 1.0], [0.13, -0.1, 0.62], [0.13, 0.1, 0.62]]:
				var a := c + b * V(s * float(q[0]), 0.27 - float(q[0]) * 0.5, q[1])
				_vharoth_horn([a, a + V(s * 0.06, 0.1, -0.01) * float(q[2]), a + V(s * 0.12, 0.22, -0.02) * float(q[2]), a + V(s * 0.13, 0.35, 0.01) * float(q[2])], 0.052 * float(q[2]), 9, plate, rim, rim.lightened(0.35), 5)


## Geriffeltes Horn: Wuelste werden zur Spitze hin flacher
func _vharoth_horn(way: Array, w: float, many: int, dark: Color, col: Color, tip: Color, sides := 7) -> void:
	var n := way.size() - 1
	var rings := []
	for i in many + 1:
		var t := float(i) / many
		var a := mini(int(t * n), n - 1)
		var p: Vector3 = (way[a] as Vector3).cubic_interpolate(way[a + 1], way[maxi(a - 1, 0)], way[mini(a + 2, n)], t * n - a)
		var rib := (1.0 - t) * 0.16 * (1.0 if i % 2 else -0.6)
		var b := w * pow(1.0 - t, 0.62) * (1.0 + rib)
		var c := dark.lerp(col, smoothstep(0.35, 0.85, t)).lerp(tip, smoothstep(0.8, 1.0, t))
		rings.append([p, b, b, [c.darkened(0.35 * (1.0 - t)), c.lightened(0.08)] if i % 2 == 0 else [c.lightened(0.08), c.darkened(0.35 * (1.0 - t))]])
	h_form(rings, sides, {"crease": 0.5, "side": 0.4})


## Helm: Glocke mit Kamm, Stirnplatte, geschwungene Wangenplatten, Nackenschirm in Lagen; dahinter nur Glut
func _vharoth_helm(h: Vector3, r: float, plate: Color, lit: Color, rim: Color, soul: Color, hot: Color) -> void:
	var at := func(x: float, y: float, z: float) -> Vector3: return h + V(x, y, z) * r
	var way: Array = MIENS[mien]
	h_up([[h.y - 1.05 * r, 0.6 * r, 0.62 * r, NIGHT.darkened(0.4), h.z + 0.1 * r], [h.y - 0.5 * r, 0.8 * r, 0.86 * r, NIGHT.darkened(0.4), h.z + 0.08 * r], [h.y + 0.55 * r, 0.9 * r, 0.9 * r, NIGHT.darkened(0.4), h.z]], 10)
	_vharoth_glut(h, r, soul, hot)
	# Glocke mit Mittelkamm
	var dome := []
	for q: Array in [[0.36, 1.12, 1.14], [0.62, 1.13, 1.15], [0.95, 0.93, 0.98], [1.2, 0.62, 0.68], [1.36, 0.28, 0.34], [1.4, 0.0, 0.0]]:
		dome.append(range(16).map(func(j: int) -> Vector3:
			var a := j * TAU / 16
			var keel := 0.1 if j in [0, 8] else 0.0
			return at.call(sin(a) * float(q[1]), float(q[0]) + (keel if q[1] > 0.0 else 0.0), cos(a) * (float(q[2]) + keel))))
	h_mesh(dome, [plate, [plate, lit], lit, lit, lit], true, 0.4, 0.62)
	# Stirnreif, vorn zur Spitze gezogen, mit Zeichen
	var band := []
	for q: Array in [[0.0, 1.17], [0.05, 1.23], [0.23, 1.22], [0.28, 1.15]]:
		band.append(range(20).map(func(j: int) -> Vector3:
			var a := j * TAU / 20
			var peak := pow(maxf(cos(a), 0.0), 6.0)
			return at.call(sin(a) * float(q[1]), 0.42 + float(q[0]) * (1.0 + 0.5 * peak) - 0.13 * peak + 0.1 * (1.0 - cos(a)) * 0.5, cos(a) * (float(q[1]) + 0.02 + 0.07 * peak))))
	h_mesh(band, [rim, [rim.darkened(0.3), rim.darkened(0.15)], rim.lightened(0.1)], true, 0.5, 0.5)
	for i in 6:
		var a := [0.42, 0.78, 1.14, -0.42, -0.78, -1.14][i] as float
		var n := V(sin(a), 0.05, cos(a)).normalized()
		_vharoth_zeichen(at.call(sin(a) * 1.245, 0.565 + 0.05 * (1.0 - cos(a)), cos(a) * 1.265), n, Vector3.UP, 0.021, i % 3, soul)
	# Stirnstein in Fassung
	z_gem(at.call(0, 0.62, 1.34), V(0, 0.1, 1).normalized(), 0.036, rim.lightened(0.15), 1.5, 6)
	z_gem(at.call(0, 0.62, 1.37), V(0, 0.1, 1).normalized(), 0.024, soul, 1.5, 6)
	for x: float in [-1.0, 1.0]:
		# Brauenplatte: schwerer Schirm ueber dem Auge
		var sink := way[1] * 0.05 as float
		var brow := [[0.06, 0.16 - sink, 1.18], [0.42, 0.29 - sink * 0.3, 1.13], [0.78, 0.42 + sink * 0.4, 0.96], [1.08, 0.5, 0.62]]
		var top := [[0.05, 0.46, 1.29], [0.42, 0.52, 1.21], [0.78, 0.58, 1.0], [1.12, 0.62, 0.6]]
		var rows := [brow.map(func(q: Array) -> Vector3: return at.call(x * q[0], q[1] + 0.02, q[2] - 0.2)), brow.map(func(q: Array) -> Vector3: return at.call(x * q[0], q[1], q[2])), brow.map(func(q: Array) -> Vector3: return at.call(x * q[0], q[1] + 0.06, q[2] + 0.02)), top.map(func(q: Array) -> Vector3: return at.call(x * q[0], q[1], q[2]))]
		if x < 0.0:
			for row: Array in rows:
				row.reverse()
		h_mesh(rows, [NIGHT, rim, [plate, lit]], false, 0.4, 0.4)
		# Wangenplatte: vorn geschwungen, unten zum Fang gezogen
		var cheek := []
		for q: Array in [[-1.36, 0.1, 1.06, 0.2, 0.98, 0.34, 0.8], [-1.12, 0.17, 1.15, 0.5, 0.98, 0.72, 0.46], [-0.78, 0.23, 1.18, 0.7, 0.9, 0.98, 0.22], [-0.4, 0.31, 1.17, 0.84, 0.86, 1.1, 0.12], [-0.12, 0.52, 1.1, 0.92, 0.8, 1.13, 0.1], [0.14, 0.76, 0.98, 1.0, 0.68, 1.14, 0.1], [0.46, 0.86, 0.94, 1.05, 0.62, 1.14, 0.1]]:
			cheek.append([at.call(x * q[1] * 0.96, q[0], q[2] - 0.16), at.call(x * q[1], q[0], q[2]), at.call(x * (q[1] + 0.045), q[0] - 0.01, q[2] + 0.02), at.call(x * (q[1] + 0.09), q[0], q[2] - 0.015), at.call(x * q[3], q[0], q[4]), at.call(x * q[5], q[0], q[6])])
		var seam := func(_i: int, j: int, _p: Vector3, c: Color) -> Color:
			return rim if (j if x > 0.0 else 5 - j) in [1, 2] else (NIGHT if (j if x > 0.0 else 5 - j) == 0 else c)
		if x < 0.0:
			for row: Array in cheek:
				row.reverse()
		h_mesh(cheek, [plate.darkened(0.1), plate, [plate, lit], lit, lit, lit], false, 0.55, 0.62, seam, NIGHT)
		# zweite Lage ueber dem Kiefer mit Rand, Niete als Gelenk
		var jaw := []
		for q: Array in [[0.0, 0.0], [0.07, 0.0], [0.09, -0.02], [0.52, 0.02]]:
			var line := [[0.42, -1.12, 1.13], [0.74, -0.86, 0.96], [0.98, -0.66, 0.66], [1.16, -0.56, 0.28], [1.18, -0.6, -0.1]]
			jaw.append(line.map(func(e: Array) -> Vector3: return at.call(x * (e[0] + q[1] + 0.02 - 0.12 * q[0]), e[1] + q[0] * (0.6 + 0.5 * e[0]), e[2] + q[1] + 0.03 - 0.1 * q[0])))
		if x < 0.0:
			for row: Array in jaw:
				row.reverse()
		h_mesh(jaw, [rim.darkened(0.1), rim.darkened(0.3), [plate, lit]], false, 0.5, 0.5)
		z_gem(at.call(x * 1.15, 0.12, 0.36), V(x, 0, 0.45).normalized(), 0.03, rim.lightened(0.15), 1.0, 6)
		_vharoth_zeichen(at.call(x * 0.86, -0.12, 0.9), V(x * 0.7, 0.0, 0.75).normalized(), Vector3.UP, 0.034, 0 if x < 0.0 else 2, soul)
	# Nasenblatt mit Grat
	h_form([[at.call(0, 0.5, 1.28), 0.15 * r, 0.07 * r, rim], [at.call(0, 0.2, 1.17), 0.09 * r, 0.08 * r, rim], [at.call(0, -0.1, 1.13), 0.07 * r, 0.07 * r, [rim, rim.lightened(0.15)]], [at.call(0, -0.36, 1.15), 0.125 * r, 0.07 * r, rim.lightened(0.1)], [at.call(0, -0.62, 1.12), 0.0, 0.0, rim]], 4, {"crease": 0.6})
	# Nackenschirm in drei Lagen
	for i in 3:
		var y := 0.3 - 0.42 * i
		h_up([[h.y + (y - 0.52) * r, (1.24 + 0.07 * i) * r, (1.24 + 0.1 * i) * r, rim, h.z - 0.02 * r], [h.y + (y - 0.45) * r, (1.23 + 0.07 * i) * r, (1.23 + 0.1 * i) * r, [plate, lit], h.z - 0.02 * r], [h.y + (y + 0.1) * r, (1.1 + 0.03 * i) * r, (1.1 + 0.05 * i) * r, lit, h.z]], 9, {"a0": 1.5, "a1": TAU - 1.5, "lining": NIGHT, "crease": 0.5})
	# Weit ausladende Hoerner wie eine Krone
	for x: float in [-1.0, 1.0]:
		var line := [V(0.75, 0.72, 0.0), V(1.22, 0.92, -0.05), V(1.72, 1.2, -0.1), V(2.12, 1.66, -0.13), V(2.36, 2.3, -0.12), V(2.38, 3.0, -0.03), V(2.24, 3.7, 0.07), V(1.92, 4.35, 0.16)].map(func(c: Vector3) -> Vector3: return at.call(x * c.x, c.y, c.z))
		_vharoth_horn(line, 0.4 * r, 24, plate, rim, hot)
		var d: Vector3 = ((line[1] as Vector3) - line[0]).normalized()
		h_form([[line[0] + d * 0.25 * r, 0.47 * r, 0.47 * r, rim], [line[0] + d * 0.36 * r, 0.5 * r, 0.5 * r, rim.darkened(0.25)], [line[0] + d * 0.5 * r, 0.48 * r, 0.48 * r, rim], [line[0] + d * 0.54 * r, 0.36 * r, 0.36 * r, rim]], 8)
	for i in 5: # Kronenzacken
		var e := (i - 2) / 2.0
		var tall: float = [0.6, 0.95, 1.45, 0.95, 0.6][i]
		var c: Vector3 = at.call(e * 0.62, 1.06 - e * e * 0.18, 0.42 - e * e * 0.12)
		_vharoth_horn([c, c + V(e * 0.06, 0.4 * tall, -0.05) * r, c + V(e * 0.16, 0.8 * tall, -0.2) * r, c + V(e * 0.2, 1.15 * tall, -0.42) * r], (0.2 if i == 2 else 0.15) * r, 8, plate, rim, rim.lightened(0.4), 5)


## Augen aus Glut: Form, Neigung und Lohe folgen der Miene
func _vharoth_glut(h: Vector3, r: float, soul: Color, hot: Color) -> void:
	# innen hoch, aussen hoch, Oeffnung oben, unten, Lohe
	var way: Array = {"": [-0.1, 0.1, 0.13, 0.1, 0.32], "froh": [-0.03, 0.0, 0.17, -0.02, 0.16], "zorn": [-0.2, 0.17, 0.08, 0.12, 0.62], "trauer": [0.09, -0.15, 0.05, 0.13, 0.0], "staunt": [0.0, 0.03, 0.24, 0.2, 0.2], "denkt": [-0.06, 0.06, 0.07, 0.09, 0.2]}[mien]
	var tint := soul if mien != "zorn" else glow(Color("ff9ad8"))
	if mien == "trauer":
		tint = glow(Color("9ab0ff"))
	for x: float in [-1.0, 1.0]:
		var pt := func(e: float, f: float, z: float) -> Vector3: # e -1 innen, 1 aussen; f -1 unten, 1 oben
			var bow := maxf(1.0 - e * e, 0.0)
			return h + V(x * (0.4 + e * 0.27), 0.04 + lerpf(way[0], way[1], (e + 1.0) * 0.5) + (way[2] if f > 0.0 else way[3]) * f * bow, z - 0.12 * (e + 1.0) * 0.5) * r
		var ring := func(big: float, z: float) -> Array:
			var p := []
			for e: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				p.append(pt.call(e * big, big, z))
			for e: float in [0.5, 0.0, -0.5]:
				p.append(pt.call(e * big, -big, z))
			return p
		var n := V(-0.3, 0.35, 0.9).normalized() # beide Augen gleich hell
		m._flat(ring.call(1.35, 1.05), n, tint.darkened(0.55))
		m._flat(ring.call(1.0, 1.075), n, tint)
		m._flat(ring.call(0.68, 1.1), n, hot)
		if way[4] > 0.0: # Lohe zieht vom Augenwinkel nach oben aussen
			for q: Array in [[1.0, 0.0], [0.6, 0.12]]:
				var a: Vector3 = pt.call(0.75 - float(q[1]) * 2.0, 0.3, 1.0)
				var tall: float = way[4] * q[0]
				h_form([[a, 0.05 * r, 0.02 * r, tint], [a + V(x * 0.22, 0.3, 0.0) * r * tall, 0.075 * r, 0.02 * r, [tint, tint.darkened(0.2)]], [a + V(x * 0.3, 0.75, 0.02) * r * tall, 0.035 * r, 0.015 * r, tint.darkened(0.2)], [a + V(x * 0.5, 1.15, 0.0) * r * tall, 0.0, 0.0, tint.darkened(0.3)]], 4)


## Erloest: muedes, guetiges altes Gesicht, langes weisses Haar und voller Bart. Der Mund bleibt frei
func _vharoth_antlitz(h: Vector3, r: float) -> void:
	var at := func(x: float, y: float, z: float) -> Vector3: return h + V(x, y, z) * r
	var pale := SKIN.lightened(0.2)
	var hair := Color("cbccda")
	var grey := Color("9498b2")
	var way: Array = MIENS[mien]
	mark(SMOOTH)
	var face := h_fair(h, r, pale, Color("d88468"), {"jaw": 1.08, "nose": 1.45, "wide": 1.3, "chin": 0.04, "brow": 0.09, "cheek": 0.05, "long": 1.08, "red": 0.8})
	var dusk := pale.darkened(0.3).lerp(Color("8a6a8a"), 0.3)
	_merrowin_form(face, [[0.38, 0.02, 0.24, 0.18, -0.045, dusk, 0.5], [0.6, -0.62, 0.17, 0.18, -0.07, dusk, 0.3]])
	h_fair_eyes(face, Color("4d86cc"), Color("a8d4f8"), Color("5c4640"), hair, {"dx": 0.37, "y": 0.05, "w": 0.225, "h": 0.185, "tilt": -0.25, "lw": 0.6, "bw": 0.0, "lid": 0.45, "lashes": false, "pupil": Color("16203c")})
	h_fair_mouth(face, -0.68, 0.23, pale.darkened(0.24).lerp(Color("b07468"), 0.4))
	var line := pale.darkened(0.42).lerp(Color("9a5a50"), 0.3)
	for s: float in [-1.0, 1.0]:
		_pikk_falte(face, [Vector2(s * 0.18, -0.18), Vector2(s * 0.37, -0.27), Vector2(s * 0.6, -0.16)], 0.03, line)
		_pikk_falte(face, [Vector2(s * 0.24, -0.27), Vector2(s * 0.38, -0.34), Vector2(s * 0.54, -0.28)], 0.022, line.lerp(pale, 0.35))
		_pikk_falte(face, [Vector2(s * 0.19, -0.36), Vector2(s * 0.34, -0.48), Vector2(s * 0.43, -0.62)], 0.03, line)
		_pikk_falte(face, [Vector2(s * 0.66, 0.06), Vector2(s * 0.8, 0.14)], 0.024, line.lerp(pale, 0.3))
		_pikk_falte(face, [Vector2(s * 0.66, -0.02), Vector2(s * 0.81, -0.04)], 0.024, line.lerp(pale, 0.3))
	for y: float in [0.6, 0.71]:
		_pikk_falte(face, [Vector2(-0.4, y - 0.02), Vector2(-0.18, y + 0.03 * (1.0 - way[1] * 0.5)), Vector2(0.18, y + 0.03 * (1.0 - way[1] * 0.5)), Vector2(0.4, y - 0.02)], 0.02, line.lerp(pale, 0.4))
	for s: float in [-1.0, 1.0]: # kraeftige Brauen
		var rise: float = (way[2] if mien != "denkt" or s > 0.0 else -0.3) * 0.13
		var y := func(x: float, y0: float) -> float: return y0 + rise + (way[1] - 0.25) * (x - 0.4) * 0.28
		_pikk_zottel([at.call(s * 0.09, y.call(0.09, 0.32), 0.98), at.call(s * 0.3, y.call(0.3, 0.4), 1.06), at.call(s * 0.56, y.call(0.56, 0.42), 0.96), at.call(s * 0.9, y.call(0.9, 0.32), 0.72)], 0.095 * r, hair, grey, V(s * 0.3, 0.3, 1), 0.7)
		_pikk_zottel([at.call(s * 0.2, y.call(0.2, 0.41), 1.0), at.call(s * 0.5, y.call(0.5, 0.49), 0.98), at.call(s * 0.88, y.call(0.88, 0.45), 0.76)], 0.07 * r, hair.lightened(0.2), hair, V(s * 0.3, 0.3, 1), 0.7)
	# Haar: hinten geschlossen, oben vom Ansatz nach hinten gestrichen
	h_up([[h.y - 0.9 * r, 0.84 * r, 0.66 * r, grey, h.z - 0.5 * r], [h.y - 0.1 * r, 1.03 * r, 0.88 * r, hair, h.z - 0.24 * r], [h.y + 0.5 * r, 1.06 * r, 0.98 * r, hair, h.z - 0.14 * r]], 12, {"a0": 1.15, "a1": TAU - 1.15, "crease": -0.2, "side": 0.4, "lining": grey.darkened(0.3)})
	h_up([[h.y + 0.5 * r, 1.06 * r, 0.98 * r, hair, h.z - 0.14 * r], [h.y + 0.8 * r, 0.89 * r, 0.89 * r, hair, h.z - 0.1 * r], [h.y + 1.02 * r, 0.55 * r, 0.6 * r, hair, h.z - 0.08 * r], [h.y + 1.11 * r, 0.0, 0.0, hair, h.z - 0.08 * r]], 14, {"crease": -0.2, "side": 0.3})
	for i in 7: # lange Bahnen im Ruecken
		var a := PI + (i - 3) * 0.36
		var q := V(sin(a), 0, cos(a))
		var x := V(cos(a), 0, -sin(a)) * (0.03 if i % 2 else -0.03)
		h_wave([at.call(0, 0.45, 0) + q * 0.95 * r, at.call(0, -0.5, -0.1) + q * 1.05 * r + x, at.call(0, -1.4, -0.2) + q * 1.1 * r - x, V(q.x * 0.27, 1.34, q.z * 0.27 - 0.03) + x, V(q.x * 0.3, 1.14 - 0.05 * (i % 2), q.z * 0.33 - 0.03)], 0.09, hair if i % 2 else hair.lerp(grey, 0.45), grey, q, 0.42, 1)
	for s: float in [-1.0, 1.0]:
		for i in 5: # vom Ansatz nach hinten gestrichen
			var e := (i + 0.3) / 5.0
			var a := e * 1.45
			var y := 0.8 - e * e * 0.26
			_pikk_zottel([at.call(s * sin(a) * 0.84, y - 0.08, cos(a) * 0.88 - 0.05), at.call(s * sin(a) * 0.92, y + 0.26 - 0.14 * e, cos(a) * 0.74 - 0.1), at.call(s * (0.26 + 0.84 * e), 1.12 - 0.6 * e, -0.2 - 0.25 * e), at.call(s * (0.5 + 0.6 * e), 0.25 - 0.9 * e, -1.05 + 0.3 * e)], 0.24 * r, hair.lerp(grey, 0.2) if i % 2 else hair.lightened(0.1), hair.lerp(grey, 0.4), V(s * sin(a), 1.0, cos(a) * 0.5), 0.4, 4)
		# an den Schlaefen bis auf die Brust
		for q: Array in [[0.8, 0.62, 0.48, 1.06, 0.32, 1.2, 0.5, 0.18], [0.9, 0.45, 0.24, 1.14, 0.1, 1.4, 0.3, 0.22]]:
			_pikk_zottel([at.call(s * q[0], q[1], q[2]), at.call(s * q[3], 0.0, q[4]), at.call(s * (q[3] + 0.02), -0.8, q[4] - 0.02), at.call(s * q[5], -1.6, q[6] + 0.1), at.call(s * (q[5] - 0.1), -2.4, q[6] + 0.45)], q[7] * r, hair if q[7] < 0.2 else hair.lerp(grey, 0.35), grey, V(s, 0.1, 0.7), 0.45)
	_vharoth_bart(h, r, hair, grey)
	mark()


## Voller Bart in drei Lagen und geteilter Schnurrbart, der die Lippen frei laesst
func _vharoth_bart(h: Vector3, r: float, hair: Color, grey: Color) -> void:
	var at := func(x: float, y: float, z: float) -> Vector3: return h + V(x, y, z) * r
	h_form([[at.call(0, -3.05, 1.0), 0.0, 0.0, grey], [at.call(0, -2.3, 0.84), 0.46 * r, 0.2 * r, grey], [at.call(0, -1.7, 0.74), 0.7 * r, 0.3 * r, grey], [at.call(0, -1.12, 0.62), 0.78 * r, 0.32 * r, grey.darkened(0.08)], [at.call(0, -0.86, 0.6), 0.6 * r, 0.24 * r, grey]], 10, {"up": true, "crease": -0.3, "side": -0.2})
	for s: float in [-1.0, 1.0]:
		# x, y, z am Ansatz, Laenge, Neigung, Breite
		for q: Array in [[0.88, -0.02, 0.3, 1.0, 0.0, 0.2], [0.8, -0.3, 0.46, 1.25, -0.1, 0.21], [0.68, -0.52, 0.62, 1.5, -0.16, 0.21], [0.54, -0.7, 0.74, 1.75, -0.2, 0.21], [0.37, -0.82, 0.82, 1.95, -0.16, 0.2], [0.18, -0.88, 0.88, 2.15, -0.02, 0.18]]:
			_pikk_zottel([at.call(s * (q[0] - 0.04), q[1] + 0.04, q[2] - (0.22 if q[0] > 0.5 else 0.04)), at.call(s * (q[0] + 0.1), q[1] - 0.3 * q[3], q[2] + 0.26), at.call(s * (q[0] + 0.02 + q[4]), q[1] - 0.68 * q[3], q[2] + 0.36), at.call(s * (q[0] * 0.8 + q[4] * 1.4), q[1] - q[3], q[2] + 0.36)], q[5] * r, hair.lerp(grey, 0.3 if q[0] in [0.8, 0.54, 0.18] else 0.0), grey, V(s * q[0], 0.1, 1), 0.5)
		# Schnurrbart: von der Nase um den Mundwinkel herum
		_pikk_zottel([at.call(s * 0.03, -0.44, 1.02), at.call(s * 0.24, -0.5, 1.07), at.call(s * 0.44, -0.68, 0.97), at.call(s * 0.5, -1.0, 0.98), at.call(s * 0.6, -1.4, 1.1)], 0.12 * r, hair.lightened(0.3), hair, V(s * 0.3, 0.2, 1), 0.6)
	_pikk_zottel([at.call(0.0, -0.86, 0.92), at.call(0.04, -1.4, 1.14), at.call(-0.04, -2.1, 1.16), at.call(0.05, -3.0, 1.2)], 0.2 * r, hair.lightened(0.15), hair, V(0, 0.1, 1), 0.6)


func _glaive(g: Vector3, d: Vector3, plate: Color, rim: Color, soul: Color, hot: Color) -> void:
	m.tube([g - d * 1.1, g + d * 0.85], [0.03, 0.034], Color("3c3050"), 5, false)
	h_form([[g - d * 1.2, 0.0, 0.0, rim], [g - d * 1.06, 0.045, 0.045, plate], [g - d * 1.0, 0.036, 0.036, plate]], 5)
	for q: float in [-0.5, 0.35, 0.75]:
		h_form([[g + d * q, 0.046, 0.046, GOLD.darkened(0.2)], [g + d * (q + 0.03), 0.058, 0.058, GOLD.darkened(0.1)], [g + d * (q + 0.06), 0.046, 0.046, GOLD]], 5)
	var a := g + d * 0.82
	cleaver(a, d, V(1, 0, 0), [Vector2(-0.04, 0.0), Vector2(0.05, 0.0), Vector2(0.18, 0.16), Vector2(0.19, 0.4), Vector2(0.13, 0.72), Vector2(-0.06, 1.0), Vector2(-0.13, 0.62), Vector2(-0.12, 0.2)], 5, STEEL.darkened(0.08), hot)
	for z: float in [-1.0, 1.0]: # Seelenlicht in der Blutrinne
		m._flat([a + d * 0.12 + V(0.02, 0, 0.042 * z), a + d * 0.4 + V(0.05, 0, 0.046 * z), a + d * 0.8 + V(-0.03, 0, 0.034 * z), a + d * 0.4 + V(-0.04, 0, 0.046 * z)], V(0, 0, z), soul)
	h_lock(a + d * 0.04, a + d * 0.12 + V(-0.17, 0, 0), a + d * 0.3 + V(-0.3, 0, 0), 0.055, plate, soul, Vector3.BACK, 0.5, 1.2)
	h_lock(a + d * 0.02, a + d * 0.04 + V(0.13, 0, 0), a + d * 0.16 + V(0.23, 0, 0), 0.045, plate, rim, Vector3.BACK, 0.5, 1.2)


## Die abgelegte Glefe, steckt aufrecht im Schnee. Das Seelenlicht ist erloschen
func _glefe() -> void:
	_glaive(V(0, 1.05, 0), V(-0.07, 0.99, -0.05).normalized(), Color("4a4668"), Color("8d86ac"), Color("5a5674"), STEEL.darkened(0.2))
	for i in k.v.size():
		k.v[i].y = maxf(k.v[i].y, 0.0)
	h_up([[0.0, 0.3, 0.27, Color("cfdcf4")], [0.09, 0.18, 0.16, Color("e8f0ff")], [0.14, 0.0, 0.0, Color("f4f8ff")]], 7)


func _vharoth_frei() -> void:
	_vharoth(false)


# ---------- Dunkel ----------

## Fieser Kopf der kleinen Horde: Kinn, Backenknochen, Hakennase, Zahnreihe. Hinterkopf ist geschlossen.
func imp_face(h: Vector3, r: float, skin: Color, dark: Color, eye: Color, nose := 1.6, wide := 1.0) -> void:
	var skin_from := k.v.size()
	m.bumps = [[h + V(0, 0.4, 0.85) * r, 0.4 * r, V(0, -0.03, 0.14) * r]]
	for s: float in [-1.0, 1.0]:
		m.bumps.append([h + V(s * 0.4, 0.12, 0.85) * r, 0.26 * r, V(0, 0, -0.14) * r, dark])
		m.bumps.append([h + V(s * 0.62, -0.25, 0.6) * r, 0.26 * r, V(s * 0.1, 0, 0.08) * r])
	m.loft([[h + V(0, -1.05, 0.4) * r, 0.2 * r, 0.22 * r, dark], [h + V(0, -0.8, 0.28) * r, 0.5 * r * wide, 0.52 * r, skin], [h + V(0, -0.35, 0.12) * r, 0.84 * r * wide, 0.84 * r, skin], [h + V(0, 0.12, 0.04) * r, 0.98 * r, 0.95 * r, skin], [h + V(0, 0.6, 0.0) * r, 0.82 * r, 0.84 * r, skin], [h + V(0, 1.0, -0.05) * r, 0, 0, skin]], seg(8, 10), true, Vector3.BACK, 0, TAU, 0, false)
	m.bumps = []
	var face := {"at": h, "r": r, "from": skin_from, "to": k.v.size()}
	if nose > 0.0:
		m.loft([[h + V(0, 0.1, 0.8) * r, 0.17 * r, 0.2 * r, skin], [h + V(0, -0.1, 0.8 + nose * 0.28) * r, 0.17 * r, 0.16 * r, skin], [h + V(0, -0.42, 0.75 + nose * 0.42) * r, 0, 0, dark]], seg(4, 5), false, Vector3.UP, 0, TAU, 0, false)
	for s: float in [-1.0, 1.0]:
		m.disc(h + V(s * 0.38, 0.13, 0.99) * r, V(s * 0.42, 0.1, 1), 0.22 * r, 0.15 * r * MIENS[mien][0], eye, seg(4, 6), PI / 4 - s * 0.35)
		if fine:
			m.disc(h + V(s * 0.36, 0.12, 1.03) * r, V(s * 0.42, 0.1, 1), 0.06 * r, 0.13 * r, NIGHT, 4)
	# Maul mit spitzen Zaehnen
	if h_maw(face, -0.56, 0.4, Color("4a1420"), 0.05):
		return
	m._flat([h + V(-0.42, -0.46, 0.93) * r, h + V(0.42, -0.46, 0.93) * r, h + V(0.26, -0.68, 0.92) * r, h + V(-0.26, -0.68, 0.92) * r], V(0, -0.1, 1), Color("4a1420"))
	for i in seg(3, 5):
		var x := (i - (seg(3, 5) - 1) / 2.0) * 0.6 / seg(3, 5)
		m._flat([h + V(x - 0.06, -0.45, 0.96) * r, h + V(x + 0.06, -0.45, 0.96) * r, h + V(x, -0.63, 0.96) * r], V(0, 0, 1), BONE)


## Giftgruen, Segelohren, Hackmesser. Haar, Kappe, Hautton, Schulterstuecke und Diebesgut wechseln.
func _goblin() -> void:
	var green := Color("b8f82c")
	var deep := Color("78bc18")
	var iron := Color("6a6688")
	var plum := Color("9640d4")
	hip = 0.6
	sho = 1.0
	mark(SOFT)
	for s: float in [-1.0, 1.0]:
		limb_leg(s, 0.16, 0.088, green, green, deep, 0.07 if s < 0 else -0.05, 0.27, 0.75, false)
	# Lumpenrock in Zacken, Weste, Strick als Guertel
	mark(CLOTH)
	up([[0.38, 0.28, 0.25, NIGHT.lightened(0.12), -0.02, 0.17], [0.64, 0.2, 0.18, plum, -0.02, 0.03]], seg(8, 12))
	m.bumps = [[V(0, 0.8, 0.18), 0.12, V(0, 0, 0.05)]]
	up([[0.64, 0.19, 0.17, plum, -0.02], [0.8, 0.205, 0.175, plum, 0.0], [0.95, 0.225, 0.175, plum, 0.05], [1.06, 0.15, 0.14, plum.lightened(0.15), 0.1]], 8)
	m.bumps = []
	mark(SOFT)
	up([[1.02, 0.12, 0.12, green, 0.09], [1.14, 0.095, 0.095, deep, 0.14]], seg(5, 6))
	mark()
	up([[0.64, 0.215, 0.195, LEATHER, -0.02], [0.705, 0.213, 0.193, LEATHER.lightened(0.1), -0.02]], seg(6, 8))
	m.disc(V(0, 0.672, 0.182), Vector3.BACK, 0.05, 0.05, EDGE, 4, PI / 4)
	if fine: # geflickter Lappen auf der Weste
		m._flat([V(0.04, 0.93, 0.232), V(0.13, 0.91, 0.21), V(0.12, 0.81, 0.21), V(0.03, 0.83, 0.235)], V(0.2, 0.1, 1), Color("c06ae0"))
	mark(SOFT)
	arm_on()
	var hand := V(-0.42, 0.72, 0.3)
	var d := V(-0.2, 0.8, 0.55).normalized()
	limb_arm(-1, V(-0.23, 0.97, 0.05), V(-0.42, 0.78, 0.02), hand, 0.078, green, green, green, d, 1.05, false)
	mark()
	m.tube([V(-0.42, 0.765, 0.09), V(-0.42, 0.74, 0.2)], [0.082, 0.068], LEATHER, 5, false)
	m.tube([hand - d * 0.17, hand + d * 0.14], [0.034, 0.034], LEATHER, 4)
	# breites Hackmesser mit Kerben und Loch, jeder Zweite traegt es rostig
	var out := V(-0.75, -0.35, 0.5)
	out = (out - d * out.dot(d)).normalized()
	mark()
	cleaver(hand + d * 0.14, d, out, [Vector2(-0.05, 0), Vector2(0.12, 0.0), Vector2(0.24, 0.3), Vector2(0.27, 0.6), Vector2(0.05, 0.7), Vector2(-0.06, 0.5)], 4, Color("a5a1c4"), Color("f0ecfa"))
	mark(SOFT, 1, 0)
	var zn := out.cross(d)
	for s: float in [-1.0, 1.0]:
		m._flat([hand + d * 0.5 + out * 0.0 + zn * s * 0.036, hand + d * 0.72 + out * 0.03 + zn * s * 0.036, hand + d * 0.64 + out * 0.14 + zn * s * 0.036, hand + d * 0.42 + out * 0.1 + zn * s * 0.036], zn * s, Color("b0623a"))
	off()
	mark(SOFT)
	limb_arm(1, V(0.23, 0.97, 0.05), V(0.43, 0.8, -0.02), V(0.42, 0.78, 0.28), 0.078, green, green, green, V(0.3, 1, 0), 1.05, false)
	mark()
	m.tube([V(0.427, 0.795, 0.08), V(0.423, 0.787, 0.2)], [0.082, 0.068], LEATHER, 5, false)
	# Diebesgut: Sack oder Topfdeckel auf dem Ruecken
	mark(CLOTH, 2, 4)
	m.loft([[V(0.05, 0.62, -0.24), 0.08, 0.08, Color("b08a52")], [V(0.05, 0.74, -0.28), 0.17, 0.14, Color("b99358")], [V(0.03, 0.92, -0.22), 0.1, 0.08, Color("a07c48")], [V(0.02, 1.0, -0.2), 0.1, 0.09, Color("c8a468")]], seg(5, 6), true, Vector3.BACK, 0, TAU, 0, false)
	mark(METAL, 2, 2)
	m.loft([[V(0, 0.84, -0.17), 0.2, 0.2, EDGE.darkened(0.2)], [V(0, 0.84, -0.22), 0.17, 0.17, EDGE], [V(0, 0.84, -0.25), 0, 0, EDGE.lightened(0.15)]], 8, false, Vector3.UP, 0, TAU, 0, false)
	# Schultern: eine Eisenschale, dazu Lederstueck oder Knochen
	mark(METAL)
	plated(-1.0, V(-0.255, 1.05, 0.03), V(0.14, 0.11, 0.14), [iron], plum, 0.42)
	mark(METAL, 0, 4)
	plated(1.0, V(0.255, 1.05, 0.03), V(0.14, 0.11, 0.14), [iron], plum, 0.42)
	mark(PLAIN, 0, 5)
	m.ball(V(0.25, 1.05, 0.03), V(0.11, 0.09, 0.11), BONE, 5, 2)
	mark(SOFT)
	var h := V(0, 1.27, 0.2)
	var r := 0.245
	imp_face(h, r, green, deep, glow(Color("ffd000")), 1.9, 0.9)
	for s: float in [-1.0, 1.0]:
		var a := h + V(s * 0.8, 0.05, -0.05) * r
		var b := h + V(s * 0.42, 0.13, -0.07)
		var c := h + V(s * 0.66, 0.3, -0.13)
		m.loft([[a, 0.05, 0.06, green], [a.lerp(b, 0.75), 0.15, 0.035, green], [b.lerp(c, 0.55), 0.09, 0.025, green], [c, 0, 0, deep]], 4, false, Vector3.BACK, 0, TAU, 0, false)
	mark()
	for s: float in [-1.0, 1.0]:
		var a := h + V(s * 0.8, 0.05, -0.05) * r
		var b := h + V(s * 0.42, 0.13, -0.07)
		var c := h + V(s * 0.66, 0.3, -0.13)
		m._flat([a.lerp(b, 0.15) + V(0, 0.02, 0.055), a.lerp(b, 0.72) + V(s * 0.02, -0.09, 0.03), b.lerp(c, 0.6) + V(0, 0, 0.03), a.lerp(b, 0.72) + V(-s * 0.02, 0.09, 0.03)], V(s * 0.2, 0.2, 1), Color("e0709a"))
	mark(PLAIN, 1, 5)
	m.tube([h + V(0.33, -0.09, -0.02), h + V(0.36, -0.15, -0.02)], [0.03, 0.03], GOLD, 5)
	# Lila Hahnenkamm, Schopf oder Eisenkappe mit Dorn
	mark(SOFT, 0, 4)
	for i in 4:
		var u := i / 3.0
		var c := h + V(0, 0.92 - u * u * 0.7, 0.35 - u * 1.25) * r
		lock(c, c + V(0, 0.29 - u * 0.12, -0.1 - u * 0.1), 0.085, plum, Color("e070ff"))
	mark(SOFT, 0, 2)
	m.tube([h + V(0, 0.8, -0.2) * r, h + V(0, 1.35, -0.45) * r, h + V(0, 1.7, -1.4) * r, h + V(0, 0.8, -2.0) * r], [0.05, 0.05, 0.1, 0.0], [LEATHER, plum, plum, Color("e070ff")], 5, false)
	mark(METAL, 0, 3)
	m.loft([[h + V(0, 0.42, 0.0) * r, 1.02 * r, 1.02 * r, Color("b050f0")], [h + V(0, 0.6, 0.0) * r, 0.98 * r, 0.98 * r, Color("b4b0d0")], [h + V(0, 0.95, -0.02) * r, 0.6 * r, 0.6 * r, Color("b4b0d0")], [h + V(0, 1.1, -0.03) * r, 0.15 * r, 0.15 * r, Color("cfcbe6")], [h + V(0, 1.75, -0.05) * r, 0, 0, EDGE]], 8, true, Vector3.BACK, 0, TAU, 0, false)
	mark()


## Goblin-Schleuderer, drei Entwuerfe: Lederschleuder, Riesenloeffel, Astgabel. Zwei fliegen nach der Wahl hinaus.
## Schleuderer: Lederkappe, Schutzbrille, Korb voller Steine, die Schleuder kreist ueber dem Kopf
func _slinger() -> void:
	var green := Color("b8f82c")
	var deep := Color("78bc18")
	var cloth := Color("f5b81e")
	var shade := Color("8a4a1c")
	var stone := Color("a9a6b8")
	hip = 0.6
	sho = 1.0
	mark(SOFT)
	for s: float in [-1.0, 1.0]:
		limb_leg(s, 0.15, 0.08, green, green, deep, 0.09 if s < 0 else -0.07, 0.27, 0.75, false)
	mark(CLOTH)
	up([[0.4, 0.27, 0.24, shade, -0.02, 0.15], [0.64, 0.19, 0.17, cloth, -0.02, 0.03]], seg(8, 12))
	up([[0.64, 0.18, 0.16, cloth, -0.02], [0.8, 0.195, 0.165, cloth, 0.0], [0.95, 0.215, 0.17, cloth, 0.05], [1.06, 0.15, 0.14, shade, 0.1]], 8)
	mark(SOFT)
	up([[1.02, 0.12, 0.12, green, 0.09], [1.14, 0.095, 0.095, deep, 0.14]], seg(5, 6))
	mark()
	up([[0.64, 0.205, 0.185, LEATHER, -0.02], [0.705, 0.203, 0.183, LEATHER.lightened(0.1), -0.02]], seg(6, 8))
	var sh := V(-0.23, 0.97, 0.05)
	var sl := V(0.23, 0.97, 0.05)
	mark(SOFT)
	arm_on()
	var hand := V(-0.48, 1.42, 0.16)
	limb_arm(-1, sh, V(-0.47, 1.12, 0.04), hand, 0.076, green, green, green, V(0.2, 0.3, 1), 1.05, false)
	mark()
	m.tube([hand + V(0, 0, 0.1), hand + V(0, 0.06, -0.06)], [0.03, 0.03], LEATHER, 4)
	var pocket := V(-0.78, 1.98, -0.42)
	for q: float in [-0.05, 0.05]:
		m.tube([hand + V(q * 0.3, 0.05, 0), hand.lerp(pocket, 0.5) + V(q - 0.05, -0.05, 0), pocket + V(q * 1.8, 0, 0)], [0.018, 0.016, 0.018], Color("e0b070"), 3, false)
	m.ball(pocket, V(0.16, 0.1, 0.13), LEATHER, 6, 3)
	m.ball(pocket + V(0, 0.06, 0), V(0.115, 0.115, 0.115), stone, 6, 4)
	off()
	mark(SOFT)
	limb_arm(1, sl, V(0.42, 0.84, 0.08), V(0.42, 0.98, 0.36), 0.076, green, green, green, V(0.3, 0.2, 1), 1.05, false)
	mark()
	m.ball(V(0.42, 1.07, 0.38), V(0.1, 0.09, 0.1), stone, 6, 4)
	# Tragekorb voller Steine
	m.loft([[V(0, 0.55, -0.3), 0.13, 0.11, WOOD], [V(0, 0.75, -0.32), 0.19, 0.15, WOOD.lightened(0.12)], [V(0, 0.98, -0.32), 0.22, 0.17, WOOD], [V(0, 1.02, -0.32), 0.22, 0.17, LEATHER]], 6, true, Vector3.BACK, 0, TAU, 0, true)
	for q: Vector3 in [V(-0.1, 1.04, -0.28), V(0.1, 1.04, -0.3), V(0, 1.05, -0.4), V(0.01, 1.12, -0.31)]:
		m.ball(q, V(0.095, 0.085, 0.095), stone.lightened(0.06), 5, 3)
	mark(SOFT)
	var h := V(0, 1.27, 0.2)
	var r := 0.245
	imp_face(h, r, green, deep, glow(Color("ffd000")), 1.9, 0.9)
	for s: float in [-1.0, 1.0]:
		var a := h + V(s * 0.8, 0.05, -0.05) * r
		var b := h + V(s * 0.42, 0.13, -0.07)
		var c := h + V(s * 0.66, 0.3, -0.13)
		m.loft([[a, 0.05, 0.06, green], [a.lerp(b, 0.75), 0.15, 0.035, green], [b.lerp(c, 0.55), 0.09, 0.025, green], [c, 0, 0, deep]], 4, false, Vector3.BACK, 0, TAU, 0, false)
		m._flat([a.lerp(b, 0.15) + V(0, 0.02, 0.055), a.lerp(b, 0.72) + V(s * 0.02, -0.09, 0.03), b.lerp(c, 0.6) + V(0, 0, 0.03), a.lerp(b, 0.72) + V(-s * 0.02, 0.09, 0.03)], V(s * 0.2, 0.2, 1), Color("e0709a"))
	mark(CLOTH)
	m.loft([[h + V(0, 0.4, 0.0) * r, 1.03 * r, 1.03 * r, shade], [h + V(0, 0.62, 0.0) * r, 0.98 * r, 0.98 * r, shade.lightened(0.08)], [h + V(0, 1.0, -0.02) * r, 0.55 * r, 0.55 * r, shade.lightened(0.12)], [h + V(0, 1.14, -0.03) * r, 0, 0, shade]], 8, true, Vector3.BACK, 0, TAU, 0, false)
	m.panel([[h + V(0, 0.48, 0.0) * r, 1.05 * r, 1.05 * r, NIGHT], [h + V(0, 0.68, 0.0) * r, 1.02 * r, 1.02 * r, NIGHT]], 0, TAU, 8, 0.006, false)
	for s: float in [-1.0, 1.0]:
		m.disc(h + V(s * 0.42, 0.62, 1.06) * r, V(s * 0.35, 0.3, 1), 0.085, 0.085, GOLD, 8)
		m.disc(h + V(s * 0.43, 0.63, 1.11) * r, V(s * 0.35, 0.3, 1), 0.058, 0.058, glow(Color("7fe8ff")), 8)
	mark()


## Entwuerfe der Kroetenreiter: a warzige Sumpfkroete mit Lanze, b schlanker Springer mit Wurfspiess, c dicke Kroete mit Fliege an der Angel
func _toad(big: Vector3, skin: Color, belly: Color, spot: Color, eye: Color, stalk: float, sac: float) -> void:
	hip = 0.6
	sho = 1.4
	var at := func(x: float, y: float, z: float) -> Vector3: return V(x, y, z) * big
	mark(FUR)
	var list := []
	for q: Array in [[-0.92, 0.34, 0.12, 0.1], [-0.72, 0.46, 0.4, 0.3], [-0.25, 0.62, 0.6, 0.47], [0.25, 0.7, 0.62, 0.5], [0.62, 0.66, 0.56, 0.4], [0.92, 0.58, 0.42, 0.25], [1.08, 0.54, 0.2, 0.1], [1.11, 0.53, 0.0, 0.0]]:
		list.append([at.call(0, q[1], q[0]), q[2] * big.x, q[3] * big.y, [skin, belly]])
	m.loft(list, 10, false, Vector3.UP, 0, TAU, 0, false)
	if sac > 0.0:
		m.ball(at.call(0, 0.4, 0.72), V(0.42, 0.27, 0.36) * sac, belly.lightened(0.15), 8, 4)
	for s: float in [-1.0, 1.0]:
		# Sprungbein: dicker Schenkel, Unterschenkel, Schwimmfuss
		if sac > 0.0:
			m.dome(at.call(s * 0.6, 0.42, -0.42), V(0.2, 0.3, 0.44), skin.darkened(0.08), 7, 4, Basis(Vector3.RIGHT, -0.35), -PI / 2)
			var heel: Vector3 = at.call(s * 0.78, 0.09, -0.62)
			m.tube([at.call(s * 0.68, 0.36, -0.14), heel], [0.14, 0.09], skin.darkened(0.12), 6)
			m.tube([heel, at.call(s * 0.8, 0.06, -0.24)], [0.095, 0.075], skin.darkened(0.05), 6)
		m.tube([at.call(s * 0.5, 0.56, 0.52), at.call(s * 0.74, 0.36, 0.5), at.call(s * 0.68, 0.06, 0.66)], [0.16, 0.12, 0.085], skin.darkened(0.05), 5)
		for f: Vector3 in [at.call(s * 0.78, 0.0, -0.3), at.call(s * 0.68, 0.0, 0.64)]:
			var g := f + V(0, 0.07, 0)
			for t in 3:
				var a0 := (t - 1.5) * 0.55 + s * 0.35
				var a1 := (t - 0.5) * 0.55 + s * 0.35
				m._flat([g, f + V(sin(a0) * 0.36, 0.05, cos(a0) * 0.36), f + V(sin((a0 + a1) / 2) * 0.27, 0.04, cos((a0 + a1) / 2) * 0.27), f + V(sin(a1) * 0.36, 0.05, cos(a1) * 0.36)], Vector3.UP, spot if t == 1 else skin.lightened(0.1))
		# Glubschaugen
		var e: Vector3 = at.call(s * 0.33, 0.98, 0.66) + V(0, stalk, 0)
		m.ball(e, V(0.2, 0.19, 0.2), skin, 7, 4)
		var n := V(s * 0.75, 0.25, 0.75).normalized()
		m.disc(e + n * 0.185, n, 0.15, 0.15, glow(eye), 8)
		m.disc(e + n * 0.2, n, 0.115, 0.045, NIGHT, 6)
		m.disc(at.call(s * 0.09, 0.68, 1.03), V(s * 0.3, 0.6, 1), 0.03, 0.022, NIGHT, 5)
	# Breites Maul von Backe zu Backe
	var lip := []
	var out := []
	for q: Array in [[-0.62, 0.62, 0.42], [-0.55, 0.55, 0.72], [-0.36, 0.5, 0.97], [0.0, 0.49, 1.115], [0.36, 0.5, 0.97], [0.55, 0.55, 0.72], [0.62, 0.62, 0.42]]:
		lip.append(at.call(q[0], q[1], q[2]) + V(q[0], 0, q[2]).normalized() * 0.03)
		out.append(V(q[0], 0.0, q[2]).normalized())
	m.strip(lip, out, 0.07, Color("5a1428"))


## Punkt auf der Haut: Winkel von oben, Stelle laengs
func _hide(big: Vector3, a: float, z: float) -> Vector3:
	var rings := [[-0.92, 0.34, 0.12, 0.1], [-0.72, 0.46, 0.4, 0.3], [-0.25, 0.62, 0.6, 0.47], [0.25, 0.7, 0.62, 0.5], [0.62, 0.66, 0.56, 0.4], [0.92, 0.58, 0.42, 0.25]]
	for i in 5:
		if z <= rings[i + 1][0]:
			var t: float = (z - rings[i][0]) / (rings[i + 1][0] - rings[i][0])
			return V(sin(a) * lerpf(rings[i][2], rings[i + 1][2], t), lerpf(rings[i][1], rings[i + 1][1], t) + cos(a) * lerpf(rings[i][3], rings[i + 1][3], t), z) * big
	return Vector3.ZERO


func _warts(big: Vector3, col: Color, list: Array) -> void:
	for q: Array in list:
		m.ball(_hide(big, q[0], q[1]) * V(0.97, 0.98, 1), V(1, 0.8, 1) * (q[2] as float), col, 5, 3)


## Goblin im Sattel, Sitz bei at. Gibt den Kopf zurueck.
func _jockey(at: Vector3, cloth: Color, shade: Color) -> Vector3:
	var green := Color("b8f82c")
	var deep := Color("78bc18")
	var keep := k.xf
	k.xf = k.xf * Transform3D(Basis(), at)
	mark(HIDE)
	m.loft([[V(0, 0.02, -0.3), 0.24, 0.11, LEATHER], [V(0, 0.0, 0.0), 0.25, 0.06, LEATHER.lightened(0.08)], [V(0, 0.04, 0.28), 0.17, 0.1, LEATHER]], 6, false, Vector3.UP)
	mark(SOFT)
	for s: float in [-1.0, 1.0]:
		m.tube([V(s * 0.12, 0.09, 0.0), V(s * 0.42, 0.04, 0.26), V(s * 0.5, -0.24, 0.12)], [0.1, 0.085, 0.06], green, 5)
		m.tube([V(s * 0.5, -0.24, 0.06), V(s * 0.53, -0.24, 0.36)], [0.065, 0.045], deep, 4)
	mark(CLOTH)
	up([[0.0, 0.26, 0.23, shade, -0.02, 0.12], [0.12, 0.19, 0.17, cloth, -0.02], [0.28, 0.205, 0.17, cloth, 0.0], [0.42, 0.22, 0.17, cloth, 0.05], [0.53, 0.15, 0.14, shade, 0.1]], 8)
	mark(SOFT)
	up([[0.49, 0.12, 0.12, green, 0.09], [0.61, 0.095, 0.095, deep, 0.14]], 6)
	mark()
	up([[0.1, 0.205, 0.185, LEATHER, -0.02], [0.17, 0.203, 0.183, LEATHER.lightened(0.1), -0.02]], 8)
	mark(SOFT)
	var h := V(0, 0.74, 0.2)
	var r := 0.245
	imp_face(h, r, green, deep, glow(Color("ffd000")), 1.9, 0.9)
	for s: float in [-1.0, 1.0]:
		var a := h + V(s * 0.8, 0.05, -0.05) * r
		var b := h + V(s * 0.42, 0.13, -0.07)
		var c := h + V(s * 0.66, 0.3, -0.13)
		m.loft([[a, 0.05, 0.06, green], [a.lerp(b, 0.75), 0.15, 0.035, green], [b.lerp(c, 0.55), 0.09, 0.025, green], [c, 0, 0, deep]], 4, false, Vector3.BACK, 0, TAU, 0, false)
	k.xf = keep
	mark()
	return at + h


func _jarm(at: Vector3, s: float, el: Vector3, hand: Vector3, axis: Vector3) -> void:
	limb_arm(s, at + V(s * 0.23, 0.44, 0.05), at + el, at + hand, 0.078, Color("b8f82c"), Color("b8f82c"), Color("b8f82c"), axis, 1.05, false)


func _reins(big: Vector3, hand: Vector3, col: Color) -> void:
	for s: float in [-1.0, 1.0]:
		m.tube([V(s * 0.6, 0.58, 0.62) * big, hand], [0.022, 0.022], col, 3, false)


## Warzige Sumpfkroete, Reiter in Rot mit Topfhelm und Lanze samt Wimpel
func _toad_a() -> void:
	var big := V(1.0, 1.0, 1.0)
	_toad(big, Color("a8683a"), Color("f0d08a"), Color("ff9a3c"), Color("ffc21a"), 0.05, 1.0)
	_warts(big, Color("d98a4a"), [[-0.9, -0.1, 0.09], [-1.2, 0.3, 0.07], [0.8, -0.3, 0.1], [1.2, 0.15, 0.08], [0.5, -0.62, 0.08], [-0.5, -0.6, 0.1], [-1.35, -0.2, 0.08], [1.4, -0.1, 0.06]])
	var red := Color("e0303c")
	mark(CLOTH)
	for s: float in [-1.0, 1.0]:
		both([V(0, 1.21, -0.42), V(0, 1.23, 0.34), V(s * 0.56, 0.94, 0.3), V(s * 0.68, 0.6, 0.24), V(s * 0.7, 0.48, -0.04), V(s * 0.68, 0.6, -0.34), V(s * 0.56, 0.94, -0.38)], V(s, 1, 0).normalized(), red, red.darkened(0.4))
	var at := V(0, 1.2, -0.05)
	var h := _jockey(at, red, Color("7a1830"))
	mark(METAL)
	m.loft([[h + V(0, 0.07, 0), 0.265, 0.265, IRON], [h + V(0, 0.13, 0), 0.265, 0.265, EDGE], [h + V(0, 0.3, -0.01), 0.18, 0.18, EDGE], [h + V(0, 0.36, -0.01), 0, 0, EDGE]], 8, true, Vector3.BACK, 0, TAU, 0, false)
	m.spike(h + V(0, 0.33, -0.01), h + V(0, 0.55, -0.03), 0.06, red, 5)
	mark(SOFT)
	var a := at + V(-0.46, 0.0, -0.55)
	var b := at + V(-0.5, 1.0, 1.75)
	var d := (b - a).normalized()
	_jarm(at, -1, V(-0.46, 0.3, -0.05), V(-0.48, 0.33, 0.22), d)
	_jarm(at, 1, V(0.44, 0.24, 0.05), V(0.2, 0.2, 0.36), V(1, 0, 0))
	mark()
	m.tube([a, b], [0.045, 0.035], WOOD, 5)
	leaf(b, d, 0.36, 0.1, STEEL, Vector3.UP)
	both([b - d * 0.06, b - d * 0.5, b - d * 0.56 + V(-0.3, -0.42, -0.1), b - d * 0.36 + V(-0.2, -0.3, -0.05), b - d * 0.14 + V(-0.26, -0.44, -0.05)], V(-0.7, 0.6, 0.2).normalized(), red, red.darkened(0.2))
	_reins(big, at + V(0.2, 0.2, 0.36), LEATHER)


## Schlanker, bunter Springer mit langen Beinen, Reiter geduckt mit Wurfspiessen und Blattkappe
func _toad_b() -> void:
	var big := V(0.78, 0.86, 1.12)
	var blue := Color("18b8d8")
	_toad(big, blue, Color("ff8a2a"), Color("ff8a2a"), Color("ff3c28"), 0.12, 0.0)
	mark()
	for q: Array in [[-0.7, 0.3, 0.13], [0.9, 0.2, 0.11], [-1.1, -0.2, 0.12], [0.7, -0.62, 0.12], [-0.4, -0.66, 0.1], [1.25, -0.25, 0.13], [0.35, 0.55, 0.09]]:
		var o := _hide(big, q[0], q[1])
		var n := (_hide(big, q[0] + 0.1, q[1]) - _hide(big, q[0] - 0.1, q[1])).cross(_hide(big, q[0], q[1] + 0.1) - _hide(big, q[0], q[1] - 0.1)).normalized()
		n = n if n.dot(o - V(0, 0.6, o.z)) > 0.0 else -n
		var p := [o + n * 0.02]
		for i in 8:
			var w := TAU * i / 7.0
			var e := _hide(big, q[0] + sin(w) * (q[2] as float) * 1.6, clampf(q[1] + cos(w) * q[2], -0.9, 0.9))
			p.append(e + n * 0.02)
		m._flat(p, n, NIGHT)
	for s: float in [-1.0, 1.0]: # lange Sprungbeine ragen ueber den Ruecken
		var knee := V(s * 0.74, 1.12, -0.5)
		m.tube([V(s * 0.42, 0.45, -0.75), knee], [0.17, 0.11], blue, 6)
		m.ball(knee, V(0.12, 0.12, 0.12), Color("ff8a2a"), 6, 4)
		m.tube([knee, V(s * 0.78, 0.1, -0.72)], [0.1, 0.075], [Color("ff8a2a"), blue], 6)
		m.tube([V(s * 0.78, 0.09, -0.74), V(s * 0.62, 0.05, -0.33)], [0.085, 0.06], blue, 6)
	var pink := Color("f0408c")
	var at := V(0, 1.06, -0.12)
	var h := _jockey(at, pink, Color("8a1c58"))
	mark(SOFT)
	var leafy := Color("2f9a3a")
	for i in 5: # Kappe aus Schilfblaettern
		var w := (i - 2) * 0.55
		m.loft([[h + V(0, 0.2, 0.1), 0.05, 0.03, leafy], [h + V(sin(w) * 0.2, 0.34, -0.06), 0.12, 0.03, leafy], [h + V(sin(w) * 0.5, 0.3 + 0.16 * cos(w), -0.5), 0, 0, Color("8fe04a")]], 4, false, Vector3.UP, 0, TAU, 0, false)
	m.panel([[h + V(0, 0.09, 0), 0.258, 0.258, pink], [h + V(0, 0.16, 0), 0.25, 0.25, pink]], 0, TAU, 8, 0.006, false)
	var hand := V(-0.5, 0.78, -0.05)
	var d := V(0.05, 0.12, 1).normalized()
	_jarm(at, -1, V(-0.52, 0.5, -0.1), hand, d)
	_jarm(at, 1, V(0.42, 0.24, 0.1), V(0.18, 0.18, 0.42), V(1, 0, 0))
	mark()
	m.tube([at + hand - d * 0.75, at + hand + d * 0.85], [0.035, 0.03], WOOD, 5)
	leaf(at + hand + d * 0.83, d, 0.32, 0.1, BONE, Vector3.UP)
	m.loft([[at + V(0.1, 0.12, -0.26), 0.09, 0.09, LEATHER], [at + V(0.16, 0.55, -0.34), 0.12, 0.12, LEATHER.lightened(0.1)]], 6, false)
	for i in 3:
		var f := at + V(0.1 + 0.06 * i, 0.5, -0.34 - 0.03 * (i % 2))
		m.tube([f, f + V(0.1, 0.5, -0.14)], [0.025, 0.025], WOOD, 4)
		leaf(f + V(0.1, 0.48, -0.14), V(0.2, 0.95, -0.25).normalized(), 0.22, 0.07, BONE)
	_reins(big, at + V(0.18, 0.18, 0.42), Color("e0b070"))


## Kugelrunde Kroete mit herausgestreckter Zunge jagt der Fliege an der Angel nach, hinten sitzt ein zweiter Goblin mit Keule
func _toad_c() -> void:
	var big := V(1.22, 1.08, 1.08)
	_toad(big, Color("8a4ac8"), Color("f4c8e0"), Color("ffd23c"), Color("ffe04a"), 0.06, 1.25)
	_warts(big, Color("c07af0"), [[-1.0, 0.2, 0.1], [1.05, 0.1, 0.12], [-1.25, -0.35, 0.1], [1.2, -0.45, 0.09], [0.0, -0.78, 0.09]])
	mark()
	m.tube([V(0.05, 0.54, 1.12), V(0.08, 0.56, 1.42), V(0.1, 0.72, 1.6)], [0.1, 0.09, 0.12], Color("ff5a7a"), 5)
	var orange := Color("ff7a1c")
	var at := V(0, 1.27, 0.2)
	var h := _jockey(at, orange, Color("8a3410"))
	mark(CLOTH)
	m.loft([[h + V(0, 0.06, 0), 0.4, 0.42, Color("fff0c8"), 0.0, 0.06], [h + V(0, 0.13, 0), 0.27, 0.27, Color("fff0c8")], [h + V(0, 0.2, 0), 0.262, 0.262, orange], [h + V(0, 0.2, 0), 0.258, 0.258, Color("fff0c8")], [h + V(0, 0.36, -0.01), 0.2, 0.2, Color("fff0c8")], [h + V(0, 0.4, -0.01), 0, 0, Color("e8d4a0")]], 10, true, Vector3.BACK, 0, TAU, 0, false) # Anglerhut mit Feder
	lock(h + V(0.24, 0.16, 0.05), h + V(0.42, 0.55, -0.15), 0.06, Color("e0303c"), WHITE)
	mark(SOFT)
	var g := V(-0.34, 0.34, 0.4)
	var d := V(0.1, 0.62, 0.9).normalized()
	_jarm(at, -1, V(-0.46, 0.24, 0.1), g, d)
	_jarm(at, 1, V(0.44, 0.24, 0.05), V(0.2, 0.2, 0.4), V(1, 0, 0))
	mark()
	var tip := at + g + d * 1.35 + V(0.1, -0.02, 0.18)
	m.tube([at + g - d * 0.25, at + g + d * 0.8, tip], [0.04, 0.03, 0.018], WOOD, 5)
	var fly := tip + V(0.02, -0.62, 0.06)
	m.tube([tip, fly], [0.012, 0.012], WHITE, 3, false)
	m.ball(fly, V(0.1, 0.09, 0.14), Color("2a3a5a"), 6, 4)
	for s: float in [-1.0, 1.0]:
		both([fly + V(0, 0.07, 0), fly + V(s * 0.28, 0.2, -0.1), fly + V(s * 0.24, 0.1, -0.22)], V(s * -0.2, 1, 0).normalized(), Color("d8f4ff"), Color("a8d0e8"))
		m.disc(fly + V(s * 0.05, 0.03, 0.12), V(s, 0.2, 1), 0.045, 0.045, Color("ff3c28"), 5)
	_reins(big, at + V(0.2, 0.2, 0.4), LEATHER)
	var back := V(0, 1.2, -0.48)
	_jockey(back, Color("7a3ab0"), NIGHT)
	mark(SOFT)
	var up_hand := V(-0.5, 0.86, 0.0)
	var c := V(-0.25, 1, -0.2).normalized()
	_jarm(back, -1, V(-0.5, 0.56, -0.02), up_hand, c)
	_jarm(back, 1, V(0.46, 0.3, 0.0), V(0.36, 0.3, 0.3), V(1, 0, 0))
	mark()
	m.tube([back + up_hand - c * 0.16, back + up_hand + c * 0.3, back + up_hand + c * 0.75], [0.04, 0.06, 0.13], WOOD, 6)
	for i in 4:
		var w := i * TAU / 4.0
		m.spike(back + up_hand + c * 0.62 + V(cos(w) * 0.09, 0, sin(w) * 0.09), back + up_hand + c * 0.64 + V(cos(w) * 0.24, 0.02, sin(w) * 0.24), 0.035, BONE, 4)


## Pikk, Haeuptling von Krummbach: Flickenmantel, Knochenkette, Hornstab mit Gloeckchen, Trommel an der Seite
func _pikk() -> void:
	var old := fine
	fine = true
	var green := Color("a6e030")
	var deep := Color("6aa81e")
	var plum := Color("9640d4")
	var pink := Color("e070ff")
	var red := Color("c8403a")
	hip = 0.6
	sho = 1.0
	for s: float in [-1.0, 1.0]:
		limb_leg(s, 0.16, 0.088, green, green, deep, 0.07 if s < 0 else -0.05, 0.27, 0.75, false)
	up([[0.33, 0.34, 0.31, Color("5a2a86"), -0.02, 0.05], [0.64, 0.21, 0.19, plum, -0.02, 0.03]], 12)
	m.bumps = [[V(0, 0.8, 0.18), 0.14, V(0, 0, 0.06)]]
	up([[0.64, 0.2, 0.18, plum, -0.02], [0.8, 0.215, 0.19, plum, 0.0], [0.95, 0.225, 0.175, plum, 0.05], [1.06, 0.15, 0.14, plum.lightened(0.15), 0.1]], 10)
	m.bumps = []
	up([[1.02, 0.12, 0.12, green, 0.09], [1.14, 0.095, 0.095, deep, 0.14]], 6)
	# Schaerpe mit Goldschnalle
	up([[0.62, 0.226, 0.206, red.darkened(0.15), -0.02], [0.73, 0.224, 0.204, red, -0.02]], 10)
	m.disc(V(0, 0.675, 0.196), Vector3.BACK, 0.07, 0.07, GOLD, 8)
	m.disc(V(0, 0.675, 0.204), Vector3.BACK, 0.035, 0.035, GOLD.lightened(0.4), 6)
	both([V(0.08, 0.64, 0.2), V(0.17, 0.64, 0.17), V(0.18, 0.36, 0.25), V(0.09, 0.32, 0.27)], V(0.2, 0, 1), red, red.darkened(0.3))
	# Mantel aus Flicken, jeder aus einem anderen Haus des Dorfes
	h_cape(1.13, 0.2, Vector2(0.2, 0.16), Vector2(0.45, 0.42), PI * 0.5, TAU - PI * 0.5, 9, Color("8a5a30"), Color("e8b84a"), Color("4a2c1c"), 0.03, 0.07, 0.05)
	var patches := [Color("2f8f86"), Color("d8a030"), Color("b8443c"), Color("5a68c8"), Color("7aa83a")]
	for i in 5:
		var a := PI + (i - 2) * 0.42
		var y := [0.82, 0.56, 0.86, 0.5, 0.78][i] as float
		var f := lerpf(0.2, 0.45, clampf((1.13 - y) / 0.93, 0, 1)) + 0.085
		var c := V(sin(a) * f, y, cos(a) * f * 0.92 + 0.02)
		var n := V(sin(a), 0.25, cos(a)).normalized()
		var x := V(cos(a), 0, -sin(a)) * 0.075
		var t := V(0, 0.08, 0) - n * 0.02
		m._flat([c - x - t, c + x - t, c + x * 0.9 + t, c - x * 1.05 + t], n, patches[i])
	# Pelzkragen aus Zotteln, darauf Perlen, Zaehne und ein geschnitzter Knochen
	up([[1.0, 0.235, 0.2, Color("a88f68"), 0.05], [1.1, 0.235, 0.2, Color("d8c49c"), 0.07], [1.17, 0.14, 0.14, Color("d8c49c"), 0.1]], 12)
	for q: Array in [[15, 1.08, 0.215, 0.115, 0.038, Color("cbb48a"), Color("9c8258")], [13, 1.145, 0.165, 0.11, 0.04, Color("e8dabb"), Color("c0a87c")]]:
		for i: int in q[0]:
			var a := (i + 0.5) * TAU / int(q[0])
			var out := V(sin(a), 0, cos(a) * 0.86)
			var c := V(0, q[1], 0.08) + out * float(q[2])
			var low := float(q[3]) * (1.0 if i % 2 else 0.8)
			h_lock(c, c + out * 0.055 + V(0.012 if i % 2 else -0.012, -low * 0.4, 0), c + out * 0.06 + V(0, -low, 0), q[4], q[5], q[6], out + V(0, 0.5, 0), 0.5, 0.9)
	for i in 9:
		var a := (i - 4) * 0.23
		var c := V(sin(a) * 0.265, 1.035 - cos(a) * 0.1, 0.09 + cos(a) * 0.225)
		var n := V(sin(a), 0.1, cos(a)).normalized()
		if i % 2:
			h_form([[c + V(0, 0.012, 0), 0.02, 0.018, BONE.darkened(0.1)], [c + V(0, -0.05, 0) + n * 0.018, 0.022, 0.018, BONE], [c + V(0, -0.115 if absi(i - 4) > 1 else -0.14, 0) + n * 0.012, 0, 0, BONE.darkened(0.15)]], 5)
		else:
			m.ball(c, Vector3.ONE * 0.021, [Color("4ad0c0"), red, GOLD][i / 2 % 3], 5, 3)
	z_chain(V(-0.25, 1.04, 0.14), V(0.25, 1.04, 0.14), 0.1, 0.007, LEATHER, V(0, 0, 0.18), 8)
	# Hornstab mit Gloeckchen und Federn
	arm_on()
	var hand := V(-0.44, 0.86, 0.3)
	limb_arm(-1, V(-0.23, 0.97, 0.05), V(-0.44, 0.8, 0.02), hand, 0.078, green, green, green, V(0, 1, 0), 1.05, false)
	m.tube([V(-0.44, 0.82, 0.09), V(-0.44, 0.845, 0.2)], [0.086, 0.074], GOLD.darkened(0.1), 6, false)
	var x := hand.x
	m.tube([V(x + 0.02, 0.02, 0.3), V(x - 0.02, 0.6, 0.31), V(x + 0.02, 1.2, 0.3), V(x, 1.78, 0.3)], [0.03, 0.036, 0.03, 0.036], WOOD, 6)
	m.tube([V(x, 1.42, 0.3), V(x, 1.55, 0.3)], [0.05, 0.05], red, 6)
	for s: float in [-1.0, 1.0]: # Ziegenhoerner
		m.loft([[V(x + s * 0.01, 1.74, 0.3), 0.05, 0.05, BONE.darkened(0.1)], [V(x + s * 0.15, 1.86, 0.29), 0.045, 0.045, BONE], [V(x + s * 0.23, 2.02, 0.24), 0.032, 0.032, BONE], [V(x + s * 0.17, 2.16, 0.18), 0, 0, Color("8a7a60")]], 5, false, Vector3.BACK, 0, TAU, 0, false)
	m.ball(V(x, 1.8, 0.3), V(0.06, 0.06, 0.06), GOLD, 6, 3)
	m.tube([V(x + 0.15, 1.84, 0.3), V(x + 0.155, 1.72, 0.31)], [0.008, 0.008], LEATHER, 3, false)
	m.loft([[V(x + 0.155, 1.74, 0.31), 0.018, 0.018, GOLD], [V(x + 0.155, 1.69, 0.31), 0.045, 0.045, GOLD], [V(x + 0.155, 1.63, 0.31), 0.06, 0.06, GOLD.darkened(0.15)]], 6)
	for i in 3:
		_pikk_feder(V(x - 0.03, 1.46, 0.33 - i * 0.03), V(x - 0.14 - 0.05 * i, 1.12 - 0.06 * i, 0.36 - i * 0.06), 0.05, V(-0.2, 0, 1), [pink, Color("4ad0c0"), WHITE][i], plum, V(-0.03, 0, 0.03))
	for y: float in [1.425, 1.485, 1.545]:
		m.tube([V(x, y - 0.008, 0.3), V(x, y + 0.008, 0.3)], [0.057, 0.057], GOLD if y > 1.43 and y < 1.5 else red.darkened(0.25), 6, false)
	off()
	# Linke Hand auf der Trommel
	limb_arm(1, V(0.23, 0.97, 0.05), V(0.44, 0.84, 0.0), V(0.42, 0.8, 0.24), 0.078, green, green, green, V(1, 0, 0.2), 1.05, false)
	m.tube([V(0.437, 0.835, 0.08), V(0.428, 0.82, 0.17)], [0.086, 0.074], GOLD.darkened(0.1), 6, false)
	up([[0.44, 0.1, 0.1, Color("7a3a24"), 0.27], [0.58, 0.145, 0.145, Color("a8502c"), 0.27], [0.69, 0.13, 0.13, Color("8a4426"), 0.27], [0.7, 0.142, 0.142, GOLD, 0.27], [0.735, 0.142, 0.142, GOLD, 0.27], [0.74, 0.125, 0.125, BONE, 0.27], [0.742, 0, 0, BONE, 0.27]], 8)
	for i in range(k.v.size() - 1, -1, -1): # die Trommel haengt links an der Schaerpe
		if k.v[i].y > 0.76 or absf(k.v[i].x) > 0.15 or absf(k.v[i].z - 0.27) > 0.15:
			break
		k.v[i] += V(0.4, 0, 0.0)
	part(HEAD)
	var h := V(0, 1.29, 0.2)
	var r := 0.255
	_pikk_gesicht(h, r, green, deep)
	_pikk_haube(h, r, red, plum, pink)
	_pikk_finery()
	fine = old


## Eine echte Feder: Kiel, zwei Fahnen aus schraegen Strahlen mit Kerben, dunklere Spitze. bend = Bauch der Kruemmung
func _pikk_feder(at: Vector3, tip: Vector3, w: float, out: Vector3, col: Color, end: Color, bend := Vector3.ZERO, eye := Color(0, 0, 0, 0)) -> void:
	var on := func(t: float) -> Vector3: return at.lerp(tip, t) + bend * 4.0 * t * (1.0 - t)
	var d := (tip - at).normalized()
	out = (out - d * out.dot(d)).normalized()
	var x := out.cross(d)
	var l := [k.limb, k.limb, k.limb]
	var many := 5
	for s: float in [-1.0, 1.0]:
		var n := (out + x * s * 0.4).normalized()
		for i in many:
			var t0 := lerpf(0.14, 0.93, float(i) / many)
			var t1 := lerpf(0.14, 0.93, float(i + 1) / many)
			var a: Vector3 = on.call(t0)
			var b: Vector3 = on.call(t1)
			var wide := w * [0.62, 0.95, 1.0, 0.84, 0.52][i] as float
			var e0: Vector3 = on.call(t0 + 0.07) + x * s * wide * 0.94 - out * w * 0.16
			var e1: Vector3 = on.call(minf(t1 + 0.075, 1.0)) + x * s * wide * (0.9 if s > 0.0 or i != 2 else 0.6) - out * w * 0.2
			var c0 := col.lerp(end, pow(t0, 2.5)).darkened(0.0 if s > 0.0 else 0.1)
			var c1 := col.lerp(end, pow(t1, 2.5)).darkened(0.0 if s > 0.0 else 0.1)
			for f: float in [1.0, -1.0]:
				var o := out * 0.003 * f
				m.tri([a + o, e0 + o, e1 + o], [n * f, n * f, n * f], [c0, c0.darkened(0.08), c1], l)
				m.tri([a + o, e1 + o, b + o], [n * f, n * f, n * f], [c0, c1, c1], l)
	both([on.call(0.9), on.call(0.95) + x * w * 0.36, tip, on.call(0.95) - x * w * 0.36], out, end, end)
	m.tube([on.call(-0.02), on.call(0.3), on.call(0.6), on.call(0.95)], [w * 0.09, w * 0.08, w * 0.06, 0.0], WHITE.darkened(0.06), 4, false)
	if eye.a > 0.0:
		var c: Vector3 = on.call(0.72)
		m._flat(range(6).map(func(i: int) -> Vector3: return c + (x * cos(i * TAU / 6) * 0.42 + d * sin(i * TAU / 6) * 0.75) * w + out * 0.012), out, eye)
		m._flat(range(4).map(func(i: int) -> Vector3: return c + (x * cos(i * TAU / 4) * 0.2 + d * sin(i * TAU / 4) * 0.4) * w + out * 0.017), out, NIGHT)


## Altes, verschlagenes Gesicht: krumme Nase, Falten, gelbe Augen, schiefe Zaehne, Zottelbrauen und Bart
func _pikk_gesicht(h: Vector3, r: float, green: Color, deep: Color) -> void:
	var at := func(x: float, y: float, z: float) -> Vector3: return h + V(x, y, z) * r
	var fold := green.darkened(0.5)
	var white := Color("dcd8ea")
	var grey := Color("a29ab8")
	var way: Array = MIENS[mien]
	mark(SMOOTH)
	# Hinterkopf und Schaedeldach
	h_up([[h.y - 0.72 * r, 0.52 * r, 0.62 * r, deep, h.z - 0.05 * r], [h.y - 0.3 * r, 0.82 * r, 0.86 * r, [deep, green], h.z], [h.y + 0.22 * r, 0.945 * r, 0.93 * r, green, h.z], [h.y + 0.72 * r, 0.87 * r, 0.9 * r, green, h.z], [h.y + 1.0 * r, 0.58 * r, 0.62 * r, green, h.z], [h.y + 1.1 * r, 0.0, 0.0, green, h.z]], 14, {"crease": -0.3, "side": 0.2})
	var face := h_fair(h, r, green, Color("e08a3c"), {"jaw": 0.98, "nose": 0.75, "wide": 1.5, "chin": 0.13, "brow": 0.09, "cheek": 0.1, "long": 1.06, "red": 0.6})
	# Nase mit Hoecker, krumm und lang, Nasenfluegel, Warze
	var ripe := green.lerp(Color("e8603c"), 0.4)
	h_form([[at.call(0.0, 0.2, 0.86), 0.08 * r, 0.06 * r, green], [at.call(0.0, 0.07, 1.02), 0.115 * r, 0.1 * r, green], [at.call(0.02, -0.06, 1.2), 0.14 * r, 0.14 * r, [green, green.lerp(ripe, 0.6)]], [at.call(0.05, -0.2, 1.38), 0.135 * r, 0.14 * r, [green.lerp(ripe, 0.6), ripe]], [at.call(0.07, -0.34, 1.48), 0.155 * r, 0.15 * r, ripe], [at.call(0.06, -0.46, 1.51), 0.14 * r, 0.14 * r, ripe], [at.call(0.03, -0.55, 1.49), 0.08 * r, 0.09 * r, [ripe, ripe.darkened(0.1)]], [at.call(0.01, -0.6, 1.45), 0.0, 0.0, ripe.darkened(0.1)]], 8, {"fwd": Vector3.RIGHT, "crease": -0.4, "side": -0.3})
	for s: float in [-1.0, 1.0]:
		m.ball(at.call(s * 0.12 + 0.01, -0.25, 1.15), V(0.12, 0.1, 0.19) * r, green.lerp(ripe, 0.4), 7, 4)
	m.ball(at.call(-0.13, -0.06, 1.24), Vector3.ONE * 0.045 * r, deep, 5, 3)
	h_fair_eyes(face, Color("f2a81c"), Color("ffe66a"), Color("2c3a10"), white, {"dx": 0.42, "y": 0.1, "w": 0.27, "h": 0.24, "tilt": 0.12, "lw": 0.8, "bw": 0.0, "lid": 0.32, "white": Color("fff8dc"), "pupil": Color("241433"), "lashes": false})
	# Falten: Traenensaecke, Kraehenfuesse, von der Nase zum Mund
	for s: float in [-1.0, 1.0]:
		_pikk_falte(face, [Vector2(s * 0.2, -0.17), Vector2(s * 0.4, -0.25), Vector2(s * 0.63, -0.15)], 0.03, fold.lerp(green, 0.35))
		_pikk_falte(face, [Vector2(s * 0.29, -0.3), Vector2(s * 0.46, -0.44), Vector2(s * 0.53, -0.62), Vector2(s * 0.48, -0.8)], 0.036, fold)
		_pikk_falte(face, [Vector2(s * 0.7, 0.1), Vector2(s * 0.82, 0.2)], 0.028, fold.lerp(green, 0.35))
		_pikk_falte(face, [Vector2(s * 0.7, 0.02), Vector2(s * 0.84, 0.02)], 0.028, fold.lerp(green, 0.35))
	_pikk_mund(face, green.darkened(0.68))
	# Brauen: je drei Zotteln, steigen und sinken mit der Miene
	for s: float in [-1.0, 1.0]:
		var rise: float = (way[2] if mien != "denkt" or s > 0.0 else -0.3) * 0.17
		var y := func(x: float, y0: float) -> float: return y0 + rise + way[1] * (x - 0.42) * 0.3
		h_wave([at.call(s * 0.1, y.call(0.1, 0.33), 1.04), at.call(s * 0.34, y.call(0.34, 0.45), 1.08), at.call(s * 0.64, y.call(0.64, 0.46), 0.93), at.call(s * 1.0, y.call(1.0, 0.36), 0.84)], 0.095 * r, white, white, V(s * 0.3, 0.4, 1), 0.7)
		h_wave([at.call(s * 0.3, y.call(0.3, 0.47), 1.04), at.call(s * 0.6, y.call(0.6, 0.55), 0.95), at.call(s * 1.12, y.call(1.1, 0.62), 0.8)], 0.08 * r, white.lightened(0.3), grey, V(s * 0.3, 0.4, 1), 0.7)
		# Backenbart
		for i in 3:
			_pikk_zottel([at.call(s * (0.72 - 0.13 * i), -0.2 - 0.23 * i, 0.3 + 0.16 * i), at.call(s * (0.9 - 0.13 * i), -0.55 - 0.24 * i, 0.44 + 0.15 * i), at.call(s * (0.86 - 0.1 * i), -0.85 - 0.27 * i, 0.5 + 0.17 * i), at.call(s * (0.98 - 0.13 * i), -1.2 - 0.27 * i, 0.5 + 0.2 * i)], 0.15 * r, white.lerp(grey, 0.2 * i), grey, V(s, 0.1, 0.8), 0.5)
	# Spitzbart: Ansatz am Kinn, darueber Straehnen, die mittlere mit Perlen gebunden
	h_form([[at.call(0.0, -2.1, 0.88), 0.0, 0.0, grey], [at.call(0, -1.4, 0.8), 0.36 * r, 0.16 * r, grey], [at.call(0, -1.05, 0.76), 0.42 * r, 0.2 * r, grey], [at.call(0, -0.84, 0.66), 0.32 * r, 0.18 * r, grey]], 8, {"up": true, "crease": -0.3, "side": -0.2})
	for q: Array in [[-0.38, -0.8, -0.12, 0.85], [0.38, -0.8, 0.14, 0.9], [-0.27, -0.9, -0.14, 1.2], [0.28, -0.9, 0.16, 1.1], [-0.15, -0.94, 0.02, 1.5], [0.16, -0.95, 0.04, 1.42], [-0.07, -0.9, -0.12, 1.25], [0.09, -0.9, 0.12, 1.3]]:
		_pikk_zottel([at.call(q[0] * 0.9, q[1] + 0.04, 0.72), at.call(q[0] * 1.3, q[1] - 0.3 * q[3], 1.05), at.call(q[0] * 1.0 + q[2] * 0.4, q[1] - 0.7 * q[3], 1.04), at.call(q[0] * 0.7 + q[2] * 1.3, q[1] - 1.08 * q[3], 1.14)], 0.125 * r, white.lerp(grey, 0.0 if q[0] > 0.0 else 0.35), grey, V(q[0], 0.1, 1), 0.6)
	_pikk_zottel([at.call(0.0, -0.92, 0.98), at.call(0.03, -1.3, 1.17), at.call(-0.03, -1.8, 1.15), at.call(0.02, -2.25, 1.17), at.call(-0.04, -2.7, 1.2)], 0.14 * r, white.lightened(0.25), white, V(0, 0.1, 1), 0.65)
	mark()
	for i in 2:
		var c: Vector3 = at.call(0.0, -2.0 - 0.17 * i, 1.16)
		m.tube([c + V(0, 0.018, 0), c, c - V(0, 0.018, 0)], [0.024, 0.031, 0.024], GOLD if i else Color("4ad0c0"), 7)


## Feine Hautfalte, folgt der Woelbung
func _pikk_falte(face: Dictionary, pts: Array, w: float, col: Color, lift := 0.026) -> void:
	var n := (pts.size() - 1) * 3
	var line := []
	var wide := []
	for i in n + 1:
		var a := mini(i / 3, pts.size() - 2)
		line.append((pts[a] as Vector2).cubic_interpolate(pts[a + 1], pts[maxi(a - 1, 0)], pts[mini(a + 2, pts.size() - 1)], i / 3.0 - a))
		wide.append(w * sin(PI * lerpf(0.06, 0.98, float(i) / n)))
	h_line(face, line, wide, lift, col)


## Haarzottel: schmal am Ansatz, voll in der Mitte, laeuft spitz aus
func _pikk_zottel(pts: Array, w: float, col: Color, tip: Color, out: Vector3, flat := 0.5, sides := 5) -> void:
	var n := pts.size() - 1
	var rings := []
	for i in n * 2 + 1:
		var a := mini(i / 2, n - 1)
		var t := float(i) / (n * 2)
		var b := w * lerpf(0.3, 1.0, smoothstep(0.0, 0.3, t)) * pow(1.0 - t, 0.62)
		rings.append([(pts[a] as Vector3).cubic_interpolate(pts[a + 1], pts[maxi(a - 1, 0)], pts[mini(a + 2, n)], i / 2.0 - a), b, b * flat, col.lerp(tip, t * t)])
	h_form(rings, sides, {"fwd": out, "crease": -0.2, "side": 0.25})


## Breiter schiefer Mund: Winkel, Oeffnung, Breite, schief. Drei Zaehne stehen krumm, einer ist aus Gold
func _pikk_mund(face: Dictionary, line: Color) -> void:
	var way: Array = {"": [0.07, 0.05, 1.0, 0.035], "froh": [0.12, 0.17, 1.12, 0.02], "zorn": [-0.07, 0.1, 1.0, 0.0], "trauer": [-0.09, 0.0, 0.8, 0.0], "staunt": [0.0, 0.2, 0.55, 0.0], "denkt": [0.02, 0.0, 0.85, 0.06]}[mien]
	var w: float = 0.4 * way[2]
	var y := -0.68
	var gap: float = way[1]
	var es := [-1.0, -0.6, -0.25, 0.0, 0.25, 0.6, 1.0]
	var up := es.map(func(e: float) -> Vector2: return Vector2(e * w, y + way[0] * e * e + way[3] * e + 0.02))
	var low := es.map(func(e: float) -> Vector2: return Vector2(e * w * 0.97, y + way[0] * e * e + way[3] * e - gap * sqrt(1.0 - e * e) - 0.01))
	if gap > 0.0:
		var mid := range(7).map(func(i: int) -> Vector2: return (up[i] + low[i]) * 0.5)
		h_line(face, mid, range(7).map(func(i: int) -> float: return up[i].y - low[i].y), 0.03, Color("4a1024"))
		if gap > 0.12:
			h_line(face, low.slice(1, 6).map(func(q: Vector2) -> Vector2: return q + Vector2(0, gap * 0.22)), [0.0, gap * 0.4, gap * 0.42, gap * 0.4, 0.0], 0.036, Color("c8506a"))
	h_line(face, low, [0.0, 0.05, 0.065, 0.065, 0.065, 0.05, 0.0], 0.045, (k.c[face.from] as Color).lerp(Color("b86a50"), 0.35))
	h_line(face, up, [0.02, 0.045, 0.045, 0.042, 0.045, 0.045, 0.02], 0.05, line)
	var tall := 0.11 if gap > 0.0 else 0.07
	for q: Array in [[-0.62, 1.0, 0.045, BONE], [0.52, 1.0, 0.055, BONE], [-0.22, -1.0, 0.05, BONE], [0.24, -1.0, 0.04, GOLD]]:
		if q[1] < 0.0 and gap < 0.04:
			continue
		var c := Vector2(q[0] * w, y + way[0] * q[0] * q[0] + way[3] * q[0] + (0.012 if q[1] < 0.0 else -gap * sqrt(1.0 - q[0] * q[0])))
		var lean := 0.02 if q[0] > 0.0 else -0.012
		h_patch(face, [c + Vector2(-q[2], 0), c + Vector2(-q[2] * 0.6 + lean, q[1] * tall * 0.8), c + Vector2(lean * 1.4, q[1] * tall), c + Vector2(q[2] * 0.7 + lean, q[1] * tall * 0.7), c + Vector2(q[2], 0)], 0.06, q[3])


## Ohren mit Ringen, gewebtes Stirnband, Federhaube und lila Schopf
func _pikk_haube(h: Vector3, r: float, red: Color, plum: Color, pink: Color) -> void:
	var at := func(x: float, y: float, z: float) -> Vector3: return h + V(x, y, z) * r
	var green := Color("a6e030")
	var deep := Color("6aa81e")
	var sky := Color("4ad0c0")
	for s: float in [-1.0, 1.0]:
		mark(SMOOTH)
		# Ohrmuschel: hinten gewoelbt, vorn mit Rand und eingesenkter Hoehle
		var way := [V(0.78, 0.02, 0.0), V(1.15, 0.06, -0.1), V(1.65, 0.22, -0.25), V(2.15, 0.5, -0.42), V(2.62, 0.86, -0.55)]
		var wide := [0.24, 0.5, 0.55, 0.33, 0.0]
		var pt := func(i: int, y: float, z: float) -> Vector3: return at.call(s * way[i].x - s * y * wide[i] * 0.35, way[i].y + y * wide[i], way[i].z + z)
		var grid := []
		for i in 5:
			grid.append([[1.0, 0.0], [0.72, 0.09], [0.45, -0.02], [-0.1, -0.08], [-0.6, -0.02], [-0.8, 0.07], [-1.0, -0.02], [-0.4, -0.2], [0.4, -0.2]].map(func(q: Array) -> Vector3: return pt.call(i, q[0], q[1] * (1.0 if i < 4 else 0.0))))
		var rose := Color("d8708c")
		var tone := func(i: int, j: int, _p: Vector3, _c: Color) -> Color:
			return (rose.darkened(0.12) if j == 3 else rose.lerp(green, 0.3)) if j in [2, 3, 4] and i < 4 else (green.lerp(deep, 0.6) if i == 4 or j in [7, 8] else green)
		if s < 0.0:
			for row: Array in grid:
				row.reverse()
			tone = func(i: int, j: int, _p: Vector3, _c: Color) -> Color:
				return (rose.darkened(0.12) if j == 5 else rose.lerp(green, 0.3)) if j in [4, 5, 6] and i < 4 else (green.lerp(deep, 0.6) if i == 4 or j in [0, 1] else green)
		h_mesh(grid, [green, green, green, green], true, 0.2, 0.3, tone)
		mark()
		for q: Array in [[1.3, -0.44, -0.1, 0.17], [1.72, -0.36, -0.22, 0.13]]: # Ringe im Ohrlaeppchen
			var c: Vector3 = at.call(s * q[0], q[1] - q[3] * 0.6, q[2])
			var ring := range(9).map(func(i: int) -> Vector3: return c + V(sin(i * TAU / 8), cos(i * TAU / 8), 0) * float(q[3]) * r)
			m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.009), GOLD, 3, false)
		var bone: Vector3 = at.call(s * 1.3, -0.72, -0.1)
		h_form([[bone + V(0, 0.01, 0), 0.012, 0.012, sky], [bone - V(0, 0.02, 0), 0.02, 0.02, sky], [bone - V(0, 0.04, 0), 0.014, 0.014, BONE], [bone - V(0, 0.07, 0), 0.018, 0.016, BONE], [bone - V(0, 0.12, 0), 0.0, 0.0, BONE]], 5)
	# Stirnband: Saum, Rautenmuster, Stein in Goldfassung
	h_up([[h.y + 0.5 * r, 0.995 * r, 1.0 * r, GOLD.darkened(0.1), h.z], [h.y + 0.545 * r, 0.995 * r, 1.0 * r, red, h.z], [h.y + 0.75 * r, 0.93 * r, 0.955 * r, GOLD.darkened(0.1), h.z], [h.y + 0.795 * r, 0.9 * r, 0.925 * r, GOLD, h.z], [h.y + 0.8 * r, 0.8 * r, 0.8 * r, red, h.z]], 16)
	for i in range(1, 16):
		var a := i * TAU / 16 + TAU / 32 * 0.0
		z_gem(at.call(sin(a) * 0.965, 0.65, cos(a) * 0.985), V(sin(a), 0.25, cos(a)).normalized(), 0.02, [sky, WHITE, GOLD][i % 3], 1.3)
	m.disc(at.call(0, 0.64, 1.02), V(0, 0.2, 1), 0.052, 0.052, GOLD, 8)
	z_gem(at.call(0, 0.64, 1.03), V(0, 0.2, 1).normalized(), 0.036, glow(sky), 1.1, 6)
	# Haube: hinten grosse, davor kleine Federn
	for i in 7:
		var e := (i - 3) / 3.0
		var a := e * 1.35
		var c: Vector3 = at.call(sin(a) * 0.86, 0.7, cos(a) * 0.72 + 0.05)
		var tall := 0.42 - absf(e) * 0.13
		_pikk_feder(c, c + V(sin(a) * 0.62, 1, -0.2).normalized() * tall, 0.062, V(sin(a) * 0.5, 0.1, 1), [sky, WHITE, sky, pink, sky, WHITE, sky][i], [plum, sky, plum, plum, plum, sky, plum][i], V(-sin(a) * 0.02, 0, 0.03), GOLD if i == 3 else Color(0, 0, 0, 0))
	for i in 6:
		var a := (i - 2.5) * 0.4
		var c: Vector3 = at.call(sin(a) * 0.9, 0.7, cos(a) * 0.86 + 0.02)
		h_leaf(c, c + V(sin(a) * 0.5, 1, 0.12).normalized() * 0.15, 0.036, V(sin(a) * 0.5, 0, 1), WHITE if i % 2 else red.lightened(0.15), plum, 0.55, 0.3)
	for s: float in [-1.0, 1.0]: # zwei Federn haengen hinter den Ohren
		_pikk_feder(at.call(s * 0.86, 0.6, -0.3), at.call(s * 1.12, -0.75, -0.62), 0.05, V(s, 0, -0.3), WHITE, pink, V(s * 0.03, 0, -0.02))
	mark(SMOOTH)
	for i in 5: # Schopf
		var u := i / 4.0
		var c: Vector3 = at.call(0.08 if i % 2 else -0.08, 0.98 - u * u * 0.6, 0.0 - u * 0.86)
		h_wave([c, c + V(0, 0.13 - u * 0.05, -0.05 - 0.05 * u), c + V(0.02 if i % 2 else -0.02, 0.2 - u * 0.12, -0.15 - u * 0.04)], 0.07, plum, pink, V(1, 0, 0), 0.6)
	mark()


## Tiefviolett, weisses Haar, Hornschultern, dunkler Bogen. Krone, Haar, Gesichtstuch und Schulterdorne wechseln.
func _darkelf() -> void:
	var violet := Color("7220d6")
	var deep := Color("421690")
	var lilac := Color("b850ff")
	var pink := glow(Color("ff4ae0"))
	var skin := Color("b09ae0")
	var iron := Color("56517a")
	hip = 0.86
	mark(CLOTH)
	for s: float in [-1.0, 1.0]:
		limb_leg(s, 0.1, 0.088, deep, NIGHT.lightened(0.14), NIGHT.lightened(0.05), 0.06 if s < 0 else -0.05)
	# Rock in langen Spitzen, Schuppenbrust, leuchtender Guertel
	up([[0.46, 0.29, 0.255, deep, 0, 0.17], [0.8, 0.205, 0.175, violet, 0, 0.05], [1.01, 0.155, 0.13, violet]], seg(8, 12))
	m.bumps = [[V(0.08, 1.27, 0.15), 0.1, V(0, 0, 0.03)], [V(-0.08, 1.27, 0.15), 0.1, V(0, 0, 0.03)]]
	up([[1.01, 0.155, 0.13, iron], [1.15, 0.18, 0.145, iron], [1.29, 0.215, 0.16, iron], [1.42, 0.16, 0.12, deep], [1.46, 0.09, 0.09, deep]], 8)
	m.bumps = []
	mark(SOFT)
	up([[1.0, 0.172, 0.147, Color("e040d0")], [1.055, 0.17, 0.145, Color("e040d0")]], seg(6, 8))
	mark()
	for i in 3: # Spitzen aus hellem Metall laufen auf der Brust zusammen
		m._flat([V(-0.12 + i * 0.03, 1.37 - i * 0.085, 0.15 + i * 0.004), V(0.12 - i * 0.03, 1.37 - i * 0.085, 0.15 + i * 0.004), V(0, 1.27 - i * 0.085, 0.192 - i * 0.006)], V(0, 0.1, 1), lilac if i % 2 == 0 else EDGE)
	m.disc(V(0, 1.03, 0.158), Vector3.BACK, 0.05, 0.05, pink, 4)
	mark(CLOTH)
	cape(1.52, 0.2, 0.27, 0.48, 0.85, violet, lilac, 0.56, seg(8, 10), 0.0, 0.18)
	m.panel([[V(0, 1.4, -0.01), 0.2, 0.17, deep], [V(0, 1.6, -0.05), 0.2, 0.17, lilac]], PI * 0.5, PI * 1.5, 5, 0.02)
	mark(SOFT)
	arm_on()
	var g := V(-0.31, 1.1, 0.26)
	var ad := V(0.1, 0.9, 0.42).normalized()
	limb_arm(-1, V(-0.23, 1.36, 0), V(-0.37, 1.14, -0.02), g, 0.075, violet, NIGHT.lightened(0.14), skin, ad, 1.0, false)
	mark()
	m.tube([V(-0.31, 1.1, 0.28) - ad * 0.3, V(-0.31, 1.1, 0.28) + ad * 0.5], [0.016, 0.016], NIGHT.lightened(0.1), 3, false)
	leaf(V(-0.31, 1.1, 0.28) + ad * 0.48, ad, 0.17, 0.052, pink)
	off()
	mark(SOFT)
	var bd := V(0.42, 0.86, 0.28).normalized()
	limb_arm(1, V(0.23, 1.36, 0), V(0.39, 1.22, 0.06), V(0.46, 1.16, 0.32), 0.075, violet, NIGHT.lightened(0.14), skin, bd, 1.0, false)
	mark()
	var bo := V(0.55, -0.45, 0.6).normalized()
	bow(V(0.47, 1.16, 0.35), bd, bo, 0.95, NIGHT.lightened(0.14), lilac, pink, 0.05)
	for s: float in [-1.0, 1.0]: # Dorne am Bogen
		var c := V(0.47, 1.16, 0.35) + bd * s * 0.48 - bo * 0.06
		lock(c, c + bo * 0.14 + bd * s * 0.07, 0.035, iron, EDGE)
	quiver(V(0.13, 0.98, -0.3), V(-0.11, 1.42, -0.31), 0.075, NIGHT.lightened(0.18), lilac, Color("ff8af0"), 3)
	mark(METAL)
	for s: float in [-1.0, 1.0]:
		plated(s, V(s * 0.255, 1.45, 0), V(0.155, 0.12, 0.155), [iron, deep], lilac, 0.42)
		m.horn(V(s * 0.3, 1.5, 0), V(s * 0.45, 1.62, -0.03), V(s * 0.5, 1.88, -0.1), 0.06, EDGE, 4)
	mark(METAL, 2, 4)
	for s: float in [-1.0, 1.0]:
		m.horn(V(s * 0.36, 1.45, 0.02), V(s * 0.5, 1.5, 0.02), V(s * 0.6, 1.64, -0.02), 0.04, EDGE, 4)
	mark(SOFT)
	var h := V(0, 1.7, 0.03)
	var r := 0.147
	skull(h, r, skin, Color("8a1070"), 0.86)
	for s: float in [-1.0, 1.0]:
		m.loft([[h + V(s * 0.12, -0.02, 0.03), 0.035, 0.05, skin], [h + V(s * 0.25, 0.05, 0.0), 0.02, 0.04, skin], [h + V(s * 0.39, 0.15, -0.06), 0, 0, skin]], 4, false, Vector3.BACK, 0, TAU, 0, false)
	mark()
	eyes(h + V(0, 0.07, 1.02) * r, 0.36 * r, 0.17 * r, 0.12 * r, pink, 0.3, 0.45)
	# Gesichtstuch oder gemalte Striche
	mark(CLOTH, 1, 4)
	m.panel([[h + V(0, -1.02, 0.26) * r, 0.42 * r, 0.52 * r, deep], [h + V(0, -0.5, 0.12) * r, 0.86 * r, 0.96 * r, deep], [h + V(0, -0.12, 0.08) * r, 0.96 * r, 1.12 * r, violet]], -1.35, 1.35, seg(4, 6), 0.006, false)
	mark(PLAIN, 1, 2)
	for s: float in [-1.0, 1.0]:
		m._flat([h + V(s * 0.32, -0.08, 1.02) * r, h + V(s * 0.5, -0.08, 0.95) * r, h + V(s * 0.4, -0.6, 0.86) * r], V(s * 0.3, 0, 1), lilac)
	mark(SOFT)
	var hair := Color("f4eeff")
	hood(h, r, hair, [[h + V(0, -0.22, -0.04), 0.172, 0.175, hair]], 0.85)
	for s: float in [-1.0, 1.0]:
		lock(h + V(s * 0.09, 0.1, 0.13), h + V(s * 0.155, -0.28, 0.12), 0.05, hair, hair.darkened(0.12))
	mark(SOFT, 0, 4)
	m.panel([[h + V(0, -0.22, -0.04), 0.172, 0.175, hair], [h + V(0, -0.45, -0.1), 0.17, 0.2, hair, 0, 0.1], [h + V(0, -0.72, -0.16), 0.1, 0.17, hair.darkened(0.15), 0, 0.16]], 1.5, TAU - 1.5, seg(4, 6), 0.0, false)
	mark(SOFT, 0, 5)
	m.tube([h + V(0, 0.12, -0.14), h + V(0, 0.14, -0.28), h + V(-0.03, -0.25, -0.34), h + V(-0.06, -0.62, -0.38)], [0.05, 0.075, 0.07, 0.0], [lilac, hair, hair, hair.darkened(0.15)], 5, false)
	# Dornenkrone
	mark()
	for i in 5:
		var a := (i - 2) * 0.55
		var c := h + V(sin(a) * 0.155, 0.07, cos(a) * 0.155)
		lock(c, c + V(sin(a) * 0.09, 0.26 - absf(i - 2) * 0.05, cos(a) * 0.04), 0.045, iron, lilac)
	if fine:
		m.panel([[h + V(0, 0.05, 0), 0.168, 0.172, iron], [h + V(0, 0.09, 0), 0.168, 0.172, iron.lightened(0.15)]], -1.6, 1.6, 6, 0.006, false)
	m.disc(h + V(0, 0.075, 0.185), V(0, 0.2, 1), 0.026, 0.035, pink, 4)


## Glatte Haarbahn mit schraegem Schnitt: ueberall gleich breit, am Ende cut lang ausgezogen
func _ysmeth_bahn(pts: Array, w: float, col: Color, tip: Color, out: Vector3, cut: Vector3, flat := 0.3, root := 0.6) -> void:
	var n := pts.size() - 1
	var rings := []
	for i in n * 2 + 1:
		var a := mini(i / 2, n - 1)
		var p: Vector3 = (pts[a] as Vector3).cubic_interpolate(pts[a + 1], pts[maxi(a - 1, 0)], pts[mini(a + 2, n)], i / 2.0 - a)
		var t := i / (n * 2.0)
		var b := w * lerpf(root, 1.0, minf(t * 3.0, 1.0))
		rings.append([p, b, b * flat, col.lerp(tip, t * t)])
	rings.append([pts[n] + cut, w * 0.12, w * 0.1, tip])
	h_form(rings, 6, {"fwd": out, "crease": -0.2, "side": 0.25})


## Schmale Mondsichel mit Grat, offen nach oben (y)
func _ysmeth_sichel(mid: Vector3, x: Vector3, y: Vector3, r: float, w: float, many: int, col: Color, dark: Color) -> void:
	var n := x.cross(y).normalized()
	var at := func(i: int) -> Array:
		var a := lerpf(deg_to_rad(158), deg_to_rad(382), float(i) / many)
		var p := x * cos(a) + y * sin(a)
		var b := w * sin(float(i) / many * PI)
		return [mid + p * r, mid + p * (r - b * 0.45) + n * b * 0.35, mid + p * (r - b), p]
	for i in many:
		var a: Array = at.call(i)
		var b: Array = at.call(i + 1)
		m._flat([a[0], b[0], b[1], a[1]], (n + a[3] * 0.6).normalized(), col)
		m._flat([a[1], b[1], b[2], a[2]], (n - a[3] * 0.6).normalized(), dark)
		m._flat([a[0], b[0], b[2], a[2]], -n, dark)


## Schulterstueck: drei Lagen Silber, dunkle Einlage, darueber eine Sichelklinge
func _ysmeth_schulter(s: float, silver: Color, shine: Color, deep: Color, moon: Color) -> void:
	var tilt := -s * 0.45
	var low := Basis(Vector3.BACK, tilt) * V(s * 0.003, -0.044, 0)
	h_plate(V(s * 0.25, 1.476, 0) + low * 2.0, V(0.132, 0.105, 0.142), tilt, shine, silver, 8)
	h_plate(V(s * 0.25, 1.476, 0) + low, V(0.13, 0.105, 0.14), tilt, deep, silver, 8)
	h_plate(V(s * 0.25, 1.476, 0), V(0.128, 0.105, 0.138), tilt, silver, shine, 8)
	# Zacken, die ueber die unteren Lagen fallen
	var b := Basis(Vector3.BACK, tilt)
	for i in 3:
		var a := s * (0.3 + i * 0.55)
		var o: Vector3 = b * V(sin(a), 0, cos(a))
		var at: Vector3 = V(s * 0.25, 1.476, 0) + b * V(sin(a) * 0.132, 0.0, cos(a) * 0.142)
		h_leaf(at, at + o * 0.024 - b.y * 0.075, 0.024, o + b.y * 0.2, silver, shine, 0.3, 0.3)
		z_gem(at + o * 0.008, o, 0.011, moon, 1.3)
	# nach oben geschwungene Klinge
	var root := V(s * 0.285, 1.56, -0.01)
	h_form([[root + V(-s * 0.03, -0.03, 0), 0.02, 0.05, shine], [root + V(s * 0.05, 0.03, 0), 0.017, 0.042, silver], [root + V(s * 0.115, 0.1, -0.01), 0.012, 0.028, silver], [root + V(s * 0.14, 0.19, -0.02), 0.0, 0.0, WHITE]], 4, {"fwd": Vector3.BACK})
	z_gem(V(s * 0.265, 1.545, 0.088), V(s * 0.3, 0.7, 0.7).normalized(), 0.026, Color("ff5aa8"), 1.3)


## Glattes Haar mit tiefem Seitenscheitel: kinnlang geschnittene Schlaefen, lange Bahnen vorn und hinten, Monddiadem
func _ysmeth_haar(h: Vector3, r: float, silver: Color, shine: Color, moon: Color, rose: Color) -> void:
	var hair := Color("b6b6da")
	var dusk := Color("7e84be")
	var glint := Color("d2d2ec")
	var steel := Color("6f7ccc")
	h_up([[h.y - 0.75 * r, 0.82 * r, 0.62 * r, dusk, h.z - 0.5 * r], [h.y - 0.1 * r, 1.03 * r, 0.86 * r, hair, h.z - 0.24 * r], [h.y + 0.5 * r, 1.08 * r, 1.0 * r, hair, h.z - 0.12 * r]], 12, {"a0": 1.35, "a1": TAU - 1.35, "crease": -0.2, "side": 0.4, "lining": dusk.darkened(0.35)})
	h_up([[h.y + 0.5 * r, 1.08 * r, 1.0 * r, hair, h.z - 0.12 * r], [h.y + 0.84 * r, 0.93 * r, 0.95 * r, hair, h.z - 0.08 * r], [h.y + 1.1 * r, 0.56 * r, 0.62 * r, hair, h.z - 0.06 * r], [h.y + 1.2 * r, 0.0, 0.0, hair, h.z - 0.06 * r]], 14, {"crease": -0.2, "side": 0.3})
	# Hinten: gerade Bahnen, die auf dem Umhang aufliegen
	var c := [1.485, 0.12, Vector2(0.2, 0.15), Vector2(0.62, 0.59), PI * 0.56, TAU - PI * 0.56, 8, 0.0, 0.12]
	for i in 9:
		var a := PI + (i - 4) * 0.27
		var q := V(sin(a), 0, cos(a))
		var low := 0.4 - 0.026 * absf(i - 4)
		var b := PI + (i - 4) * 0.13
		_ysmeth_bahn([h + V(0, 0.45 * r, -0.012) + q * 0.97 * r, h + V(0, -0.5 * r, -0.03) + q * 1.02 * r, h + V(0, -1.15 * r, -0.05) + q * 1.25 * r, z_cape_at(c, 0.09, b, 1.0, 0.022), z_cape_at(c, low * 0.6, b, 1.0, 0.024), z_cape_at(c, low, b * 0.96 + PI * 0.04, 1.0, 0.02)], 0.05, hair if i % 2 else hair.lerp(dusk, 0.4), dusk.lerp(hair, 0.3), q, V(0, -0.03, 0) + q * 0.008, 0.26)
	var at := func(x: float, y: float, z: float) -> Vector3: return h + V(x, y, z) * r
	# grosse Welle vom Scheitel quer ueber die Stirn
	h_wave([at.call(0.4, 1.02, 0.5), at.call(0.2, 0.95, 0.86), at.call(-0.3, 0.8, 0.98), at.call(-0.78, 0.5, 0.78), at.call(-1.02, 0.05, 0.42), at.call(-1.04, -0.45, 0.2)], 0.27 * r, glint, hair, V(-0.4, 0.5, 1), 0.32)
	h_wave([at.call(0.4, 1.12, 0.25), at.call(0.0, 1.1, 0.62), at.call(-0.55, 0.92, 0.66), at.call(-1.05, 0.5, 0.3), at.call(-1.1, -0.1, 0.12)], 0.28 * r, hair, dusk, V(-0.6, 0.7, 0.6), 0.35)
	h_wave([at.call(0.38, 1.02, 0.52), at.call(0.56, 0.86, 0.8), at.call(0.84, 0.5, 0.7), at.call(1.02, 0.05, 0.42), at.call(1.04, -0.45, 0.2)], 0.24 * r, glint, hair, V(0.6, 0.4, 1), 0.32)
	h_wave([at.call(0.42, 1.12, 0.25), at.call(0.72, 0.92, 0.42), at.call(1.06, 0.48, 0.28), at.call(1.1, -0.1, 0.1)], 0.27 * r, hair, dusk, V(0.8, 0.6, 0.4), 0.35)
	for s: float in [-1.0, 1.0]:
		# Schlaefenbahn, auf Kinnhoehe schraeg geschnitten
		_ysmeth_bahn([at.call(s * 0.94, 0.42, 0.52), at.call(s * 1.05, 0.0, 0.5), at.call(s * 1.07, -0.5, 0.5), at.call(s * 1.04, -0.92, 0.52)], 0.13 * r, glint, hair, V(s * 0.55, 0.1, 1), V(-s * 0.05, -0.3, 0.06) * r, 0.35)
		# lange Bahnen vor der Schulter
		_ysmeth_bahn([at.call(s * 1.0, 0.1, 0.18), at.call(s * 1.1, -0.8, 0.22), at.call(s * 1.06, -1.6, 0.72), at.call(s * 0.98, -2.5, 1.2), at.call(s * 0.92, -3.7, 1.22), at.call(s * 0.98, -4.7, 1.12)], 0.2 * r, hair, dusk, V(s * 0.35, 0.1, 1), V(-s * 0.1, -0.5, 0.0) * r, 0.3)
		_ysmeth_bahn([at.call(s * 1.04, 0.1, 0.0), at.call(s * 1.16, -0.8, 0.08), at.call(s * 1.26, -1.5, 0.6), at.call(s * 1.24, -2.4, 1.08), at.call(s * 1.18, -3.3, 1.14), at.call(s * 1.22, -4.0, 1.04)], 0.15 * r, hair.lerp(dusk, 0.45), dusk, V(s * 0.6, 0.1, 1), V(-s * 0.1, -0.4, 0.0) * r, 0.35)
	mark()
	# Diadem: feiner Reif, der zur Stirn hin faellt, Kettchen, stehende Sichel mit Stein
	var on := func(a: float, y: float, lift: float) -> Vector3:
		var rr := sqrt(maxf(1.0 - pow(y * 0.74, 2.0), 0.0)) * 1.36 + lift
		return h + V(sin(a) * rr, y, cos(a) * rr * 0.93 - 0.05) * r
	var ring := range(15).map(func(i: int) -> Vector3:
		var a := (i - 7) / 7.0
		return on.call(a * 1.5, 0.63 + 0.04 * a * a, -0.05 * maxf(0.0, 1.0 - absf(a) * 3.0) - 0.05 * a * a + 0.13 * exp(-pow((a + 0.4) / 0.2, 2.0))))
	m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.007), steel, 4, false)
	for i: int in [3, 5, 9, 11]:
		z_gem(ring[i] + ((ring[i] as Vector3) - h).normalized() * 0.004, ((ring[i] as Vector3) - h).normalized(), 0.011, moon, 1.3)
	for s: float in [-1.0, 1.0]:
		for i in 2: # Zacken, zur Mitte hin hoeher
			var p: Vector3 = ring[7 + int(s) * (2 + 2 * i)]
			var n := (p - h).normalized()
			h_leaf(p, p + V(0, 0.062 - 0.018 * i, 0) - n * 0.008, 0.013, n, steel, steel, 0.35, 0.35)
	var top: Vector3 = ring[7]
	_ysmeth_sichel(top + V(0, 0.058, 0.006), Vector3.RIGHT, V(0, 1, -0.12).normalized(), 0.056, 0.028, 10, steel, steel.darkened(0.25))
	z_gem(top + V(0, 0.062, 0.006), V(0, 0.1, 1).normalized(), 0.015, rose, 1.5)
	z_gem(top + V(0, -0.028, 0.0), V(0, 0.1, 1).normalized(), 0.013, moon, 1.9)


## Ysmeth Halblicht: Nachtblau und Silber, der halbe Mond hinter dem Kopf, langes glattes Silberhaar
func _ysmeth() -> void:
	var blue := Color("23308c")
	var deep := Color("141a4e")
	var silver := Color("d3daf4")
	var moon := glow(Color("bfe4ff"))
	var skin := Color("b9a0e6")
	var rose := Color("ff5ab8")
	var shine := Color("7f8fd8")
	var plum := Color("4c2a78")
	hip = 0.86
	for s: float in [-1.0, 1.0]:
		h_leg(s, 0.1, 0.088, NIGHT, silver, shine, 0.07 if s < 0 else -0.05, 0.2, 0.75, silver.darkened(0.12), 5)
	# Langes Kleid mit Silbersaum, darueber ein vorn offener Ueberrock
	h_up([[0.41, 0.345, 0.295, silver, 0, 0.07], [0.475, 0.33, 0.28, [blue.darkened(0.15), blue], 0, 0.07], [1.0, 0.158, 0.134, blue]], 14, {"side": 0.8})
	h_up([[0.55, 0.372, 0.322, silver, 0, 0.05], [0.575, 0.366, 0.316, [deep, deep.lightened(0.06)], 0, 0.05], [0.8, 0.268, 0.23, deep, 0, 0.03], [1.01, 0.172, 0.146, deep]], 12, {"side": 0.8, "a0": 0.62, "a1": TAU - 0.62, "lining": blue.darkened(0.4)})
	for s: float in [-1.0, 1.0]: # Silberkante des Ueberrocks
		var p := []
		var ns := []
		for e: Array in [[0.55, 0.372, 0.322], [0.8, 0.268, 0.23], [1.01, 0.172, 0.146]]:
			p.append(V(s * sin(0.62) * e[1], e[0], cos(0.62) * e[2] + 0.008))
			ns.append(V(s * 0.45, 0.2, 1).normalized())
		m.strip(p, ns, 0.024, silver)
	# Enges Mieder, silberner Kragen, Halsband
	m.bumps = [[V(0.075, 1.275, 0.15), 0.085, V(0, 0, 0.03)], [V(-0.075, 1.275, 0.15), 0.085, V(0, 0, 0.03)]]
	h_up([[1.0, 0.178, 0.153, silver], [1.045, 0.168, 0.145, deep], [1.16, 0.182, 0.147, blue.darkened(0.25)], [1.3, 0.204, 0.15, blue.darkened(0.25)], [1.375, 0.188, 0.132, silver], [1.39, 0.18, 0.126, skin], [1.445, 0.12, 0.09, skin], [1.485, 0.066, 0.068, skin], [1.525, 0.056, 0.06, silver], [1.55, 0.056, 0.06, skin], [1.6, 0.054, 0.058, skin]], 12, {"crease": 0.3})
	m.bumps = []
	for s: float in [-1.0, 1.0]:
		m.strip([V(s * 0.012, 1.06, 0.153), V(s * 0.05, 1.18, 0.166), V(s * 0.1, 1.29, 0.182), V(s * 0.12, 1.375, 0.122)], [V(0, 0, 1), V(s * 0.2, 0, 1), V(s * 0.3, 0, 1), V(s * 0.3, 0.3, 1)], 0.013, silver)
		m.strip([V(s * 0.012, 1.08, 0.153), V(s * 0.022, 1.2, 0.161), V(s * 0.006, 1.3, 0.156)], [V(0, 0, 1), V(0, 0, 1), V(0, 0, 1)], 0.009, shine)
	h_form([[V(0, 1.03, 0.145), 0.052, 0.052, silver.darkened(0.2)], [V(0, 1.03, 0.168), 0.04, 0.04, rose], [V(0, 1.03, 0.19), 0.0, 0.0, rose]], 6, {"fwd": Vector3.UP})
	h_cape(1.485, 0.12, Vector2(0.2, 0.15), Vector2(0.62, 0.59), PI * 0.56, TAU - PI * 0.56, 8, deep, silver, NIGHT.darkened(0.2), 0.0, 0.12, 0.06)
	# Aermel: am Ellbogen faellt ein Schleier herab
	var veil := func(s: float, el: Vector3, hand: Vector3) -> void:
		var a := el.lerp(hand, 0.08)
		var b := el.lerp(hand, 0.62)
		both([a + V(0, 0.03, 0), b, b + V(s * 0.01, -0.1, -0.01), a + V(s * 0.03, -0.3, -0.04)], V(s, 0, 0.35).normalized(), blue, deep)
		m.strip([b + V(s * 0.006, 0, 0), b + V(s * 0.016, -0.1, -0.01), a + V(s * 0.036, -0.3, -0.04)], [V(s, 0, 0.35).normalized(), V(s, 0, 0.35).normalized(), V(s, 0, 0.35).normalized()], 0.016, silver)
	arm_on()
	var hand := V(-0.34, 1.16, 0.24)
	var ad := V(-0.4, 0.85, 0.34).normalized()
	h_arm(-1, V(-0.23, 1.36, 0), V(-0.4, 1.16, -0.04), hand, 0.068, deep, silver, shine, skin, ad, 6)
	veil.call(-1.0, V(-0.4, 1.16, -0.04), hand)
	h_arrow(V(-0.34, 1.16, 0.26), ad, 0.32, 0.42, silver, moon, shine, 1.3)
	off()
	part(LEFT)
	h_arm(1, V(0.23, 1.36, 0), V(0.4, 1.22, 0.06), V(0.5, 1.18, 0.32), 0.068, deep, silver, shine, skin, V(0.42, 0.86, 0.28), 6)
	veil.call(1.0, V(0.4, 1.22, 0.06), V(0.5, 1.18, 0.32))
	h_bow(V(0.51, 1.18, 0.35), V(0.42, 0.86, 0.28).normalized(), V(0.55, -0.45, 0.6).normalized(), 1.25, silver, moon, moon, 0.054)
	part(REST)
	for s: float in [-1.0, 1.0]:
		_ysmeth_schulter(s, silver, shine, deep, moon)
	part(HEAD)
	var h := V(0, 1.7, 0.03)
	var r := 0.15
	mark(SMOOTH)
	var face := h_fair(h, r, skin, Color("c07ac8"), {"jaw": 0.88, "nose": 0.95, "wide": 0.9, "cheek": 0.03, "chin": 0.03, "long": 1.03, "red": 0.7})
	# Lidschatten, dann die Augen mit dunklem Lid
	var open: float = MIENS[mien][0]
	for s: float in [-1.0, 1.0]:
		h_line(face, [Vector2(s * 0.12, 0.05), Vector2(s * 0.24, 0.15 + 0.04 * open), Vector2(s * 0.42, 0.2 + 0.05 * open), Vector2(s * 0.62, 0.22 + 0.03 * open), Vector2(s * 0.8, 0.3)], [0.02, 0.09, 0.13, 0.13, 0.0], 0.018, skin.lerp(plum, 0.55))
	var tint: Color = k.c[face.from]
	k.c[face.from] = plum.lightened(0.08)
	h_fair_eyes(face, rose, Color("ffc0ea"), Color("1c1238"), Color("33205c"), {"dx": 0.36, "y": 0.06, "w": 0.25, "h": 0.165, "tilt": 0.62, "lw": 0.8, "by": 2.25, "bw": 0.85, "lid": 0.5, "white": Color("f2ecff"), "pupil": Color("2a0c30")})
	k.c[face.from] = tint
	h_fair_mouth(face, -0.56, 0.18, Color("6e1f6a"))
	for s: float in [-1.0, 1.0]:
		var tip := h + V(s * 0.42, 0.16, -0.07)
		h_ear(h + V(s * 0.12, -0.01, 0.01), tip, 0.036, skin, skin.lerp(plum, 0.45))
		# Ohrschmuck: Ring am Rand, Kettchen, kleiner Mond mit Tropfen
		var a := h + V(s * 0.155, -0.035, 0.022)
		m.tube([a, a + V(s * 0.004, -0.04, 0.002)], [0.0035, 0.0035], silver, 3, false)
		_ysmeth_sichel(a + V(s * 0.004, -0.06, 0.004), Vector3.RIGHT, Vector3.UP, 0.026, 0.014, 6, silver, shine)
		z_gem(a + V(s * 0.004, -0.112, 0.004), Vector3.BACK, 0.011, moon, 2.0)
		var mid := (h + V(s * 0.12, -0.01, 0.01)).lerp(tip, 0.55)
		h_form([[mid - V(s * 0.006, 0, 0), 0.031, 0.013, silver], [mid + V(s * 0.006, 0.004, 0), 0.03, 0.012, silver]], 6)
	_ysmeth_haar(h, r, silver, shine, moon, rose)
	# Der halbe Mond: offen nach rechts oben, mit Grat
	var mid := h + V(0, 0.16, -0.2)
	for i in 14:
		var pts := []
		for j: int in [i, i + 1]:
			var a := deg_to_rad(100.0 + j * 225.0 / 14.0)
			var p := V(cos(a), sin(a), 0)
			var w := 0.13 * sin(j / 14.0 * PI)
			pts.append([mid + p * 0.42, mid + p * (0.42 - w * 0.4) + V(0, 0, w * 0.25), mid + p * (0.42 - w), p])
		for z: float in [1.0, -1.0]:
			for e: Array in [[0, 0.5], [1, -0.5]]:
				var n: Vector3 = (V(0, 0, z) + pts[0][3] * e[1]).normalized()
				var flip := func(q: Vector3) -> Vector3: return V(q.x, q.y, 2.0 * mid.z - 0.012 - q.z) if z < 0.0 else q
				m._flat([flip.call(pts[0][e[0]]), flip.call(pts[1][e[0]]), flip.call(pts[1][e[0] + 1]), flip.call(pts[0][e[0] + 1])], n, moon if e[0] == 0 else silver)
	_ysmeth_finery()


## Odrun Kettengrund: Schmiedin mit gluehendem Hammer, kupferne Zoepfe, Lederschuerze, gesprengte Kette am Handgelenk
func _odrun() -> void:
	var red := Color("b8382a")
	var copper := Color("d8662a")
	var hide_ := Color("7a4826")
	var hair := Color("ff7a24")
	var deep := Color("c4481a")
	var ember := glow(Color("ffb038"))
	var skin := SKIN.lerp(Color("d87a4a"), 0.18).lightened(0.16)
	hip = 0.56
	sho = 1.12
	for s: float in [-1.0, 1.0]:
		h_leg(s, 0.17, 0.135, Color("4a2c3a"), LEATHER, LEATHER.lightened(0.18), 0.06 if s < 0 else -0.04, 0.23, 0.75, IRON.lightened(0.12))
	# Kittel mit Goldsaum, breiter Guertel, kraeftiger Oberkoerper
	h_up([[0.35, 0.385, 0.315, GOLD, 0, 0.03], [0.42, 0.372, 0.302, red, 0, 0.03], [0.69, 0.29, 0.24, red]], 10, {"side": 0.8})
	m.bumps = [[V(0.12, 0.99, 0.22), 0.13, V(0, 0, 0.045)], [V(-0.12, 0.99, 0.22), 0.13, V(0, 0, 0.045)], [V(0, 1.0, -0.24), 0.09, V(0, 0, 0.03)]]
	h_up([[0.685, 0.322, 0.272, GOLD], [0.77, 0.318, 0.268, GOLD.darkened(0.1)], [0.78, 0.285, 0.24, red], [1.04, 0.335, 0.25, red], [1.15, 0.26, 0.2, red], [1.2, 0.17, 0.165, copper], [1.235, 0.12, 0.13, skin], [1.29, 0.1, 0.11, skin]], 10, {"crease": 0.6})
	m.bumps = []
	# Lederschuerze mit genaehtem Rand, Tasche und Traegern
	var line := [[V(0, 0.31, 0.02), 0.425, 0.365], [V(0, 0.58, 0.02), 0.385, 0.325], [V(0, 0.8, 0.02), 0.345, 0.285], [V(0, 1.0, 0.03), 0.345, 0.3], [V(0, 1.13, 0.02), 0.27, 0.225]]
	h_form(line.map(func(q: Array) -> Array: return [q[0], q[1], q[2], hide_.darkened(0.1) if q[0].y < 0.5 else hide_]), 6, {"up": true, "a0": -0.85, "a1": 0.85, "side": 0.6, "lining": hide_.darkened(0.4)})
	for s: float in [-1.0, 1.0]:
		m.strip(line.map(func(q: Array) -> Vector3: return q[0] + V(s * sin(0.8) * (q[1] + 0.008), 0, cos(0.8) * (q[2] + 0.008))), line.map(func(_q: Array) -> Vector3: return V(s * 0.75, 0, 0.7).normalized()), 0.045, hide_.lightened(0.22))
		m.strip([V(s * 0.17, 1.1, 0.19), V(s * 0.2, 1.21, 0.06), V(s * 0.17, 1.12, -0.2), V(s * 0.02, 0.86, -0.27), V(-s * 0.1, 0.77, -0.27)], [V(0, 0.4, 1), V(s * 0.2, 1, 0), V(0, 0.4, -1), V(0, 0, -1), V(0, 0, -1)], 0.055, hide_.darkened(0.2))
	m.strip([V(-0.24, 0.335, 0.335), V(0, 0.335, 0.395), V(0.24, 0.335, 0.335)], [V(-0.4, 0, 1).normalized(), V(0, 0, 1), V(0.4, 0, 1).normalized()], 0.04, hide_.lightened(0.22))
	k.box(V(0.15, 0.56, 0.335), V(0.17, 0.15, 0.05), hide_.lightened(0.08), Basis(Vector3.UP, 0.42) * Basis(Vector3.RIGHT, -0.13))
	pole(V(0.12, 0.6, 0.345), V(0.1, 0.72, 0.345), 0.016, WOOD) # Zange und Feile in der Tasche
	pole(V(0.19, 0.6, 0.32), V(0.21, 0.71, 0.32), 0.014, EDGE)
	h_form([[V(0, 0.74, 0.29), 0.1, 0.1, GOLD.darkened(0.15)], [V(0, 0.74, 0.335), 0.08, 0.08, GOLD], [V(0, 0.74, 0.35), 0.0, 0.0, GOLD]], 6, {"fwd": Vector3.UP})
	# Schwerer Schmiedehammer: kantiger Kopf mit Goldband, die Bahnen gluehen
	arm_on()
	var g := V(-0.5, 0.92, 0.36)
	var d := V(-0.52, 0.85, -0.02).normalized() # nach aussen, sonst liegt der Schatten im Gesicht
	h_arm(-1, V(-0.33, 1.08, 0), V(-0.54, 0.92, 0.08), g, 0.125, copper, LEATHER, GOLD, skin, d)
	m.tube([g - d * 0.42, g + d * 0.78], [0.042, 0.046], WOOD, 5, false)
	h_form([[g - d * 0.47, 0.03, 0.03, GOLD], [g - d * 0.41, 0.06, 0.06, GOLD], [g - d * 0.36, 0.045, 0.045, GOLD]], 5, {"caps": true})
	m.tube([g + d * 0.16, g + d * 0.3], [0.052, 0.052], LEATHER.darkened(0.2), 5, false)
	var top := g + d * 0.82
	var out := V(0.75, 0.1, 0.62).normalized()
	h_form([[top - out * 0.2, 0.15, 0.15, IRON], [top - out * 0.06, 0.145, 0.145, GOLD], [top - out * 0.055, 0.165, 0.165, GOLD], [top + out * 0.055, 0.165, 0.165, GOLD], [top + out * 0.06, 0.145, 0.145, IRON], [top + out * 0.2, 0.15, 0.15, IRON]], 6, {"fwd": d, "turn": PI / 6, "side": 0.8})
	for x: float in [-1.0, 1.0]:
		h_form([[top + out * x * 0.215, 0.192, 0.192, ember], [top + out * x * 0.31, 0.192, 0.192, glow(Color("ff8a20"))], [top + out * x * 0.345, 0.155, 0.155, ember]], 6, {"fwd": d, "turn": PI / 6, "side": 0.8, "caps": true})
	off()
	part(LEFT)
	var fist := V(0.48, 0.72, 0.3)
	h_arm(1, V(0.33, 1.08, 0), V(0.56, 0.9, 0.06), fist, 0.125, copper, LEATHER, GOLD, skin, V(1, 0.2, -0.2))
	# Gesprengte Kette: Schelle am Handgelenk und offene Glieder
	h_form([[V(0.5, 0.79, 0.2), 0.115, 0.115, EDGE], [V(0.495, 0.775, 0.225), 0.12, 0.12, IRON], [V(0.487, 0.755, 0.27), 0.12, 0.12, EDGE], [V(0.483, 0.745, 0.29), 0.115, 0.115, EDGE]], 7, {"fwd": Vector3.UP})
	for i in 4:
		var c := V(0.5 + 0.02 * (i % 2), 0.62 - i * 0.095, 0.33)
		var pts := []
		for j in (6 if i < 3 else 5):
			var a := TAU * j / 5.0 + 0.6
			var x := sin(a) * 0.036
			pts.append(c + V(x if i % 2 else x * 0.25, cos(a) * 0.06, x * 0.25 if i % 2 else x))
		m.tube(pts, pts.map(func(_p: Vector3) -> float: return 0.015), EDGE if i % 2 else IRON.lightened(0.15), 3, false)
	part(REST)
	for s: float in [-1.0, 1.0]:
		h_plate(V(s * 0.365, 1.155, 0), V(0.17, 0.14, 0.175), -s * 0.4, STEEL.darkened(0.08), GOLD, 6)
		m.dome(V(s * 0.4, 1.27, 0.0), V(0.03, 0.03, 0.03), GOLD, 4, 1, Basis(Vector3.BACK, -s * 0.4))
	part(HEAD)
	var h := V(0, 1.41, 0.05)
	var r := 0.18
	mark(SMOOTH)
	var face := h_fair(h, r, skin, Color("e8683c"), {"jaw": 1.28, "nose": 1.15, "wide": 1.7, "chin": 0.02, "cheek": 0.05, "brow": 0.02, "long": 0.9, "red": 0.8})
	h_fair_eyes(face, Color("d8801c"), Color("ffd060"), Color("4a1c10"), deep.darkened(0.12), {"dx": 0.37, "y": 0.04, "w": 0.215, "h": 0.185, "tilt": 0.16, "lw": 0.72, "by": 1.72, "bw": 1.75, "bl": 0.06, "lid": 0.12, "wing": 0.4, "lashes": false, "pupil": Color("2a1410")})
	h_fair_mouth(face, -0.55, 0.235, Color("c0604a"))
	for s: float in [-1.0, 1.0]:
		for q: Vector2 in [Vector2(0.3, -0.24), Vector2(0.42, -0.19), Vector2(0.53, -0.26), Vector2(0.4, -0.32)]: # Sommersprossen
			h_patch(face, [Vector2(s * q.x, q.y + 0.022), Vector2(s * q.x + 0.022, q.y), Vector2(s * q.x, q.y - 0.022), Vector2(s * q.x - 0.022, q.y)], 0.016, skin.darkened(0.28))
		h_form([[h + V(s * 0.92, -0.4, -0.02) * r, 0.05 * r, 0.08 * r, skin.darkened(0.08)], [h + V(s * 1.04, -0.1, -0.02) * r, 0.1 * r, 0.18 * r, skin], [h + V(s * 1.1, 0.2, -0.06) * r, 0.06 * r, 0.15 * r, skin], [h + V(s * 1.06, 0.34, -0.06) * r, 0.0, 0.0, skin]], 6)
	h_line(face, [Vector2(-0.72, -0.24), Vector2(-0.58, -0.29), Vector2(-0.45, -0.24)], [0.03, 0.1, 0.03], 0.024, Color("8a5640")) # Russ
	# Haar: Mittelscheitel, kraeftige Bahnen zu den Zoepfen
	h_up([[h.y - 0.7 * r, 0.8 * r, 0.7 * r, deep, h.z - 0.06], [h.y - 0.1 * r, 1.03 * r, 0.94 * r, deep, h.z - 0.036], [h.y + 0.5 * r, 1.06 * r, 1.02 * r, hair, h.z - 0.02]], 12, {"a0": 1.3, "a1": TAU - 1.3, "crease": -0.2, "side": 0.3, "lining": deep.darkened(0.4)})
	h_up([[h.y + 0.5 * r, 1.06 * r, 1.02 * r, hair, h.z - 0.02], [h.y + 0.86 * r, 0.93 * r, 0.96 * r, hair, h.z - 0.012], [h.y + 1.12 * r, 0.58 * r, 0.64 * r, hair, h.z - 0.01], [h.y + 1.22 * r, 0.0, 0.0, hair, h.z - 0.01]], 14, {"crease": -0.2, "side": 0.25})
	var wave := func(pts: Array, w: float, col: Color, end: Color, flat := 0.4) -> void:
		var mid: Vector3 = pts[pts.size() / 2]
		h_wave(pts.map(func(q: Vector3) -> Vector3: return h + q * r), w * r, col, end, V(mid.x, mid.y * 0.4, mid.z), flat)
	for s: float in [-1.0, 1.0]:
		wave.call([V(s * 0.02, 1.14, 0.62), V(s * 0.3, 0.94, 0.95), V(s * 0.74, 0.62, 0.86), V(s * 1.04, 0.12, 0.56), V(s * 1.06, -0.62, 0.36)], 0.27, hair, deep)
		wave.call([V(s * 0.03, 1.2, 0.3), V(s * 0.55, 1.05, 0.5), V(s * 0.98, 0.6, 0.38), V(s * 1.16, 0.0, 0.24), V(s * 1.07, -0.62, 0.34)], 0.29, hair.lightened(0.12), deep)
		wave.call([V(s * 0.03, 1.22, 0.0), V(s * 0.66, 1.02, -0.1), V(s * 1.08, 0.45, -0.14), V(s * 1.16, -0.15, 0.0), V(s * 1.05, -0.62, 0.32)], 0.31, hair.lerp(deep, 0.35), deep)
		wave.call([V(s * 0.1, 1.14, -0.45), V(s * 0.5, 0.82, -0.82), V(s * 0.72, 0.2, -0.92), V(s * 0.9, -0.4, -0.55), V(s * 1.0, -0.75, 0.0)], 0.3, hair, deep)
		wave.call([V(s * 0.08, 1.05, 0.8), V(s * 0.26, 0.82, 1.04), V(s * 0.6, 0.5, 1.02), V(s * 0.8, 0.22, 0.88), V(s * 0.98, 0.06, 0.92)], 0.11, hair.lightened(0.2), hair)
		wave.call([V(s * 1.02, 0.0, 0.5), V(s * 1.0, -0.5, 0.62), V(s * 0.9, -0.95, 0.74), V(s * 1.02, -1.25, 0.95)], 0.08, hair.lightened(0.2), hair, 0.6)
		# dicker Zopf mit Goldringen vor der Schulter
		var base := h + V(s * 1.06, -0.45, 0.34) * r
		var end := h_plait([base, base + V(s * 0.035, -0.13, 0.055), base + V(s * 0.055, -0.27, 0.095), base + V(s * 0.07, -0.42, 0.11), base + V(s * 0.085, -0.56, 0.09)], 0.086, 0.06, 11, hair, deep, V(s * 0.3, 0.1, 1).normalized())
		h_form([[base + V(0, 0.02, 0), 0.052, 0.05, GOLD.darkened(0.15)], [base + V(0, 0.008, 0.005), 0.064, 0.062, GOLD], [base + V(0, -0.034, 0.012), 0.064, 0.062, GOLD]], 8, {"caps": true})
		h_form([[end + V(0, 0.045, 0), 0.05, 0.05, GOLD.darkened(0.15)], [end + V(0, 0.035, 0), 0.058, 0.058, GOLD], [end - V(0, 0.015, 0), 0.058, 0.058, GOLD], [end - V(0, 0.025, 0), 0.048, 0.048, GOLD.darkened(0.15)]], 8, {"caps": true})
		z_gem(end + V(s * 0.012, 0.01, 0.058), V(s * 0.2, 0, 1).normalized(), 0.02, ember)
		for i in 3:
			var x := (i - 1) * 0.024
			h_wave([end, end + V(x * 1.3, -0.05, 0.012), end + V(x * 1.9 + s * 0.008, -0.11, 0.004), end + V(x * 1.2, -0.17 - 0.02 * (i % 2), -0.012)], 0.03, hair, deep, V(0, 0, 1), 0.65)
	mark()
	# Schutzbrille auf der Stirn: Lederband, dicke Fassungen mit Nieten, glimmende Glaeser
	h_up([[h.y + 0.66 * r, 1.17 * r, 1.2 * r, LEATHER.darkened(0.1), h.z], [h.y + 0.7 * r, 1.19 * r, 1.22 * r, LEATHER, h.z], [h.y + 0.86 * r, 1.13 * r, 1.16 * r, LEATHER, h.z]], 14)
	for x: float in [-1.0, 1.0]:
		var at := h + V(x * 0.078, 0.15, 0.178)
		var n := V(x * 0.25, 0.25, 1).normalized()
		var u := n.cross(Vector3.UP).normalized()
		mark(SMOOTH)
		h_form([[at, 0.066, 0.06, GOLD.darkened(0.3)], [at + n * 0.012, 0.07, 0.064, GOLD.darkened(0.1)], [at + n * 0.045, 0.068, 0.062, GOLD], [at + n * 0.056, 0.058, 0.053, GOLD.lightened(0.2)], [at + n * 0.054, 0.046, 0.042, LEATHER.darkened(0.45)], [at + n * 0.044, 0.044, 0.04, Color("a83208")], [at + n * 0.054, 0.0, 0.0, Color("e0701c")]], 10, {"fwd": Vector3.UP})
		mark()
		for i in 5:
			var o := u * sin(i * TAU / 5 + 0.3) + u.cross(n) * cos(i * TAU / 5 + 0.3)
			z_gem(at + n * 0.054 + o * 0.056, n, 0.009, WHITE)
		m.disc(at + n * 0.0565, n, 0.043, 0.04, LEATHER.darkened(0.4), 10)
		m.disc(at + n * 0.058, n, 0.037, 0.034, Color("d8480e"), 10)
		for q: Array in [[Vector2(-0.35, 0.4), 0.012], [Vector2(0.3, -0.35), 0.006]]:
			m.disc(at + n * 0.0595 + (u * q[0].x - u.cross(n) * q[0].y) * 0.036, n, q[1], q[1] * 1.3, Color("fff4c8"), 6)
	k.box(h + V(0, 0.152, 0.222), V(0.034, 0.024, 0.02), GOLD.darkened(0.2))
	_odrun_finery()


## Merrowin der Zaehler: hagerer Toter in edler Schreiberrobe, hoher Kragen, Zwicker mit Seelenlicht,
## aufgeschlagenes Buch in der Linken, lange Schreibfeder in der Rechten
func _merrowin() -> void:
	var robe := Color("1f5a5c")
	var deep := Color("123840")
	var trim := Color("d8b45a")
	var soul := glow(Color("18e8d0"))
	var hot := glow(Color("c8fff4"))
	var page := Color("fff4d2")
	var bleich := Color("d6d2cc")
	hip = 0.86
	for s: float in [-1.0, 1.0]: # nur die Schuhe schauen unter der Robe hervor
		var z := 0.06 if s < 0 else -0.05
		k.limb = Vector2(s * 0.75, hip)
		h_form([[V(s * 0.1, 0.05, z - 0.07), 0.045, 0.055, NIGHT], [V(s * 0.105, 0.06, z + 0.06), 0.06, 0.07, NIGHT], [V(s * 0.11, 0.04, z + 0.2), 0.05, 0.045, NIGHT], [V(s * 0.112, 0.055, z + 0.27), 0.0, 0.0, NIGHT]], 5, {"fwd": Vector3.UP, "caps": true})
	off()
	# Robe mit Falten und Goldsaum, Schaerpe mit Knoten, schmale Brust
	h_up([[0.1, 0.43, 0.37, trim, 0, 0.06], [0.175, 0.415, 0.355, [robe.darkened(0.2), robe], 0, 0.06], [0.98, 0.175, 0.15, robe]], 12, {"side": 0.85})
	h_up([[0.97, 0.198, 0.168, PURPLE.darkened(0.15)], [1.035, 0.208, 0.178, PURPLE], [1.1, 0.192, 0.165, PURPLE], [1.105, 0.172, 0.148, robe], [1.36, 0.225, 0.165, robe], [1.48, 0.15, 0.12, deep], [1.5, 0.085, 0.085, deep], [1.505, 0.066, 0.07, bleich.darkened(0.2)], [1.62, 0.052, 0.058, bleich]], 12, {"crease": 0.55})
	h_lock(V(0.12, 1.04, 0.15), V(0.15, 0.86, 0.235), V(0.17, 0.62, 0.29), 0.05, PURPLE, PURPLE.darkened(0.25), Vector3.BACK, 0.3, 0.9)
	# Hemd mit Kragenspiegel, darunter dunkle Bahn mit Goldkante
	h_form([[V(0, 1.1, 0.012), 0.09, 0.172, page.darkened(0.12)], [V(0, 1.3, 0.012), 0.115, 0.19, page.darkened(0.05)], [V(0, 1.43, 0.0), 0.085, 0.155, page]], 2, {"up": true, "a0": -0.5, "a1": 0.5})
	for i in 3:
		m.disc(V(0, 1.16 + i * 0.09, 0.2), V(0, 0, 1), 0.014, 0.014, trim, 4)
	h_form([[V(0, 0.18, 0.02), 0.44, 0.4, deep], [V(0, 0.98, 0.01), 0.2, 0.172, deep]], 2, {"up": true, "a0": -0.42, "a1": 0.42})
	for s: float in [-1.0, 1.0]:
		m.strip([V(s * 0.185, 0.19, 0.4), V(s * 0.085, 0.98, 0.18)], [V(s * 0.4, 0.2, 1).normalized(), V(s * 0.4, 0.2, 1).normalized()], [0.045, 0.028], trim)
	h_cape(1.52, 0.14, Vector2(0.15, 0.13), Vector2(0.57, 0.51), PI * 0.62, TAU - PI * 0.62, 7, deep, trim, NIGHT.darkened(0.25), -0.02, 0.1)
	_merrowin_kragen(robe, deep, trim, soul, page)
	# Aermel weiten sich ueber duennen Knochenhaenden
	var sleeve := func(s: float, sh: Vector3, el: Vector3, hand: Vector3) -> void:
		h_form([[sh + V(-s * 0.03, 0.06, 0), 0.045, 0.045, robe], [sh, 0.09, 0.088, robe], [el, 0.066, 0.068, robe]], 6)
		h_form([[el.lerp(hand, -0.08), 0.062, 0.066, robe], [el.lerp(hand, 0.6), 0.1, 0.105, trim], [el.lerp(hand, 0.72), 0.106, 0.112, deep.darkened(0.3)], [el.lerp(hand, 0.62), 0.0, 0.0, deep]], 6, {"fwd": Vector3.UP})
		h_form([[el.lerp(hand, 0.5), 0.032, 0.032, BONE.darkened(0.15)], [hand, 0.028, 0.03, BONE]], 4, {"fwd": Vector3.UP})
	var g := V(-0.42, 1.14, 0.3)
	var d := V(-0.12, 0.98, -0.08).normalized() # leicht nach hinten, sonst faellt ihr Schatten quer ins Gesicht
	arm_on()
	sleeve.call(-1.0, V(-0.24, 1.4, 0), V(-0.44, 1.2, -0.02), g)
	h_fist(-1, g, d, V(0, 0, 1), 0.066, BONE)
	# Schreibfeder, so lang wie ein Speer: Kiel, Tinte und zwei Fahnen mit Kerben
	m.tube([g - d * 0.72, g + d * 0.35, g + d * 1.42], [0.022, 0.022, 0.006], EDGE, 4, false)
	h_form([[g - d * 0.7, 0.03, 0.02, trim], [g - d * 0.78, 0.045, 0.024, soul], [g - d * 0.95, 0.0, 0.0, soul]], 4)
	for side: float in [-1.0, 1.0]: # Fahne aus vielen schraegen Strahlen, zwei Kerben je Seite
		for i in 11:
			var t := 0.28 + i * 0.1
			var u := (i + 0.5) / 11.0
			var w := (0.17 if side < 0.0 else 0.125) * sqrt(sin(PI * lerpf(0.12, 0.96, u))) * (0.72 if i in [3, 7] else 1.0)
			var y := V(side, 0, 0.12) * w
			var col := hot if side < 0.0 else soul
			both([g + d * t, g + d * (t + 0.1) + y * 0.96, g + d * (t + 0.19) + y, g + d * (t + 0.115)], V(side * 0.35, 0.1, 1).normalized(), col.darkened(0.1 * (i % 2)), soul if side < 0.0 else hot)
	both([g + d * 1.33, g + d * 1.42 + V(0.03, 0, 0), g + d * 1.52, g + d * 1.42 - V(0.035, 0, 0)], V(0, 0.1, 1), hot, soul)
	off()
	part(LEFT)
	# Linke: das Buch, aufgeschlagen, mit Goldecken und leuchtender Schrift
	var b := V(0.32, 1.12, 0.4)
	sleeve.call(1.0, V(0.24, 1.4, 0), V(0.42, 1.16, 0.04), b + V(0, -0.05, -0.03))
	h_fist(1, b + V(0.02, -0.06, -0.02), V(1, 0, 0), V(0, 0.4, 1), 0.066, BONE)
	for x: float in [-1.0, 1.0]:
		var o := V(x * 0.3, 0.09, 0.0)
		var a := V(0, 0.17, -0.2)
		var up_ := V(-x * 0.2, 0.8, 0.5).normalized()
		both([b - a, b - a + o, b + a + o, b + a], up_, PURPLE, PURPLE.darkened(0.2))
		var o2 := o * 0.92
		var a2 := a * 0.92
		var low := V(0, 0.012, 0.01)
		var arch := o2 * 0.4 + V(0, 0.045, 0.035)
		# gewoelbte Seiten
		m._flat([b - a2 + low, b - a2 + arch, b + a2 + arch, b + a2 + low], (up_ + V(-x * 0.4, 0, 0)).normalized(), page.darkened(0.06))
		m._flat([b - a2 + arch, b - a2 + o2 + low, b + a2 + o2 + low, b + a2 + arch], (up_ + V(x * 0.15, 0, 0)).normalized(), page)
		both([b - a2 + low, b - a2 + arch, b - a2 + o2 + low], V(0, -0.6, 0.8), page.darkened(0.2), page.darkened(0.2))
		for i in 5:
			var q := b + a2 * (0.72 - i * 0.34) + V(0, 0.03, 0.024)
			var e: Vector3 = o2 * [0.86, 0.7, 0.84, 0.55, 0.8][i]
			m._flat([q + arch * 0.95 - a2 * 0.045, q + e - a2 * 0.045 + V(0, -0.008, -0.006), q + e + a2 * 0.045 + V(0, -0.008, -0.006), q + arch * 0.95 + a2 * 0.045], up_, soul)
		for y: float in [-1.0, 1.0]:
			m._flat([b + a * y + o + low, b + a * y * 0.72 + o + low, b + a * y + o * 0.78 + low], up_, trim)
	part(HEAD)
	var h := V(0, 1.78, 0.05)
	var r := 0.19
	_merrowin_gesicht(h, r, bleich, soul, hot)
	_merrowin_haar(h, r, bleich, trim, soul, hot)
	_merrowin_finery()


## Hoher Kragen mit neun Spitzen, innen Goldrippen; dazu Halstuch und Stickerei auf der Brust
func _merrowin_kragen(robe: Color, deep: Color, trim: Color, soul: Color, page: Color) -> void:
	var a0 := PI * 0.33
	var pt := func(i: float, t: float, lift := 0.0) -> Vector3:
		var a := lerpf(a0, TAU - a0, i / 16.0)
		var u := t * t * 0.4 + t * 0.6
		var peak: float = 1.0 if int(round(i)) % 2 == 0 else 0.0
		return V(sin(a) * (lerpf(0.15, 0.325, u) + lift), lerpf(1.46, 1.84 + 0.055 * peak, t), cos(a) * (lerpf(0.14, 0.255, u) + lift) - lerpf(0.02, 0.115, t))
	var grid := []
	for t: float in [0.0, 0.3, 0.62, 0.93, 1.0]:
		grid.append(range(17).map(func(i: int) -> Vector3: return pt.call(i, t)))
	h_mesh(grid, [robe.darkened(0.15), robe, [robe, robe.lightened(0.08)], trim], false, 0.3, 0.6, Callable(), deep)
	for i in range(0, 17, 2):
		var a := lerpf(a0, TAU - a0, i / 16.0)
		var n := V(-sin(a), 0.1, -cos(a)).normalized()
		var c: Vector3 = pt.call(i, 0.98, -0.016)
		if i % 4 == 0:
			m.strip([pt.call(i, 0.3, -0.016), pt.call(i, 0.62, -0.017), c], [n, n, n], [0.004, 0.009, 0.013], trim)
		z_gem(pt.call(i, 1.0, 0.0), V(sin(a) * 0.4, 1, cos(a) * 0.4).normalized(), 0.014, trim, 1.0)
		z_gem(c + n * 0.004 - V(0, 0.045, 0), n, 0.013, soul if i % 4 == 0 else trim, 1.6)
		z_gem(pt.call(i, 0.86, 0.006), -n, 0.013, trim if i % 4 == 0 else soul, 1.6)
	m.tube([V(-0.088, 1.5, 0.0), V(-0.07, 1.502, 0.058), V(0, 1.498, 0.09), V(0.07, 1.502, 0.058), V(0.088, 1.5, 0.0)], [0.012, 0.012, 0.012, 0.012, 0.012], trim, 4, false)
	for q: Array in [[0.0, 1.47, 0.115, 1.345, 0.2, 0.052], [-0.03, 1.47, 0.11, 1.375, 0.187, 0.04], [0.03, 1.47, 0.11, 1.375, 0.187, 0.04], [0.0, 1.47, 0.125, 1.395, 0.21, 0.04]]: # Halstuch in Lagen
		h_leaf(V(q[0] * 0.5, q[1], q[2]), V(q[0] * 1.5, q[3], q[4]), q[5], V(q[0] * 4.0, 0.3, 1), page.darkened(0.08 if q[0] == 0.0 else 0.2), Color(0, 0, 0, 0), 0.7, 0.3)
	var body := [[1.105, 0.172, 0.148], [1.36, 0.225, 0.165], [1.48, 0.15, 0.12]]
	for s: float in [-1.0, 1.0]: # Goldranke vom Hals zur Schaerpe
		var way := range(7).map(func(i: int) -> Array: return z_on(body, 1.44 - i * 0.055, s * (0.72 + 0.1 * sin(i * 1.4)), 0.012))
		m.strip(way.map(func(q: Array) -> Vector3: return q[0]), way.map(func(q: Array) -> Vector3: return q[1]), 0.01, trim)
		for i in range(1, 6):
			var side := V(cos(s * 0.72), 0, -sin(s * 0.72)) * (1.0 if i % 2 else -1.0)
			var c: Vector3 = way[i][0]
			h_leaf(c, c + side * 0.036 + V(0, 0.026, 0) + (way[i][1] as Vector3) * 0.01, 0.011, way[i][1], soul if i % 2 else trim, Color(0, 0, 0, 0), 0.5, 0.2)


## Eindruecken und Abtoenen des Gesichts, danach neue weiche Normalen. push: [x, y, Breite, Hoehe, Tiefe, Farbe, Anteil], je Seite
func _merrowin_form(face: Dictionary, push: Array) -> void:
	var at: Vector3 = face.at
	var r: float = face.r
	var sum := {}
	for i in range(face.from, face.to):
		var q := (k.v[i] - at) / r
		for e: Array in push:
			var f := exp(-pow((absf(q.x) - e[0]) / e[2], 2) - pow((q.y - e[1]) / e[3], 2))
			q.z += float(e[4]) * f
			q.x -= signf(q.x) * maxf(-float(e[4]), 0.0) * 0.35 * f
			k.c[i] = k.c[i].lerp(e[5], float(e[6]) * f)
		k.v[i] = at + q * r
	for i in range(face.from, face.to, 3):
		var n := (k.v[i + 2] - k.v[i]).cross(k.v[i + 1] - k.v[i])
		for e in 3:
			var key: Vector3 = k.v[i + e].snapped(Vector3.ONE * 0.0002)
			sum[key] = (sum.get(key, Vector3.ZERO) as Vector3) + n
	for i in range(face.from, face.to):
		k.n[i] = (sum[k.v[i].snapped(Vector3.ONE * 0.0002)] as Vector3).normalized()


## Hageres, bleiches Gesicht mit Seelenlicht in tiefen Hoehlen und Zwicker
func _merrowin_gesicht(h: Vector3, r: float, skin: Color, soul: Color, hot: Color) -> void:
	var at := func(x: float, y: float, z: float) -> Vector3: return h + V(x, y, z) * r
	var dusk := Color("6a6888")
	mark(SMOOTH)
	h_up([[h.y - 0.75 * r, 0.5 * r, 0.6 * r, skin.darkened(0.2), h.z - 0.12 * r], [h.y - 0.2 * r, 0.8 * r, 0.8 * r, skin, h.z - 0.04 * r], [h.y + 0.3 * r, 0.9 * r, 0.87 * r, skin, h.z - 0.03 * r], [h.y + 0.74 * r, 0.85 * r, 0.865 * r, skin, h.z], [h.y + 1.02 * r, 0.56 * r, 0.6 * r, skin, h.z], [h.y + 1.12 * r, 0.0, 0.0, skin, h.z]], 14, {"crease": -0.3, "side": 0.2})
	var face := h_fair(h, r, skin, skin.lerp(dusk, 0.3), {"jaw": 0.97, "nose": 1.3, "wide": 0.85, "chin": 0.1, "brow": 0.1, "cheek": 0.06, "long": 1.14, "red": 0.0})
	_merrowin_form(face, [[0.38, 0.06, 0.25, 0.2, -0.07, dusk.darkened(0.25), 0.8], [0.62, -0.66, 0.2, 0.24, -0.16, dusk, 0.55], [0.62, -0.26, 0.2, 0.1, 0.04, Color("f2efe6"), 0.6], [0.85, 0.3, 0.16, 0.2, 0.0, dusk, 0.35]])
	h_fair_eyes(face, soul, soul.lightened(0.25), Color("3a3c58"), Color("8d95a8"), {"dx": 0.37, "y": 0.07, "w": 0.225, "h": 0.185, "tilt": -0.2, "lw": 0.5, "by": 1.95, "bw": 1.9, "bl": 0.05, "lid": 0.4, "white": Color("12323e"), "pupil": hot, "lashes": false})
	h_fair_mouth(face, -0.7, 0.27, skin.darkened(0.2).lerp(dusk, 0.25))
	var line := skin.darkened(0.38).lerp(dusk, 0.4)
	for s: float in [-1.0, 1.0]:
		_pikk_falte(face, [Vector2(s * 0.17, -0.38), Vector2(s * 0.3, -0.5), Vector2(s * 0.36, -0.68), Vector2(s * 0.33, -0.82)], 0.026, line, 0.02)
		_pikk_falte(face, [Vector2(s * 0.2, -0.17), Vector2(s * 0.38, -0.25), Vector2(s * 0.58, -0.15)], 0.028, line, 0.02)
		_pikk_falte(face, [Vector2(s * 0.4, -0.12), Vector2(s * 0.44, -0.3), Vector2(s * 0.45, -0.46), Vector2(s * 0.42, -0.66)], 0.02, soul, 0.034) # Traenenspur aus Seelenlicht
		h_form([[at.call(s * 0.9, -0.16, 0.1), 0.1 * r, 0.05 * r, skin.darkened(0.1)], [at.call(s * 1.0, 0.04, 0.04), 0.15 * r, 0.06 * r, skin], [at.call(s * 1.02, 0.2, 0.0), 0.0, 0.0, skin]], 5, {"fwd": V(s * 0.4, 0, 1)})
	mark()
	# Zwicker: zwei feine Raender, Steg, Kette zum Kragen
	var rim := func(s: float, a: float) -> Vector3: return at.call(s * (0.385 + cos(a) * 0.285), 0.02 + sin(a) * 0.285, 1.13 - 0.36 * (0.285 + cos(a) * 0.285) - 0.05 * sin(a))
	for s: float in [-1.0, 1.0]:
		var ring := range(15).map(func(i: int) -> Vector3: return rim.call(s, i * TAU / 14))
		m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.0058), GOLD, 3, false)
	m.tube([rim.call(-1.0, PI * 0.88), at.call(0.0, 0.17, 1.24), rim.call(1.0, PI * 0.88)], [0.006, 0.007, 0.006], GOLD, 4, false)
	z_chain(rim.call(1.0, 0.0), at.call(1.02, -1.3, 0.35), 0.035, 0.0045, GOLD, V(0.012, 0, 0.018), 7)
	z_gem(rim.call(1.0, 0.0), V(0.5, 0, 1).normalized(), 0.011, GOLD, 1.0)


## Schuetteres weisses Haar in Straehnen, Goldreif mit schlanken Seelenflammen
func _merrowin_haar(h: Vector3, r: float, skin: Color, trim: Color, soul: Color, hot: Color) -> void:
	var at := func(x: float, y: float, z: float) -> Vector3: return h + V(x, y, z) * r
	var hair := Color("cdd4de")
	var grey := Color("9aa6ba")
	mark(SMOOTH)
	for i in 11: # vom hohen Haaransatz glatt nach hinten
		var e := (i - 5) / 5.0
		var x := e * 0.8
		var y := 1.12 - e * e * 0.3
		_pikk_zottel([at.call(x * 0.82, y - 0.24, 0.78 - absf(e) * 0.24), at.call(x, y + 0.02, 0.4 - absf(e) * 0.1), at.call(x * 1.15, y - 0.02, -0.2), at.call(x * 1.18, y - 0.4, -0.82), at.call(x * 1.05, -0.2, -1.04), at.call(x * 1.1, -0.95, -0.98)], 0.15 * r, hair if i % 2 else hair.lerp(grey, 0.35), grey, V(x, 0.8, -0.35), 0.4)
	for s: float in [-1.0, 1.0]: # Schlaefen: lange duenne Straehnen bis auf den Kragen
		_pikk_zottel([at.call(s * 0.84, 0.6, 0.2), at.call(s * 1.03, 0.25, 0.08), at.call(s * 1.1, -0.4, -0.02), at.call(s * 1.08, -1.05, 0.0), at.call(s * 1.16, -1.75, 0.12)], 0.17 * r, hair, grey, V(s, 0.1, 0.6), 0.45)
		_pikk_zottel([at.call(s * 0.86, 0.5, 0.0), at.call(s * 1.06, 0.1, -0.2), at.call(s * 1.06, -0.6, -0.3), at.call(s * 1.04, -1.4, -0.2)], 0.2 * r, hair.lerp(grey, 0.35), grey, V(s, 0.1, 0.2), 0.45)
		_pikk_zottel([at.call(s * 0.84, 0.66, 0.3), at.call(s * 1.04, 0.3, 0.2), at.call(s * 1.12, -0.25, 0.14), at.call(s * 1.18, -0.95, 0.22)], 0.055 * r, hair.lightened(0.2), hair, V(s, 0.1, 0.8), 0.7)
	for q: Array in [[-0.13, 0.62, 0.02], [0.13, 0.66, -0.03], [0.0, 0.92, 0.02]]: # schmaler Kinnbart
		_pikk_zottel([at.call(q[0], -0.98, 0.84), at.call(q[0] * 1.2, -1.12 - 0.25 * q[1], 1.02), at.call(q[0] * 0.8 + q[2], -1.12 - 0.62 * q[1], 1.0), at.call(q[2] * 2.0, -1.12 - q[1], 1.06)], 0.13 * r, hair, grey, V(q[0], 0.1, 1), 0.6)
	mark()
	# Reif: vorn schmal mit Stein, hinten hoeher
	var ring := range(17).map(func(i: int) -> Vector3:
		var a := i * TAU / 16
		return at.call(sin(a) * 0.97, 0.72 + 0.16 * (1.0 - cos(a)) * 0.5, cos(a) * 0.985 - 0.02))
	m.tube(ring, ring.map(func(_p: Vector3) -> float: return 0.0095), trim, 4, false)
	z_gem(at.call(0, 0.7, 0.99), V(0, 0.25, 1).normalized(), 0.026, soul, 1.6, 6)
	for s: float in [-1.0, 1.0]:
		h_leaf(at.call(s * 0.12, 0.72, 0.99), at.call(s * 0.42, 0.86, 0.92), 0.012, V(s * 0.3, 0.3, 1), trim, Color(0, 0, 0, 0), 0.5, 0.2)
		z_gem(at.call(s * 0.5, 0.75, 0.84), V(s * 0.5, 0.25, 1).normalized(), 0.012, hot)
	for i in 7: # Flammen hinter dem Scheitel, jede mit Goldkelch und hellem Kern
		var e := (i - 3) / 3.0
		var big: float = [0.55, 0.8, 0.5, 1.05, 0.5, 0.8, 0.55][i]
		var c: Vector3 = at.call(e * 0.8, 1.02 - e * e * 0.24, -0.42)
		var way := V(e * 0.62, 1.0, -0.5).normalized()
		h_form([[c - way * 0.02, 0.012, 0.012, trim], [c + way * 0.03, 0.028, 0.022, trim]], 5)
		_merrowin_flamme(c, way, 0.3 * big, 0.03 + 0.022 * big, signf(e) if i != 3 else 0.5, V(e * 0.4, 0.4, 1), soul, hot)


## Schlanke Flamme mit Grat, neigt sich zur Seite und richtet die Spitze wieder auf
func _merrowin_flamme(c: Vector3, way: Vector3, tall: float, w: float, lean: float, out: Vector3, soul: Color, hot: Color) -> void:
	out = (out - way * out.dot(way)).normalized()
	var x := out.cross(way) * lean * w
	var rings := []
	for q: Array in [[0.0, 0.4, 0.0], [0.2, 0.95, 0.12], [0.4, 0.9, 0.38], [0.62, 0.52, 0.5], [0.82, 0.24, 0.36], [1.0, 0.0, 0.0]]:
		rings.append([c + way * tall * float(q[0]) + x * float(q[2]), w * float(q[1]), w * float(q[1]) * 0.42, soul.lerp(hot, smoothstep(0.35, 1.0, q[0]))])
	h_form(rings, 4, {"fwd": out, "crease": 0.6, "side": 0.8})


## Rostrot, massig, Eisenschultern, lila Schurz, breite Axt. Haar, Schultern, Axtblatt und Gepaeck wechseln.
func _orc() -> void:
	var rust := Color("cf411a")
	var deep := Color("8f2a10")
	var iron := Color("5a5674")
	var hide := Color("4a3040")
	hip = 0.76
	sho = 1.3
	mark(HIDE)
	for s: float in [-1.0, 1.0]:
		limb_leg(s, 0.2, 0.155, deep, hide, NIGHT, 0.07 if s < 0 else -0.05, 0.25, 0.5, false)
	# Bauch, Brust und Nacken aus einem Stueck, nach vorn gebeugt
	for s: float in [-1.0, 1.0]:
		m.bumps.append([V(s * 0.16, 1.23, 0.3), 0.13, V(s * 0.01, -0.01, 0.055)])
		m.bumps.append([V(s * 0.17, 1.25, -0.17), 0.12, V(0, 0, -0.035)])
	m.bumps.append_array([[V(0, 1.22, 0.33), 0.055, V(0, 0, -0.03), deep], [V(0, 1.09, 0.3), 0.07, V(0, 0, -0.02), deep], [V(0, 0.95, 0.27), 0.12, V(0, 0, 0.03)], [V(0, 1.15, -0.2), 0.07, V(0, 0, 0.045), deep]])
	var tone := [rust.lightened(0.05), rust.darkened(0.12)]
	up([[0.84, 0.255, 0.225, tone, -0.02], [0.97, 0.275, 0.245, tone, 0.01], [1.1, 0.295, 0.245, tone, 0.03], [1.22, 0.37, 0.265, tone, 0.05], [1.34, 0.345, 0.225, tone, 0.07], [1.44, 0.21, 0.17, tone, 0.1], [1.52, 0.13, 0.13, tone, 0.14]] if fine else [[0.84, 0.255, 0.225, tone, -0.02], [1.03, 0.285, 0.245, tone, 0.02], [1.22, 0.37, 0.265, tone, 0.05], [1.35, 0.34, 0.22, tone, 0.07], [1.48, 0.17, 0.15, tone, 0.12]], seg(9, 10))
	m.bumps = []
	# Schurz: gezackte lila Bahnen vorn und hinten, an der Seite sieht man die Beine
	mark(CLOTH)
	for q: float in [0.0, PI]:
		var face_z := cos(q)
		m.panel([[V(0, 0.86, -0.02), 0.275, 0.25, PURPLE], [V(0, 0.6, 0), 0.32, 0.33, PURPLE], [V(0, 0.36, 0), 0.34, 0.4, PURPLE.darkened(0.12)]], q - 1.1, q + 1.1, 4, 0.02, false)
		for i in 3: # Zipfel
			var x := (i - 1) * 0.2
			var z := 0.4 - 0.1 * absf(i - 1.0)
			both([V(x - 0.1, 0.37, (z - 0.02 * i) * face_z), V(x + 0.1, 0.37, (z - 0.02) * face_z), V(x + 0.02, 0.2 + 0.05 * (i % 2), z * face_z)], V(0, 0, face_z), PURPLE.darkened(0.12), PURPLE.darkened(0.4))
	mark()
	up([[0.79, 0.312, 0.282, LEATHER.darkened(0.45), -0.02], [0.915, 0.29, 0.262, LEATHER.darkened(0.3), -0.01]], seg(8, 10))
	bone_mask(V(0, 0.87, 0.275), 0.085)
	# Riemen kreuzen sich auf der Brust, hinten haengt ein Buendel Beute
	var strap := LEATHER.darkened(0.35)
	for s: float in [-1.0, 1.0]:
		m.strip([V(s * 0.27, 1.39, 0.18), V(s * 0.17, 1.24, 0.375), V(0, 1.1, 0.305), V(-s * 0.17, 0.93, 0.225)], [V(s * 0.3, 0.7, 1), V(s * 0.2, 0.1, 1), V(0, -0.1, 1), V(-s * 0.3, 0, 1)], 0.06, strap)
		m.strip([V(s * 0.25, 1.4, -0.08), V(s * 0.14, 1.22, -0.27), V(-s * 0.12, 0.95, -0.25)], [V(s * 0.3, 0.6, -1), V(s * 0.1, 0, -1), V(-s * 0.1, 0, -1)], 0.06, strap)
	if fine:
		m.dome(V(0, 1.12, 0.3), V(0.05, 0.03, 0.05), EDGE, 6, 1, Basis(Vector3.RIGHT, PI / 2))
	mark(PLAIN, 2, 1)
	if fine:
		m.tube([V(-0.24, 1.0, -0.33), V(0.24, 1.0, -0.33)], [0.09, 0.09], hide.lightened(0.15), 5)
	# Waffenarm mit Axt
	var g := V(-0.54, 0.98, 0.36)
	arm_on()
	mark(HIDE)
	limb_arm(-1, V(-0.39, 1.29, 0.05), V(-0.59, 1.03, 0.0), g, 0.15, rust, IRON, rust, V(-0.12, 0.98, 0.1), 0.82, false)
	mark()
	var d := V(-0.12, 0.98, 0.1).normalized()
	m.tube([g - d * 0.72, g + d * 1.06], [0.036, 0.042], LEATHER, 4, false)
	m.tube([g - d * 0.24, g + d * 0.22], [0.05, 0.05], NIGHT, 4, false)
	m.tube([g + d * 0.66, g + d * 0.98], [0.06, 0.06], NIGHT, 4)
	var out := V(-0.8, 0.0, 0.55)
	mark(METAL, 2, 4)
	cleaver(g + d * 0.82, d, out, [Vector2(0.03, -0.12), Vector2(0.2, -0.17), Vector2(0.36, -0.43), Vector2(0.5, -0.3), Vector2(0.54, 0.02), Vector2(0.49, 0.29), Vector2(0.34, 0.38), Vector2(0.2, 0.15), Vector2(0.03, 0.12)], 6, iron, EDGE.lightened(0.12))
	lock(g + d * 0.82, g + d * 0.82 + V(0.3, -0.05, -0.21), 0.08, IRON, EDGE)
	mark(METAL, 2, 5)
	cleaver(g + d * 0.8, d, out, [Vector2(0.03, -0.24), Vector2(0.3, -0.36), Vector2(0.47, -0.26), Vector2(0.43, -0.06), Vector2(0.5, 0.06), Vector2(0.44, 0.3), Vector2(0.3, 0.52), Vector2(0.17, 0.26), Vector2(0.03, 0.2)], 6, iron, EDGE.lightened(0.12))
	off()
	mark(HIDE)
	limb_arm(1, V(0.39, 1.29, 0.05), V(0.61, 1.0, 0.0), V(0.53, 0.8, 0.26), 0.15, rust, IRON, rust, V(0.75, 0.25, 0.5), 0.82, false)
	# Schultern: rechts immer Eisen mit Knochendornen, links bei der Haelfte ein Fell mit Knochenmaske
	mark(METAL)
	iron_shoulder(-1.0)
	mark(METAL, 1, 4)
	iron_shoulder(1.0)
	mark(PLAIN, 1, 5)
	for i in 5:
		var w := (i + 0.5) * TAU / 5
		var q := V(sin(w), 0, cos(w))
		lock(V(0.36, 1.5, 0.05) + q * 0.07, V(0.45, 1.24, 0.05) + q * 0.25, 0.13, hide.lightened(0.18 if i % 2 else 0.06), hide.darkened(0.15))
	var tilt := Transform3D(Basis(Vector3.BACK, -0.5) * Basis(Vector3.RIGHT, -0.7), V(0.46, 1.5, 0.14))
	k.xf = tilt
	bone_mask(Vector3.ZERO, 0.11)
	k.xf = Transform3D()
	# Kopf
	mark(HIDE)
	var h := V(0, 1.56, 0.21)
	var r := 0.18
	brute(h, r, rust, deep)
	# Haar: Kamm, Zopf oder Eisenkappe
	mark(PLAIN, 0, 4)
	crest([h + V(0, 0.72, 0.62) * r, h + V(0, 1.0, 0.15) * r, h + V(0, 0.9, -0.45) * r, h + V(0, 0.4, -0.85) * r, h + V(0, -0.3, -0.85) * r], [0.07, 0.17, 0.2, 0.17, 0.08], 0.045, NIGHT, Color("6a4696"))
	mark(PLAIN, 0, 2)
	m.tube([h + V(0, 0.8, -0.2) * r, h + V(0, 1.25, -0.35) * r], [0.055, 0.05], PURPLE, 5, false)
	m.loft([[h + V(0, 1.2, -0.35) * r, 0.05, 0.05, NIGHT], [h + V(0, 1.75, -0.75) * r, 0.085, 0.08, NIGHT], [h + V(0, 1.0, -1.6) * r, 0.05, 0.05, NIGHT], [h + V(0, 0.1, -1.75) * r, 0, 0, Color("5a3a80")]], 4, false, Vector3.RIGHT, 0, TAU, 0, false)
	mark(METAL, 0, 3)
	up([[h.y + 0.25 * r, 1.1 * r, 1.14 * r, EDGE.darkened(0.2), h.z], [h.y + 0.5 * r, 1.08 * r, 1.12 * r, EDGE.darkened(0.2), h.z], [h.y + 0.5 * r, 1.08 * r, 1.12 * r, IRON.lightened(0.08), h.z], [h.y + 0.95 * r, 0.7 * r, 0.75 * r, IRON.lightened(0.08), h.z], [h.y + 1.15 * r, 0.25 * r, 0.25 * r, IRON, h.z]], 6)
	lock(h + V(0, 1.05, 0) * r, h + V(0, 1.9, -0.1) * r, 0.05, EDGE, BONE)


## Eisenschulter mit lila Tuch darunter und zwei Knochendornen
func iron_shoulder(s: float) -> void:
	plated(s, V(s * 0.41, 1.4, 0.05), V(0.215, 0.17, 0.225), [IRON.lightened(0.08), PURPLE.lightened(0.06)], EDGE, 0.42)
	m.horn(V(s * 0.42, 1.52, 0.05), V(s * 0.47, 1.66, 0.04), V(s * 0.46, 1.8, 0.06), 0.052, BONE, seg(3, 4))
	m.horn(V(s * 0.55, 1.44, 0.05), V(s * 0.69, 1.52, 0.04), V(s * 0.78, 1.64, 0.05), 0.048, BONE, seg(3, 4))


## Kleine Knochenmaske: Stirn, Kiefer und dunkle Augen
func bone_mask(at: Vector3, s: float) -> void:
	m.dome(at + V(0, s * 0.15, 0), V(s, s * 0.8, s * 0.95), BONE, 5, 2, Basis(Vector3.RIGHT, PI / 2))
	if fine or s < 0.1:
		k.box(at + V(0, -s * 0.72, s * 0.2), V(s * 0.95, s * 0.6, s * 0.6), BONE.darkened(0.12), Basis(), Vector2(1.15, 1.2))
	for x: float in [-1.0, 1.0]:
		m.disc(at + V(x * s * 0.42, s * 0.1, s * 0.78), V(x * 0.35, 0, 1), s * 0.27, s * 0.3, NIGHT, 4, PI / 4)


## Axtblatt mit eigenem Umriss. Die ersten Punkte bis cut sind die Schneide und bekommen eine helle Fase.
func cleaver(at: Vector3, ax: Vector3, out: Vector3, line: Array, cut: int, col: Color, edge: Color) -> void:
	out = (out - ax * out.dot(ax)).normalized()
	var side := out.cross(ax).normalized()
	var mid := Vector2(0.24, 0.0)
	var l := [k.limb, k.limb, k.limb]
	var pos := func(p: Vector2, z: float) -> Vector3: return at + out * p.x + ax * p.y + side * z
	for z: float in [-1.0, 1.0]:
		var c := line.size()
		for i in c:
			var a: Vector2 = line[i]
			var b: Vector2 = line[(i + 1) % c]
			var sharp := i > 1 and i < cut
			var ia := mid + (a - mid) * (0.74 if i > 1 and i <= cut else 1.0)
			var ib := mid + (b - mid) * (0.74 if i + 1 > 1 and i + 1 <= cut else 1.0)
			var nn := side * z
			m.tri([pos.call(ia, z * 0.028), pos.call(ib, z * 0.028), pos.call(mid, z * 0.036)], [nn, nn, nn], [col, col, col.lightened(0.08)], l)
			if i >= 1 and i <= cut:
				var ne := (nn + out * 0.7).normalized()
				m.tri([pos.call(ia, z * 0.028), pos.call(a, 0.0), pos.call(b, 0.0)], [ne, ne, ne], [edge, edge, edge.lightened(0.15)], l)
				m.tri([pos.call(ia, z * 0.028), pos.call(b, 0.0), pos.call(ib, z * 0.028)], [ne, ne, ne], [edge, edge, edge], l)


## Orkkopf: schwerer Unterkiefer, platte Nase, Brauenwulst, Hauer und zerfranste Ohren
func brute(h: Vector3, r: float, skin: Color, deep: Color) -> void:
	m.bumps = [[h + V(0, 0.0, 1.0) * r, 0.26 * r, V(0, -0.03, 0.3) * r], [h + V(0, 0.45, 0.95) * r, 0.45 * r, V(0, -0.02, 0.18) * r], [h + V(0, -0.8, 1.1) * r, 0.5 * r, V(0, 0, 0.2) * r]]
	for s: float in [-1.0, 1.0]:
		m.bumps.append([h + V(s * 0.5, 0.16, 0.9) * r, 0.32 * r, V(0, 0, -0.14) * r, deep.darkened(0.35)])
	var list := [[h + V(0, -1.12, 0.5) * r, 0.5 * r, 0.5 * r, deep], [h + V(0, -0.85, 0.42) * r, 0.92 * r, 0.8 * r, skin], [h + V(0, -0.48, 0.35) * r, 1.02 * r, 0.84 * r, skin], [h + V(0, -0.2, 0.2) * r, 0.98 * r, 0.9 * r, skin], [h + V(0, 0.16, 0.1) * r, 0.96 * r, 0.95 * r, skin], [h + V(0, 0.5, 0.05) * r, 0.92 * r, 0.96 * r, skin.lightened(0.06)], [h + V(0, 0.86, -0.05) * r, 0.62 * r, 0.7 * r, skin.lightened(0.06)], [h + V(0, 1.13, -0.1) * r, 0, 0, skin]]
	if not fine:
		list.remove_at(3)
		list.remove_at(1)
	m.loft(list, seg(8, 10), true, Vector3.BACK, 0, TAU, 0, false)
	m.bumps = []
	eyes(h + V(0, 0.15, 1.03) * r, 0.42 * r, 0.2 * r, 0.12 * r, glow(Color("ffe01e")), 0.35, 0.4)
	# Zornige Brauen und breites Maul mit unteren Zaehnen
	var dark := deep.darkened(0.6)
	for s: float in [-1.0, 1.0]:
		m._flat([h + V(s * 0.08, 0.2, 1.24) * r, h + V(s * 0.74, 0.46, 0.86) * r, h + V(s * 0.72, 0.62, 0.86) * r, h + V(s * 0.08, 0.36, 1.24) * r], V(s * 0.3, 0.3, 1).normalized(), dark)
	m.strip([h + V(-0.72, -0.52, 1.0) * r, h + V(-0.28, -0.46, 1.33) * r, h + V(0.28, -0.46, 1.33) * r, h + V(0.72, -0.52, 1.0) * r], [V(-0.5, 0, 1).normalized(), V(-0.1, 0, 1), V(0.1, 0, 1), V(0.5, 0, 1).normalized()], [0.1 * r, 0.24 * r, 0.24 * r, 0.1 * r], dark)
	for s: float in [-1.0, 1.0]:
		m.horn(h + V(s * 0.5, -0.66, 1.1) * r, h + V(s * 0.62, -0.26, 1.26) * r, h + V(s * 0.6, 0.06, 1.22) * r, 0.17 * r, BONE, 4)
		# Ohr: breit, spitz, innen dunkel
		var a := h + V(s * 0.88, 0.32, 0.05) * r
		var b := h + V(s * 0.88, -0.25, 0.1) * r
		var tip := h + V(s * 1.95, 0.5, -0.4) * r
		var low := h + V(s * 1.35, -0.2, -0.05) * r
		both([a, tip, low, b], V(s * 0.3, 0.1, 1).normalized(), deep, skin)


## Gerippe mit gluehendem Kern, Sense und Seelenflamme. Schaedelriss, Helmrest, Umhang und Flammenform wechseln.
func _undead() -> void:
	var soul := glow(Color("18e8d0"))
	var hot := glow(Color("b8fff0"))
	var rag := Color("6250a0")
	var old := BONE.darkened(0.14)
	hip = 0.86
	mark()
	for s: float in [-1.0, 1.0]:
		var z := 0.05 if s < 0 else -0.04
		k.limb = Vector2(s, hip)
		var n := seg(4, 5)
		m.loft([[V(s * 0.1, 0.92, 0), 0.06, 0.06, BONE], [V(s * 0.12, 0.72, 0.02), 0.034, 0.034, BONE], [V(s * 0.13, 0.5, 0.045 + z), 0.056, 0.062, BONE], [V(s * 0.13, 0.42, 0.03 + z), 0.05, 0.056, BONE], [V(s * 0.137, 0.26, 0.01 + z), 0.034, 0.04, old], [V(s * 0.14, 0.07, z), 0.044, 0.046, BONE]], n, false, Vector3.BACK, 0, TAU, 0, false)
		m.loft([[V(s * 0.14, 0.05, z - 0.07), 0.04, 0.045, BONE], [V(s * 0.16, 0.03, z + 0.18), 0.065, 0.028, BONE]], 4, false, Vector3.UP, PI / 4, TAU + PI / 4)
	off()
	# Gluehender Kern hinter den Rippen
	mark()
	up([[0.92, 0.05, 0.05, soul], [1.14, 0.135, 0.095, soul], [1.36, 0.13, 0.09, soul], [1.46, 0.05, 0.05, BONE]], 6)
	mark()
	# Becken mit Schaufeln, Rippenboegen, Brustbein und Schluesselbeine
	up([[0.84, 0.09, 0.075, BONE], [0.95, 0.175, 0.125, BONE], [0.99, 0.08, 0.07, BONE]], 6)
	for i in 3:
		var y := 1.12 + i * 0.112
		var rx: float = [0.17, 0.215, 0.21][i]
		m.loft([[V(0, y - 0.045, 0.012), rx, rx * 0.74, old], [V(0, y + 0.025, -0.01), rx, rx * 0.72, BONE]], seg(7, 9), true, Vector3.BACK, 0, TAU, 0, false)
	k.box(V(0, 1.22, -0.15), V(0.06, 0.46, 0.05), BONE)
	m._flat([V(-0.045, 1.42, 0.165), V(0.045, 1.42, 0.165), V(0.03, 1.12, 0.185), V(0, 1.06, 0.18), V(-0.03, 1.12, 0.185)], Vector3.BACK, BONE)
	# Zerfetzter Schurz mit Kette
	mark(CLOTH)
	both([V(-0.15, 1.0, -0.13), V(0.15, 1.0, -0.13), V(0.22, 0.55, -0.26), V(0.06, 0.64, -0.26), V(-0.02, 0.42, -0.29), V(-0.09, 0.62, -0.27), V(-0.22, 0.56, -0.26)], V(0, 0.2, -1), rag, rag)
	for q: Array in [[0.0, 0.4], [-0.55, 0.52], [0.55, 0.56]]:
		both([V(sin(q[0] - 0.3) * 0.18, 0.95, cos(q[0] - 0.3) * 0.15), V(sin(q[0] + 0.3) * 0.18, 0.95, cos(q[0] + 0.3) * 0.15), V(sin(q[0] + 0.12) * 0.24, q[1] + 0.12, cos(q[0] + 0.12) * 0.22), V(sin(q[0]) * 0.27, q[1], cos(q[0]) * 0.25)], V(sin(q[0]), 0.2, cos(q[0])).normalized(), rag, rag.darkened(0.3))
	mark()
	up([[0.93, 0.187, 0.142, LEATHER], [0.975, 0.187, 0.142, LEATHER]], 6)
	mark()
	var g := V(-0.38, 1.06, 0.3)
	for s: float in [-1.0, 1.0]:
		if s < 0:
			arm_on()
		var hand := g if s < 0 else V(0.36, 1.0, 0.28)
		var el := V(s * 0.38, 1.14, 0)
		m.loft([[V(s * 0.18, 1.43, 0.02), 0.045, 0.045, BONE], [V(s * 0.28, 1.4, 0), 0.07, 0.07, BONE], [V(s * 0.33, 1.27, 0), 0.034, 0.034, BONE], [el, 0.054, 0.054, BONE], [el.lerp(hand, 0.5), 0.032, 0.036, old], [hand, 0.045, 0.045, BONE]], seg(4, 5), false, Vector3.BACK, 0, TAU, 0, false)
		m.ball(hand, Vector3.ONE * 0.062, BONE, 4, 2)
		if fine and s > 0:
			for i in 3:
				lock(hand + V(0.03 * (i - 1), 0, 0.03), hand + V(0.05 * (i - 1), -0.05, 0.14), 0.02, BONE, old)
		off()
	# Schulterstuecke: Eisenreste mit lila Tuch
	mark(METAL)
	plated(-1.0, V(-0.265, 1.45, 0), V(0.165, 0.14, 0.17), [BONE], PURPLE.lightened(0.15), 0.42)
	mark(METAL, 0, 4)
	plated(1.0, V(0.265, 1.45, 0), V(0.165, 0.14, 0.17), [BONE], PURPLE.lightened(0.15), 0.42)
	mark(METAL, 0, 5)
	plated(1.0, V(0.265, 1.45, 0), V(0.16, 0.12, 0.16), [Color("8d8aa8")], old, 0.42)
	# Fetzen eines Umhangs bei der Haelfte
	mark(CLOTH, 2, 4)
	both([V(-0.2, 1.45, -0.13), V(0.2, 1.45, -0.13), V(0.26, 0.95, -0.28), V(0.13, 1.05, -0.27), V(0.05, 0.84, -0.3), V(-0.08, 1.02, -0.28), V(-0.24, 0.9, -0.28)], V(0, 0.15, -1), Color("7e4ac0"), rag)
	mark()
	arm_on()
	pole(V(-0.36, 0.2, 0.34), V(-0.42, 2.05, 0.26), 0.032, Color("6a5244"))
	if fine:
		m.tube([V(-0.418, 1.9, 0.264), V(-0.42, 2.06, 0.258)], [0.05, 0.05], IRON.lightened(0.1), 5, false)
	# grosses Sensenblatt quer ueber der Reihe
	mark()
	var c := V(-0.42, 2.02, 0.26)
	var top := [c + V(-0.02, 0.1, -0.01), c + V(0.34, 0.13, 0.12), c + V(0.66, 0.0, 0.2), c + V(0.88, -0.26, 0.24)]
	var bot := [c + V(-0.02, -0.1, 0.01), c + V(0.32, -0.08, 0.14), c + V(0.6, -0.17, 0.21), c + V(0.88, -0.26, 0.24)]
	var teal := Color("18e8d0")
	for i in 3:
		var a := EDGE.lerp(teal, 0.35 * i)
		both([top[i], top[i + 1], bot[i + 1], bot[i]], V(-0.25, 0.45, 1).normalized(), a, a.darkened(0.12))
	if fine: # helle Schneide
		for i in 3:
			var e: Vector3 = bot[i].lerp(top[i], 0.24)
			var f: Vector3 = bot[i + 1].lerp(top[i + 1], 0.24)
			var o := V(-0.25, 0.45, 1).normalized()
			m._flat([bot[i] + o * 0.006, bot[i + 1] + o * 0.006, f + o * 0.006, e + o * 0.006], o, hot if i > 0 else WHITE)
	off()
	# Schaedel: Jochbein, Augenhoehlen, Nasenloch, loser Kiefer mit Zaehnen
	mark()
	var h := V(0, 1.7, 0.05)
	var r := 0.195
	m.bumps = [[h + V(0, 0.45, 0.85) * r, 0.35 * r, V(0, 0, 0.1) * r]]
	for s: float in [-1.0, 1.0]:
		m.bumps.append([h + V(s * 0.66, -0.25, 0.6) * r, 0.24 * r, V(s * 0.12, 0, 0.12) * r])
	m.loft([[h + V(0, -0.55, 0.25) * r, 0.5 * r, 0.6 * r, old], [h + V(0, -0.3, 0.16) * r, 0.72 * r, 0.8 * r, BONE], [h + V(0, 0.15, 0.02) * r, 0.98 * r, 0.98 * r, BONE], [h + V(0, 0.68, -0.05) * r, 0.8 * r, 0.84 * r, BONE], [h + V(0, 1.0, -0.05) * r, 0, 0, BONE]], seg(8, 10), true, Vector3.BACK, 0, TAU, 0, false)
	m.bumps = []
	m.loft([[h + V(0, -1.08, 0.42) * r, 0.34 * r, 0.42 * r, old], [h + V(0, -0.72, 0.28) * r, 0.52 * r, 0.62 * r, BONE]], seg(5, 6), true, Vector3.BACK, 0, TAU, 0, false)
	mark()
	for s: float in [-1.0, 1.0]:
		m.disc(h + V(s * 0.38, 0.1, 0.98) * r, V(s * 0.4, 0, 1), 0.27 * r, 0.27 * r, NIGHT, 6)
		m.disc(h + V(s * 0.38, 0.1, 1.03) * r, V(s * 0.4, 0, 1), 0.17 * r, 0.17 * r, soul, 4)
	m._flat([h + V(0, -0.08, 1.02) * r, h + V(0.1, -0.3, 1.0) * r, h + V(-0.1, -0.3, 1.0) * r], Vector3.BACK, NIGHT)
	m._flat([h + V(-0.36, -0.52, 0.93) * r, h + V(0.36, -0.52, 0.93) * r, h + V(0.3, -0.72, 0.95) * r, h + V(-0.3, -0.72, 0.95) * r], V(0, -0.1, 1), NIGHT)
	for i in seg(3, 5):
		var x := (i - (seg(3, 5) - 1) / 2.0) * 0.62 / seg(3, 5)
		m._flat([h + V(x - 0.045, -0.5, 0.97) * r, h + V(x + 0.045, -0.5, 0.97) * r, h + V(x + 0.035, -0.7, 0.98) * r, h + V(x - 0.035, -0.7, 0.98) * r], Vector3.BACK, WHITE)
	# Riss im Schaedel oder Rest eines Helms
	mark(PLAIN, 1, 0)
	m.strip([h + V(0.3, 0.42, 0.93) * r, h + V(0.18, 0.62, 0.87) * r, h + V(0.34, 0.85, 0.62) * r], [V(0.3, 0.3, 1), V(0.2, 0.6, 0.8), V(0.3, 0.9, 0.5)], [0.012, 0.022, 0.01], NIGHT)
	mark(METAL, 1, 5)
	m.panel([[h + V(0, 0.4, 0.0) * r, 1.03 * r, 1.06 * r, Color("7a7696")], [h + V(0, 0.62, -0.02) * r, 0.98 * r, 1.0 * r, Color("a9a4c4")]], -PI, PI, seg(8, 10), 0.004, false)
	# Seelenflamme
	mark()
	m.loft([[h + V(0, 0.75, -0.05) * r, 0.14, 0.14, soul], [h + V(0, 1.15, -0.2) * r, 0.17, 0.17, soul], [h + V(0, 1.8, -0.5) * r, 0.1, 0.1, hot], [h + V(0, 2.8, -1.2) * r, 0, 0, hot]], 6, true, Vector3.BACK, 0, TAU, 0, false)
	for s: float in [-1.0, 1.0]:
		lock(h + V(s * 0.5, 0.85, -0.2) * r, h + V(s * 0.95, 1.75, -0.5) * r, 0.075, soul, hot)


## Glutorange, weite Fledermausfluegel, Hoerner, Dreizack. Hoerner, Bart und Schmuck wechseln.
func _imp() -> void:
	var orange := Color("ff6c10")
	var belly := Color("ffc23c")
	var dark := Color("5a2050")
	var wing := Color("9c2486")
	hip = 0.5
	sho = 0.9
	mark(SOFT)
	for s: float in [-1.0, 1.0]:
		plainly(paw_leg.bind(s, 0.13, 0.095, orange, dark, 0.05 if s < 0 else -0.04))
	m.bumps = [[V(0, 0.62, 0.17), 0.12, V(0, 0, 0.045)]]
	m.loft([[V(0, 0.4, -0.02), 0.1, 0.09, orange], [V(0, 0.54, 0.0), 0.19, 0.17, [belly, orange]], [V(0, 0.72, 0.02), 0.185, 0.165, [belly, orange]], [V(0, 0.9, 0.03), 0.175, 0.13, orange], [V(0, 1.04, 0.06), 0.09, 0.09, orange], [V(0, 1.13, 0.09), 0.08, 0.08, orange]], seg(8, 9), true, Vector3.BACK, 0, TAU, 0, false)
	m.bumps = []
	# Schmaler Gurt mit Schaedelschnalle
	mark()
	up([[0.51, 0.2, 0.185, NIGHT], [0.565, 0.202, 0.187, NIGHT.lightened(0.12)]], 7)
	m.disc(V(0, 0.54, 0.2), Vector3.BACK, 0.05, 0.05, GOLD, 5)
	mark(SOFT)
	arm_on()
	var g := V(-0.38, 0.8, 0.28)
	arm(-1, V(-0.18, 0.88, 0.03), V(-0.34, 0.74, 0.0), g, 0.068, orange, orange, dark, true)
	mark()
	pole(V(-0.38, 0.12, 0.28), V(-0.38, 1.45, 0.28), 0.028, dark)
	mark(METAL)
	for s: float in [-1.0, 0.0, 1.0]:
		m.tube([V(-0.38, 1.42, 0.28), V(-0.38 + s * 0.15, 1.53, 0.28), V(-0.38 + s * 0.13, 1.87 + 0.1 * (1 - absf(s)), 0.28)], [0.034, 0.036, 0.0], [EDGE, EDGE, WHITE], 4, false)
	off()
	mark(SOFT)
	arm(1, V(0.18, 0.88, 0.03), V(0.35, 0.76, 0.0), V(0.38, 0.92, 0.26), 0.068, orange, orange, dark)
	mark()
	m.loft([[V(0.38, 0.98, 0.28), 0.03, 0.03, glow(Color("ff8a10"))], [V(0.38, 1.08, 0.28), 0.1, 0.1, glow(Color("ffa81e"))], [V(0.38, 1.36, 0.24), 0, 0, glow(Color("fff07a"))]], 5, true, Vector3.BACK, 0, TAU, 0, false)
	mark(SOFT)
	var h := V(0, 1.2, 0.1)
	var r := 0.208
	imp_face(h, r, orange, Color("b83408"), glow(Color("fff04a")), 0.8)
	for s: float in [-1.0, 1.0]:
		lock(h + V(s * 0.8, 0.0, 0) * r, h + V(s * 1.75, 0.45, -0.3) * r, 0.26 * r, orange, dark)
	# Hoerner nach oben oder als Widderhorn
	mark(PLAIN, 0, 4)
	for s: float in [-1.0, 1.0]:
		m.tube([h + V(s * 0.45, 0.6, 0.1) * r, h + V(s * 0.95, 1.25, 0.05) * r, h + V(s * 0.75, 2.1, 0.35) * r], [0.32 * r, 0.22 * r, 0.0], [dark, dark, BONE], seg(4, 5), false)
	mark(PLAIN, 0, 5)
	for s: float in [-1.0, 1.0]:
		m.tube([h + V(s * 0.5, 0.62, 0.05) * r, h + V(s * 1.1, 1.15, -0.35) * r, h + V(s * 1.55, 0.95, 0.25) * r], [0.34 * r, 0.27 * r, 0.0], [dark, dark, BONE], seg(4, 5), false)
	mark(PLAIN, 1, 4)
	lock(h + V(0, -0.85, 0.65) * r, h + V(0, -1.75, 0.95) * r, 0.05, dark, dark)
	# Fluegel: flach und weit, von oben als Faecher zu sehen, mit Fingerknochen und Krallen
	mark(SOFT)
	for s: float in [-1.0, 1.0]:
		var root := V(s * 0.08, 0.95, -0.1)
		var wrist := V(s * 0.45, 1.3, -0.3)
		var tips := [V(s * 1.0, 1.3, -0.35), V(s * 0.98, 0.95, -0.62), V(s * 0.62, 0.72, -0.72), V(s * 0.12, 0.66, -0.38)]
		m.tube([root, wrist, tips[0]], [0.045, 0.036, 0.01], dark, 4, false)
		var nn := V(-s * 0.3, 0.75, 0.6).normalized()
		for i in 3:
			var mid: Vector3 = (tips[i] + tips[i + 1]) / 2 + (wrist - (tips[i] + tips[i + 1]) / 2) * 0.25
			var c := wing if i % 2 == 0 else wing.lightened(0.14)
			both([wrist, tips[i], mid, tips[i + 1]], nn, c, c.lightened(0.05))
			if fine and i > 0:
				for q: float in [-1.0, 1.0]:
					m.strip([wrist + nn * q * 0.012, tips[i] + nn * q * 0.006], [nn * q, nn * q], [0.04, 0.012], dark)
		both([wrist, tips[3], root], nn, wing, wing)
		lock(wrist, wrist + V(s * 0.02, 0.14, 0.06), 0.03, dark, BONE)
	m.tube([V(0, 0.52, -0.14), V(0.1, 0.4, -0.4), V(0.26, 0.6, -0.52)], [0.04, 0.032, 0.02], orange, 4, false)
	mark()
	lock(V(0.25, 0.58, -0.52), V(0.34, 0.8, -0.52), 0.07, dark, dark)


## Graurosa Riese: Bauch, Muskeln und schwere Arme, Schuppenschurz, Keule mit Nagelringen, Beute am Guertel
func _ogre() -> void:
	var hide := Color("bd8a98")
	var soft := Color("dfb0b4")
	var dark := Color("8a5c72")
	var iron := Color("56517a")
	var s2 := seg(9, 11)
	hip = 0.62
	sho = 1.36
	mark(SOFT)
	for s: float in [-1.0, 1.0]:
		var z := 0.05 if s < 0 else -0.04
		k.limb = Vector2(s * 0.55, hip)
		m.loft([[V(s * 0.2, 0.66, 0), 0.2, 0.2, hide], [V(s * 0.235, 0.46, 0.02 + z * 0.5), 0.18, 0.185, hide], [V(s * 0.25, 0.3, 0.02 + z), 0.145, 0.15, hide], [V(s * 0.26, 0.16, z), 0.135, 0.145, dark], [V(s * 0.26, 0.07, z), 0.15, 0.16, dark]], s2, false, Vector3.BACK, 0, TAU, 0, false)
		m.loft([[V(s * 0.26, 0.06, -0.14 + z), 0.08, 0.05, dark], [V(s * 0.27, 0.075, 0.0 + z), 0.145, 0.08, dark], [V(s * 0.285, 0.065, 0.16 + z), 0.155, 0.065, dark], [V(s * 0.29, 0.05, 0.25 + z), 0.13, 0.045, dark]], 8, false, Vector3.UP)
		for i in 3:
			m.ball(V(s * 0.29 + (i - 1) * 0.09, 0.05, 0.27 + z), V(0.042, 0.035, 0.045), BONE, 5, 2)
	off()
	# Rumpf aus einem Stueck: Huefte, Bauch, Brust, Rueckenmuskeln, Nacken
	m.bumps = [[V(0, 0.86, 0.48), 0.2, V(0, -0.03, 0.05)], [V(0, 1.2, 0.33), 0.07, V(0, 0, -0.045)], [V(0, 1.25, -0.3), 0.12, V(0, 0, 0.05)], [V(0, 0.95, -0.32), 0.12, V(0, 0, 0.035)]]
	for s: float in [-1.0, 1.0]:
		m.bumps.append([V(s * 0.19, 1.26, 0.27), 0.15, V(0, -0.02, 0.075)])
		m.bumps.append([V(s * 0.2, 1.3, -0.26), 0.16, V(0, 0, -0.06)])
		m.bumps.append([V(s * 0.4, 0.8, 0.12), 0.14, V(s * 0.04, -0.02, 0)])
	m.loft([[V(0, 0.52, -0.02), 0.22, 0.19, dark], [V(0, 0.6, -0.02), 0.34, 0.29, hide], [V(0, 0.72, 0.03), 0.42, 0.37, [soft, hide]], [V(0, 0.86, 0.07), 0.46, 0.41, [soft, hide]], [V(0, 1.0, 0.06), 0.45, 0.38, [soft, hide]], [V(0, 1.1, 0.03), 0.435, 0.33, [soft, hide]], [V(0, 1.2, 0.02), 0.445, 0.31, [soft, hide]], [V(0, 1.32, 0.0), 0.43, 0.29, hide], [V(0, 1.44, 0.0), 0.34, 0.25, hide], [V(0, 1.53, 0.04), 0.2, 0.18, hide], [V(0, 1.6, 0.1), 0.12, 0.12, hide]], seg(14, 16), true, Vector3.BACK, 0, TAU, 0, false)
	m.bumps = []
	m.disc(V(0, 0.88, 0.532), V(0, -0.05, 1), 0.03, 0.035, dark, 6)
	if fine: # alte Narbe quer ueber den Bauch
		m.strip([V(-0.3, 1.02, 0.36), V(-0.2, 0.96, 0.438), V(-0.1, 0.93, 0.49)], [V(-0.5, 0.1, 1), V(-0.4, 0.1, 1), V(-0.2, 0.1, 1)], [0.012, 0.04, 0.012], Color("f0c8c4"))
	# Guertel und Schurz: geschlossener weiter Rock mit Falten, Beine schwingen darunter frei
	mark(CLOTH)
	m.loft([[V(0, 0.745, 0.03), 0.44, 0.39, LEATHER], [V(0, 0.735, 0.03), 0.475, 0.425, LEATHER], [V(0, 0.64, 0.0), 0.48, 0.425, LEATHER.darkened(0.2)], [V(0, 0.635, 0.0), 0.46, 0.405, PURPLE]], 14, true, Vector3.BACK, 0, TAU, 0, false)
	var plum := Color("8630c0")
	m.panel([[V(0, 0.65, 0.0), 0.455, 0.4, plum], [V(0, 0.5, 0.0), 0.5, 0.48, plum, 0, 0.02], [V(0, 0.25, 0.0), 0.545, 0.555, plum.darkened(0.12), 0, 0.07]], -PI, PI, 16, 0.0)
	# Ueberlappende Eisenschuppen vorn und an den Seiten
	mark(METAL)
	for row in 2:
		var many := 6 - row
		for i in many:
			var a := (i - (many - 1) / 2.0) * 0.5
			var q := V(sin(a), 0, cos(a))
			var x := V(cos(a), 0, -sin(a)) * 0.1
			var hi := V(0, 0.64 - row * 0.15, 0) + V(q.x * (0.485 + row * 0.03), 0, q.z * (0.43 + row * 0.06))
			var lo := V(0, 0.42 - row * 0.13, 0) + V(q.x * (0.535 + row * 0.03), 0, q.z * (0.53 + row * 0.04))
			m._flat([hi - x, hi + x, lo.lerp(hi, 0.35) + x, lo, lo.lerp(hi, 0.35) - x], (q + V(0, 0.2, 0)).normalized(), iron.lightened(0.1 * row) if i % 2 else iron.lightened(0.12 + 0.1 * row))
	# Schaedel als Schnalle, zwei kleinere daneben
	mark()
	m.dome(V(0, 0.69, 0.42), V(0.11, 0.11, 0.07), BONE, 7, 3, Basis(), -PI / 2)
	eyes(V(0, 0.7, 0.492), 0.038, 0.024, 0.028, NIGHT)
	m._flat([V(-0.03, 0.64, 0.482), V(0.03, 0.64, 0.482), V(0.02, 0.62, 0.478), V(-0.02, 0.62, 0.478)], Vector3.BACK, NIGHT)
	if fine:
		m.tube([V(-0.4, 0.68, 0.2), V(-0.46, 0.5, 0.28)], [0.012, 0.012], LEATHER, 3, false)
		m.ball(V(-0.47, 0.42, 0.29), V(0.07, 0.08, 0.075), BONE, 6, 3)
		eyes(V(-0.49, 0.43, 0.362), 0.028, 0.018, 0.02, NIGHT)
		# Sack mit Beute hinten am Guertel
		m.loft([[V(0.2, 0.42, -0.5), 0.09, 0.08, Color("a07c48")], [V(0.2, 0.52, -0.52), 0.16, 0.14, Color("b99358")], [V(0.2, 0.68, -0.45), 0.07, 0.06, Color("a07c48")], [V(0.2, 0.74, -0.44), 0.09, 0.08, Color("c8a468")]], 6, true, Vector3.BACK, 0, TAU, 0, false)
	# Brustriemen vorn und hinten
	m.strip([V(0.36, 1.4, 0.13), V(0.25, 1.3, 0.345), V(0.08, 1.14, 0.375), V(-0.12, 0.99, 0.475), V(-0.32, 0.85, 0.42), V(-0.44, 0.76, 0.25)], [V(0.5, 0.5, 1), V(0.3, 0.2, 1), V(0.1, 0.1, 1), V(-0.2, 0.1, 1), V(-0.7, 0, 1), V(-1, 0, 0.6)], 0.11, LEATHER.lightened(0.08))
	m.strip([V(0.36, 1.42, -0.1), V(0.24, 1.3, -0.345), V(0.0, 1.12, -0.31), V(-0.24, 0.93, -0.345), V(-0.42, 0.78, -0.2)], [V(0.4, 0.5, -1), V(0.2, 0.2, -1), V(0, 0, -1), V(-0.3, 0, -1), V(-1, 0, -0.8)], 0.11, LEATHER.lightened(0.08))
	m.disc(V(0.08, 1.14, 0.385), V(0.1, 0.1, 1), 0.07, 0.07, EDGE, 6)
	m.disc(V(0.08, 1.14, 0.393), V(0.1, 0.1, 1), 0.035, 0.035, PURPLE, 6)
	# Arme
	var g := V(-0.7, 0.86, 0.38)
	for s: float in [-1.0, 1.0]:
		mark(SOFT)
		if s < 0:
			arm_on()
		var hand := g if s < 0 else V(0.7, 0.72, 0.2)
		var el := V(s * 0.68, 1.02, 0.0)
		m.bumps = [[V(s * 0.6, 1.2, 0.18), 0.12, V(0, 0, 0.05)]]
		m.loft([[V(s * 0.26, 1.42, -0.01), 0.13, 0.16, hide], [V(s * 0.42, 1.4, -0.01), 0.2, 0.2, hide], [V(s * 0.55, 1.28, 0.0), 0.195, 0.195, hide], [V(s * 0.65, 1.1, 0.0), 0.14, 0.145, hide], [el.lerp(hand, 0.3), 0.16, 0.16, hide], [el.lerp(hand, 0.72), 0.115, 0.115, hide]], s2, false, Vector3.BACK, 0, TAU, 0, false)
		m.bumps = []
		mark(METAL)
		m.loft([[el.lerp(hand, 0.46), 0.162, 0.162, PURPLE.lightened(0.1)], [el.lerp(hand, 0.52), 0.163, 0.163, PURPLE.lightened(0.1)], [el.lerp(hand, 0.52), 0.153, 0.153, iron], [el.lerp(hand, 0.85), 0.128, 0.128, iron]], 9, false, Vector3.BACK, 0, TAU, 0, false)
		mark(SOFT)
		m.ball(hand, V(0.135, 0.13, 0.13), hide, 8, 4)
		if s < 0:
			var ax := V(-0.34, 0.92, 0.12).normalized()
			# Finger um den Griff
			for i in 4:
				var b := hand + ax * (0.09 - 0.06 * i)
				m.tube([b + V(-0.1, 0, 0.06), b + V(0.0, 0, 0.14), b + V(0.08, 0, 0.1)], [0.036, 0.042, 0.03], hide if i % 2 else hide.lightened(0.05), 5, false)
			mark()
			# Keule aus einem Astknorren: Rindenstuecke, drei Eisenbaender, Naegel
			m.loft([[g - ax * 0.34, 0.03, 0.03, WOOD.darkened(0.35)], [g - ax * 0.28, 0.066, 0.066, WOOD.darkened(0.25)], [g - ax * 0.2, 0.05, 0.05, WOOD.darkened(0.2)], [g + ax * 0.2, 0.06, 0.06, WOOD], [g + ax * 0.45, 0.115, 0.12, WOOD.darkened(0.08)], [g + ax * 0.68, 0.17, 0.155, WOOD], [g + ax * 0.88, 0.195, 0.19, WOOD.lightened(0.05)], [g + ax * 1.04, 0.17, 0.165, WOOD.lightened(0.08)], [g + ax * 1.09, 0.1, 0.1, Color("d8a868")]], seg(8, 9), false, Vector3.BACK)
			m.tube([g - ax * 0.16, g + ax * 0.02], [0.058, 0.058], LEATHER, 6, false)
			for y: float in [0.5, 0.94]:
				var rr := 0.145 if y < 0.6 else 0.205
				m.tube([g + ax * (y - 0.045), g + ax * (y + 0.045)], [rr, rr * 1.03], iron, 9)
			var x := ax.cross(Vector3.BACK).normalized()
			var zz := x.cross(ax).normalized()
			for i in 7:
				var a := i * 2.4
				var dd := x * cos(a) + zz * sin(a)
				var c := g + ax * (0.6 + 0.06 * i) + dd * 0.13
				m.spike(c, c + dd * 0.21 + ax * 0.03, 0.045, BONE, 5)
			if fine: # Astknoten
				m.ball(g + ax * 0.72 - x * 0.15 - zz * 0.05, V(0.06, 0.07, 0.06), WOOD.darkened(0.2), 5, 2)
		else:
			for i in 4:
				var b := hand + V(0, -0.08, (i - 1.5) * 0.068)
				m.tube([b, b + V(0.0, -0.1, 0.01), b + V(-0.05, -0.17, 0.015)], [0.045, 0.042, 0.02], [hide, hide, dark], seg(5, 6), false)
			m.tube([hand + V(-0.05, 0, 0.1), hand + V(-0.09, -0.09, 0.17)], [0.05, 0.03], hide, 6)
		# Schulterplatten in zwei Lagen mit Hornspitzen
		mark(METAL)
		var bb := Basis(Vector3.BACK, -s * 0.5)
		var c0 := V(s * 0.46, 1.44, -0.01)
		m.loft([[c0 + bb * V(s * 0.03, -0.17, 0), 0.215, 0.225, iron.darkened(0.12)], [c0 + bb * V(s * 0.02, -0.05, 0), 0.2, 0.21, iron]], 9, false, Vector3.BACK, 0, TAU, 0, false)
		m.loft([[c0 + bb * V(0, -0.055, 0), 0.25, 0.25, PURPLE.lightened(0.1)], [c0 + bb * V(0, 0.01, 0), 0.245, 0.245, PURPLE.lightened(0.1)], [c0 + bb * V(0, 0.01, 0), 0.23, 0.23, iron], [c0 + bb * V(0, 0.11, 0), 0.175, 0.175, iron], [c0 + bb * V(0, 0.17, 0), 0, 0, iron.lightened(0.15)]], 10, false, Vector3.BACK, 0, TAU, 0, false)
		mark()
		m.horn(c0 + bb * V(0, 0.13, 0), c0 + bb * V(s * 0.05, 0.27, 0), c0 + bb * V(s * 0.01, 0.42, 0), 0.065, BONE, 6)
		m.horn(c0 + bb * V(s * 0.14, 0.08, 0.02), c0 + bb * V(s * 0.27, 0.14, 0.03), c0 + bb * V(s * 0.33, 0.26, 0.04), 0.055, BONE, 6)
		if fine:
			for q: float in [-0.7, 0.7]:
				var n := bb * V(s * sin(0.9), 0.35, cos(0.9) * signf(q))
				m.dome(c0 + bb * V(s * 0.12, 0.03, 0.17 * signf(q)), V(0.035, 0.03, 0.035), EDGE, 5, 1, Basis(Quaternion(Vector3.UP, n.normalized())))
		off()
	# Kopf: runder Schaedel, schweres Kinn, Knollennase, Hauer
	mark(SOFT)
	var h := V(0, 1.68, 0.2)
	m.bumps = [[h + V(0, -0.13, 0.2), 0.08, V(0, -0.01, 0.04)], [h + V(0, 0.07, 0.17), 0.09, V(0, 0, 0.03)]]
	for s: float in [-1.0, 1.0]:
		m.bumps.append([h + V(s * 0.12, -0.05, 0.12), 0.06, V(s * 0.03, 0, 0.02)])
	m.loft([[h + V(0, -0.2, 0.04), 0.09, 0.08, soft], [h + V(0, -0.13, 0.05), 0.165, 0.15, [soft, hide]], [h + V(0, -0.04, 0.02), 0.175, 0.165, [soft, hide]], [h + V(0, 0.05, 0.0), 0.165, 0.165, hide], [h + V(0, 0.13, -0.02), 0.12, 0.125, hide], [h + V(0, 0.175, -0.03), 0, 0, hide]], seg(11, 12), true)
	m.bumps = []
	m.ball(h + V(0, -0.02, 0.2), V(0.055, 0.045, 0.055), Color("e8948e"), 7, 3)
	for s: float in [-1.0, 1.0]:
		m.ball(h + V(s * 0.042, -0.035, 0.195), V(0.03, 0.028, 0.035), Color("dc8480"), 5, 2)
	m.tube([h + V(-0.14, 0.07, 0.12), h + V(-0.05, 0.045, 0.19), h + V(0.05, 0.045, 0.19), h + V(0.14, 0.07, 0.12)], [0.026, 0.038, 0.038, 0.026], dark, 5)
	eyes(h + V(0, 0.016, 0.182), 0.078, 0.034, 0.024, glow(Color("ffd21e")), 0.0, 0.4)
	mark()
	m._flat([h + V(-0.1, -0.085, 0.215), h + V(0.1, -0.085, 0.215), h + V(0.08, -0.125, 0.235), h + V(-0.08, -0.125, 0.235)], V(0, -0.1, 1), Color("3a1626"))
	if fine:
		for x: float in [-0.045, 0.0, 0.05]:
			m._flat([h + V(x - 0.014, -0.123, 0.24), h + V(x + 0.014, -0.123, 0.24), h + V(x + 0.01, -0.096, 0.232), h + V(x - 0.01, -0.096, 0.232)], Vector3.BACK, BONE)
	for s: float in [-1.0, 1.0]:
		m.horn(h + V(s * 0.09, -0.125, 0.2), h + V(s * 0.125, -0.07, 0.25), h + V(s * 0.12, 0.035, 0.25), 0.036, BONE, 5)
	mark(SOFT)
	for s: float in [-1.0, 1.0]:
		m.loft([[h + V(s * 0.14, 0.0, 0.0), 0.06, 0.035, hide], [h + V(s * 0.29, 0.05, -0.05), 0, 0, dark]], 5, false, Vector3.BACK, 0, TAU, 0, false)
	mark()
	m.tube([h + V(0.225, -0.01, -0.02), h + V(0.23, -0.05, -0.015)], [0.032, 0.032], GOLD, 5)
	mark(SOFT)
	for i in 7:
		var a := lerpf(-1.5, 1.5, i / 6.0)
		lock(h + V(sin(a) * 0.1, 0.13 - 0.05 * absf(sin(a)), -0.04 - cos(a) * 0.07), h + V(sin(a) * 0.26, 0.2 + 0.05 * (i % 2), -0.1 - cos(a) * 0.2), 0.055, Color("4a3670"), Color("7448a0"))
	# Haarknoten mit Knochen
	m.tube([h + V(0, 0.15, -0.05), h + V(0, 0.24, -0.09), h + V(0, 0.3, -0.18), h + V(0, 0.2, -0.27)], [0.035, 0.04, 0.05, 0.0], [LEATHER, Color("4a3670"), Color("4a3670"), Color("7448a0")], 5, false)
	mark()