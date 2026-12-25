class_name Cage
extends Node3D
## Odruns Kerker: ein Eisenkaefig auf einem alten Amboss. Ein Trupp sprengt das Schloss,
## sobald die Wachen vertrieben sind.

const NEAR := 10.0
const FREE := 15.0

var at := Vector2.ZERO
var open := false
var work := 0.0
var time := 8.0
var _bars := MeshInstance3D.new()


func setup(terrain: Terrain, place: Vector2) -> void:
	at = place
	position = Vector3(at.x, terrain.height(at.x, at.y), at.y)
	terrain.block(at, 2.6)
	terrain._fell(at, 14.0)
	var stone := Color("6d6674")
	var iron := Color("3c3848")
	var k := MeshKit.new()
	k.cone(Vector3(0, 0.35, 0), 3.4, 3.1, 0.7, 8, stone.darkened(0.15))
	k.cone(Vector3(0, 0.95, 0), 2.6, 2.5, 0.5, 8, stone)
	for s: Vector2 in [Vector2(-3.4, -1.6), Vector2(3.4, -1.6)]:
		k.box(Vector3(s.x, 2.4, s.y), Vector3(0.7, 4.8, 0.7), stone.lightened(0.05))
		k.cone(Vector3(s.x, 5.0, s.y), 0.7, 0.4, 0.5, 6, iron)
		k.cone(Vector3(s.x, 5.6, s.y), 0.45, 0.0, 0.9, 5, Color("ff8a2c"))
	var body := MeshInstance3D.new()
	body.mesh = k.build(MeshKit.paint_material())
	add_child(body)
	var b := MeshKit.new()
	for i in 12:
		var a := Vector2.from_angle(i * TAU / 12.0) * 1.9
		b.box(Vector3(a.x, 2.7, a.y), Vector3(0.16, 3.1, 0.16), iron.lightened(0.1))
	b.cone(Vector3(0, 4.4, 0), 2.2, 1.7, 0.4, 12, iron)
	b.cone(Vector3(0, 4.9, 0), 1.0, 0.3, 0.7, 8, iron.lightened(0.1))
	b.box(Vector3(0, 2.6, 1.95), Vector3(0.7, 0.8, 0.3), Color("d9a544"))
	_bars.mesh = b.build(MeshKit.paint_material())
	add_child(_bars)


func look() -> void:
	# Aufgesprengt kippt der Kaefig nach hinten
	_bars.rotation.x = -1.25 if open else 0.0
	_bars.position = Vector3(0, 0.9, -2.2) if open else Vector3.ZERO


func step(delta: float, squads: Array[Squad]) -> bool:
	if open:
		return false
	var speed := 0.0
	for s in squads:
		if s.dead:
			continue
		var d := s.pos.distance_to(at)
		if s.side == Squad.EVIL:
			if d < FREE:
				speed = 0.0
				break
		elif d < NEAR and s.path.is_empty() and s.combat_t <= 0.0 and not s.ally and s.kind != "wagon":
			speed = maxf(speed, 2.5 if s.kind == "captain" else 1.0)
	if speed <= 0.0:
		return false
	work += delta * speed / time
	if work < 1.0:
		return false
	open = true
	look()
	return true
