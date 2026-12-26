class_name OldHome
extends RefCounted
## Haeuser der Doerfer im Alten Wald: Bruchsteinmauern mit hellen Ecksteinen, Fachwerk im Giebel, steile Daecher und Kram vor der Tuer.
## Sie stehen genau dort, wo sonst die einfachen Huetten stehen, und sind nicht groesser. Regeln und Wege aendern sich nicht.

const STONE := Color("b3ada0")
const EDGE := Color("cfc8b8")
const BEAM := Color("5a4030")
const CLAY := Color("d9c8a2")
const SLATE := Color("4d5c74")
const REED := Color("b8935a")

var kit: MeshKit
var place: Transform3D


func _init(to: MeshKit, c: Vector3, i: int) -> void:
	kit = to
	place = Transform3D(Basis(Vector3.UP, atan2(-c.x, -c.z)), c) # Tuer zum Dorfplatz
	match i % 4:
		0:
			_long(SLATE)
		1:
			_round()
		2:
			_long(REED)
		_:
			_broken()
	_yard(i)


func _box(mid: Vector3, size: Vector3, tone: Color, turn := Basis()) -> void:
	var m := BoxMesh.new()
	m.size = size
	kit.add(m, place * Transform3D(turn, mid), tone)


func _post(mid: Vector3, low: float, top: float, tall: float, sides: int, tone: Color, turn := Basis()) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = low
	m.top_radius = top
	m.height = tall
	m.radial_segments = sides
	m.rings = 0
	kit.add(m, place * Transform3D(turn, mid), tone)


## Satteldach aus zwei dicken Platten, der First laeuft entlang x. Darunter bleibt der Giebel sichtbar.
func _gable(y: float, wide: float, deep: float, rise: float, tone: Color) -> void:
	var slope := atan2(rise, deep / 2.0)
	var run := Vector2(deep / 2.0, rise).length() + 0.45
	for s: float in [-1.0, 1.0]:
		_box(Vector3(0, y + rise / 2.0 - 0.10, s * (deep / 4.0 + 0.12)), Vector3(wide + 0.8, 0.22, run), tone, Basis(Vector3.RIGHT, s * slope))
	_box(Vector3(0, y + rise + 0.10, 0), Vector3(wide + 1.0, 0.24, 0.30), BEAM)
	var fill := PrismMesh.new()
	fill.size = Vector3(deep, rise, wide - 0.1)
	kit.add(fill, place * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, y + rise / 2.0, 0)), CLAY)
	for s: float in [-1.0, 1.0]: # Fachwerk im Giebel
		_box(Vector3(s * wide / 2.0, y + 0.08, 0), Vector3(0.16, 0.20, deep), BEAM)
		_box(Vector3(s * wide / 2.0, y + rise * 0.45, 0), Vector3(0.16, rise * 0.9, 0.18), BEAM)


func _corners(half: Vector2, tall: float) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			for k in int(tall / 0.45):
				var odd := 0.12 * (k % 2)
				_box(Vector3(x * half.x, 0.2 + k * 0.45, z * half.y), Vector3(0.46 + odd, 0.42, 0.58 - odd), EDGE.darkened(0.07 * ((k + int(x)) % 3)))


func _door(z: float, tall := 1.45) -> void:
	_box(Vector3(0, tall / 2.0, z), Vector3(0.95, tall, 0.16), BEAM)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(s * 0.62, tall / 2.0, z), Vector3(0.28, tall, 0.26), EDGE)
	_box(Vector3(0, tall + 0.14, z), Vector3(1.7, 0.30, 0.30), EDGE)
	_box(Vector3(0, 0.08, z + 0.45), Vector3(1.4, 0.16, 0.7), EDGE.darkened(0.15))


## Langhaus mit Schornstein
func _long(roof: Color) -> void:
	_box(Vector3(0, 0.95, 0), Vector3(4.8, 1.9, 3.0), STONE)
	_corners(Vector2(2.4, 1.5), 1.9)
	_box(Vector3(0, 1.92, 0), Vector3(5.0, 0.18, 3.2), BEAM)
	_gable(1.95, 4.7, 3.1, 1.75, roof)
	_door(1.52)
	for x: float in [-1.5, 1.5]:
		_box(Vector3(x, 1.15, 1.52), Vector3(0.62, 0.62, 0.10), Color("2a2224"))
		_box(Vector3(x, 0.78, 1.56), Vector3(0.86, 0.14, 0.24), EDGE)
		_box(Vector3(x, 1.15, 1.58), Vector3(0.08, 0.62, 0.06), BEAM)
	_box(Vector3(1.45, 3.4, -0.75), Vector3(0.74, 2.0, 0.74), STONE.darkened(0.12))
	_box(Vector3(1.45, 4.45, -0.75), Vector3(0.92, 0.22, 0.92), EDGE)


## Runder Speicherturm
func _round() -> void:
	_post(Vector3(0, 1.45, 0), 1.85, 1.62, 2.9, 10, STONE)
	_post(Vector3(0, 0.16, 0), 2.02, 1.95, 0.36, 10, EDGE.darkened(0.2))
	_post(Vector3(0, 2.86, 0), 1.86, 1.86, 0.26, 10, EDGE)
	_post(Vector3(0, 4.05, 0), 2.30, 0.10, 2.3, 10, REED)
	_post(Vector3(0, 5.3, 0), 0.14, 0.0, 0.7, 5, BEAM)
	_door(1.72)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(s * 1.15, 2.05, 1.28), Vector3(0.30, 0.62, 0.30), Color("2a2224"), Basis(Vector3.UP, s * 0.72))


## Halb eingestuerztes Haus: Die Rueckwand steht noch, vorn liegen Steine, eine Plane haelt den Regen ab
func _broken() -> void:
	_box(Vector3(0, 1.3, -1.4), Vector3(4.6, 2.6, 0.55), STONE)
	for k in 6: # zerbrochene Mauerkrone
		_box(Vector3(-1.95 + k * 0.78, 2.6 + [0.30, 0.55, 0.18, 0.42, 0.10, 0.34][k], -1.4), Vector3(0.74, [0.7, 1.1, 0.4, 0.9, 0.3, 0.7][k], 0.56), [STONE, EDGE][k % 2])
	_box(Vector3(-2.1, 0.95, 0), Vector3(0.55, 1.9, 2.9), STONE)
	_box(Vector3(2.1, 0.55, -0.4), Vector3(0.55, 1.1, 2.0), STONE.darkened(0.06))
	_box(Vector3(2.1, 1.2, -0.95), Vector3(0.56, 0.5, 0.8), EDGE)
	for x: float in [-1.7, 1.5]:
		_box(Vector3(x, 1.1, 1.35), Vector3(0.18, 2.2, 0.18), BEAM)
	for x: float in [-1.7, -0.1, 1.5]:
		_box(Vector3(x, 2.42, 0.0), Vector3(0.14, 0.14, 3.2), BEAM, Basis(Vector3.RIGHT, 0.16))
	_box(Vector3(-0.1, 2.52, 0.1), Vector3(3.5, 0.10, 2.8), REED, Basis(Vector3.RIGHT, 0.16))
	for k in 5:
		_box(Vector3(2.0 - k * 0.42, 0.16, 1.2 + 0.32 * sin(k * 2.2)), Vector3(0.52, 0.34, 0.44), [STONE, EDGE][k % 2], Basis(Vector3.UP, k * 0.9))


## Kram neben der Tuer: Faesser, Kisten, Brennholz
func _yard(i: int) -> void:
	var s := -1.0 if i % 2 else 1.0
	if i % 3 == 0:
		for k in 5:
			var a := Vector3(s * 2.9, 0.18 + 0.30 * int(k / 3.0), -0.5 + 0.34 * (k % 3) + 0.17 * int(k / 3.0))
			_post(a, 0.17, 0.17, 1.3, 6, Color("7a583c").darkened(0.08 * (k % 3)), Basis(Vector3.BACK, PI / 2.0))
	elif i % 3 == 1:
		for q: Vector2 in [Vector2(2.2, 1.3), Vector2(2.75, 0.75)]:
			_post(Vector3(s * q.x, 0.42, q.y), 0.30, 0.30, 0.84, 8, Color("76543a"))
			_post(Vector3(s * q.x, 0.42, q.y), 0.34, 0.34, 0.14, 8, Color("3c3a40"))
	else:
		_box(Vector3(s * 2.5, 0.32, 1.7), Vector3(0.64, 0.64, 0.64), Color("7d5c40"), Basis(Vector3.UP, 0.4))
		_box(Vector3(s * 2.6, 0.84, 1.65), Vector3(0.44, 0.40, 0.44), Color("8a6848"), Basis(Vector3.UP, 0.9))
