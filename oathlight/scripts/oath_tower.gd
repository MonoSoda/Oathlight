class_name OathTower
extends RefCounted
## Der Feuerturm des Eids, ueberall derselbe: Prolog, Titelbild, Weltkarte und mitten in Vharoths Feste.
## Schlanker Turm mit vier Strebepfeilern, goldenen Reifen und leuchtenden Schlitzen. Oben halten vier steinerne
## Klauen eine Feuerschale. Bei s = 1 ist die Schale 11 Meter hoch, die Klauen enden bei 17.

const FIRE := 11.4 # so hoch steht die Flamme bei s = 1
const GOLD := Color("e0ab45")
const CLAW := [Vector2(1.7, 9.6), Vector2(2.65, 11.0), Vector2(2.95, 12.7), Vector2(2.6, 14.3), Vector2(1.75, 15.7)]


## kit: Stein und Metall. lit: was leuchtet, solange das Feuer brennt (darf fehlen)
static func build(kit: MeshKit, lit: MeshKit, at: Vector3, s: float, stone: Color, gold := GOLD, glow := Color("ffd070"), deep := 2.0, claws := 4) -> void:
	_ring(kit, at + Vector3(0, 0.5 - deep / 2.0, 0) * s, 3.5 * s, 3.2 * s, (1.0 + deep) * s, stone.darkened(0.26))
	_ring(kit, at + Vector3(0, 1.4, 0) * s, 2.7 * s, 2.4 * s, 0.8 * s, stone.darkened(0.14))
	_ring(kit, at + Vector3(0, 5.4, 0) * s, 1.85 * s, 1.12 * s, 7.8 * s, stone)
	for y: float in [3.6, 6.5, 8.9]:
		var r := lerpf(1.85, 1.12, (y - 1.5) / 7.8) + 0.09
		_ring(kit, at + Vector3(0, y, 0) * s, r * s, (r + 0.04) * s, 0.26 * s, gold)
	# Kranz und Schale
	_ring(kit, at + Vector3(0, 9.4, 0) * s, 1.12 * s, 2.05 * s, 0.9 * s, stone.lightened(0.10))
	_ring(kit, at + Vector3(0, 9.95, 0) * s, 2.15 * s, 2.15 * s, 0.22 * s, stone.lightened(0.18))
	_ring(kit, at + Vector3(0, 10.6, 0) * s, 0.7 * s, 1.75 * s, 1.2 * s, Color("4b4658"))
	_ring(kit, at + Vector3(0, 11.25, 0) * s, 1.86 * s, 1.86 * s, 0.2 * s, gold)
	_ring(kit, at + Vector3(0, 11.3, 0) * s, 1.5 * s, 1.2 * s, 0.24 * s, Color("241c2c"))
	for i in claws:
		var a := PI / 4.0 + i * TAU / claws
		var out := Vector3(sin(a), 0, cos(a))
		# Strebepfeiler am Fuss
		_beam(kit, at, out, Vector2(3.15, -0.4), Vector2(1.35, 6.3), 0.62, 0.40, s, stone.lightened(0.07))
		kit.cone(at + (out * 3.0 + Vector3(0, 1.7, 0)) * s, 0.42 * s, 0.0, 1.3 * s, 4, gold)
		# Klaue um das Feuer
		for j in CLAW.size() - 1:
			_beam(kit, at, out, CLAW[j], CLAW[j + 1], 0.62 - j * 0.09, 0.53 - j * 0.09, s, stone.lightened(0.04 + 0.04 * j))
		_beam(kit, at, out, CLAW[-1], Vector2(1.1, 16.9), 0.30, 0.02, s, gold)
	if lit:
		for i in 4:
			var a := i * PI / 2.0
			var out := Vector3(sin(a), 0, cos(a))
			for y: float in [2.6, 5.0, 7.7]:
				var r := lerpf(1.85, 1.12, (y - 1.5) / 7.8) * 0.93
				var lean := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.087)
				# Raute wie eine Flamme: grosse Spitze oben, kleine unten
				for part: Array in [[0.30, 0.95, 0.10], [0.19, 0.42, -0.62]]:
					var box := BoxMesh.new()
					box.size = Vector3(0.7071, 0.7071, 0.12)
					var shape := Basis.from_scale(Vector3(part[0] * 2.0, part[1] * 2.0, 1.0) * s) * Basis(Vector3.BACK, PI / 4.0)
					lit.add(box, Transform3D(lean * shape, at + (out * r + lean * Vector3(0, part[2], 0) + Vector3(0, y, 0)) * s), glow)


## Achteckiger Ring, eine flache Seite zeigt nach vorn
static func _ring(kit: MeshKit, mid: Vector3, low: float, high: float, tall: float, color: Color) -> void:
	var rod := CylinderMesh.new()
	rod.bottom_radius = low
	rod.top_radius = high
	rod.height = tall
	rod.radial_segments = 8
	rod.rings = 0
	kit.add(rod, Transform3D(Basis(Vector3.UP, PI / 8.0), mid), color)


## Kantiger Balken in der Ebene durch die Turmachse. Punkte: Abstand, Hoehe
static func _beam(kit: MeshKit, at: Vector3, out: Vector3, a: Vector2, b: Vector2, low: float, high: float, s: float, color: Color) -> void:
	var from := (out * a.x + Vector3(0, a.y, 0)) * s
	var to := (out * b.x + Vector3(0, b.y, 0)) * s
	var up := (to - from).normalized()
	var side := Vector3.UP.cross(out).normalized()
	var rod := CylinderMesh.new()
	rod.bottom_radius = low * s
	rod.top_radius = high * s
	rod.height = from.distance_to(to) + 0.12 * s
	rod.radial_segments = 4
	rod.rings = 0
	kit.add(rod, at_basis(side, up, (from + to) / 2.0 + at), color)


static func at_basis(side: Vector3, up: Vector3, mid: Vector3) -> Transform3D:
	return Transform3D(Basis(side, up, side.cross(up)) * Basis(Vector3.UP, PI / 4.0), mid)
