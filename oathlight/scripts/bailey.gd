class_name Bailey
extends RefCounted
## Leben im Burghof: Brunnen, Marktstaende, Heuwagen, Holzstapel, Waffenstaender und Laternen an den Wegen.
## Alles steht in den Winkeln zwischen den Wegen, damit die Trupps freie Bahn haben.

const TREES: Array[Vector2] = [Vector2(-22, -40), Vector2(22, -40), Vector2(-54, -17), Vector2(-33, -36), Vector2(46, -31), Vector2(56, 36), Vector2(-47, 29), Vector2(34, 36), Vector2(-36, 28), Vector2(33, -33), Vector2(-57, 42), Vector2(47, 40)]
const LAMPS: Array[Vector2] = [Vector2(-6.6, 46), Vector2(6.6, 46), Vector2(-6.6, 34), Vector2(6.6, 34), Vector2(-7, -36), Vector2(7, -36), Vector2(-52, -14), Vector2(-52, -1), Vector2(-37, -11.5), Vector2(-37, 1), Vector2(52, 6), Vector2(52, 21), Vector2(37, 3), Vector2(37, 16.5)]

var kit: MeshKit
var cloth: MeshKit
var _t: Terrain


func build(t: Terrain, solid: MeshKit, bright: MeshKit) -> void:
	_t = t
	kit = solid
	cloth = bright
	_well(Vector2(25, -27))
	_stall(Vector2(-24, -28), 0.25, Color("c0392f"))
	_stall(Vector2(-16, -33), -0.1, Color("e0b85a"))
	_wagon(Vector2(29, 25), 0.7)
	_logs(Vector2(-27, 24), 0.35)
	_logs(Vector2(47.5, -24), 1.5)
	_rack(Vector2(24, 41), 0.0)
	_rack(Vector2(-24, 45), 0.0)
	_rack(Vector2(-57, -26), 1.57)
	_hay(Vector2(34, 21))
	_hay(Vector2(44, -36))
	_hay(Vector2(-31, 30))
	for p in LAMPS:
		_lamp(p)


func _at(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, _t.height(p.x, p.y) + y, p.y)


## Quader an einem gedrehten Ding, Mitte in dessen eigenen Massen
func _bit(on: MeshKit, base: Transform3D, mid: Vector3, size: Vector3, color: Color, lean := Basis()) -> void:
	var m := BoxMesh.new()
	m.size = size
	on.add(m, base * Transform3D(lean, mid), color)


func _round(on: MeshKit, base: Transform3D, mid: Vector3, r: float, long: float, color: Color, lean := Basis(), sides := 9) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = long
	m.radial_segments = sides
	m.rings = 0
	on.add(m, base * Transform3D(lean, mid), color)


func _well(p: Vector2) -> void:
	var c := _at(p)
	var b := Transform3D(Basis(), c)
	kit.cone(c + Vector3(0, 0.15, 0), 3.0, 2.8, 0.3, 12, Color("8d8f98"))
	kit.cone(c + Vector3(0, 0.85, 0), 1.75, 1.6, 1.3, 12, Color("83868f"))
	kit.cone(c + Vector3(0, 1.56, 0), 1.85, 1.85, 0.24, 12, Color("a3a6b0"))
	cloth.cone(c + Vector3(0, 1.70, 0), 1.3, 1.3, 0.06, 12, Color("2f7fb8"))
	for x: float in [-1.6, 1.6]:
		_bit(kit, b, Vector3(x, 2.6, 0), Vector3(0.3, 2.6, 0.3), Castle.WOOD)
	_round(kit, b, Vector3(0, 3.2, 0), 0.2, 3.4, Color("5b4028"), Basis(Vector3.BACK, PI / 2.0), 7)
	var roof := PrismMesh.new()
	roof.size = Vector3(3.4, 1.5, 4.4)
	kit.add(roof, b * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, 4.6, 0)), Color("8f4a3a"))
	kit.cone(c + Vector3(0.5, 2.0, 0), 0.32, 0.42, 0.6, 8, Castle.WOOD)
	_t.block(p, 2.4)


## Marktstand mit gestreiftem Tuch und Auslage
func _stall(p: Vector2, yaw: float, color: Color) -> void:
	var b := Transform3D(Basis(Vector3.UP, yaw), _at(p))
	for x: float in [-2.1, 2.1]:
		for z: float in [-1.3, 1.3]:
			_bit(kit, b, Vector3(x, 1.5 if z > 0 else 1.8, z), Vector3(0.2, 3.0 if z > 0 else 3.6, 0.2), Castle.WOOD)
	for i in 6:
		_bit(cloth, b, Vector3(-2.1 + i * 0.84, 3.35, 0), Vector3(0.84, 0.12, 3.5), color if i % 2 else Color("f1e8d2"), Basis(Vector3.RIGHT, 0.2))
	_bit(kit, b, Vector3(0, 0.6, 0.7), Vector3(4.4, 1.2, 1.3), Color("8a6a40"))
	for i in 5:
		_bit(kit, b, Vector3(-1.7 + i * 0.85, 1.32, 0.75), Vector3(0.7, 0.24, 0.9), Color("6b4d31"))
		for k in 3:
			cloth.cone(b * Vector3(-1.9 + i * 0.85 + 0.2 * k, 1.54, 0.6 + 0.24 * (k % 2)), 0.17, 0.1, 0.24, 6, [Color("d9412f"), Color("e8a02e"), Color("6fa83c"), Color("c9a063"), Color("9a5fb0")][i])
	_round(kit, b, Vector3(2.9, 0.6, 0.4), 0.5, 1.2, Castle.WOOD)
	_t.block(p, 2.4)


func _wheel(b: Transform3D, mid: Vector3, r: float) -> void:
	var lie := Basis(Vector3.BACK, PI / 2.0)
	_round(kit, b, mid, r, 0.18, Color("5b4028"), lie, 12)
	_round(kit, b, mid, r * 0.76, 0.2, Color("a97a48"), lie, 12)
	_round(kit, b, mid, 0.18, 0.34, Color("4b4f5e"), lie, 7)
	for i in 3:
		_bit(kit, b, mid, Vector3(0.24, r * 1.5, 0.13), Color("5b4028"), Basis(Vector3.RIGHT, i * PI / 3.0))


func _wagon(p: Vector2, yaw: float) -> void:
	var b := Transform3D(Basis(Vector3.UP, yaw), _at(p))
	_bit(kit, b, Vector3(0, 1.1, 0), Vector3(2.2, 0.2, 4.2), Castle.WOOD)
	for x: float in [-1.1, 1.1]:
		_bit(kit, b, Vector3(x, 1.6, 0), Vector3(0.14, 0.8, 4.2), Color("8a6a40"))
		for z: float in [-1.3, 1.3]:
			_wheel(b, Vector3(x * 1.22, 0.8, z), 0.8)
		_bit(kit, b, Vector3(x * 0.6, 0.8, 3.3), Vector3(0.14, 0.14, 2.8), Color("8a6a40"), Basis(Vector3.RIGHT, 0.2))
	for i in 4:
		var c := b * Vector3(0.25 * sin(i * 2.0), 2.0 + 0.16 * (i % 2), -1.4 + i * 0.95)
		kit.cone(c, 1.0, 0.45, 1.2, 8, Color("d9b552") if i % 2 else Color("c9a040"))
	_t.block(p, 2.4)


func _hay(p: Vector2) -> void:
	for i in 4:
		var c: Vector2 = p + [Vector2(0, 0), Vector2(1.7, 0.3), Vector2(0.5, 1.6), Vector2(0.8, 0.5)][i]
		var b := Transform3D(Basis(Vector3.UP, i * 0.8), _at(c, 0.62 + (1.15 if i == 3 else 0.0)))
		_round(kit, b, Vector3.ZERO, 0.75, 1.4, Color("d9b552") if i % 2 else Color("cba444"), Basis(Vector3.BACK, PI / 2.0), 10)
		for x: float in [-0.35, 0.35]:
			_round(kit, b, Vector3(x, 0, 0), 0.78, 0.1, Color("8a6a40"), Basis(Vector3.BACK, PI / 2.0), 10)


func _logs(p: Vector2, yaw: float) -> void:
	var b := Transform3D(Basis(Vector3.UP, yaw), _at(p))
	var n := 0
	for row in 3:
		for i in 4 - row:
			var c := Vector3(0.2 * sin(n * 2.0), 0.42 + row * 0.72, -1.3 + i * 0.86 + row * 0.43)
			_round(kit, b, c, 0.42, 3.6, Color("6b4d31") if n % 2 else Color("7a5836"), Basis(Vector3.BACK, PI / 2.0), 8)
			_round(kit, b, c, 0.32, 3.66, Color("d8b27a"), Basis(Vector3.BACK, PI / 2.0), 8)
			n += 1
	# Hackklotz mit Axt
	var stump := b * Vector3(3.0, 0.35, 0.6)
	kit.cone(stump, 0.62, 0.55, 0.7, 8, Color("7a5836"))
	kit.cone(stump + Vector3(0, 0.36, 0), 0.5, 0.5, 0.06, 8, Color("d8b27a"))
	_bit(kit, b, Vector3(3.2, 1.15, 0.6), Vector3(0.12, 1.2, 0.12), Color("a97a48"), Basis(Vector3.BACK, -0.5))
	_bit(kit, b, Vector3(2.95, 0.85, 0.6), Vector3(0.5, 0.34, 0.1), Color("b9c0d0"), Basis(Vector3.BACK, -0.5))
	_t.block(p, 2.0)


## Speere und Schilde griffbereit
func _rack(p: Vector2, yaw: float) -> void:
	var b := Transform3D(Basis(Vector3.UP, yaw), _at(p))
	for x: float in [-1.9, 1.9]:
		_bit(kit, b, Vector3(x, 0.8, 0), Vector3(0.18, 1.6, 0.5), Castle.WOOD)
	_bit(kit, b, Vector3(0, 1.3, 0), Vector3(4.0, 0.16, 0.2), Castle.WOOD)
	for i in 5:
		var x := -1.5 + i * 0.75
		if i % 2:
			_round(cloth, b, Vector3(x, 0.8, 0.26), 0.5, 0.14, Castle.BLUE, Basis(Vector3.RIGHT, PI / 2.0 - 0.15), 9)
			_round(cloth, b, Vector3(x, 0.8, 0.34), 0.18, 0.16, Castle.GOLD, Basis(Vector3.RIGHT, PI / 2.0 - 0.15), 7)
		else:
			_bit(kit, b, Vector3(x, 1.4, 0), Vector3(0.1, 2.8, 0.1), Color("a97a48"), Basis(Vector3.RIGHT, -0.12))
			kit.cone(b * Vector3(x, 2.95, -0.18), 0.16, 0.0, 0.5, 4, Color("c8cede"))


func _lamp(p: Vector2) -> void:
	var c := _at(p)
	kit.cone(c + Vector3(0, 0.2, 0), 0.45, 0.35, 0.4, 7, Color("83868f"))
	kit.box(c + Vector3(0, 1.7, 0), Vector3(0.2, 3.2, 0.2), Castle.WOOD)
	kit.cone(c + Vector3(0, 3.35, 0), 0.22, 0.42, 0.3, 6, Color("4b4f5e"))
	cloth.cone(c + Vector3(0, 3.75, 0), 0.34, 0.34, 0.6, 6, Color("ffd98a"))
	kit.cone(c + Vector3(0, 4.25, 0), 0.55, 0.05, 0.5, 6, Color("4b4f5e"))
	_t.glows.append(Vector4(p.x, p.y, 9.0, 4))
