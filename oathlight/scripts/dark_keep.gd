class_name DarkKeep
extends RefCounted
## Vharoths Burg, Stueck fuer Stueck an seinen alten Feuerturm (OathTower) angebaut. Der Turm steht in der Mitte
## und bleibt von vorn sichtbar: Fluegel an beiden Seiten, Boegen bis unter die Schale, davor Mauer und Tor.
## Masse wie beim Turm: bei s = 1 ist er 17 Meter hoch, die Burg 17 breit und 12 tief.

const COUNT := 12
const HIGH := [9.5, 9.5, 12.0, 13.5, 13.5, 17.0, 17.0, 15.0, 10.0, 10.0, 8.0, 12.0] # so tief muss ein Teil sinken, bis es weg ist
const FRONT := [8, 9, 10] # Mauer und Tor vor dem Turm


static func build(kit: MeshKit, lit: MeshKit, at: Vector3, s: float, stone: Color, roof: Color, glow: Color, deep := 6.0) -> void:
	for i in COUNT:
		part(i, kit, lit, at, s, stone, roof, glow, deep)


## Teile in der Reihenfolge, in der sie wachsen: erst am Turm, zuletzt Mauer und Tor
static func part(i: int, kit: MeshKit, lit: MeshKit, at: Vector3, s: float, stone: Color, roof: Color, glow: Color, deep := 6.0) -> void:
	var side := -1.0 if i % 2 == 0 else 1.0
	var b := Bricks.new(kit, lit, at, s, deep)
	match i:
		0, 1: # Fluegel, lehnen sich an den Turm
			b.box(Vector3(side * 3.3, 0, -0.9), Vector3(3.9, 5.8, 5.0), stone)
			b.box(Vector3(side * 3.3, 5.6, -0.9), Vector3(4.2, 0.4, 5.3), stone.lightened(0.10))
			b.gable(Vector3(side * 3.3, 6.0, -0.9), Vector3(4.3, 2.6, 5.4), roof)
			for x: float in [2.5, 4.0]:
				b.window(Vector3(side * x, 3.0, 1.62), 1.5, glow)
			b.window(Vector3(side * 3.3, 4.9, 1.62), 0.8, glow)
		2: # Rueckseite
			b.box(Vector3(0, 0, -3.8), Vector3(6.4, 7.6, 2.6), stone.darkened(0.06))
			b.gable(Vector3(0, 7.6, -3.8), Vector3(6.8, 3.4, 3.0), roof)
		3, 4: # schlanke Tuerme an den Fluegeln, i = 3 rechts
			b.spire(Vector3(side * 5.1, 0, 1.5), 0.95, 8.6, stone.lightened(0.04), roof, glow)
		5, 6: # hohe Tuerme hinten, ein Bogen haelt jeden am Feuerturm fest
			b.spire(Vector3(side * 3.9, 0, -3.2), 1.15, 12.0, stone, roof, glow)
			b.beam(Vector3(side * 3.5, 6.6, -2.7), Vector3(side * 2.5, 8.6, -1.6), 0.42, stone.lightened(0.08))
			b.beam(Vector3(side * 2.5, 8.6, -1.6), Vector3(side * 0.9, 9.3, -0.4), 0.38, stone.lightened(0.08))
		7: # Bogen vorn von den Fluegeln zum Turm
			for x: float in [-1.0, 1.0]:
				b.beam(Vector3(x * 4.7, 6.8, 1.2), Vector3(x * 2.8, 8.4, 0.8), 0.36, stone.lightened(0.08))
				b.beam(Vector3(x * 2.8, 8.4, 0.8), Vector3(x * 0.9, 9.0, 0.4), 0.32, stone.lightened(0.08))
				b.spire(Vector3(x * 7.9, 0, -4.4), 1.35, 9.0, stone.darkened(0.05), roof, glow)
		8, 9: # Eckturm und Mauern links und rechts
			b.wall(Vector3(side * 7.9, 0, -4.4), Vector3(side * 7.6, 0, 4.6), 4.4, stone)
			b.wall(Vector3(side * 7.6, 0, 4.6), Vector3(side * 1.9, 0, 5.4), 3.3, stone.lightened(0.03))
			b.spire(Vector3(side * 7.6, 0, 4.6), 1.25, 5.4, stone.lightened(0.05), roof, glow)
		10: # Torhaus
			for x: float in [-1.0, 1.0]:
				b.spire(Vector3(x * 1.75, 0, 5.6), 0.85, 4.6, stone.lightened(0.08), roof, glow, false)
			b.box(Vector3(0, 2.7, 5.5), Vector3(2.4, 1.5, 1.1), stone.lightened(0.05))
			b.box(Vector3(0, 0, 5.4), Vector3(2.0, 2.8, 0.5), Color("140e20"))
			for x: float in [-0.6, 0.0, 0.6]:
				b.box(Vector3(x, 0, 5.75), Vector3(0.12, 2.7, 0.12), roof.lightened(0.18))
		11: # Dornen am Fluegel und am hinteren Bau
			for k in 6:
				var x := -5.0 + k * 2.0
				b.thorn(Vector3(x, 7.6 if absf(x) < 3.5 else 5.4, -5.2 if absf(x) < 3.5 else -2.0), Vector3(x * 0.16, 1.0, -0.5), 2.0, roof)


## Kleiner Helfer: alles in Metern bei s = 1, vom Fuss des Turms aus
class Bricks:
	var kit: MeshKit
	var lit: MeshKit
	var at: Vector3
	var s: float
	var deep: float

	func _init(k: MeshKit, l: MeshKit, a: Vector3, size: float, down: float) -> void:
		kit = k
		lit = l
		at = a
		s = size
		deep = down

	func _prim(mesh: PrimitiveMesh, where: Transform3D, color: Color, into: MeshKit = null) -> void:
		var t := Transform3D(where.basis.scaled(Vector3.ONE * s), at + where.origin * s)
		(into if into else kit).add(mesh, t, color)

	## p ist die Mitte der Unterkante. Was am Boden steht, reicht tief hinein
	func box(p: Vector3, size: Vector3, color: Color) -> void:
		var low := deep if p.y <= 0.0 else 0.0
		var m := BoxMesh.new()
		m.size = size + Vector3(0, low, 0)
		_prim(m, Transform3D(Basis(), p + Vector3(0, (size.y - low) / 2.0, 0)), color)

	func gable(p: Vector3, size: Vector3, color: Color) -> void:
		var m := PrismMesh.new()
		m.size = size
		_prim(m, Transform3D(Basis(), p + Vector3(0, size.y / 2.0, 0)), color)

	func rod(p: Vector3, low: float, high: float, tall: float, sides: int, color: Color, turn := Basis()) -> void:
		var m := CylinderMesh.new()
		m.bottom_radius = low
		m.top_radius = high
		m.height = tall
		m.radial_segments = sides
		m.rings = 0
		_prim(m, Transform3D(turn, p), color)

	func window(p: Vector3, tall: float, color: Color) -> void:
		var m := BoxMesh.new()
		m.size = Vector3(0.36, tall, 0.14)
		_prim(m, Transform3D(Basis(), p), color, lit)

	func beam(a: Vector3, b: Vector3, thick: float, color: Color) -> void:
		var up := (b - a).normalized()
		var side := up.cross(Vector3.BACK).normalized()
		rod((a + b) / 2.0, thick, thick, a.distance_to(b) + 0.2, 4, color, Basis(side, up, side.cross(up)))

	func thorn(p: Vector3, way: Vector3, long: float, color: Color) -> void:
		var up := way.normalized()
		var side := up.cross(Vector3.BACK).normalized()
		rod(p + up * long / 2.0, 0.2, 0.0, long, 4, color, Basis(side, up, side.cross(up)))

	func spire(p: Vector3, r: float, tall: float, color: Color, roof: Color, glow: Color, thorns := true) -> void:
		rod(p + Vector3(0, (tall - deep) / 2.0, 0), r * 1.12, r * 0.86, tall + deep, 7, color)
		rod(p + Vector3(0, tall, 0), r * 0.86, r * 1.18, r * 0.6, 7, color.lightened(0.10))
		rod(p + Vector3(0, tall + r * 2.0, 0), r * 1.1, 0.0, r * 3.6, 7, roof)
		for k in 3 if tall > 7.0 else 2:
			var y := tall * (0.42 + 0.2 * k)
			window(p + Vector3(0, y, r * (1.02 - 0.1 * k)), r * 0.9, glow)
		if thorns:
			for k in 4:
				var a := 0.8 + k * TAU / 4.0
				thorn(p + Vector3(sin(a) * r * 0.9, tall * 0.94, cos(a) * r * 0.9), Vector3(sin(a), 0.9, cos(a)), r * 1.5, roof)

	func wall(a: Vector3, b: Vector3, high: float, color: Color) -> void:
		var way := b - a
		var long := way.length()
		var turn := Basis(Vector3.UP, atan2(-way.z, way.x))
		var m := BoxMesh.new()
		m.size = Vector3(long, high + deep, 0.9)
		_prim(m, Transform3D(turn, (a + b) / 2.0 + Vector3(0, (high - deep) / 2.0, 0)), color)
		m.size = Vector3(long, 0.3, 1.2)
		_prim(m, Transform3D(turn, (a + b) / 2.0 + Vector3(0, high, 0)), color.lightened(0.12))
		var n := maxi(2, int(long / 1.1))
		m.size = Vector3(0.6, 0.7, 0.4)
		for i in n:
			_prim(m, Transform3D(turn, a.lerp(b, (i + 0.5) / n) + Vector3(0, high + 0.45, 0) + turn.z * 0.38), color.lightened(0.05 * (i % 2)))
