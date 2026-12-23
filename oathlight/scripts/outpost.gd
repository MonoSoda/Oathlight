class_name Outpost
extends Node3D
## Holzturm der Pioniere: haelt die Umgebung im Blick und schuetzt Trupps daneben vor Pfeilen.

const COVER := 12.0 # so weit reicht der Schutz vor Pfeilen
const MOST := 3

var at := Vector2.ZERO
var strength := 1.0 # faellt, solange Feinde ungestoert daran reissen


func setup(t: Terrain, p: Vector2) -> void:
	at = p
	position = Vector3(p.x, t.height(p.x, p.y), p.y)
	var kit := MeshKit.new()
	var wood := Color("8a6238")
	var dark := Color("5b4028")
	for x: float in [-1.1, 1.1]:
		for z: float in [-1.1, 1.1]:
			kit.box(Vector3(x, 2.2, z), Vector3(0.3, 4.8, 0.3), dark)
	for y: float in [1.4, 3.0]:
		for d: float in [-1.1, 1.1]:
			kit.box(Vector3(0, y, d), Vector3(2.4, 0.2, 0.16), wood)
			kit.box(Vector3(d, y, 0), Vector3(0.16, 0.2, 2.4), wood)
	kit.box(Vector3(0, 4.3, 0), Vector3(3.1, 0.25, 3.1), wood)
	for d: float in [-1.45, 1.45]:
		kit.box(Vector3(0, 4.85, d), Vector3(3.1, 0.8, 0.16), Color("a97a48"))
		kit.box(Vector3(d, 4.85, 0), Vector3(0.16, 0.8, 3.1), Color("a97a48"))
	kit.cone(Vector3(0, 7.0, 0), 2.5, 0.0, 1.5, 4, Color("2f69b3"))
	kit.box(Vector3(0, 5.6, 0), Vector3(0.2, 2.6, 0.2), dark)
	for i in 14:
		# Kleiner Pfahlkranz als Deckung
		var q := Vector2.from_angle(i * TAU / 18.0 + 0.6) * 3.6
		kit.cone(Vector3(q.x, 0.6, q.y), 0.24, 0.0, 1.9, 5, wood if i % 2 else dark)
	var node := MeshInstance3D.new()
	node.mesh = kit.build(MeshKit.paint_material())
	add_child(node)
