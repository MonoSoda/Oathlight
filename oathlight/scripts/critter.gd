class_name Critter
extends Node3D
## Spaehtier des Hasenvolks. Der Fuchs durchsucht den Wald, der Kauz ueberfliegt die Karte.
## Die Ausdauer sinkt mit dem Weg, den das Tier sich selbst entfernt. Zieht der Spaeher weiter, kostet das nichts.
## Der Fuchs bleibt am Ziel, bis man ihn weiterschickt oder ruft, und kehrt nur um, wenn ihm unterwegs die Kraft ausgeht.
## Der Kauz kreist gut dreimal und fliegt heim. Zurueck sind beide schneller als jeder Trupp.

enum { HOME, OUT, WAIT, BACK }

const KINDS := {
	"fox": {"name": "Fuchs", "range": 80.0, "rest": 30.0, "speed": 9.0, "sight": 38.0},
	"owl": {"name": "Kauz", "range": 130.0, "rest": 45.0, "speed": 13.0, "sight": 38.0},
}
const READY := 0.4 # ab diesem Anteil Ausdauer zieht das Tier wieder los
const NOSE := 14.0 # so weit wittert der Fuchs Versteckte
const SCARE := 6.0 # so nah darf der Fuchs an Feinde heran
const LAPS := 3.5 # Kreise des Kauzes
const CIRCLE := 9.0
const SHOT := 22.0 # so weit treffen feindliche Schuetzen den Kauz

var kind := "fox"
var keeper: Squad
var terrain: Terrain
var pos := Vector2.ZERO
var energy := 0.0
var state := HOME
var scared := false
var told := "" # Meldung fuer den Spieler, wird von Main abgeholt
var _target := Vector2.ZERO
var _path := PackedVector2Array()
var _repath_t := 0.0
var _back_t := 0.0
var _anchor := Vector2.ZERO # von hier aus zaehlt die Entfernung
var _round := 0.0 # schon geflogener Winkel
var _from := 0.0
var _aimed := 0.0
var _beat := 0.0
var _wings: Array[Node3D] = []


func setup(what: String, by: Squad) -> void:
	kind = what
	keeper = by
	terrain = by.terrain
	pos = by.pos
	energy = KINDS[kind]["range"]
	visible = false
	if kind == "fox":
		_make_fox()
	else:
		_make_owl()


func share() -> float:
	return clampf(energy / KINDS[kind]["range"], 0.0, 1.0)


func ready_to_go() -> bool:
	return state == HOME and share() >= READY


## Sekunden, bis das Tier wieder loszieht.
func wait_left() -> float:
	return maxf(READY - share(), 0.0) * KINDS[kind]["rest"] * (2.0 if scared else 1.0)


## Der Fuchs ist noch bei Kraeften und nimmt unterwegs ein neues Ziel an.
func can_turn() -> bool:
	return kind == "fox" and (state == OUT or state == WAIT) and energy > 0.0


func send(to: Vector2) -> bool:
	if not ready_to_go() and not can_turn():
		return false
	scared = false
	_aimed = 0.0
	if state == HOME:
		pos = keeper.pos
		_anchor = pos
	_target = to
	_path = terrain.find_path(pos, to) if kind == "fox" else PackedVector2Array([to - (to - pos).limit_length(CIRCLE)])
	state = OUT
	return true


## Der Fuchs wittert auch Versteckte. Der Kauz sieht weit, aber nicht durch Baumkronen und Nebel.
## far: Sichtweite an dieser Stelle, siehe Battle.eyes
func sees(b: Squad, far: float = KINDS[kind]["sight"]) -> bool:
	if state == HOME:
		return false
	if b.hidden or b.misty:
		return kind == "fox" and pos.distance_to(b.pos) < NOSE
	return pos.distance_to(b.pos) < far


func step(delta: float, battle: Battle) -> void:
	var data: Dictionary = KINDS[kind]
	if state == HOME:
		_rest(delta)
		energy = minf(energy + data["range"] / data["rest"] * (0.5 if scared else 1.0) * delta, data["range"])
		if share() >= READY:
			scared = false
		return
	_beat += delta
	var from := pos
	if state == OUT:
		_walk(delta, data["speed"])
		if kind == "fox" and energy <= 0.0:
			_tire()
		elif _path.is_empty() or energy <= 0.0:
			_arrive()
	elif state == WAIT:
		if kind == "owl":
			# Weite Kreise ueber dem Ziel, nach dem dritten geht es heim
			_round += data["speed"] / CIRCLE * delta
			pos = pos.move_toward(_target + Vector2.from_angle(_from + _round) * CIRCLE, data["speed"] * 1.3 * delta)
			if _round >= TAU * LAPS:
				turn_back()
	else:
		_repath_t -= delta
		if _repath_t <= 0.0:
			_repath_t = 0.5
			_path = terrain.find_path(pos, keeper.pos) if kind == "fox" else PackedVector2Array([keeper.pos])
		# Wird unterwegs immer schneller und holt den Spaeher so auch im Laufen ein
		_back_t += delta
		_walk(delta, data["speed"] * (1.5 + minf(_back_t * 0.12, 1.5)))
		if _away() < 3.0:
			state = HOME
			energy = 0.0 if scared else float(data["range"])
			return
	# Kommt der Spaeher naeher, schoepft das Tier neue Kraft. Geht er weiter weg, aendert das nichts
	if _away() < pos.distance_to(_anchor):
		_anchor = keeper.pos
	energy = maxf(data["range"] - pos.distance_to(_anchor), 0.0)
	if state != BACK:
		_danger(delta, battle)
	_pose(from)


func _away() -> float:
	return pos.distance_to(keeper.pos)


func _tire() -> void:
	told = "Dem Fuchs geht die Kraft aus. Er läuft zurück."
	turn_back()


## Am Ziel: Der Fuchs bleibt sitzen, der Kauz beginnt zu kreisen
func _arrive() -> void:
	state = WAIT
	_path.clear()
	_round = 0.0
	if kind == "owl":
		var way := (pos - keeper.pos).normalized()
		_target = pos + way * CIRCLE
		_from = (-way).angle()


## Zu Hause sitzt der Fuchs neben seinem Hasen, der Kauz auf dessen Schulter.
func _rest(delta: float) -> void:
	visible = keeper.visible
	_beat += delta
	pos = keeper.pet_spot(kind)
	var ground := terrain.foot(pos.x, pos.y)
	rotation.y = keeper.yaw
	if kind == "fox":
		var hop := absf(sin(_beat * 11.0)) * 0.22 if not keeper.path.is_empty() else 0.0
		position = Vector3(pos.x, ground + hop, pos.y)
	else:
		# Klein auf der Schulter, in der Luft wieder gross genug zum Erkennen
		scale = Vector3.ONE * 0.5
		position = Vector3(pos.x, ground + 2.1 + 0.05 * sin(_beat * 2.0), pos.y)
		for i in 2:
			_wings[i].rotation.z = -1.35 if i == 0 else 1.35


## Auch auf Zuruf
func turn_back() -> void:
	state = BACK
	_back_t = 0.0
	_repath_t = 0.0


func _walk(delta: float, speed: float) -> void:
	var left := speed * delta
	while left > 0.0 and not _path.is_empty():
		var d := pos.distance_to(_path[0])
		if d <= left:
			pos = _path[0]
			_path.remove_at(0)
			left -= d
		else:
			pos = pos.move_toward(_path[0], left)
			left = 0.0


func _danger(delta: float, battle: Battle) -> void:
	var near: Squad = null
	for s in battle.squads:
		if s.side != Squad.EVIL or s.dead:
			continue
		var d := s.pos.distance_to(pos)
		if kind == "fox" and d < SCARE:
			scared = true
			told = "Der Fuchs wurde verscheucht und läuft zurück. Dort sind Feinde!"
			turn_back()
			return
		if kind == "owl" and s.stats["range"] > 0.0 and d < SHOT and (near == null or d < near.pos.distance_to(pos)):
			near = s
	if near == null:
		_aimed = 0.0
		return
	# Schuetzen brauchen einen Moment zum Zielen, erst dann treffen sie
	_aimed += delta
	if _aimed >= 1.0:
		scared = true
		told = "Dunkelelfen haben auf den Kauz geschossen. Er kehrt um und muss sich erholen."
		near.combat_t = maxf(near.combat_t, 2.5)
		battle.warn_shots(near, position)
		turn_back()


func _pose(from: Vector2) -> void:
	if kind == "owl":
		scale = Vector3.ONE * 1.3
	visible = true
	var ground := maxf(terrain.foot(pos.x, pos.y), Terrain.WATER)
	var way := pos - from
	if way.length() > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(way.x, way.y), 0.3)
	if kind == "fox":
		position = Vector3(pos.x, ground + absf(sin(_beat * 11.0)) * 0.22 * (0.0 if state == WAIT else 1.0), pos.y)
	else:
		position = position.lerp(Vector3(pos.x, ground + 9.0, pos.y), 1.0 if position == Vector3.ZERO else 0.4)
		for i in 2:
			_wings[i].rotation.z = sin(_beat * 9.0) * 0.55 * (1.0 if i == 0 else -1.0)


func _show(kit: MeshKit, to: Node3D) -> void:
	var m := MeshInstance3D.new()
	m.mesh = kit.build(MeshKit.paint_material())
	to.add_child(m)


func _make_fox() -> void:
	var k := MeshKit.new()
	var fur := Color("d9772f")
	var pale := Color("f6ead6")
	var dark := Color("4a3028")
	k.box(Vector3(0, 0.72, 0), Vector3(0.44, 0.42, 1.1), fur)
	k.box(Vector3(0, 0.62, 0.42), Vector3(0.34, 0.3, 0.3), pale)
	k.box(Vector3(0, 1.08, 0.72), Vector3(0.46, 0.4, 0.4), fur)
	k.box(Vector3(0, 0.99, 1.0), Vector3(0.2, 0.18, 0.34), pale)
	k.box(Vector3(0, 1.05, 1.18), Vector3(0.1, 0.09, 0.06), dark)
	for s: float in [-1.0, 1.0]:
		k.cone(Vector3(s * 0.15, 1.42, 0.66), 0.12, 0.0, 0.34, 4, dark)
		k.box(Vector3(s * 0.12, 1.14, 0.93), Vector3(0.07, 0.07, 0.03), dark)
		for z: float in [-0.4, 0.4]:
			k.box(Vector3(s * 0.15, 0.27, z), Vector3(0.13, 0.54, 0.15), dark)
	k.box(Vector3(0, 0.92, -0.82), Vector3(0.3, 0.3, 0.7), fur)
	k.box(Vector3(0, 1.02, -1.24), Vector3(0.22, 0.22, 0.26), pale)
	k.box(Vector3(0, 0.92, 0.48), Vector3(0.5, 0.12, 0.22), Color("2f69b3")) # Halstuch des Bundes
	_show(k, self)
	scale = Vector3.ONE * 1.25


func _make_owl() -> void:
	var k := MeshKit.new()
	var plume := Color("e9dfca")
	var brown := Color("9a7a52")
	k.box(Vector3(0, 0, 0), Vector3(0.6, 0.5, 1.1), brown)
	k.box(Vector3(0, -0.12, 0.1), Vector3(0.5, 0.36, 0.9), plume)
	k.box(Vector3(0, 0.18, 0.72), Vector3(0.62, 0.56, 0.46), plume)
	k.box(Vector3(0, 0.06, 1.0), Vector3(0.1, 0.16, 0.14), Color("e0a030"))
	k.box(Vector3(0, 0.0, -0.8), Vector3(0.5, 0.1, 0.6), brown)
	for s: float in [-1.0, 1.0]:
		k.box(Vector3(s * 0.16, 0.24, 0.96), Vector3(0.18, 0.18, 0.04), Color("2b2430"))
	k.box(Vector3(0, -0.02, 0.48), Vector3(0.66, 0.14, 0.14), Color("2f69b3"))
	_show(k, self)
	for s: float in [1.0, -1.0]:
		var wing := Node3D.new()
		wing.position = Vector3(s * 0.28, 0.12, 0.1)
		add_child(wing)
		var w := MeshKit.new()
		w.box(Vector3(s * 0.6, 0, 0), Vector3(1.2, 0.09, 0.8), brown)
		w.box(Vector3(s * 1.5, 0, -0.1), Vector3(0.7, 0.07, 0.55), plume)
		_show(w, wing)
		_wings.append(wing)
	scale = Vector3.ONE * 1.3
