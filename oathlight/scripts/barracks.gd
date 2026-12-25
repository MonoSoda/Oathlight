class_name Barracks
extends RefCounted
## Die Waffenhalle in der Mitte der Burg: Hier werden im Wellenmodus Truppen ausgebildet. Statt Zaun und
## Huetten stehen eine steinerne Halle mit Tuermen, Schmiede, Fechtkreis und Schiessbahn auf einem Platz mit niedriger Mauer.

const STONE := Color("8f929c")
const PALE := Color("b3b6bf")
const DARK := Color("666a7c")
const SLATE := Color("2f5fa0")
const TIMBER := Color("5b4028")
const PLANK := Color("8a6a40")
const GOLD := Color("e0b85a")
const SAND := Color("d8bd86")
const HALL := Vector3(0, 0, -12.0) # Mitte der Halle, vom Platz aus gemessen
const RING := Vector3(-11.2, 0, 9.4) # Fechtkreis
const RANGE := Vector3(11.4, 0, 10.6) # Schiessbahn
const FORGE := Vector3(-14.6, 0, -8.6)
const STORE := Vector3(14.6, 0, -7.4)

var v: Village
var kit: MeshKit
var flags: MeshKit # nimmt die Farbe des Besitzers an


func _init(village: Village, solid: MeshKit, cloth: MeshKit) -> void:
	v = village
	kit = solid
	flags = cloth


func build() -> void:
	_rim()
	_hall()
	_smithy()
	_store()
	_spar()
	_range()


func _box(at: Vector3, size: Vector3, color: Color, lean := Basis()) -> void:
	var m := BoxMesh.new()
	m.size = size
	kit.add(m, Transform3D(lean, at), color)


## Satteldach, First entlang der x-Achse
func _roof(at: Vector3, long: float, deep: float, tall: float, color: Color, yaw := 0.0) -> void:
	var m := PrismMesh.new()
	m.size = Vector3(deep, tall, long)
	kit.add(m, Transform3D(Basis(Vector3.UP, PI / 2.0 + yaw), at + Vector3(0, tall / 2.0, 0)), color)


func _shut(p: Vector3, half: Vector2) -> void:
	v._t.castle._block(Rect2(v.at + Vector2(p.x, p.z) - half, half * 2.0))


## Niedrige Mauer mit Pfeilern. Wo Wege kreuzen, stehen Torpfeiler mit Bannern.
func _rim() -> void:
	var r := Village.FENCE_FORT
	var n := 96
	var open: Array[bool] = []
	for i in n:
		open.append(v._t.way_dist(v.at + Vector2.from_angle(i * TAU / n) * r) < 5.0)
	for i in n:
		if open[i]:
			continue
		var a := i * TAU / n
		var p := v.at + Vector2.from_angle(a) * r
		var g := v._on_ground(p)
		var turn := Basis(Vector3.UP, PI / 2.0 - a)
		v._t.block(p, 1.3)
		v._posts.append(g)
		if open[(i + 1) % n] or open[(i + n - 1) % n]:
			_box(g + Vector3(0, 1.9, 0), Vector3(1.5, 4.2, 1.5), STONE, turn)
			_box(g + Vector3(0, 0.3, 0), Vector3(1.9, 0.9, 1.9), DARK, turn)
			_box(g + Vector3(0, 4.1, 0), Vector3(1.9, 0.4, 1.9), PALE, turn)
			kit.cone(g + Vector3(0, 5.0, 0), 1.25, 0.0, 1.5, 4, SLATE)
			kit.cone(g + Vector3(0, 5.9, 0), 0.2, 0.0, 0.6, 4, GOLD)
			for face: float in [-1.0, 1.0]:
				var cloth := BoxMesh.new()
				cloth.size = Vector3(0.95, 2.2, 0.1)
				flags.add(cloth, Transform3D(turn, g + turn * Vector3(0, 2.6, face * 0.82)), Color.WHITE)
		else:
			_box(g + Vector3(0, 0.55, 0), Vector3(1.45, 1.5, 0.75), STONE if i % 2 else STONE.lightened(0.05), turn)
			if i % 4 == 0:
				_box(g + Vector3(0, 0.95, 0), Vector3(1.05, 2.3, 1.15), DARK, turn)
				_box(g + Vector3(0, 2.2, 0), Vector3(1.3, 0.3, 1.4), PALE, turn)
			else:
				_box(g + Vector3(0, 1.38, 0), Vector3(1.45, 0.2, 0.95), PALE, turn)


## Die Halle: Sockel, zwei Geschosse, Schieferdach, zwei runde Tuerme und ein Portal mit Treppe
func _hall() -> void:
	var c := HALL
	_box(c + Vector3(0, 0.4, 0), Vector3(18.6, 1.2, 8.8), DARK)
	_box(c + Vector3(0, 3.0, 0), Vector3(17.4, 5.4, 7.6), STONE)
	_box(c + Vector3(0, 3.7, 3.85), Vector3(17.6, 0.34, 0.3), PALE)
	_box(c + Vector3(0, 5.8, 0), Vector3(18.2, 0.4, 8.4), PALE)
	_roof(c + Vector3(0, 6.0, 0), 18.6, 9.0, 4.6, SLATE)
	_box(c + Vector3(0, 10.55, 0), Vector3(18.8, 0.3, 0.4), GOLD)
	for x: float in [-9.0, 9.0]:
		var t := c + Vector3(x, 0, 2.6)
		kit.cone(t + Vector3(0, 0.6, 0), 2.7, 2.4, 1.6, 10, DARK)
		kit.cone(t + Vector3(0, 4.2, 0), 2.2, 2.1, 8.2, 10, STONE)
		kit.cone(t + Vector3(0, 8.4, 0), 2.1, 2.6, 0.7, 10, PALE)
		kit.cone(t + Vector3(0, 11.0, 0), 2.8, 0.0, 4.6, 10, SLATE)
		kit.cone(t + Vector3(0, 13.4, 0), 0.3, 0.0, 1.1, 5, GOLD)
		_box(t + Vector3(0, 5.4, 2.14), Vector3(0.4, 1.5, 0.2), Color("2a2834"))
	# Vorbau mit Giebel und Tor
	var f := c + Vector3(0, 0, 4.4)
	_box(f + Vector3(0, 2.7, 0), Vector3(6.4, 5.4, 2.4), STONE)
	var gable := PrismMesh.new()
	gable.size = Vector3(7.2, 3.4, 3.0)
	kit.add(gable, Transform3D(Basis(), f + Vector3(0, 7.0, 0)), SLATE)
	_box(f + Vector3(0, 5.4, 0.1), Vector3(7.0, 0.36, 2.8), PALE)
	_box(f + Vector3(0, 2.3, 1.15), Vector3(3.9, 4.2, 0.3), PALE)
	_box(f + Vector3(0, 2.0, 1.25), Vector3(3.0, 3.7, 0.3), TIMBER)
	for x: float in [-0.75, 0.75]:
		_box(f + Vector3(x, 2.0, 1.42), Vector3(1.3, 3.4, 0.08), PLANK)
		for y: float in [1.0, 3.0]:
			_box(f + Vector3(x, y, 1.48), Vector3(1.35, 0.22, 0.08), Color("4b4f5e"))
	for i in 4:
		_box(f + Vector3(0, 0.85 - i * 0.24, 1.7 + i * 0.5), Vector3(4.6 + i * 0.5, 0.5, 0.7), PALE if i % 2 else STONE)
	# Schild mit zwei Schwertern ueber dem Tor
	for s: float in [-1.0, 1.0]:
		_box(f + Vector3(0, 6.75, 1.62), Vector3(0.22, 2.7, 0.12), Color("d5dae6"), Basis(Vector3.BACK, s * 0.75))
		_box(f + Vector3(s * 0.72, 6.0, 1.66), Vector3(0.75, 0.2, 0.14), GOLD, Basis(Vector3.BACK, s * 0.75))
	var disc := CylinderMesh.new()
	disc.radial_segments = 10
	disc.rings = 0
	for q: Array in [[0.85, 0.2, GOLD], [0.68, 0.3, SLATE], [0.26, 0.42, GOLD]]:
		disc.top_radius = q[0]
		disc.bottom_radius = q[0]
		disc.height = q[1]
		kit.add(disc, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), f + Vector3(0, 6.7, 1.66)), q[2])
	for x: float in [-5.4, 5.4]:
		# Lange Banner zwischen Tor und Turm
		flags.box(c + Vector3(x, 3.2, 3.98), Vector3(1.7, 4.0, 0.1), Color.WHITE)
		_box(c + Vector3(x, 5.25, 4.0), Vector3(2.1, 0.24, 0.3), GOLD)
	v._roofs.append_array([c + Vector3(-5.5, 7.6, 1.5), c + Vector3(5.5, 7.6, 1.5), c + Vector3(0, 9.0, 1.0), f + Vector3(0, 7.6, 0.5)])
	_shut(c + Vector3(0, 0, 0.6), Vector2(9.6, 5.0))


## Offene Schmiede mit Esse und Schornstein
func _smithy() -> void:
	var c := FORGE
	var turn := Basis(Vector3.UP, 0.95)
	var put := func(at: Vector3, size: Vector3, color: Color) -> void: _box(c + turn * at, size, color, turn)
	put.call(Vector3(0, 0.12, 0), Vector3(6.2, 0.3, 4.6), DARK)
	put.call(Vector3(0, 1.8, -1.9), Vector3(6.0, 3.4, 0.6), STONE)
	for x: float in [-2.7, 2.7]:
		put.call(Vector3(x, 1.6, 1.9), Vector3(0.34, 3.0, 0.34), TIMBER)
	var roof := BoxMesh.new()
	roof.size = Vector3(6.8, 0.3, 5.4)
	kit.add(roof, Transform3D(turn * Basis(Vector3.RIGHT, 0.16), c + Vector3(0, 3.5, 0)), Color("8f4a3a"))
	put.call(Vector3(-1.7, 1.0, -1.0), Vector3(2.0, 1.8, 1.5), Color("7a6a68"))
	put.call(Vector3(-1.7, 1.2, -0.22), Vector3(1.1, 0.8, 0.1), Color("ff9a3c"))
	put.call(Vector3(-1.7, 4.2, -1.6), Vector3(1.2, 4.0, 1.2), Color("7a6a68"))
	put.call(Vector3(1.2, 0.5, 0.5), Vector3(0.7, 0.8, 0.7), TIMBER)
	put.call(Vector3(1.2, 1.05, 0.5), Vector3(1.4, 0.4, 0.55), Color("4b4f5e"))
	v._roofs.append(c + Vector3(0, 3.8, 0))
	v._t.glows.append(Vector4(v.at.x + c.x, v.at.y + c.z, 8.0, 4))
	v._t.block(v.at + Vector2(c.x, c.z), 2.6)


## Vorratshaus mit Faessern und Kisten
func _store() -> void:
	var c := STORE
	var turn := Basis(Vector3.UP, -0.9)
	_box(c + Vector3(0, 0.3, 0), Vector3(6.0, 0.9, 4.2), DARK, turn)
	_box(c + Vector3(0, 1.9, 0), Vector3(5.4, 2.6, 3.7), Color("e2d3ae"), turn)
	for x: float in [-2.6, 0.0, 2.6]:
		_box(c + turn * Vector3(x, 1.9, 1.88), Vector3(0.26, 2.6, 0.14), TIMBER, turn)
	_box(c + turn * Vector3(1.3, 1.5, 1.9), Vector3(1.3, 2.0, 0.12), TIMBER, turn)
	_roof(c + Vector3(0, 3.2, 0), 6.4, 4.9, 2.3, SLATE, -0.9)
	for i in 5:
		var p := c + turn * Vector3(-2.4 + i * 0.95, 0, 3.1 + 0.4 * (i % 2))
		if i in [1, 4]:
			_box(p + Vector3(0, 0.5, 0), Vector3.ONE, PLANK, Basis(Vector3.UP, i))
		else:
			kit.cone(p + Vector3(0, 0.6, 0), 0.5, 0.46, 1.2, 8, PLANK)
			kit.cone(p + Vector3(0, 0.7, 0), 0.54, 0.54, 0.16, 8, Color("4b4f5e"))
	v._roofs.append(c + Vector3(0, 4.4, 0))
	v._t.block(v.at + Vector2(c.x, c.z), 2.6)


func _dummy(p: Vector3) -> void:
	_box(p + Vector3(0, 1.0, 0), Vector3(0.22, 2.0, 0.22), TIMBER)
	_box(p + Vector3(0, 1.55, 0), Vector3(1.8, 0.22, 0.22), TIMBER)
	kit.cone(p + Vector3(0, 1.45, 0), 0.5, 0.4, 1.2, 7, Color("d9b552"))
	kit.cone(p + Vector3(0, 2.45, 0), 0.32, 0.26, 0.6, 7, Color("d9b552"))


## Fechtkreis: Sandplatz mit Pfosten, Seil und Uebungspuppen
func _spar() -> void:
	var c := RING
	kit.cone(c + Vector3(0, 0.08, 0), 5.2, 5.1, 0.24, 20, STONE)
	kit.cone(c + Vector3(0, 0.16, 0), 4.6, 4.6, 0.2, 20, SAND)
	var last := Vector3.INF
	for i in 13:
		var a := 0.4 + i * TAU / 14.0
		var p := c + Vector3(cos(a), 0, sin(a)) * 4.9
		_box(p + Vector3(0, 0.7, 0), Vector3(0.26, 1.4, 0.26), TIMBER)
		if last != Vector3.INF:
			var way := p - last
			var rope := BoxMesh.new()
			rope.size = Vector3(0.1, 0.1, way.length())
			kit.add(rope, Transform3D(Basis.looking_at(way), (p + last) / 2.0 + Vector3(0, 1.05, 0)), Color("d9412f") if i % 2 else Color("f1e8d2"))
		last = p
	_dummy(c + Vector3(-1.9, 0.2, -1.4))
	_dummy(c + Vector3(1.6, 0.2, -1.9))
	_dummy(c + Vector3(0.2, 0.2, 1.9))
	v._t.block(v.at + Vector2(c.x, c.z), 3.0)


## Schiessbahn: drei Scheiben auf Boecken vor einem Strohwall
func _range() -> void:
	var c := RANGE
	kit.cone(c + Vector3(0, 0.06, 0), 4.7, 4.6, 0.2, 20, Color("7fa24a"))
	for i in 3:
		var p := c + Vector3(-2.6 + i * 2.6, 0, -1.6 - 0.5 * (i % 2))
		_box(p + Vector3(0, 0.8, -0.45), Vector3(2.3, 1.7, 0.7), Color("cba444") if i % 2 else Color("d9b552"))
		for k in 4:
			var disc := CylinderMesh.new()
			disc.top_radius = 1.15 - k * 0.28
			disc.bottom_radius = disc.top_radius
			disc.height = 0.18 + k * 0.08
			disc.radial_segments = 14
			disc.rings = 0
			kit.add(disc, Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.3), p + Vector3(0, 1.5, 0)), [Color("ede3c8"), SLATE, Color("c02a36"), Color("ffd45c")][k])
		for k in 2:
			_box(p + Vector3(-0.3 + 0.5 * k, 1.6 + 0.3 * k, 0.6), Vector3(0.08, 0.08, 1.1), Color("f4ecd8"), Basis(Vector3.RIGHT, 0.15))
	_box(c + Vector3(0, 0.5, 2.6), Vector3(5.6, 0.16, 0.16), TIMBER)
	for x: float in [-2.7, 0.0, 2.7]:
		_box(c + Vector3(x, 0.35, 2.6), Vector3(0.2, 0.7, 0.2), TIMBER)
	v._t.block(v.at + Vector2(c.x, c.z), 3.0)


## Was leuchtet und weht, solange der Hauptmann in der Halle ist
func seat(glow: MeshKit) -> void:
	var gold := Color("ffd45c")
	for x: float in [-7.0, -3.9, 3.9, 7.0]:
		glow.box(HALL + Vector3(x, 4.8, 3.84), Vector3(0.7, 1.1, 0.1), gold)
	for x: float in [-9.0, 9.0]:
		glow.box(HALL + Vector3(x, 6.9, 4.72), Vector3(0.5, 0.9, 0.1), gold)
	var mast := HALL + Vector3(0, 10.4, 0)
	glow.box(mast + Vector3(0, 2.6, 0), Vector3(0.22, 5.2, 0.22), Color("e9c46a"))
	glow.box(mast + Vector3(1.8, 4.1, 0), Vector3(3.4, 2.1, 0.12), Color("d8262e"))
	glow.box(mast + Vector3(1.8, 4.1, 0), Vector3(1.1, 1.0, 0.2), gold)
