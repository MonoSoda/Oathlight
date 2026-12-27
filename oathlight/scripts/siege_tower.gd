class_name SiegeTower
extends RefCounted
## Entwuerfe fuer den Belagerungsturm. Vorn ist +Z, die Bruecke liegt knapp ueber den Spitzen des Pfahlzauns.
## a = geschlossener Turm mit Tuch, b = offenes Geruest mit Leitern, c = langer Rampenwagen. Zwei davon fliegen nach der Wahl hinaus.

const HIGH := Rampart.TOP + 2.7 # Boden der oberen Plattform
const LOOKS := ["a", "b", "c"]


static func build(look: String, down := true, manned := true) -> MeshKit:
	var k := MeshKit.new()
	match look:
		"a": _closed(k, down)
		"b": _frame(k, down)
		"c": _ramp(k, down)
	if manned:
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.9, -3.6]:
				Machines.crew(k, "engineer", Vector3(x * (3.5 if look != "c" else 3.2), 0, z + 1.6))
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


## Klappbruecke mit Haken und Ketten. Oben steht sie senkrecht vor der Oeffnung.
static func _bridge(k: MeshKit, from: Vector3, wide: float, long: float, down: bool) -> void:
	var way := Vector3(0, -0.05, 1).normalized() if down else Vector3(0, 1, 0.12).normalized()
	var turn := Basis.looking_at(way, Vector3.UP if down else Vector3.BACK)
	for i in 6:
		var m := BoxMesh.new()
		m.size = Vector3(wide, 0.2, long / 6.0 - 0.05)
		k.add(m, Transform3D(turn, from + way * long * (i + 0.5) / 6.0), Rampart.PLANK.darkened(0.12 * (i % 2)))
	for x: float in [-1.0, 1.0]:
		var side := Vector3(x * wide * 0.5, 0.05, 0)
		_beam(k, from + side, from + side + way * long, 0.24, Machines.DARK)
		var hook := from + side * 0.75 + way * long
		_beam(k, hook, hook + (Vector3(0, -0.7, 0.25) if down else Vector3(0, 0.25, 0.6)), 0.2, Machines.IRON)
		_beam(k, from + side + Vector3(0, 2.3, 0.05), from + side + way * long * 0.8, 0.1, Machines.IRON)


static func _wheels(k: MeshKit, x: float, zs: Array, r: float) -> void:
	for z: float in zs:
		_beam(k, Vector3(-x, r, z), Vector3(x, r, z), 0.26, Machines.IRON)
		for s: float in [-1.0, 1.0]:
			Machines._spoked(k, Vector3(s * x, r, z), r)


## A: Bretterturm, nach oben schmaler, blaues Tuch, Zinnen und das Flammenzeichen
static func _closed(k: MeshKit, down: bool) -> void:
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
	_bridge(k, Vector3(0, HIGH + 0.1, 2.3), 2.9, 4.2, down)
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


## B: Offenes Geruest wie die Tuerme im Zaun, man sieht die Leitern und spaeter die Leute darauf
static func _frame(k: MeshKit, down: bool) -> void:
	_wheels(k, 2.4, [-1.7, 1.7], 0.95)
	k.box(Vector3(0, 1.25, 0), Vector3(4.4, 0.34, 5.0), Rampart.PLANK)
	for x: float in [-1.0, 1.0]:
		_beam(k, Vector3(x * 2.0, 1.05, -2.7), Vector3(x * 2.0, 1.05, 2.7), 0.4, Rampart.BARK)
		for z: float in [-1.0, 1.0]:
			_beam(k, Vector3(x * 2.0, 1.2, z * 2.1), Vector3(x * 1.8, HIGH + 2.8, z * 1.9), 0.4, Rampart.BARK)
	var half := (HIGH + 1.4) / 2.0
	for y: float in [half, HIGH]:
		for i in 5:
			if y == half and i == 0:
				continue
			k.box(Vector3(0, y, (i - 2) * 0.92), Vector3(4.4, 0.22, 0.86), Rampart.PLANK.darkened(0.12 * (i % 2)))
		for x: float in [-1.0, 1.0]:
			_beam(k, Vector3(x * 2.1, y - 0.2, -2.4), Vector3(x * 2.1, y - 0.2, 2.4), 0.26, Machines.DARK)
	for x: float in [-1.0, 1.0]:
		for q: Array in [[1.4, half - 0.2], [half + 0.1, HIGH - 0.2]]:
			_beam(k, Vector3(x * 2.0, q[0], -2.0), Vector3(x * 2.0, q[1], 2.0), 0.2, Machines.DARK)
			_beam(k, Vector3(x * 2.0, q[0], 2.0), Vector3(x * 2.0, q[1], -2.0), 0.2, Machines.DARK)
		_beam(k, Vector3(x * 1.95, HIGH + 1.0, -2.0), Vector3(x * 1.95, HIGH + 1.0, 2.0), 0.2, Rampart.PALE)
	_ladder(k, Vector3(0.8, 1.4, -2.3), Vector3(0.8, half + 0.6, -1.4))
	_ladder(k, Vector3(-0.8, half, -1.9), Vector3(-0.8, HIGH + 0.6, -1.2))
	# Vorn nur nasse Felle gegen Brandpfeile
	for i in 4:
		var y := 1.9 + i * (HIGH - 2.6) / 4.0
		for j in 3:
			k.box(Vector3((j - 1) * 1.35, y + 0.75 + 0.1 * ((i + j) % 2), 2.32 - 0.04 * i), Vector3(1.28, 1.65, 0.12), [Color("a8794a"), Color("8a6244"), Color("c79a6a")][(i * 2 + j) % 3])
	# Offenes Lattendach wie auf den Zauntuermen
	var top := HIGH + 2.8
	for z: float in [-1.0, 1.0]:
		_beam(k, Vector3(-2.9, top, z * 1.9), Vector3(2.9, top, z * 1.9), 0.3, Rampart.BARK)
	for i in 9:
		var luck := fposmod(sin(i * 12.9) * 437.5, 1.0)
		_beam(k, Vector3((i - 4) * 0.66, top + 0.24, -2.5 - 0.5 * luck), Vector3((i - 4) * 0.66 + 0.2 * (luck - 0.5), top + 0.24, 2.9 - 0.5 * luck), 0.2, Rampart.PALE.lerp(Rampart.PLANK, luck))
	for x: float in [-1.0, 1.0]:
		k.box(Vector3(x * 2.12, HIGH + 0.45, 0), Vector3(0.1, 1.2, 1.5), Machines.BLUE)
		k.box(Vector3(x * 2.13, HIGH - 0.15, 0), Vector3(0.12, 0.18, 1.5), Machines.GOLD)
	_flag(k, Vector3(1.8, top + 0.2, -1.9), 2.0)
	_bridge(k, Vector3(0, HIGH + 0.1, 2.3), 2.9, 4.2, down)


## C: Lange ueberdachte Rampe auf sechs Raedern, die Leute laufen einfach hinauf
static func _ramp(k: MeshKit, down: bool) -> void:
	_wheels(k, 2.1, [-3.6, 0.0, 3.4], 1.0)
	var a := Vector3(0, 0.5, -7.2)
	var b := Vector3(0, HIGH, 3.2)
	for x: float in [-1.0, 1.0]:
		_beam(k, Vector3(x * 1.7, 1.1, -4.8), Vector3(x * 1.7, 1.1, 4.4), 0.42, Machines.DARK)
		_beam(k, a + Vector3(x * 1.7, 0, 0), b + Vector3(x * 1.7, 0, 0), 0.4, Machines.DARK)
		_beam(k, a + Vector3(x * 1.7, 1.2, 0.6), b + Vector3(x * 1.7, 1.2, 0), 0.2, Rampart.PALE)
		for t: float in [0.35, 0.6, 0.85, 1.0]:
			var p := a.lerp(b, t) + Vector3(x * 1.7, 0, 0)
			_beam(k, Vector3(p.x, 1.1, p.z), p + Vector3(0, 1.3, 0), 0.32, Machines.WOOD)
		_beam(k, Vector3(x * 1.7, 1.2, 3.9), Vector3(x * 1.7, a.lerp(b, 0.7).y, a.lerp(b, 0.7).z), 0.24, Machines.WOOD)
		# Runde Schilde des Bundes entlang der Bruestung
		for i in 4:
			var p := a.lerp(b, 0.3 + i * 0.19) + Vector3(x * 1.95, 0.75, 0)
			for q: Array in [[0.72, 0.12, Machines.GOLD, 0.0], [0.58, 0.16, Machines.BLUE, 0.03], [0.2, 0.24, Machines.GOLD, 0.05]]:
				var disc := CylinderMesh.new()
				disc.top_radius = q[0]
				disc.bottom_radius = q[0]
				disc.height = q[1]
				disc.radial_segments = 10
				disc.rings = 0
				k.add(disc, Transform3D(Basis(Vector3.BACK, PI / 2.0), p + Vector3(x * q[3], 0, 0)), q[2])
	var steps := 20
	var turn := Basis(Vector3.RIGHT, -atan2(b.y - a.y, b.z - a.z))
	for i in steps:
		var m := BoxMesh.new()
		m.size = Vector3(3.2, 0.18, a.distance_to(b) / steps - 0.05)
		k.add(m, Transform3D(turn, a.lerp(b, (i + 0.5) / steps) + Vector3(0, 0.15, 0)), Rampart.PLANK.darkened(0.12 * (i % 2)))
	k.box(b + Vector3(0, 0, 0.8), Vector3(3.8, 0.3, 1.9), Rampart.PLANK)
	# Blaues Dach nur ueber der Spitze
	for x: float in [-1.0, 1.0]:
		for z: float in [1.0, 4.7]:
			_beam(k, Vector3(x * 1.75, a.lerp(b, minf((z + 7.2) / 10.4, 1.0)).y, z), Vector3(x * 1.75, HIGH + 2.9, z), 0.28, Machines.DARK)
		var slab := BoxMesh.new()
		slab.size = Vector3(2.5, 0.18, 4.9)
		k.add(slab, Transform3D(Basis(Vector3.BACK, -x * 0.5), Vector3(x * 1.05, HIGH + 3.4, 2.85)), Machines.BLUE)
		var hem := BoxMesh.new()
		hem.size = Vector3(0.22, 0.24, 5.0)
		k.add(hem, Transform3D(Basis(Vector3.BACK, -x * 0.5), Vector3(x * 2.14, HIGH + 2.81, 2.85)), Machines.GOLD)
	k.box(Vector3(0, HIGH + 4.02, 2.85), Vector3(0.28, 0.24, 5.2), Machines.GOLD)
	_flag(k, Vector3(0, HIGH + 4.0, 0.8), 1.9)
	_bridge(k, Vector3(0, HIGH + 0.1, 4.9), 2.7, 3.4, down)
