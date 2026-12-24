class_name TowerLook
extends RefCounted
## Tuerme beider Seiten: das Licht baut Zelttuerme mit blauem Dach, die Horde Palisadentuerme
## mit Strohdach. Breit fuer einen Trupp Schuetzen, schmal als Flaggenturm vor den Doerfern.

const WOOD := Color("9a6c3c")
const DARK := Color("5b4028")
const PALE := Color("c79a62")
const STRAW := Color("d8b45a")
const GOLD := Color("ffd45c")
const BLUE := Color("2f69b3")
const RED := Color("8c1f2c")
const BONE := Color("efe6cf")
const H := Outpost.LIFT - 0.02 # Hoehe der Plattform
const FLAG := 11.4 # so hoch haengt die Fahne am Flaggenturm


static func beam(k: MeshKit, a: Vector3, b: Vector3, r: float, c: Color, r2 := -1.0, sides := 5) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = r if r2 < 0.0 else r2
	m.height = a.distance_to(b)
	m.radial_segments = sides
	m.rings = 0
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	k.add(m, Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0), c)


static func turned(k: MeshKit, at: Vector3, size: Vector3, yaw: float, c: Color) -> void:
	var m := BoxMesh.new()
	m.size = size
	k.add(m, Transform3D(Basis(Vector3.UP, yaw), at), c)


static func ring(k: MeshKit, n: int, r: float, f: Callable) -> void:
	for i in n:
		var a := i * TAU / n
		f.call(i, Vector3(sin(a) * r, 0, cos(a) * r), a)


static func ladder(k: MeshKit, z: float) -> void:
	for x: float in [-0.5, 0.5]:
		k.box(Vector3(x, 2.8, z), Vector3(0.14, 5.7, 0.14), DARK)
	for i in 8:
		k.box(Vector3(0, 0.4 + i * 0.68, z), Vector3(1.0, 0.12, 0.12), PALE)


## Zeltturm des Lichts. Das Dach kommt getrennt dazu.
static func light(k: MeshKit, w: float) -> void:
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			beam(k, Vector3(s * w * 1.1, 0, t * w * 1.1), Vector3(s * w * 0.75, H, t * w * 0.75), 0.24, DARK)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(0, 2.0, s * w * 0.98), Vector3(w * 1.9, 0.2, 0.2), WOOD)
		k.box(Vector3(s * w * 0.98, 2.0, 0), Vector3(0.2, 0.2, w * 1.9), WOOD)
		beam(k, Vector3(s * w, 0.6, -w * 0.9), Vector3(s * w * 0.8, 4.8, w * 0.8), 0.12, WOOD)
		k.box(Vector3(0, 3.6, s * w * 0.84), Vector3(w * 1.25, 2.6, 0.12), BLUE)
		k.box(Vector3(0, 2.25, s * w * 0.88), Vector3(w * 1.25, 0.3, 0.14), GOLD)
		k.box(Vector3(0, 3.8, s * w * 0.9), Vector3(0.9, 0.9, 0.1), GOLD)
	ladder(k, w * 1.15)
	for i in 7:
		k.box(Vector3((i - 3) * w * 0.3, H - 0.15, 0), Vector3(w * 0.29, 0.3, w * 2.1), WOOD if i % 2 else PALE)
	for d: float in [-w, w]:
		k.box(Vector3(0, H + 0.3, d), Vector3(w * 2.0, 0.6, 0.2), PALE)
		k.box(Vector3(d, H + 0.3, 0), Vector3(0.2, 0.6, w * 2.0), PALE)
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			beam(k, Vector3(s * w * 0.9, H, t * w * 0.9), Vector3(s * w * 0.9, H + 2.7, t * w * 0.9), 0.13, DARK)


## Blaues Dach mit Goldrand. Ist der Turm besetzt, sind die vorderen Bahnen zurueckgeschlagen,
## damit man die Schuetzen sieht.
static func roof(k: MeshKit, w: float, open := false) -> void:
	var tip := Vector3(0, H + 4.45, 0)
	for i in 8:
		var a := Vector3(sin(i * TAU / 8.0), 0, cos(i * TAU / 8.0)) * w * 1.55 + Vector3(0, H + 2.6, 0)
		var b := Vector3(sin((i + 1) * TAU / 8.0), 0, cos((i + 1) * TAU / 8.0)) * w * 1.55 + Vector3(0, H + 2.6, 0)
		beam(k, a, b, 0.14, GOLD)
		if open and i not in [3, 4]:
			continue
		k.panel(tip, b, a, BLUE)
		k.panel(tip - Vector3(0, 0.06, 0), a, b, BLUE.darkened(0.35))
	k.cone(tip + Vector3(0, 0.1, 0), 0.3, 0.0, 0.8, 5, GOLD)


## Palisadenturm der Horde.
static func dark(k: MeshKit, w: float) -> void:
	var n := 10
	ring(k, n, w * 0.9, func(i: int, p: Vector3, _a: float) -> void:
		k.cone(p + Vector3(0, H / 2.0, 0), 0.6, 0.55, H, 6, WOOD.darkened(0.25) if i % 2 else Color("8a5c30")))
	for y: float in [1.3, 4.0]:
		k.cone(Vector3(0, y, 0), w * 1.28, w * 1.28, 0.34, 12, RED if y > 2.0 else STRAW)
	k.box(Vector3(0, 1.0, w * 1.26), Vector3(1.0, 1.9, 0.3), DARK)
	# Schaedel ueber der Tuer
	k.box(Vector3(0, 2.7, w * 1.32), Vector3(0.8, 0.7, 0.4), BONE)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.2, 2.72, w * 1.32 + 0.2), Vector3(0.2, 0.22, 0.06), Color("2b2430"))
		beam(k, Vector3(s * 0.4, 2.95, w * 1.32), Vector3(s * 0.95, 3.4, w * 1.32), 0.14, BONE, 0.03)
	k.cone(Vector3(0, H - 0.1, 0), w + 0.35, w + 0.35, 0.3, 12, PALE)
	ring(k, n, w * 1.08, func(_i: int, p: Vector3, _a: float) -> void:
		k.cone(p + Vector3(0, H + 0.6, 0), 0.34, 0.0, 1.5, 5, PALE))
	for i in 4:
		var a := PI / 4.0 + i * PI / 2.0
		beam(k, Vector3(sin(a) * w, H, cos(a) * w), Vector3(sin(a) * w, H + 2.9, cos(a) * w), 0.15, DARK)
	ring(k, 12, 1.0, func(i: int, p: Vector3, _a: float) -> void:
		var q := Vector3(sin((i + 1) * TAU / 12.0), 0, cos((i + 1) * TAU / 12.0))
		var top := Vector3(0, H + 4.6, 0)
		var low := Vector3(0, H + 2.8, 0)
		k.panel(top, q * (w + 0.7) + low, p * (w + 0.7) + low, STRAW if i % 2 else STRAW.darkened(0.08))
		k.panel(top - Vector3(0, 0.06, 0), p * (w + 0.7) + low, q * (w + 0.7) + low, STRAW.darkened(0.4)))


## Flaggenturm vor einem Dorf, noch ohne Fahne.
static func post(side: int) -> MeshKit:
	var k := MeshKit.new()
	if side == Squad.EVIL:
		dark(k, 1.6)
	else:
		light(k, 1.6)
		roof(k, 1.6)
	beam(k, Vector3(0, H + 4.3, 0), Vector3(0, FLAG + 1.5, 0), 0.14, DARK)
	k.cone(Vector3(0, FLAG + 1.8, 0), 0.3, 0.0, 0.7, 5, GOLD if side != Squad.EVIL else BONE)
	return k


## Schuetzenturm der Pioniere mit Pfahlkranz als Deckung, vorn offen.
static func watch(open := false) -> MeshKit:
	var k := MeshKit.new()
	light(k, 2.5)
	for i in 18:
		var q := Vector2.from_angle(i * TAU / 22.0 + 2.1) * 4.6
		k.cone(Vector3(q.x, 0.6, q.y), 0.26, 0.0, 1.9, 5, WOOD if i % 2 else DARK)
	roof(k, 2.5, open)
	return k
