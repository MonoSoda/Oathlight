class_name Outpost
extends Node3D
## Schuetzenturm der Pioniere: haelt die Umgebung im Blick und schuetzt Trupps daneben vor Pfeilen.
## Ein Trupp Bogenschuetzen kann hinauf. Brennt der Turm nieder, muss er fliehen.

const COVER := 12.0 # so weit reicht der Schutz vor Pfeilen
const MOST := 3
const LIFT := 5.7 # Hoehe der Plattform
const HP := 240.0
const SHOOTERS: Array[String] = ["archer", "hunter", "darkelf", "slinger"]

var at := Vector2.ZERO
var strength := 1.0 # 1 heil, 0 niedergebrannt
var crew: Squad # Schuetzen auf der Plattform
var _fire: MeshInstance3D
var _node := MeshInstance3D.new()
var _shut: Mesh
var _open: Mesh # vordere Dachbahnen zurueckgeschlagen, damit man die Besatzung sieht
var _t := 0.0
var fixed := false # Turm eines Aussenpostens: gehoert zum Zaun, brennt nicht und zaehlt nicht zu den gebauten
var lift := LIFT # Plattform ueber dem Boden darunter
var foot := Vector2.INF # hier steigt man auf einen Turm und wieder herunter
var floor_y := 0.0 # Hoehe seiner Plattform
var fort: Rampart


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


## Turm im Zaun eines Aussenpostens. Beide Netze sind schon fertig gebaut, tall ist die Hoehe der Plattform.
func rig(t: Terrain, r: Rampart, p: Vector2, below: Vector2, tall: float, roof: MeshKit) -> void:
	fixed = true
	fort = r
	at = p
	foot = below
	floor_y = tall
	lift = tall - t.foot(p.x, p.y)
	position = Vector3(p.x, 0, p.y)
	_shut = roof.build(MeshKit.paint_material())
	_open = _shut # durch das Lattendach sieht man die Besatzung ohnehin
	_node.mesh = _shut
	add_child(_node)


func step(delta: float) -> void:
	_t += delta
	_node.mesh = _open if crew else _shut
	if fixed:
		return
	_fire.visible = strength < 0.7
	var size := clampf(1.3 - strength, 0.5, 1.2)
	_fire.scale = Vector3(size, size, size)


## Nur Schuetzen passen hinauf, und nur ein Trupp.
func fits(s: Squad) -> bool:
	if fixed and s.side != fort.side:
		return false
	return crew == null and s.kind in SHOOTERS and not s.ally


## Hier faengt der Aufstieg an.
func stair() -> Vector2:
	return foot if fixed else at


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
