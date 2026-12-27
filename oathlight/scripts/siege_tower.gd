class_name SiegeTower
extends RefCounted
## Belagerungsturm des Bundes: Bretterturm mit blauem Tuch, Zinnen, Satteldach und Klappbruecke.
## Vorn ist +Z, die Bruecke liegt knapp ueber den Spitzen des Pfahlzauns. Andocken regelt Rampart.

const HIGH := Rampart.TOP + 2.1 # Boden der oberen Plattform
const HINGE := Vector3(0, HIGH + 0.1, 2.3)
const LONG := 4.2 # Laenge der Bruecke
const WIDE := 2.9
const LAND := 9.9 # hier endet die Stiege auf dem Laufgang


static func build(manned := true) -> MeshKit:
	var k := MeshKit.new()
	_closed(k)
	if manned:
		for x: float in [-1.0, 1.0]:
			for z: float in [-0.3, -2.0]:
				Machines.crew(k, "engineer", Vector3(x * 3.5, 0, z))
	return k


static func _beam(k: MeshKit, a: Vector3, b: Vector3, thick: float, tone: Color) -> void:
	Rampart._beam(k, a, b, thick, tone)


## Dreieckiger Wimpel an einer Stange
static func _flag(k: MeshKit, at: Vector3, tall: float) -> void:
	_beam(k, at, at + Vector3(0, tall, 0), 0.14, Machines.DARK)
	k.cone(at + Vector3(0, tall + 0.15, 0), 0.2, 0.0, 0.45, 4, Machines.GOLD)
	for s: float in [-0.03, 0.03]:
		var p := at + Vector3(s, tall - 0.1, 0)
		if s < 0.0:
			k.panel(p, p + Vector3(0, -1.1, 0), p + Vector3(0, -0.55, -2.0), Machines.BLUE)
		else:
			k.panel(p, p + Vector3(0, -0.55, -2.0), p + Vector3(0, -1.1, 0), Machines.BLUE)


## Klappbruecke zum Drehen: Das Scharnier liegt im Ursprung, heruntergeklappt zeigt sie nach +Z.
static func plank() -> MeshKit:
	var k := MeshKit.new()
	for i in 6:
		k.box(Vector3(0, 0, LONG * (i + 0.5) / 6.0), Vector3(WIDE, 0.2, LONG / 6.0 - 0.05), Rampart.PLANK.darkened(0.12 * (i % 2)))
	for x: float in [-1.0, 1.0]:
		var side := Vector3(x * WIDE * 0.5, 0.05, 0)
		_beam(k, side, side + Vector3(0, 0, LONG), 0.24, Machines.DARK)
		var hook := side * 0.75 + Vector3(0, 0, LONG)
		_beam(k, hook, hook + Vector3(0, -0.6, 0.25), 0.2, Machines.IRON)
	return k


## Was erst zu sehen ist, wenn die Bruecke liegt: Ketten und die kurze Stiege hinab auf den Laufgang.
static func stairs(drop: float) -> MeshKit:
	var k := MeshKit.new()
	var a := HINGE + Vector3(0, 0, LONG)
	var b := Vector3(0, HIGH + 0.15 - drop, LAND)
	for x: float in [-1.0, 1.0]:
		var side := Vector3(x * WIDE * 0.5, 0.05, 0)
		_beam(k, HINGE + side + Vector3(0, 2.3, 0.05), HINGE + side + Vector3(0, 0, LONG * 0.8), 0.1, Machines.IRON)
		_beam(k, a + side, b + side, 0.22, Machines.DARK)
	for i in 7:
		k.box(a.lerp(b, (i + 0.5) / 7.0), Vector3(WIDE - 0.2, 0.14, 0.5), Rampart.PLANK.darkened(0.12 * (i % 2)))
	return k


static func _wheels(k: MeshKit, x: float, zs: Array, r: float) -> void:
	for z: float in zs:
		_beam(k, Vector3(-x, r, z), Vector3(x, r, z), 0.26, Machines.IRON)
		for s: float in [-1.0, 1.0]:
			Machines._spoked(k, Vector3(s * x, r, z), r)


## Bretterturm, nach oben schmaler, blaues Tuch, Zinnen und das Flammenzeichen
static func _closed(k: MeshKit) -> void:
	_wheels(k, 2.5, [-1.6, 1.6], 1.0)
	k.box(Vector3(0, 1.3, 0), Vector3(4.6, 0.5, 5.4), Machines.DARK)
	var wide := func(y: float) -> float: return lerpf(2.2, 1.8, y / HIGH)
	var deep := func(y: float) -> float: return lerpf(2.4, 1.9, y / HIGH)
	var rows := int((HIGH - 1.5) / 0.62)
	for i in rows:
		var y := 1.5 + (i + 0.5) * (HIGH - 1.5) / rows
		var tone := Machines.WOOD.lightened(0.08 * (i % 3) - 0.04)
		k.box(Vector3(0, y, 0), Vector3(wide.call(y) * 2.0, (HIGH - 1.5) / rows - 0.05, deep.call(y) * 2.0), tone)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_beam(k, Vector3(x * (wide.call(1.0) + 0.05), 1.2, z * (deep.call(1.0) + 0.05)), Vector3(x * 1.85, HIGH + 2.7, z * 1.95), 0.36, Machines.DARK)
	for y: float in [2.1, HIGH - 0.6]:
		k.box(Vector3(0, y, 0), Vector3(wide.call(y) * 2.0 + 0.24, 0.3, deep.call(y) * 2.0 + 0.24), Machines.IRON)
	# Tuch auf allen drei Schauseiten, darauf die goldene Flamme
	var mid := (HIGH + 1.8) / 2.0
	var tall := HIGH - 3.6
	for s: float in [-1.0, 1.0]:
		var x: float = s * (wide.call(mid) + 0.14)
		k.box(Vector3(x, mid, 0), Vector3(0.14, tall, 2.3), Machines.BLUE)
		k.box(Vector3(x, mid - tall / 2.0, 0), Vector3(0.18, 0.24, 2.3), Machines.GOLD)
		_flame(k, Vector3(x + s * 0.09, mid + 0.1, 0), Vector3(s, 0, 0), 1.0)
	k.box(Vector3(0, mid, deep.call(mid) + 0.14), Vector3(2.3, tall, 0.14), Machines.BLUE)
	k.box(Vector3(0, mid - tall / 2.0, deep.call(mid) + 0.14), Vector3(2.3, 0.24, 0.18), Machines.GOLD)
	_flame(k, Vector3(0, mid + 0.1, deep.call(mid) + 0.23), Vector3(0, 0, 1), 1.0)
	# Kampfplattform mit Zinnen, vorn offen fuer die Bruecke
	k.box(Vector3(0, HIGH, 0), Vector3(4.5, 0.3, 4.7), Rampart.PLANK)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 2.15, HIGH + 0.6, 0), Vector3(0.22, 1.0, 4.6), Machines.WOOD)
		for i in 3:
			k.box(Vector3(s * 2.15, HIGH + 1.35, (i - 1) * 1.8), Vector3(0.24, 0.6, 0.9), Machines.WOOD.lightened(0.1))
	# Satteldach aus blauen Schindeln
	for s: float in [-1.0, 1.0]:
		for i in 4:
			var slab := BoxMesh.new()
			slab.size = Vector3(0.85, 0.16, 5.4)
			var a := (i + 0.5) / 4.0
			k.add(slab, Transform3D(Basis(Vector3.BACK, -s * 0.62), Vector3(s * 2.75 * a, HIGH + 4.6 - 1.95 * a + 0.06 * (3 - i), 0)), Machines.BLUE.lightened(0.1 * (i % 2)))
	k.box(Vector3(0, HIGH + 4.72, 0), Vector3(0.3, 0.26, 5.7), Machines.GOLD)
	_flag(k, Vector3(0, HIGH + 4.7, -2.2), 2.3)
	# Hinten offene Tuer mit Leiter
	k.box(Vector3(0, 2.6, -2.36), Vector3(1.5, 2.3, 0.12), Color("2c2230"))
	_ladder(k, Vector3(0, 0.1, -3.5), Vector3(0, 2.0, -2.4))


static func _flame(k: MeshKit, at: Vector3, out: Vector3, big: float) -> void:
	var side := Vector3.UP.cross(out)
	for q: Array in [[Color("f2b62c"), 0.0, 1.0], [Color("ff7a24"), 0.04, 0.58]]:
		var line := [Vector2(0, -0.8), Vector2(0.55, -0.4), Vector2(0.5, 0.1), Vector2(0.2, 0.35), Vector2(0.05, 1.05), Vector2(-0.3, 0.35), Vector2(-0.55, 0.0), Vector2(-0.5, -0.5)]
		var pts := line.map(func(p: Vector2) -> Vector3: return at + out * q[1] + (side * p.x + Vector3.UP * (p.y - (1.0 - q[2]) * 0.5)) * big * q[2])
		for i in range(1, pts.size() - 1):
			k.panel(pts[0], pts[i + 1], pts[i], q[0])


static func _ladder(k: MeshKit, a: Vector3, b: Vector3, wide := 0.6) -> void:
	for x: float in [-wide, wide]:
		_beam(k, a + Vector3(x, 0, 0), b + Vector3(x, 0, 0), 0.16, Machines.DARK)
	var steps := int(a.distance_to(b) / 0.6)
	for i in steps:
		k.box(a.lerp(b, (i + 0.5) / steps), Vector3(wide * 2.0, 0.12, 0.14), Rampart.PALE)
