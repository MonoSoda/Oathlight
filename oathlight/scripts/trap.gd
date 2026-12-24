class_name Trap
extends Node3D
## Von Pionieren gebaute Falle auf dem Feld. Sie wirkt nur auf Feinde.

const MOST := 8 # so viele Fallen zugleich
const WALL := 420.0 # Lebenspunkte einer Barrikade
const BITE := 260.0 # so viel Schaden teilt ein Stachelfeld aus, dann ist es niedergetrampelt

var kind := ""
var at := Vector2.ZERO
var ahead := Vector2.DOWN # Seite, von der die Feinde kommen
var life := 1.0
var sprung := false # Fallgrube ist zugeschnappt
var _gone := 0.0
var _node := MeshInstance3D.new()


func setup(t: Terrain, what: String, p: Vector2, dir: Vector2) -> void:
	kind = what
	at = p
	ahead = dir
	position = Vector3(p.x, t.height(p.x, p.y), p.y)
	rotation.y = atan2(dir.x, dir.y)
	_node.mesh = Machines.trap(kind).build(MeshKit.paint_material())
	add_child(_node)


## Nach dem Laden
func restored() -> void:
	if sprung:
		_node.mesh = Machines.trap("hole").build(MeshKit.paint_material())


func _off(p: Vector2) -> Vector2:
	return Vector2((p - at).dot(ahead.orthogonal()), (p - at).dot(ahead))


## Eine Barrikade laesst nur eigene Trupps durch.
func bars(s: Squad, to: Vector2) -> bool:
	if kind != "barricade" or s.side == Squad.GOOD:
		return false
	var d := _off(to)
	return absf(d.x) < 7.0 and absf(d.y) < 3.4 and absf(d.y) < absf(_off(s.pos).y)


func slows(p: Vector2) -> bool:
	return kind == "spikes" and absf(_off(p).x) < 6.0 and absf(_off(p).y) < 5.0


func share() -> float:
	return clampf(life, 0.0, 1.0)


## Liefert false, sobald nichts mehr davon uebrig ist.
func step(delta: float, b: Battle) -> bool:
	if sprung:
		_gone += delta
		return _gone < 10.0
	for s in b.squads:
		if s.side != Squad.EVIL or s.dead:
			continue
		var d := _off(s.pos)
		if slows(s.pos):
			b._wound(s, 5.0 * delta)
			life -= 5.0 * delta / BITE
		elif kind == "barricade" and absf(d.x) < 8.0 and absf(d.y) < 4.6 and not s.fighting:
			s.fighting = true
			s.face(at, delta)
			life -= float(s.stats.get("siege", s.men * float(s.stats["atk"]))) * delta / WALL
		elif kind == "pit" and d.length() < 3.4:
			sprung = true
			_node.mesh = Machines.trap("hole").build(MeshKit.paint_material())
			s.shaken_t = maxf(s.shaken_t, 7.0)
			s.stuck_t = 4.0
			b._wound(s, 170.0 if s.stats.has("machine") or s.kind == "ogre" else 85.0)
			return true
	return life > 0.0
