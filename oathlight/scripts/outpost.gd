class_name Outpost
extends Node3D
## Schuetzenturm der Pioniere: haelt die Umgebung im Blick und schuetzt Trupps daneben vor Pfeilen.
## Ein Trupp Bogenschuetzen kann hinauf. Brennt der Turm nieder, muss er fliehen.

const COVER := 12.0 # so weit reicht der Schutz vor Pfeilen
const MOST := 3
const LIFT := 5.7 # Hoehe der Plattform
const HP := 240.0

var at := Vector2.ZERO
var strength := 1.0 # 1 heil, 0 niedergebrannt
var crew: Squad # Schuetzen auf der Plattform
var _fire: MeshInstance3D
var _node := MeshInstance3D.new()
var _shut: Mesh
var _open: Mesh # vordere Dachbahnen zurueckgeschlagen, damit man die Besatzung sieht
var _t := 0.0


func setup(t: Terrain, p: Vector2) -> void:
	at = p
	position = Vector3(p.x, t.height(p.x, p.y), p.y)
	_shut = TowerLook.watch().build(MeshKit.paint_material())
	_open = TowerLook.watch(true).build(MeshKit.paint_material())
	_node.mesh = _shut
	add_child(_node)
	var flame := Flame.new()
	for i in 9:
		# Rund um das Geruest, nach oben kleiner
		var q := Vector2.from_angle(i * 2.4) * 2.7
		flame.place(Vector3(q.x, 0.3 + 0.55 * i, q.y), 2.0, 3.0 - 0.12 * i, i % 4 == 0)
	_fire = flame.done()
	_fire.visible = false
	add_child(_fire)


func step(delta: float) -> void:
	_t += delta
	_node.mesh = _open if crew else _shut
	_fire.visible = strength < 0.7
	var size := clampf(1.3 - strength, 0.5, 1.2)
	_fire.scale = Vector3(size, size, size)


## Nur Schuetzen passen hinauf, und nur ein Trupp.
func fits(s: Squad) -> bool:
	return crew == null and s.kind in ["archer", "hunter"] and not s.ally


func climb(s: Squad) -> void:
	crew = s
	s.post = self
	s.goal = null
	s.path.clear()
	s.marching = false
	s.chasing = false
	s.foe = null
	s.pos = at
	s.home = at
	s.wake()
