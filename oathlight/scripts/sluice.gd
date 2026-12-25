class_name Sluice
extends Node3D
## Zwergenschleuse am Verteiler zweier Lavaarme. Ein Trupp mit Befehl legt sie um, dann fliesst die Lava
## in den anderen Arm. Beide Seiten koennen das, solange kein Gegner in der Naehe ist.

const NEAR := 12.0 # so nah steht, wer umlegt. Das reicht auch vom anderen Ufer aus
const FREE := 14.0
const TIME := 6.0 # Trupps
const HEROIC := 2.0 # Tarin und Odrun

var at := Vector2.ZERO
var title := ""
var arms: Array[Lava.Arm] = []
var hot := 0 # in welchen Arm die Lava fliesst
var first := 0
var says: Array = [] # Meldung, wenn die Lava jetzt im ersten oder zweiten Arm fliesst
var work := 0.0
var _t: Terrain
var _wheel := MeshInstance3D.new()
var _spin := 0.0


func setup(terrain: Terrain, name_: String, place: Vector2, start: int) -> void:
	_t = terrain
	title = name_
	at = place
	hot = start
	first = start
	position = Vector3(at.x, 0.0, at.y)
	var k := MeshKit.new()
	var stone := Color("77707e")
	var copper := Color("c46a34")
	var gold := Color("e0ac48")
	k.cone(Vector3(0, 0.7, 0), 4.0, 3.5, 2.4, 8, stone.darkened(0.2))
	k.cone(Vector3(0, 2.0, 0), 3.7, 3.4, 0.5, 8, stone)
	k.cone(Vector3(0, 2.3, 0), 3.0, 2.9, 0.16, 8, gold)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 2.0, 4.3, -0.3), Vector3(1.0, 4.4, 1.4), stone.lightened(0.05))
		k.box(Vector3(s * 2.0, 6.6, -0.3), Vector3(1.4, 0.4, 1.8), copper)
		k.cone(Vector3(s * 2.0, 7.2, -0.3), 0.8, 0.0, 0.9, 4, gold)
	k.box(Vector3(0, 6.1, -0.3), Vector3(4.6, 0.6, 1.0), copper.darkened(0.15))
	k.box(Vector3(0, 4.1, -0.7), Vector3(0.5, 0.5, 1.6), stone.darkened(0.3))
	for i in 8:
		var q := Vector2.from_angle(i * TAU / 8.0 + 0.39)
		k.box(Vector3(q.x * 3.3, 2.7, q.y * 3.3), Vector3(0.5, 0.9, 0.5), stone.darkened(0.06 * (i % 3)))
	var body := MeshInstance3D.new()
	body.mesh = k.build(MeshKit.paint_material())
	add_child(body)
	var w := MeshKit.new()
	for i in 12:
		var a := i * TAU / 12.0
		var ring := BoxMesh.new()
		ring.size = Vector3(0.82, 0.3, 0.34)
		w.add(ring, Transform3D(Basis(Vector3.BACK, a + PI / 2.0), Vector3(cos(a), sin(a), 0) * 1.4), copper if i % 2 else gold)
	for i in 3:
		var spoke := BoxMesh.new()
		spoke.size = Vector3(2.7, 0.2, 0.2)
		w.add(spoke, Transform3D(Basis(Vector3.BACK, i * PI / 3.0), Vector3.ZERO), copper.darkened(0.2))
	w.box(Vector3.ZERO, Vector3(0.6, 0.6, 0.5), gold)
	_wheel.mesh = w.build(MeshKit.paint_material())
	_wheel.position = Vector3(0, 4.1, 0.5)
	add_child(_wheel)


func look() -> void:
	_spin = 0.0 if hot == 0 else PI * 0.75
	_wheel.rotation.z = _spin


## Freier Platz am eigenen Ufer, von dem aus man das Rad erreicht.
func bench(from: Vector2) -> Vector2:
	var land := _t.lava.land(from)
	var best := Vector2.INF
	for r: float in [8.5, 10.0]:
		for i in 32:
			var q := at + Vector2.from_angle(i * TAU / 32.0) * r
			if _t.open(q) and (best == Vector2.INF or q.distance_to(from) < best.distance_to(from)) and _t.lava.land(q) == land:
				best = q
	return best


## Liefert den Trupp, der die Schleuse gerade umgelegt hat, sonst null.
func step(delta: float, squads: Array[Squad], mine: int) -> Squad:
	var crew: Squad = null
	for s in squads:
		if not s.dead and s.crank == mine and s.path.is_empty() and s.foe == null and s.combat_t <= 0.0 and s.pos.distance_to(at) < NEAR:
			crew = s
			break
	if crew == null or squads.any(func(s: Squad) -> bool: return not s.dead and s.side != crew.side and s.pos.distance_to(at) < FREE and _t.linked(s.pos, crew.pos)):
		work = maxf(work - delta * 0.2, 0.0)
	else:
		crew.face(at, delta)
		crew.work = "dreht das Rad"
		work += delta / (HEROIC if crew.kind in Squad.HEROES else TIME)
	_wheel.rotation.z = _spin + work * TAU * 1.5
	if work < 1.0:
		return null
	work = 0.0
	for s in squads:
		if s.crank == mine:
			s.crank = -1
	return crew
