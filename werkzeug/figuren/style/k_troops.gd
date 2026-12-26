class_name KTroops
extends RefCounted
## Spielfiguren im Stil K fuer den Handybildschirm: je Truppe eine Leitfarbe und ein uebergrosses Merkmal.
## Direkt mit wenigen Dreiecken geformt, keine Nachreduktion. Blick +z, rechte Hand bei -x, Fuesse y = 0.

const SIZE := {guard = 1.0, spear = 1.0, hunter = 1.02, dwarf = 0.92, archer = 1.09, hare = 0.98, wolf = 1.06, cat = 1.0, rider = 1.0, captain = 1.5, hero = 1.2, hero_blaze = 1.2, healer = 1.04, engineer = 1.0, frost = 1.04, wolf_beast = 1.4,
	goblin = 1.0, darkelf = 1.08, orc = 1.2, undead = 1.0, imp = 0.92, ogre = 2.15, ysmeth = 1.3, sileth = 1.09, odrun = 1.06, merrowin = 1.34,
	urshka = 1.34, rauna = 1.12, rauna_beast = 1.5, qarrith = 1.3, vharoth = 1.5, vharoth_frei = 1.4}
## Leitfarben, auch fuer die Knoepfe
const LEAD := {guard = "2456e0", spear = "2fa8e6", hunter = "8f9a2a", dwarf = "f07a1a", archer = "17a548", hare = "f7c81c", wolf = "8f9bb0", cat = "0b8f98", rider = "4f8df5", captain = "d9a21c", hero = "d8343c", hero_blaze = "d8343c", healer = "f0709c", engineer = "8a5a30", frost = "62cdf5", wolf_beast = "5b6680",
	goblin = "8fcf1c", darkelf = "6a22b8", orc = "b83a20", undead = "2fd8c8", imp = "ff6a14", ogre = "b88a98", ysmeth = "3a4fc0", odrun = "ff8a2a", merrowin = "18b8a8",
	urshka = "e8e0d0", rauna = "8fa6c8", rauna_beast = "8fa6c8", qarrith = "e0327c", vharoth = "8a6cff"}

## Diese Truppen gibt es zweimal: schlicht fuer Sparsam und Mittel, dazu "_fein" fuer Hoch und Ultra
const FINE := ["guard", "orc", "spear", "hunter", "dwarf", "archer", "captain", "rider", "healer", "engineer", "frost", "hare", "wolf", "wolf_beast", "cat", "goblin", "darkelf", "undead", "imp", "ogre"]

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
	m.loft(rings, seg(6, 8), true, Vector3.BACK, -1.9, 1.9, 0, false)
	m.bumps = []
	if fine:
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
		m._flat([h + V(s * 0.03, 0.03, 0.19), h + V(s * 0.13, 0.055, 0.16), h + V(s * 0.12, 0.025, 0.165), h + V(s * 0.03, 0.005, 0.195)], V(s * 0.2, 0.2, 1), red.darkened(0.2))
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
	eyes(h + V(0, 0.055, 0.142), 0.1, 0.036, 0.042, Color("2a1a14"), 0.0, 1.0)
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


## Tarin, die Hauptfigur: Klingenmeister mit Pferdeschwanz, schwerer Schulter an der Schwerthand,
## halbem rotem Umhang und Eidfeuer am Schwert. Flammen haben UV.x = 9, damit der Shader sie flackern laesst.
## Sileth vom Haus Silberlaub, nur fuer das Portraet: silbernes Haar, waches Gesicht
func _sileth() -> void:
	_archer(Color("dfe6f4"), true)


func _hero(wild := 1.0) -> void:
	var red := Color("e2303c")
	var wine := Color("96182c")
	var navy := Color("2b4796")
	var hair := Color("574378")
	var dark := Color("3a2b56")
	hip = 0.86
	sho = 1.42
	leg(-1, 0.12, 0.1, navy, WHITE, 0.07, 0.21)
	leg(1, 0.12, 0.1, navy, WHITE, -0.06, 0.21)
	k.limb = Vector2.ZERO
	# Rock mit Goldsaum, Guertel, weisser Brustpanzer ueber blauem Wams
	up([[0.55, 0.31, 0.27, GOLD], [0.61, 0.3, 0.26, GOLD], [0.611, 0.3, 0.26, red], [0.94, 0.195, 0.165, red], [0.95, 0.215, 0.185, GOLD], [1.02, 0.215, 0.185, GOLD], [1.021, 0.2, 0.17, navy], [1.09, 0.215, 0.18, navy], [1.1, 0.24, 0.2, WHITE], [1.27, 0.275, 0.21, WHITE], [1.36, 0.25, 0.19, GOLD], [1.4, 0.225, 0.17, GOLD], [1.401, 0.21, 0.16, navy], [1.46, 0.14, 0.13, navy], [1.54, 0.1, 0.1, red]], 8)
	m.disc(V(0, 0.985, 0.2), V(0, 0, 1), 0.05, 0.05, WHITE, 4)
	# Eidflamme auf der Brust
	m._flat([V(0, 1.12, 0.215), V(0.075, 1.2, 0.228), V(0, 1.36, 0.225), V(-0.075, 1.2, 0.228)], V(0, 0.05, 1), Color("ff8a1e"))
	m._flat([V(0, 1.135, 0.226), V(0.04, 1.195, 0.236), V(0, 1.28, 0.236), V(-0.04, 1.195, 0.236)], V(0, 0.05, 1), glow(Color("fff0a0")))
	# halber Umhang ueber der linken Seite
	var fall := [[V(0, 1.53, 0), 0.17, 0.16, red], [V(0, 1.44, -0.01), 0.31, 0.25, red], [V(0.03, 0.62, -0.05), 0.47, 0.42, red, 0, 0.06], [V(0.03, 0.62, -0.05), 0.47, 0.42, GOLD, 0, 0.06], [V(0.03, 0.54, -0.05), 0.48, 0.44, GOLD, 0, 0.06]]
	m.panel(fall, 1.15, 3.75, 8, 0.02)
	# Schwertarm mit dreifacher Schulterplatte
	arm(-1, V(-0.29, 1.38, 0), V(-0.43, 1.14, 0), V(-0.4, 1.1, 0.29), 0.092, navy, WHITE, LEATHER, true)
	var g := V(-0.4, 1.1, 0.31)
	var d := V(-0.3, 0.9, 0.3).normalized()
	var side := d.cross(V(0, 0, 1)).normalized()
	var long := 1.18
	sword(g, d, side, long, 0.085, Color("fff2c0"), GOLD, LEATHER, 0.17)
	k.limb = Vector2(9, sho)
	var out := side.cross(d)
	var cols := [Color("ff7a14"), Color("ffb020"), Color("f0441c")]
	for i in 13:
		var t := 0.22 + i * long * 0.074
		var a := i * 2.4
		var q := (side * sin(a) + out * cos(a) * 0.6) * 0.06
		var w := (0.075 - 0.0022 * i) * lerpf(1.0, wild, 0.5)
		m.loft([[g + d * t + q * 0.5, w, w * 0.6, glow(cols[(i + 1) % 3])], [g + d * (t + 0.14 * wild) + q * 1.7 * wild, w * 0.62, w * 0.4, glow(cols[i % 3])], [g + d * (t + 0.3 * wild) + q * 1.3 * wild + V(0, 0.05, 0), 0, 0, glow(Color("ffd84a"))]], 4, false, out, 0, TAU, 0, false)
	off()
	for i in 3:
		var b := Basis(Vector3.BACK, 0.45)
		var at := V(-0.32 - 0.045 * i, 1.5 - 0.085 * i, 0)
		m.loft([[at + b * V(0, -0.05, 0), 0.2, 0.2, GOLD], [at + b * V(0, -0.015, 0), 0.198, 0.198, GOLD], [at + b * V(0, -0.01, 0), 0.188, 0.188, WHITE], [at + b * V(0, 0.09, 0), 0.13, 0.13, WHITE], [at + b * V(0, 0.14, 0), 0, 0, WHITE]], 7, false, Vector3.BACK, 0, TAU, 0, false)
	arm(1, V(0.28, 1.38, 0), V(0.43, 1.16, 0), V(0.33, 1.03, 0.22), 0.088, navy, WHITE, LEATHER)
	# Kopf: gleiche Groesse wie bei den Trupps, wildes Haar, rotes Stirnband
	var h := V(0, 1.7, 0.03)
	head(h, 0.158, SKIN, SKIN)
	for q: Array in [[0.034, 0.04, 0.0, Color("fdfdff")], [0.022, 0.036, 0.004, Color("5a2fd0")], [0.011, 0.02, 0.008, Color("1c1030")]]:
		for s: float in [-1.0, 1.0]:
			m.disc(h + V(s * 0.056, 0.012, 0.155 + q[2]), V(s * 0.3, 0.05, 1), q[0], q[1], q[3], 6)
	for s: float in [-1.0, 1.0]: # Brauen
		m._flat([h + V(s * 0.02, 0.05, 0.166), h + V(s * 0.095, 0.068, 0.146), h + V(s * 0.095, 0.052, 0.147), h + V(s * 0.02, 0.036, 0.168)], V(0, 0, 1), dark)
	m._flat([h + V(-0.026, -0.082, 0.152), h + V(0.026, -0.082, 0.152), h + V(0.02, -0.093, 0.15), h + V(-0.02, -0.093, 0.15)], V(0, 0, 1), Color("a04a3a"))
	hood(h, 0.158, hair, [[h + V(0, -0.02, -0.02), 0.178, 0.18, hair], [h + V(0, -0.2, -0.04), 0.14, 0.15, dark]], 0.95)
	m.panel([[h + V(0, 0.07, 0), 0.177, 0.18, red], [h + V(0, 0.115, 0), 0.174, 0.177, red]], -PI, PI, 8, 0.008, false)
	for q: Array in [[-0.12, 0.13, 0.12, -0.18, 0.0, 0.14], [-0.05, 0.17, 0.13, -0.05, 0.075, 0.205], [0.05, 0.17, 0.13, 0.11, 0.08, 0.185], [0.12, 0.13, 0.12, 0.185, -0.02, 0.13], [-0.16, 0.05, 0.06, -0.2, -0.15, 0.07], [0.16, 0.05, 0.06, 0.2, -0.15, 0.07]]:
		lock(h + V(q[0], q[1], q[2]), h + V(q[3], q[4], q[5]), 0.055, hair, dark)
	for q: Array in [[-0.1, 0.03, -0.25, 0.21, -0.02], [-0.03, 0.07, -0.08, 0.27, 0.05], [0.07, 0.05, 0.16, 0.25, 0.0], [0.12, -0.02, 0.27, 0.16, -0.08], [-0.05, -0.06, -0.15, 0.24, -0.2], [0.05, -0.05, 0.08, 0.27, -0.17], [-0.12, -0.06, -0.26, 0.09, -0.16]]:
		lock(h + V(q[0], 0.12, q[1]), h + V(q[2], q[3], q[4]), 0.085, hair, hair.lightened(0.12))
	# Pferdeschwanz mit roter Schleife
	m.tube([h + V(0, 0.1, -0.16), h + V(0, 0.13, -0.23)], [0.055, 0.055], red, 5)
	m.tube([h + V(0, 0.13, -0.22), h + V(-0.03, 0.02, -0.36), h + V(-0.05, -0.3, -0.42), h + V(-0.02, -0.56, -0.36)], [0.05, 0.085, 0.065, 0.0], [hair, hair, hair, dark], 5, false)
	for s: float in [-1.0, 1.0]:
		lock(h + V(s * 0.03, 0.12, -0.2), h + V(s * 0.19, 0.0, -0.33), 0.04, red, wine)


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
	_wolf_beast(Color("aab8cc"), Color("56657f"), Color("ffffff"), Color("127a86"), Color("e6edf6"))


## Rauna Grauwind: schmale silbergraue Woelfin, weiter Umhang, zwei Sichelklingen,
## Binden an den Armen, mit denen sie sich selbst zurueckhaelt
func _rauna(cloth := Color("127a86"), hooded := true) -> void:
	var fur := Color("a9b7cb")
	var light := Color("f4f7fb")
	var dark := Color("56657f")
	var deep := cloth.darkened(0.35)
	hip = 0.84
	sho = 1.36
	beast_leg(-1, 0.14, 0.12, fur, dark, 0.07, deep)
	beast_leg(1, 0.14, 0.12, fur, dark, -0.05, deep)
	up([[0.56, 0.3, 0.26, light, 0, 0.1], [0.62, 0.29, 0.25, light, 0, 0.1], [0.621, 0.29, 0.25, cloth, 0, 0.1], [0.93, 0.18, 0.155, cloth], [0.94, 0.2, 0.175, LEATHER], [1.02, 0.2, 0.175, LEATHER], [1.021, 0.18, 0.16, cloth], [1.24, 0.25, 0.19, cloth, 0.02], [1.38, 0.2, 0.16, cloth, 0.03], [1.5, 0.1, 0.1, fur, 0.07]], 9)
	m.disc(V(0, 0.98, 0.19), V(0, 0, 1), 0.05, 0.05, WHITE, 6)
	# helles Brustfell
	for i in 5:
		var x := (i - 2) * 0.07
		lock(V(x, 1.4 - absf(x) * 0.3, 0.17), V(x * 0.8, 1.14 + absf(x) * 0.6, 0.27), 0.075, light, light.darkened(0.12))
	cape(1.46, 0.36, 0.28, 0.55, 0.85, cloth, light, 0.55, 9, -0.02, 0.12)
	for s: float in [-1.0, 1.0]:
		var hand := V(s * 0.46, 0.98, 0.33)
		arm(s, V(s * 0.27, 1.33, 0.02), V(s * 0.44, 1.08, 0.0), hand, 0.085, fur, light, dark, s < 0)
		# Binden mit losem Ende
		var el := V(s * 0.44, 1.08, 0.0)
		for i in 2:
			var c := el.lerp(hand, 0.38 + 0.34 * i)
			var ax := (hand - el).normalized()
			m.tube([c - ax * 0.035, c + ax * 0.035], [0.084, 0.084], Color("c8a050"), 5)
		lock(el.lerp(hand, 0.4), el.lerp(hand, 0.4) + V(s * 0.1, -0.24, -0.05), 0.05, Color("c8a050"), Color("c8a050"))
		if hooded:
			# Sichelklinge nach vorn
			var pts := []
			for i in 5:
				var a := -0.5 + i * 0.52
				pts.append(hand + V(s * 0.1 * sin(a * 0.9), 0.02 + 0.5 * sin(a) * 0.62, 0.12 + 0.36 * (1.0 - cos(a))))
			pole(hand - V(0, 0.15, 0), hand + V(0, 0.1, 0.03), 0.034, LEATHER)
			m.tube(pts, [0.03, 0.06, 0.066, 0.05, 0.0], [STEEL.darkened(0.2), STEEL, WHITE, WHITE, WHITE], 4, false)
		elif s < 0:
			# langer Speer mit blauer Fahne
			var d := V(-0.1, 0.97, 0.16).normalized()
			pole(hand - d * 0.85, hand + d * 1.0, 0.03, WOOD)
			leaf(hand + d * 0.98, d, 0.42, 0.1, WHITE)
			lock(hand + d * 0.9, hand + d * 0.72 + V(-0.32, -0.1, -0.16), 0.09, cloth, light)
		off()
	# Kragen aus hellem Fell
	for i in 9:
		var t := (i + 0.5) * TAU / 9
		var q := V(sin(t), 0, cos(t))
		lock(V(q.x * 0.2, 1.46, 0.02 + q.z * 0.16), V(q.x * 0.36, 1.33, 0.0 + q.z * 0.31), 0.1, light, light.darkened(0.15))
	var h := V(0, 1.7, 0.17)
	var r := 0.168
	wolf_head(h, r, fur, light, dark)
	for x: float in [-1.0, 1.0]:
		# grosse helle Augen mit dunklem Rand
		m.disc(h + V(x * 0.44, 0.36, 0.72) * r, V(x * 0.55, 0.35, 1), 0.3 * r, 0.24 * r, dark.darkened(0.4), 6)
		m.disc(h + V(x * 0.45, 0.37, 0.8) * r, V(x * 0.55, 0.35, 1), 0.2 * r, 0.17 * r, glow(Color("8ff4ff")), 6)
		m.disc(h + V(x * 0.45, 0.37, 0.85) * r, V(x * 0.55, 0.35, 1), 0.07 * r, 0.12 * r, Color("10202c"), 4)
	if hooded:
		m.panel([[h + V(0, -0.24, -0.1), 0.22, 0.19, cloth], [h + V(0, 0.0, -0.1), 0.225, 0.2, cloth], [h + V(0, 0.13, -0.14), 0.16, 0.15, cloth], [h + V(0, 0.18, -0.18), 0.0, 0.0, cloth]], 1.35, TAU - 1.35, 8, 0.03)
	# langes Haar nach hinten, zwei duenne Zoepfe hinter den Wangen
	for q: Array in [[0.0, 0.13, -0.1, 0.0, -0.1, -0.4], [-0.09, 0.1, -0.1, -0.2, -0.16, -0.34], [0.09, 0.1, -0.1, 0.2, -0.16, -0.34]]:
		lock(h + V(q[0], q[1], q[2]), h + V(q[3], q[4], q[5]), 0.12, WHITE, fur)
	for x: float in [-1.0, 1.0]:
		m.tube([h + V(x * 0.17, 0.0, -0.05), h + V(x * 0.25, -0.2, 0.02), h + V(x * 0.25, -0.5, 0.08)], [0.036, 0.04, 0.0], [WHITE, WHITE, fur], 4, false)
		m.ball(h + V(x * 0.25, -0.24, 0.03), V(0.05, 0.034, 0.05), GOLD, 5, 3)
	m.tube([V(0, 0.9, -0.14), V(0.08, 0.8, -0.44), V(0.16, 0.46, -0.62)], [0.06, 0.15, 0.0], [fur, light, light], 6, false)


## Urshka Breitnarbe: Orkkriegerin mit Fellkragen, Narbe quer ueber dem Gesicht, langem Zopf und Gleve
func _urshka(glaive := true) -> void:
	var skin := Color("b8482a")
	var deep := Color("8a2c1a")
	var steel := Color("5a5f78") if glaive else Color("7a4a2c")
	var cloth := Color("c9202e") if glaive else Color("1f6f86")
	var pelt := Color("f2ece0")
	var hair := Color("231a2c")
	hip = 0.86
	sho = 1.42
	leg(-1, 0.17, 0.135, Color("4a2c3a"), steel, 0.07, 0.27, 0.6)
	leg(1, 0.17, 0.135, Color("4a2c3a"), steel, -0.05, 0.27, 0.6)
	up([[0.74, 0.25, 0.22, cloth], [0.92, 0.23, 0.2, cloth], [0.921, 0.26, 0.23, GOLD], [1.0, 0.26, 0.23, GOLD], [1.001, 0.22, 0.19, skin], [1.1, 0.23, 0.2, skin], [1.101, 0.27, 0.23, steel], [1.32, 0.33, 0.26, steel, 0.02], [1.46, 0.28, 0.21, steel, 0.03], [1.56, 0.13, 0.13, skin, 0.05]], 9)
	# Schurz vorn und hinten, Salzornament als Raute
	for q: float in [0.0, PI]:
		m.panel([[V(0, 0.93, 0), 0.25, 0.22, cloth], [V(0, 0.6, 0), 0.32, 0.32, cloth], [V(0, 0.34, 0), 0.34, 0.38, cloth, 0, 0.05], [V(0, 0.34, 0), 0.34, 0.38, pelt, 0, 0.05], [V(0, 0.26, 0), 0.35, 0.4, pelt, 0, 0.05]], q - 0.85, q + 0.85, 5, 0.02)
	m._flat([V(0, 0.44, 0.4), V(0.08, 0.6, 0.36), V(0, 0.76, 0.3), V(-0.08, 0.6, 0.36)], V(0, 0.2, 1), pelt)
	m.disc(V(0, 0.965, 0.245), V(0, 0, 1), 0.075, 0.075, pelt, 6)
	cape(1.52, 0.2, 0.36, 0.62, 0.8, cloth.darkened(0.25), pelt, 0.66, 9, -0.05, 0.1)
	var g := V(-0.54, 1.12, 0.36)
	arm(-1, V(-0.37, 1.4, 0.03), V(-0.58, 1.14, 0.0), g, 0.13, skin, steel, skin, true)
	var d := V(-0.14, 0.97, 0.14).normalized()
	if glaive:
		pole(g - d * 0.98, g + d * 0.86, 0.042, LEATHER)
		m.tube([g + d * 0.72, g + d * 0.86], [0.065, 0.065], GOLD, 6)
		# breite, geschwungene Klinge
		var o := V(-0.8, 0.12, 0.55).normalized()
		o = (o - d * o.dot(d)).normalized()
		var t := Transform3D(Basis(o, d, o.cross(d)), g + d * 0.84)
		k.extrude([Vector2(-0.05, 0), Vector2(0.1, 0.0), Vector2(0.2, 0.3), Vector2(0.17, 0.62), Vector2(0.0, 0.92), Vector2(-0.04, 0.5)], 0.055, STEEL.darkened(0.1), t)
		k.extrude([Vector2(0.1, 0.0), Vector2(0.2, 0.02), Vector2(0.31, 0.32), Vector2(0.24, 0.68), Vector2(0.0, 0.98), Vector2(0.17, 0.62), Vector2(0.2, 0.3)], 0.035, WHITE, t)
		lock(g + d * 0.8, g + d * 0.56 + V(-0.2, -0.05, -0.22), 0.09, cloth, cloth.darkened(0.3))
	else:
		pole(g - d * 0.62, g + d * 0.9, 0.058, LEATHER)
		var top := g + d * 0.96
		var o := V(0.75, 0.1, 0.62).normalized()
		m.tube([top - o * 0.36, top - o * 0.3, top + o * 0.3, top + o * 0.36], [0.2, 0.24, 0.24, 0.2], [pelt, Color("b9c4d8"), Color("b9c4d8"), pelt], 6)
		m.tube([top - o * 0.07, top + o * 0.07], [0.26, 0.26], GOLD, 6)
	off()
	arm(1, V(0.37, 1.4, 0.03), V(0.6, 1.16, -0.02), V(0.5, 0.96, 0.26), 0.13, skin, steel, skin)
	if glaive:
		# weisser Fellkragen, rechts eine Schulterplatte mit Hauern
		for i in 12:
			var t := (i + 0.5) * TAU / 12
			var q := V(sin(t), 0, cos(t))
			lock(V(q.x * 0.27, 1.56, q.z * 0.2), V(q.x * 0.53, 1.4 + 0.05 * (i % 2), q.z * 0.42), 0.15, pelt, pelt.darkened(0.18))
		m.loft([[V(-0.44, 1.42, 0.02), 0.25, 0.25, GOLD], [V(-0.44, 1.46, 0.02), 0.24, 0.24, steel], [V(-0.43, 1.58, 0.02), 0.16, 0.16, steel], [V(-0.42, 1.64, 0.02), 0, 0, steel]], 7, false, Vector3.BACK, 0, TAU, 0, false)
		for i in 2:
			lock(V(-0.45 - 0.12 * i, 1.56 - 0.07 * i, 0.03), V(-0.62 - 0.16 * i, 1.82 - 0.1 * i, 0.02), 0.075, BONE, BONE)
	else:
		pads(0.42, 1.48, V(0.24, 0.17, 0.23), steel, pelt, 0.4, 0.03)
	var h := V(0, 1.76, 0.12)
	var r := 0.18
	head(h, r, skin, skin, 1.15, true)
	m.loft([[h + V(0, -1.0, 0.4) * r, 0.5 * r, 0.42 * r, deep], [h + V(0, -0.55, 0.45) * r, 0.74 * r, 0.52 * r, skin]], 7, true)
	for x: float in [-1.0, 1.0]:
		for q: Array in [[0.24, 0.17, 0.0, Color("fdfdff")], [0.15, 0.16, 0.03, Color("e8a010")], [0.07, 0.1, 0.06, Color("241018")]]:
			m.disc(h + V(x * 0.38, 0.12, 0.96 + q[2]) * r, V(x * 0.3, 0.05, 1), q[0] * r, q[1] * r, q[3], 6)
		m._flat([h + V(x * 0.1, 0.34, 1.03) * r, h + V(x * 0.72, 0.56, 0.8) * r, h + V(x * 0.72, 0.38, 0.83) * r, h + V(x * 0.1, 0.2, 1.05) * r], V(0, 0, 1), hair)
		lock(h + V(x * 0.36, -0.62, 0.9) * r, h + V(x * 0.46, -0.12, 1.12) * r, 0.13 * r, BONE, BONE)
		lock(h + V(x * 0.85, 0.05, 0.0) * r, h + V(x * 1.75, 0.35, -0.4) * r, 0.24 * r, skin, deep)
		m.ball(h + V(x * 1.35, -0.05, -0.2) * r, V(0.03, 0.04, 0.03), GOLD, 5, 3)
	# Die breite Narbe quer ueber Nase und Wangen
	m._flat([h + V(-0.8, 0.0, 0.8) * r, h + V(0.0, -0.06, 1.14) * r, h + V(0.0, -0.24, 1.12) * r, h + V(-0.78, -0.14, 0.8) * r], V(-0.3, 0, 1), Color("ffc9a8"))
	m._flat([h + V(0.0, -0.06, 1.14) * r, h + V(0.8, -0.16, 0.8) * r, h + V(0.78, -0.32, 0.78) * r, h + V(0.0, -0.24, 1.12) * r], V(0.3, 0, 1), Color("ffc9a8"))
	m._flat([h + V(-0.3, -0.58, 0.98) * r, h + V(0.3, -0.58, 0.98) * r, h + V(0.24, -0.68, 0.95) * r, h + V(-0.24, -0.68, 0.95) * r], V(0, 0, 1), Color("5a1a14"))
	if glaive:
		# rasierte Seiten, hoher Zopf mit Goldringen
		m.panel([[h + V(0, 0.55, 0.1) * r, 0.62 * r, 0.9 * r, hair], [h + V(0, 1.0, 0.0) * r, 0.42 * r, 0.6 * r, hair], [h + V(0, 1.12, 0.0) * r, 0.0, 0.0, hair]], -PI, PI, 8, 0.02)
		m.tube([h + V(0, 1.0, -0.3) * r, h + V(0, 1.45, -0.5) * r], [0.075, 0.075], GOLD, 6)
		m.tube([h + V(0, 1.4, -0.5) * r, h + V(0.1, 1.7, -1.5) * r, h + V(0.3, 0.2, -2.6) * r, h + V(0.35, -1.9, -2.7) * r, h + V(0.2, -3.4, -2.3) * r], [0.08, 0.12, 0.11, 0.09, 0.0], [hair, hair, Color("3c2c4c"), hair, hair], 6, false)
		m.tube([h + V(0.35, -1.5, -2.72) * r, h + V(0.35, -1.95, -2.7) * r], [0.105, 0.1], GOLD, 6)
	else:
		hood(h, r, hair, [[h + V(0, -0.4, -0.4) * r, 1.1 * r, 1.0 * r, hair], [h + V(0, -2.0, -0.8) * r, 1.3 * r, 0.8 * r, Color("3c2c4c")]], 1.0)
		for i in 7:
			var x := (i - 3) / 3.0
			lock(h + V(x * 0.7, 0.8 - absf(x) * 0.3, -0.3) * r, h + V(x * 1.7, 0.4 - absf(x) * 0.8, -1.5) * r, 0.1, hair, Color("4a3658"))


## Qarrith: schlanker, eleganter Daemon mit breitem Laecheln, Frack, gewundenen Hoernern und Gehstock
func _qarrith(suit := Color("6a1a5c"), skin := Color("ff5a8a"), vest := Color("ffc23c")) -> void:
	var deep := suit.darkened(0.35)
	var horn := Color("33203c")
	var ember := glow(Color("ffd23c"))
	hip = 0.9
	sho = 1.46
	leg(-1, 0.11, 0.085, deep, NIGHT, 0.07, 0.26)
	leg(1, 0.11, 0.085, deep, NIGHT, -0.05, 0.26)
	up([[0.84, 0.18, 0.15, deep], [0.96, 0.17, 0.145, suit], [1.1, 0.18, 0.15, suit], [1.36, 0.26, 0.18, suit], [1.48, 0.2, 0.14, suit], [1.55, 0.09, 0.09, WHITE], [1.62, 0.08, 0.08, WHITE]], 9)
	# Weste, Hemd und Schleife
	m.panel([[V(0, 1.46, 0.0), 0.12, 0.165, WHITE], [V(0, 1.3, 0.01), 0.1, 0.19, WHITE], [V(0, 1.3, 0.01), 0.16, 0.19, vest], [V(0, 0.92, 0.01), 0.17, 0.165, vest]], -0.62, 0.62, 4, 0.02)
	for x: float in [-1.0, 1.0]:
		m._flat([V(0, 1.5, 0.2), V(x * 0.12, 1.56, 0.18), V(x * 0.12, 1.43, 0.19), V(0, 1.47, 0.2)], V(0, 0, 1), Color("e2263c"))
		# Frackschoesse
		var a := V(x * 0.17, 1.0, -0.06)
		both([a, V(0.02 * x, 1.0, -0.17), V(x * 0.08, 0.3, -0.36), V(x * 0.34, 0.42, -0.2)], V(x * 0.4, 0.1, -1).normalized(), suit, vest.darkened(0.2))
		both([a + V(0, 0, 0.06), a, V(x * 0.34, 0.42, -0.2), V(x * 0.33, 0.62, 0.02)], V(x, 0.1, 0).normalized(), suit, vest.darkened(0.2))
	for i in 3:
		m.disc(V(0, 1.24 - i * 0.12, 0.195), V(0, 0, 1), 0.02, 0.02, WHITE, 5)
	# Hoher Kragen
	m.panel([[V(0, 1.48, -0.02), 0.15, 0.13, suit], [V(0, 1.74, -0.09), 0.25, 0.2, suit], [V(0, 1.77, -0.095), 0.26, 0.21, vest]], PI * 0.42, TAU - PI * 0.42, 7, 0.03)
	# Gehstock mit Glut am Knauf, in der Rechten
	var g := V(-0.44, 1.1, 0.34)
	arm(-1, V(-0.26, 1.42, 0), V(-0.46, 1.2, -0.02), g, 0.075, suit, WHITE, skin, true)
	pole(g + V(-0.02, -1.06, 0.06), g + V(0, 0.2, 0), 0.026, horn)
	m.tube([g + V(0, 0.16, 0), g + V(0, 0.22, 0)], [0.055, 0.055], GOLD, 6)
	m.loft([[g + V(0, 0.2, 0), 0.05, 0.05, ember], [g + V(0, 0.31, 0), 0.1, 0.1, ember], [g + V(0.02, 0.52, 0), 0, 0, glow(Color("ff7a1e"))]], 6, true, Vector3.BACK, 0, TAU, 0, false)
	off()
	# Linke: einladend geoeffnete Hand
	var w := V(0.56, 1.22, 0.32)
	arm(1, V(0.26, 1.42, 0), V(0.5, 1.16, 0.02), w, 0.075, suit, WHITE, skin)
	for i in 4:
		lock(w + V(0.02 * (i - 1.5), 0.02, 0.03), w + V(0.09 * (i - 1.0), 0.13, 0.13), 0.032, skin, horn)
	var h := V(0, 1.8, 0.04)
	var r := 0.185
	m.loft([[h + V(0, -1.12, 0.32) * r, 0.24 * r, 0.3 * r, skin], [h + V(0, -0.55, 0.16) * r, 0.7 * r, 0.76 * r, skin], [h + V(0, 0.1, 0.04) * r, 0.92 * r, 0.95 * r, skin], [h + V(0, 0.7, -0.02) * r, 0.78 * r, 0.82 * r, skin], [h + V(0, 1.03, -0.02) * r, 0, 0, skin]], 9, true)
	for x: float in [-1.0, 1.0]:
		m.disc(h + V(x * 0.36, 0.16, 0.92) * r, V(x * 0.35, 0.05, 1), 0.24 * r, 0.16 * r, ember, 6, PI / 6 - x * 0.2)
		m.disc(h + V(x * 0.36, 0.16, 0.99) * r, V(x * 0.35, 0.05, 1), 0.05 * r, 0.16 * r, NIGHT, 4)
		m._flat([h + V(x * 0.14, 0.42, 0.96) * r, h + V(x * 0.7, 0.74, 0.72) * r, h + V(x * 0.7, 0.62, 0.74) * r, h + V(x * 0.14, 0.32, 0.98) * r], V(0, 0, 1), horn)
		lock(h + V(x * 0.8, 0.05, 0) * r, h + V(x * 1.75, 0.5, -0.45) * r, 0.22 * r, skin, skin.darkened(0.3))
		# Hoerner: zurueck und wieder nach vorn gewunden
		m.tube([h + V(x * 0.42, 0.72, 0.2) * r, h + V(x * 0.85, 1.5, -0.2) * r, h + V(x * 1.35, 1.9, -0.9) * r, h + V(x * 1.6, 2.5, -0.6) * r, h + V(x * 1.35, 3.0, 0.0) * r], [0.36 * r, 0.32 * r, 0.25 * r, 0.16 * r, 0.0], [horn, horn, horn.lightened(0.15), BONE, BONE], 6, false)
	# Das Laecheln: breit, weiss, einen Zahn zu lang
	m._flat([h + V(-0.52, -0.3, 0.84) * r, h + V(0.0, -0.46, 1.0) * r, h + V(0.0, -0.74, 0.92) * r, h + V(-0.32, -0.6, 0.86) * r], V(0, 0, 1), WHITE)
	m._flat([h + V(0.0, -0.46, 1.0) * r, h + V(0.52, -0.3, 0.84) * r, h + V(0.32, -0.6, 0.86) * r, h + V(0.0, -0.74, 0.92) * r], V(0, 0, 1), WHITE)
	lock(h + V(0.24, -0.5, 0.96) * r, h + V(0.24, -0.84, 0.94) * r, 0.05 * r, GOLD, GOLD)
	# glatt zurueckgelegtes Haar
	hood(h, r * 0.96, horn, [[h + V(0, 0.0, -0.4) * r, 0.92 * r, 0.75 * r, horn], [h + V(0, -0.8, -0.6) * r, 0.6 * r, 0.45 * r, horn]], 1.15)
	m.tube([V(0, 0.92, -0.14), V(-0.12, 0.66, -0.44), V(-0.34, 0.5, -0.56), V(-0.52, 0.72, -0.5)], [0.045, 0.036, 0.028, 0.02], skin, 5, false)
	lock(V(-0.51, 0.7, -0.5), V(-0.64, 0.94, -0.46), 0.08, horn, horn)



## Der vergessene Waechter: Hoernerhelm und schwarzer Panzer, darunter noch der Mantel des Bundes.
## Am Guertel haengt die Wachlaterne, die niemand mehr angezuendet hat. Ohne Helm und Waffe steht ein alter Mann da.
func _vharoth(armed := true) -> void:
	var plate := Color("2f2a48") if armed else Color("55608a")
	var rim := Color("8d7fc0") if armed else Color("c4cce4")
	var cloak := Color("33467e") if armed else Color("4f72c4")
	var worn := Color("7f8bb0")
	var soul := glow(Color("c9a8ff"))
	var hot := glow(Color("f4ecff"))
	hip = 0.92
	sho = 1.52
	leg(-1, 0.16, 0.125, NIGHT, plate, 0.08, 0.3)
	leg(1, 0.16, 0.125, NIGHT, plate, -0.06, 0.3)
	for x: float in [-1.0, 1.0]:
		m.disc(V(x * 0.17, 0.5, 0.16 if x < 0 else 0.1), V(0, 0.2, 1), 0.09, 0.12, rim, 5)
	up([[0.5, 0.34, 0.28, cloak, 0, 0.14], [0.98, 0.22, 0.19, cloak], [0.99, 0.25, 0.215, LEATHER], [1.08, 0.25, 0.215, LEATHER], [1.081, 0.23, 0.2, plate], [1.36, 0.33, 0.24, plate], [1.54, 0.25, 0.19, plate], [1.62, 0.12, 0.12, NIGHT]], 9)
	# Wappenrock mit dem Eidfeuer, ausgeblichen und eingerissen
	m.panel([[V(0, 1.06, 0.01), 0.24, 0.225, worn], [V(0, 0.7, 0.02), 0.29, 0.27, worn], [V(0, 0.36, 0.02), 0.33, 0.31, worn, 0, 0.16]], -0.42, 0.42, 4, 0.03)
	m.panel([[V(0, 1.5, 0.0), 0.2, 0.225, rim], [V(0, 1.3, 0.01), 0.23, 0.25, rim.darkened(0.25)], [V(0, 1.12, 0.01), 0.16, 0.225, rim.darkened(0.4)]], -0.6, 0.6, 4, 0.02)
	m._flat([V(-0.075, 1.24, 0.29), V(0.075, 1.24, 0.29), V(0.05, 1.38, 0.27), V(0.0, 1.5, 0.25), V(-0.06, 1.37, 0.27)], V(0, 0.1, 1), GOLD if not armed else GOLD.darkened(0.35))
	if armed:
		m._flat([V(-0.012, 1.24, 0.3), V(0.012, 1.24, 0.3), V(0.045, 1.36, 0.285), V(-0.01, 1.5, 0.262), V(0.012, 1.36, 0.285)], V(0, 0.1, 1), NIGHT)
	cape(1.6, 0.08, 0.36, 0.72, 0.8, cloak, worn, 0.58, 10, -0.03, 0.2)
	# Schulterplatten in Stufen
	for i in 2:
		pads(0.36 + i * 0.05, 1.56 - i * 0.12, V(0.21 - i * 0.03, 0.17, 0.2 - i * 0.02), plate.lightened(0.05 * i), rim, 0.5)
	if armed:
		for x: float in [-1.0, 1.0]:
			lock(V(x * 0.4, 1.66, -0.02), V(x * 0.62, 1.98, -0.06), 0.08, plate, rim)
	# Laterne am Guertel: kalt
	var l := V(0.3, 0.8, 0.2)
	pole(V(0.24, 1.04, 0.16), l + V(0, 0.13, 0), 0.012, GOLD)
	m.loft([[l + V(0, 0.1, 0), 0.03, 0.03, GOLD], [l + V(0, 0.07, 0), 0.1, 0.1, GOLD], [l + V(0, 0.05, 0), 0.075, 0.075, Color("39405c") if armed else glow(Color("ffc24a"))], [l + V(0, -0.1, 0), 0.075, 0.075, Color("39405c") if armed else glow(Color("ffe08a"))], [l + V(0, -0.11, 0), 0.1, 0.1, GOLD], [l + V(0, -0.15, 0), 0.08, 0.08, GOLD]], 6, true)
	if armed:
		# Rechte: Wachglefe, laenger als er selbst
		var g := V(-0.78, 1.16, 0.3)
		arm(-1, V(-0.36, 1.48, 0), V(-0.68, 1.22, -0.04), g, 0.11, plate, rim, NIGHT, true)
		var d := V(-0.2, 0.97, 0.06).normalized()
		pole(g - d * 1.1, g + d * 0.85, 0.034, Color("3c3050"))
		for q: float in [-0.5, 0.35, 0.75]:
			m.tube([g + d * q, g + d * (q + 0.06)], [0.05, 0.05], GOLD.darkened(0.2), 6)
		var a := g + d * 0.82
		m.loft([[a, 0.04, 0.03, rim], [a + d * 0.18 + V(0.03, 0, 0), 0.16, 0.035, STEEL], [a + d * 0.6 + V(0.04, 0, 0), 0.13, 0.03, STEEL], [a + d * 0.98 + V(-0.1, 0, 0), 0, 0, hot]], 4, false, Vector3.BACK, 0, TAU, 0, false)
		m._flat([a + d * 0.2 + V(0.0, 0, 0.045), a + d * 0.62 + V(0.02, 0, 0.04), a + d * 0.86 + V(-0.05, 0, 0.02), a + d * 0.6 + V(0.07, 0, 0.04)], V(0, 0, 1), soul)
		lock(a + V(-0.02, 0.06, 0), a + d * 0.3 + V(-0.3, 0, 0), 0.07, plate, soul)
		off()
		# Linke: Klauenhandschuh, aus dem kaltes Licht steigt
		var w := V(0.6, 1.2, 0.36)
		arm(1, V(0.36, 1.48, 0), V(0.64, 1.2, 0.0), w, 0.11, plate, rim, NIGHT)
		for i in 4:
			lock(w + V(0.035 * (i - 1.5), 0.02, 0.03), w + V(0.09 * (i - 1.5), 0.17, 0.12), 0.045, plate, rim)
		m.loft([[w + V(0, 0.1, 0.08), 0.03, 0.03, hot], [w + V(0, 0.22, 0.1), 0.09, 0.09, soul], [w + V(0.02, 0.46, 0.08), 0, 0, soul]], 6, true, Vector3.BACK, 0, TAU, 0, false)
	else:
		for x: float in [-1.0, 1.0]:
			arm(x, V(x * 0.34, 1.48, 0), V(x * 0.5, 1.16, 0.0), V(x * 0.36, 0.94, 0.28), 0.1, plate, rim, SKIN.lightened(0.25))
	var h := V(0, 1.86, 0.06)
	var r := 0.215
	if armed:
		m.loft([[h + V(0, -1.05, 0.15) * r, 0.62 * r, 0.7 * r, NIGHT], [h + V(0, -0.5, 0.12) * r, 0.86 * r, 0.96 * r, NIGHT], [h + V(0, 0.4, 0.02) * r, 0.9 * r, 0.94 * r, NIGHT]], 9, true)
		# Helm: Wangenklappen, Nasensteg, Stirnreif
		hood(h, r * 1.06, plate, [[h + V(0, 0.0, 0.0) * r, 1.14 * r, 1.12 * r, plate], [h + V(0, -0.95, 0.05) * r, 0.92 * r, 0.96 * r, rim]], 0.62)
		m.tube([h + V(0, 0.62, 1.02) * r, h + V(0, -0.35, 1.2) * r], [0.035, 0.02], rim, 4, false)
		m.panel([[h + V(0, 0.66, 0.0) * r, 1.16 * r, 1.14 * r, rim], [h + V(0, 0.42, 0.0) * r, 1.2 * r, 1.18 * r, rim]], -1.5, 1.5, 7, 0.02)
		for x: float in [-1.0, 1.0]:
			m._flat([h + V(x * 0.14, -0.02, 1.05) * r, h + V(x * 0.62, 0.3, 0.88) * r, h + V(x * 0.6, 0.06, 0.92) * r, h + V(x * 0.24, -0.14, 1.04) * r], V(0, 0, 1), hot)
			# Weit ausladende Hoerner wie eine Krone
			m.tube([h + V(x * 0.7, 0.75, 0) * r, h + V(x * 1.7, 1.15, -0.1) * r, h + V(x * 2.35, 2.1, -0.15) * r, h + V(x * 2.3, 3.3, 0.0) * r, h + V(x * 1.95, 4.3, 0.15) * r], [0.36 * r, 0.33 * r, 0.27 * r, 0.17 * r, 0.0], [plate, plate, plate.lightened(0.08), rim, hot], 6, false)
		for i in 3:
			lock(h + V((i - 1) * 0.4, 1.05, 0.1) * r, h + V((i - 1) * 0.55, 1.9 + 0.4 * (1 - absi(i - 1)), -0.1) * r, 0.05, plate, rim)
	else:
		var pale := SKIN.lightened(0.28)
		var hair := Color("eef1f8")
		head(h, r, pale, Color("4a6aa8"), 1.0)
		hood(h, r, hair, [[h + V(0, -0.1, -0.2) * r, 1.0 * r, 0.9 * r, hair], [h + V(0, -1.5, -0.6) * r, 0.7 * r, 0.5 * r, hair]], 1.05)
		m.loft([[h + V(0, -0.35, 0.3) * r, 0.98 * r, 0.72 * r, hair], [h + V(0, -0.8, 0.4) * r, 0.96 * r, 0.7 * r, hair], [h + V(0, -1.5, 0.55) * r, 0.7 * r, 0.5 * r, hair.darkened(0.06)], [h + V(0, -2.7, 0.75) * r, 0, 0, hair.darkened(0.12)]], 8, true)
		m.loft([[h + V(0, 0.18, 0.92) * r, 0.1 * r, 0.1 * r, pale], [h + V(0, -0.22, 1.2) * r, 0.17 * r, 0.14 * r, pale.darkened(0.08)], [h + V(0, -0.32, 1.0) * r, 0.05 * r, 0.05 * r, pale.darkened(0.15)]], 5, true)
		for x: float in [-1.0, 1.0]:
			lock(h + V(x * 0.06, -0.38, 1.12) * r, h + V(x * 0.72, -0.72, 0.8) * r, 0.055, WHITE, hair)
		for x: float in [-1.0, 1.0]:
			m._flat([h + V(x * 0.12, 0.36, 0.98) * r, h + V(x * 0.6, 0.46, 0.8) * r, h + V(x * 0.62, 0.32, 0.82) * r, h + V(x * 0.12, 0.26, 1.0) * r], V(0, 0, 1), hair)


func _vharoth_frei() -> void:
	_vharoth(false)


# ---------- Dunkel ----------

## Fieser Kopf der kleinen Horde: Kinn, Backenknochen, Hakennase, Zahnreihe. Hinterkopf ist geschlossen.
func imp_face(h: Vector3, r: float, skin: Color, dark: Color, eye: Color, nose := 1.6, wide := 1.0) -> void:
	m.bumps = [[h + V(0, 0.4, 0.85) * r, 0.4 * r, V(0, -0.03, 0.14) * r]]
	for s: float in [-1.0, 1.0]:
		m.bumps.append([h + V(s * 0.4, 0.12, 0.85) * r, 0.26 * r, V(0, 0, -0.14) * r, dark])
		m.bumps.append([h + V(s * 0.62, -0.25, 0.6) * r, 0.26 * r, V(s * 0.1, 0, 0.08) * r])
	m.loft([[h + V(0, -1.05, 0.4) * r, 0.2 * r, 0.22 * r, dark], [h + V(0, -0.8, 0.28) * r, 0.5 * r * wide, 0.52 * r, skin], [h + V(0, -0.35, 0.12) * r, 0.84 * r * wide, 0.84 * r, skin], [h + V(0, 0.12, 0.04) * r, 0.98 * r, 0.95 * r, skin], [h + V(0, 0.6, 0.0) * r, 0.82 * r, 0.84 * r, skin], [h + V(0, 1.0, -0.05) * r, 0, 0, skin]], seg(8, 10), true, Vector3.BACK, 0, TAU, 0, false)
	m.bumps = []
	if nose > 0.0:
		m.loft([[h + V(0, 0.1, 0.8) * r, 0.17 * r, 0.2 * r, skin], [h + V(0, -0.1, 0.8 + nose * 0.28) * r, 0.17 * r, 0.16 * r, skin], [h + V(0, -0.42, 0.75 + nose * 0.42) * r, 0, 0, dark]], seg(4, 5), false, Vector3.UP, 0, TAU, 0, false)
	for s: float in [-1.0, 1.0]:
		m.disc(h + V(s * 0.38, 0.13, 0.99) * r, V(s * 0.42, 0.1, 1), 0.22 * r, 0.15 * r, eye, seg(4, 6), PI / 4 - s * 0.35)
		if fine:
			m.disc(h + V(s * 0.36, 0.12, 1.03) * r, V(s * 0.42, 0.1, 1), 0.06 * r, 0.13 * r, NIGHT, 4)
	# Maul mit spitzen Zaehnen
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


## Ysmeth Halblicht: Nachtblau und Silber, der halbe Mond hinter dem Kopf, langes weisses Haar
func _ysmeth() -> void:
	var blue := Color("23308c")
	var deep := Color("141a4e")
	var silver := Color("e6ecff")
	var moon := glow(Color("bfe4ff"))
	var skin := Color("a58ad8")
	var rose := Color("ff4ab8")
	hip = 0.86
	leg(-1, 0.1, 0.085, NIGHT, silver, 0.07)
	leg(1, 0.1, 0.085, NIGHT, silver, -0.05)
	up([[0.42, 0.33, 0.28, silver, 0, 0.12], [0.47, 0.32, 0.27, silver, 0, 0.12], [0.471, 0.32, 0.27, blue, 0, 0.12], [1.0, 0.155, 0.13, blue], [1.01, 0.18, 0.155, silver], [1.07, 0.18, 0.155, silver], [1.071, 0.155, 0.13, deep], [1.28, 0.215, 0.16, deep], [1.42, 0.165, 0.12, deep], [1.52, 0.08, 0.08, skin]], 8)
	m.disc(V(0, 1.04, 0.165), V(0, 0, 1), 0.05, 0.05, rose, 4)
	cape(1.54, 0.12, 0.3, 0.62, 0.95, deep, silver, 0.56, 9, 0.0, 0.2)
	arm(-1, V(-0.23, 1.36, 0), V(-0.4, 1.16, -0.04), V(-0.34, 1.16, 0.24), 0.07, deep, silver, skin, true)
	var ad := V(0.1, 0.9, 0.42).normalized()
	pole(V(-0.34, 1.16, 0.26) - ad * 0.3, V(-0.34, 1.16, 0.26) + ad * 0.55, 0.018, silver)
	leaf(V(-0.34, 1.16, 0.26) + ad * 0.5, ad, 0.22, 0.07, moon)
	off()
	arm(1, V(0.23, 1.36, 0), V(0.4, 1.22, 0.06), V(0.5, 1.18, 0.32), 0.07, deep, silver, skin)
	bow(V(0.51, 1.18, 0.35), V(0.42, 0.86, 0.28).normalized(), V(0.55, -0.45, 0.6).normalized(), 1.25, silver, moon, moon, 0.06)
	pads(0.26, 1.45, V(0.16, 0.12, 0.16), silver, Color("7f8fd8"), 0.45)
	var h := V(0, 1.7, 0.03)
	head(h, 0.15, skin, skin)
	for q: Array in [[0.034, 0.036, 0.0, Color("fdfdff")], [0.022, 0.032, 0.004, rose], [0.01, 0.018, 0.008, Color("1c1030")]]:
		for x: float in [-1.0, 1.0]:
			m.disc(h + V(x * 0.054, 0.01, 0.147 + q[2]), V(x * 0.3, 0.05, 1), q[0], q[1], q[3], 6)
	for x: float in [-1.0, 1.0]:
		m._flat([h + V(x * 0.015, 0.038, 0.16), h + V(x * 0.095, 0.066, 0.138), h + V(x * 0.095, 0.05, 0.139), h + V(x * 0.015, 0.024, 0.162)], V(0, 0, 1), deep)
	m._flat([h + V(-0.03, -0.076, 0.146), h + V(0.036, -0.066, 0.144), h + V(0.024, -0.09, 0.144), h + V(-0.02, -0.088, 0.145)], V(0, 0, 1), Color("6a2870"))
	var hair := Color("fbf8ff")
	hood(h, 0.15, hair, [[h + V(0, -0.25, -0.05), 0.2, 0.2, hair], [h + V(0.02, -0.95, -0.22), 0.15, 0.24, Color("b8c4f0"), 0, 0.14]], 0.85)
	for q: Array in [[-0.1, 0.14, 0.1, -0.17, -0.22, 0.13], [0.09, 0.15, 0.11, 0.15, 0.0, 0.16], [0.13, 0.1, 0.06, 0.19, -0.28, 0.11]]:
		lock(h + V(q[0], q[1], q[2]), h + V(q[3], q[4], q[5]), 0.055, hair, Color("b8c4f0"))
	for x: float in [-1.0, 1.0]:
		m.loft([[h + V(x * 0.12, -0.01, 0.03), 0.038, 0.05, skin], [h + V(x * 0.44, 0.15, -0.06), 0, 0, skin.lightened(0.15)]], 4, false, Vector3.BACK, 0, TAU, 0, false)
	# Der halbe Mond: offen nach rechts oben, aus flachen Stuecken
	var mid := h + V(0, 0.16, -0.2)
	for i in 9:
		var a := deg_to_rad(100.0 + i * 25.0)
		var b := deg_to_rad(125.0 + i * 25.0)
		var wa := 0.13 * sin(i / 9.0 * PI)
		var wb := 0.13 * sin((i + 1) / 9.0 * PI)
		var pa := V(cos(a), sin(a), 0)
		var pb := V(cos(b), sin(b), 0)
		var c: Color = moon if i % 2 else silver
		if i == 0:
			both([mid + pa * 0.42, mid + pb * 0.42, mid + pb * (0.42 - wb)], V(0, 0, 1), c, silver)
		elif i == 8:
			both([mid + pa * 0.42, mid + pb * 0.42, mid + pa * (0.42 - wa)], V(0, 0, 1), c, silver)
		else:
			both([mid + pa * 0.42, mid + pb * 0.42, mid + pb * (0.42 - wb), mid + pa * (0.42 - wa)], V(0, 0, 1), c, silver)


## Odrun Kettengrund: Schmiedin mit gluehendem Hammer, kupferne Zoepfe, Lederschuerze, gesprengte Kette am Handgelenk
func _odrun() -> void:
	var red := Color("b8382a")
	var copper := Color("d8662a")
	var hide_ := Color("7a4826")
	var hair := Color("ff7a24")
	var deep := Color("c4481a")
	var ember := glow(Color("ffb038"))
	var skin := SKIN.lerp(Color("d87a4a"), 0.25)
	hip = 0.56
	sho = 1.12
	leg(-1, 0.17, 0.13, Color("4a2c3a"), LEATHER, 0.06, 0.23)
	leg(1, 0.17, 0.13, Color("4a2c3a"), LEATHER, -0.04, 0.23)
	up([[0.36, 0.38, 0.31, GOLD], [0.42, 0.37, 0.3, GOLD], [0.421, 0.37, 0.3, red], [0.68, 0.29, 0.24, red], [0.69, 0.32, 0.27, GOLD], [0.77, 0.32, 0.27, GOLD], [0.771, 0.28, 0.24, red], [1.02, 0.34, 0.26, red], [1.16, 0.27, 0.2, red], [1.24, 0.11, 0.11, skin]], 9)
	# Lederschuerze vorn, mit Brustlatz
	m.panel([[V(0, 1.12, 0.02), 0.27, 0.22, hide_], [V(0, 0.8, 0.02), 0.34, 0.28, hide_], [V(0, 0.32, 0.02), 0.42, 0.36, hide_.darkened(0.12)]], -0.85, 0.85, 5, 0.03)
	m.disc(V(0, 0.74, 0.40), V(0, 0, 1), 0.08, 0.08, GOLD, 6)
	# Schwerer Schmiedehammer, der Kopf glueht
	var g := V(-0.5, 0.92, 0.36)
	var d := V(-0.25, 0.95, 0.12).normalized()
	arm(-1, V(-0.33, 1.08, 0), V(-0.54, 0.92, 0.08), g, 0.12, copper, LEATHER, skin, true)
	pole(g - d * 0.42, g + d * 0.78, 0.045, WOOD)
	var top := g + d * 0.82
	var out := V(0.75, 0.1, 0.62).normalized()
	m.tube([top - out * 0.2, top + out * 0.2], [0.15, 0.15], IRON, 6)
	for x: float in [-1.0, 1.0]:
		m.tube([top + out * x * 0.19, top + out * x * 0.33], [0.185, 0.175], ember, 6)
	off()
	arm(1, V(0.33, 1.08, 0), V(0.56, 0.9, 0.06), V(0.48, 0.72, 0.3), 0.12, copper, LEATHER, skin)
	# Gesprengte Kette
	m.tube([V(0.47, 0.76, 0.24), V(0.5, 0.76, 0.32)], [0.115, 0.115], IRON, 6)
	for i in 4:
		m.ball(V(0.5 + 0.02 * (i % 2), 0.62 - i * 0.1, 0.33), V(0.045, 0.06, 0.03), EDGE if i % 2 else IRON, 5, 3)
	pads(0.36, 1.15, V(0.17, 0.13, 0.17), STEEL.darkened(0.1), GOLD)
	var h := V(0, 1.41, 0.05)
	head(h, 0.185, skin, skin)
	for q: Array in [[0.042, 0.044, 0.0, Color("fdfdff")], [0.028, 0.04, 0.004, Color("c4681c")], [0.013, 0.022, 0.008, Color("2a1410")]]:
		for x: float in [-1.0, 1.0]:
			m.disc(h + V(x * 0.068, 0.012, 0.18 + q[2]), V(x * 0.3, 0.05, 1), q[0], q[1], q[3], 6)
	for x: float in [-1.0, 1.0]: # feste Brauen
		m._flat([h + V(x * 0.022, 0.055, 0.196), h + V(x * 0.115, 0.085, 0.168), h + V(x * 0.115, 0.062, 0.17), h + V(x * 0.022, 0.034, 0.198)], V(0, 0, 1), deep)
	m.ball(h + V(0, -0.03, 0.195), V(0.035, 0.032, 0.035), skin.darkened(0.06), 5, 3)
	m._flat([h + V(-0.045, -0.088, 0.178), h + V(0.05, -0.078, 0.176), h + V(0.036, -0.102, 0.175), h + V(-0.034, -0.104, 0.176)], V(0, 0, 1), Color("8a3a2e"))
	for x: float in [-1.0, 1.0]: # Russ auf der Wange
		m.disc(h + V(x * 0.11, -0.055, 0.155), V(x * 0.6, 0, 1), 0.03, 0.018, Color("9a6248"), 5)
	hood(h, 0.185, hair, [[h + V(0, -0.2, -0.05), 0.22, 0.2, hair], [h + V(0, -0.42, -0.1), 0.17, 0.16, deep]], 0.88)
	for q: Array in [[-0.12, 0.17, 0.11, -0.2, -0.02, 0.15], [0.1, 0.18, 0.12, 0.19, 0.03, 0.17], [0.0, 0.2, 0.12, -0.08, 0.1, 0.21]]:
		lock(h + V(q[0], q[1], q[2]), h + V(q[3], q[4], q[5]), 0.07, hair, deep)
	# Zwei dicke Zoepfe mit Goldringen
	for x: float in [-1.0, 1.0]:
		var c := h + V(x * 0.19, -0.12, 0.08)
		for i in 5:
			m.ball(c + V(x * 0.03 * i, -0.115 * i, 0.075 + 0.012 * i), V(0.075 - 0.006 * i, 0.08, 0.07 - 0.006 * i), hair if i % 2 == 0 else deep, 5, 4)
		m.tube([c + V(x * 0.13, -0.5, 0.13), c + V(x * 0.135, -0.57, 0.13)], [0.06, 0.06], GOLD, 5)
		lock(c + V(x * 0.135, -0.56, 0.13), c + V(x * 0.15, -0.7, 0.13), 0.055, hair, deep)
	# Schutzbrille auf der Stirn
	m.tube([h + V(-0.2, 0.13, 0.06), h + V(-0.1, 0.16, 0.19), h + V(0.1, 0.16, 0.19), h + V(0.2, 0.13, 0.06)], [0.022, 0.022, 0.022, 0.022], LEATHER, 4, false)
	for x: float in [-1.0, 1.0]:
		m.disc(h + V(x * 0.075, 0.155, 0.212), V(x * 0.25, 0.25, 1), 0.062, 0.055, GOLD, 7)
		m.disc(h + V(x * 0.075, 0.155, 0.22), V(x * 0.25, 0.25, 1), 0.042, 0.037, ember, 6)


## Merrowin der Zaehler: hagerer Toter in edler Schreiberrobe, hoher Kragen, Zwicker mit Seelenlicht,
## aufgeschlagenes Buch in der Linken, lange Schreibfeder in der Rechten
func _merrowin() -> void:
	var robe := Color("1f5a5c")
	var deep := Color("123840")
	var trim := Color("d8b45a")
	var soul := glow(Color("18e8d0"))
	var hot := glow(Color("c8fff4"))
	var page := Color("fff4d2")
	hip = 0.86
	leg(-1, 0.1, 0.08, deep, NIGHT, 0.06)
	leg(1, 0.1, 0.08, deep, NIGHT, -0.05)
	up([[0.1, 0.42, 0.36, trim, 0, 0.1], [0.17, 0.41, 0.35, trim, 0, 0.1], [0.171, 0.41, 0.35, robe, 0, 0.1], [0.98, 0.17, 0.145, robe], [0.99, 0.2, 0.17, PURPLE], [1.1, 0.2, 0.17, PURPLE], [1.101, 0.17, 0.145, robe], [1.36, 0.23, 0.165, robe], [1.48, 0.16, 0.12, robe], [1.58, 0.06, 0.06, BONE]], 9)
	# Offener Mantel mit Goldkante, darunter Seitenstreifen
	m.panel([[V(0, 1.36, 0.01), 0.1, 0.18, page.darkened(0.12)], [V(0, 1.12, 0.01), 0.09, 0.17, page.darkened(0.12)]], -0.5, 0.5, 3, 0.02)
	m.panel([[V(0, 0.98, 0.01), 0.2, 0.17, deep], [V(0, 0.18, 0.02), 0.44, 0.39, deep]], -0.42, 0.42, 4, 0.02)
	cape(1.52, 0.14, 0.27, 0.56, 0.9, deep, trim, 0.62, 9, -0.02, 0.12)
	# Hoher Kragen
	m.panel([[V(0, 1.46, -0.02), 0.17, 0.16, trim], [V(0, 1.84, -0.1), 0.3, 0.24, robe], [V(0, 1.88, -0.11), 0.31, 0.25, trim]], PI * 0.36, TAU - PI * 0.36, 7, 0.03)
	# Rechte: Schreibfeder, so lang wie ein Speer
	var g := V(-0.42, 1.14, 0.3)
	arm(-1, V(-0.24, 1.4, 0), V(-0.44, 1.2, -0.02), g, 0.075, robe, trim, BONE, true)
	var d := V(-0.12, 0.97, 0.12).normalized()
	pole(g - d * 0.75, g + d * 0.35, 0.024, EDGE)
	leaf(g - d * 0.72, -d, 0.22, 0.05, soul)
	m._flat([g + d * 0.3, g + d * 0.55 + V(-0.17, 0, 0.02), g + d * 1.1 + V(-0.13, 0, 0.02), g + d * 1.42], V(0, 0.1, 1), hot)
	m._flat([g + d * 0.3, g + d * 1.42, g + d * 1.05 + V(0.12, 0, 0.02), g + d * 0.5 + V(0.1, 0, 0.02)], V(0, 0.1, 1), soul)
	m._flat([g + d * 0.3, g + d * 1.42, g + d * 1.1 + V(-0.13, 0, -0.02), g + d * 0.55 + V(-0.17, 0, -0.02)], V(0, 0.1, -1), soul)
	m._flat([g + d * 0.3, g + d * 0.5 + V(0.1, 0, -0.02), g + d * 1.05 + V(0.12, 0, -0.02), g + d * 1.42], V(0, 0.1, -1), hot)
	off()
	# Linke: das Buch, aufgeschlagen, die Seiten leuchten
	var b := V(0.32, 1.12, 0.4)
	arm(1, V(0.24, 1.4, 0), V(0.42, 1.16, 0.04), b + V(0, -0.05, -0.03), 0.075, robe, trim, BONE)
	for x: float in [-1.0, 1.0]:
		var o := V(x * 0.3, 0.09, 0.0)
		var a := V(0, 0.17, 0.0) + V(0, 0, -0.2)
		both([b - a, b - a + o, b + a + o, b + a], V(-x * 0.2, 0.8, 0.5).normalized(), PURPLE, PURPLE.darkened(0.2))
		var lift := V(0, 0.025, 0.02)
		var o2 := o * 0.9
		var a2 := a * 0.9
		both([b - a2 + lift, b - a2 + o2 + lift, b + a2 + o2 + lift, b + a2 + lift], V(-x * 0.2, 0.8, 0.5).normalized(), page, page)
		for i in 3:
			var q := b + lift * 1.6 + a2 * (0.6 - i * 0.55)
			both([q + o2 * 0.18 - a2 * 0.09, q + o2 * 0.82 - a2 * 0.09, q + o2 * 0.82 + a2 * 0.09, q + o2 * 0.18 + a2 * 0.09], V(0, 0.8, 0.5).normalized(), soul, soul)
	var h := V(0, 1.78, 0.05)
	var r := 0.19
	m.loft([[h + V(0, -1.05, 0.35) * r, 0.36 * r, 0.4 * r, BONE.darkened(0.12)], [h + V(0, -0.45, 0.2) * r, 0.6 * r, 0.68 * r, BONE], [h + V(0, 0.15, 0.02) * r, 0.92 * r, 0.96 * r, BONE], [h + V(0, 0.75, -0.05) * r, 0.78 * r, 0.82 * r, BONE], [h + V(0, 1.06, -0.05) * r, 0, 0, BONE]], 9, true)
	for x: float in [-1.0, 1.0]:
		m.disc(h + V(x * 0.36, 0.12, 0.93) * r, V(x * 0.35, 0, 1), 0.3 * r, 0.27 * r, NIGHT, 7)
		m.disc(h + V(x * 0.36, 0.12, 0.99) * r, V(x * 0.35, 0, 1), 0.15 * r, 0.17 * r, hot, 6)
		m._flat([h + V(x * 0.1, 0.52, 0.93) * r, h + V(x * 0.66, 0.66, 0.74) * r, h + V(x * 0.66, 0.52, 0.76) * r, h + V(x * 0.1, 0.42, 0.95) * r], V(0, 0, 1), BONE.darkened(0.3))
	# Zwicker nur links, mit Kette
	m.tube([h + V(0.36 + 0.36, 0.12, 0.96) * r, h + V(0.36, 0.46, 1.06) * r, h + V(0.02, 0.12, 1.1) * r, h + V(0.36, -0.22, 1.06) * r, h + V(0.72, 0.12, 0.96) * r], [0.014, 0.014, 0.014, 0.014, 0.014], GOLD, 4, false)
	m.tube([h + V(0.72, 0.1, 0.94) * r, h + V(0.95, -0.7, 0.6) * r, h + V(0.8, -1.5, 0.7) * r], [0.009, 0.009, 0.009], GOLD, 3, false)
	m._flat([h + V(-0.34, -0.6, 0.88) * r, h + V(0.34, -0.6, 0.88) * r, h + V(0.24, -0.74, 0.86) * r, h + V(-0.24, -0.74, 0.86) * r], V(0, 0, 1), NIGHT)
	# Streng zurueckgekaemmtes Silberhaar, dahinter kleine Seelenflamme
	hood(h, r * 0.98, Color("dfe8ea"), [[h + V(0, -0.3, -0.45) * r, 0.92 * r, 0.7 * r, Color("dfe8ea")], [h + V(0, -1.3, -0.7) * r, 0.5 * r, 0.4 * r, Color("a8bcc4")]], 0.98)
	for x: float in [-1.0, 0.0, 1.0]:
		lock(h + V(x * 0.4, 1.0, -0.5) * r, h + V(x * 0.75, 1.75 + 0.35 * (1.0 - absf(x)), -1.2) * r, 0.07, soul, hot)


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