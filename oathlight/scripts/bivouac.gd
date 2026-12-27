class_name Bivouac
extends RefCounted
## Lager in einem Aussenposten: Langhaus der Waffen, Schlafzelte, Waffenstaender und Uebungspuppen.
## Es arbeitet genau wie ein Dorf, sieht nur anders aus.

const REACH := 9.6 # so weit stehen Bauten um die Mitte
const HALL := Vector3(0, 0, -4.4)
const LOG := Color("6d4a2c")
const DARK := Color("4e3420")
const PLANK := Color("a57c4c")
const HIDE := [Color("c9b48a"), Color("b39a70"), Color("d6c59c")]

var v: Village
var kit: MeshKit
var flags: MeshKit


func _init(village: Village, solid: MeshKit, cloth: MeshKit) -> void:
	v = village
	kit = solid
	flags = cloth


func build() -> void:
	# Langhaus aus Staemmen
	for i in 6:
		for z: float in [-2.6, 2.6]:
			Rampart._beam(kit, HALL + Vector3(-6.2, 0.5 + i * 0.62, z), HALL + Vector3(6.2, 0.5 + i * 0.62, z), 0.6, LOG if i % 2 else LOG.lightened(0.08))
		for x: float in [-5.9, 5.9]:
			Rampart._beam(kit, HALL + Vector3(x, 0.8 + i * 0.62, -2.9), HALL + Vector3(x, 0.8 + i * 0.62, 2.9), 0.6, LOG.lightened(0.04))
	var roof := PrismMesh.new()
	roof.size = Vector3(8.0, 3.4, 14.2)
	kit.add(roof, Transform3D(Basis(Vector3.UP, PI / 2.0), HALL + Vector3(0, 5.8, 0)), Color("7a5a38"))
	for x: float in [-7.0, -3.5, 0.0, 3.5, 7.0]:
		for z: float in [-1.0, 1.0]:
			Rampart._beam(kit, HALL + Vector3(x, 4.0, z * 4.2), HALL + Vector3(x, 7.7, -z * 0.35), 0.3, DARK)
	kit.box(HALL + Vector3(0, 1.8, 2.95), Vector3(3.0, 3.2, 0.3), DARK)
	kit.box(HALL + Vector3(0, 1.7, 3.1), Vector3(2.4, 2.8, 0.2), PLANK)
	for x: float in [-3.7, 3.7]:
		# Schilde in der Farbe des Besitzers
		flags.box(HALL + Vector3(x, 2.3, 3.05), Vector3(1.7, 2.3, 0.14), Color.WHITE)
	_shut(HALL, Vector2(6.0, 2.6))
	for i in 3:
		var c: Vector3 = [Vector3(-7.4, 0, 3.0), Vector3(7.6, 0, 2.4), Vector3(-5.2, 0, 7.6)][i]
		kit.cone(c + Vector3(0, 1.5, 0), 2.3, 0.15, 3.2, 6, HIDE[i])
		kit.cone(c + Vector3(0, 0.25, 0), 2.45, 2.35, 0.4, 6, DARK)
		kit.cone(c + Vector3(0, 3.5, 0), 0.12, 0.1, 1.2, 4, DARK)
		flags.box(c + Vector3(0.5, 3.8, 0), Vector3(0.9, 0.5, 0.06), Color.WHITE)
		v._t.block(v.at + Vector2(c.x, c.z), 1.9)
	for i in 2:
		# Waffenstaender
		var c: Vector3 = [Vector3(4.2, 0, 7.4), Vector3(8.0, 0, -1.6)][i]
		for x: float in [-1.3, 1.3]:
			kit.box(c + Vector3(x, 0.8, 0), Vector3(0.2, 1.6, 0.2), DARK)
		kit.box(c + Vector3(0, 1.3, 0), Vector3(2.9, 0.18, 0.2), LOG)
		for k in 5:
			Rampart._beam(kit, c + Vector3(-1.1 + k * 0.55, 0.0, 0.5), c + Vector3(-1.1 + k * 0.55, 2.6, -0.1), 0.12, PLANK)
			kit.cone(c + Vector3(-1.1 + k * 0.55, 2.8, -0.15), 0.16, 0.0, 0.5, 4, Color("b9bec6"))


func seat(glow: MeshKit) -> void:
	for x: float in [-3.7, 3.7]:
		glow.box(HALL + Vector3(x, 1.0, 3.2), Vector3(0.9, 0.5, 0.06), Color("ffd45c"))
	var mast := HALL + Vector3(5.6, 6.6, 0)
	glow.box(mast + Vector3(0, 2.0, 0), Vector3(0.2, 4.4, 0.2), Color("e9c46a"))
	glow.box(mast + Vector3(1.5, 3.2, 0), Vector3(2.8, 1.8, 0.12), Color("d8262e"))
	glow.box(mast + Vector3(1.5, 3.2, 0), Vector3(1.0, 0.8, 0.2), Color("ffd45c"))


func _shut(c: Vector3, half: Vector2) -> void:
	var x := -half.x
	while x <= half.x:
		var z := -half.y
		while z <= half.y:
			v._t.block(v.at + Vector2(c.x + x, c.z + z), 1.2)
			z += 1.3
		x += 1.5
