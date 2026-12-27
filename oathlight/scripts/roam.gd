class_name Roam
extends RefCounted
## Hasen-Spaeher auf eigene Faust: Sie ziehen dorthin, wo lange niemand war, umgehen
## bekannte Feinde in weitem Bogen und laufen weg, bevor sie entdeckt werden.

const N := 14
const CELL := Terrain.SIZE / N
const EVERY := 0.4
const WIDE := 31.0 # so viel Abstand halten sie auf ihren Wegen, Feinde greifen ab 22 an
const ALARM := 27.0 # naeher darf niemand kommen, sonst laufen sie weg
const VIEW := 36.0

var battle: Battle
var known := {} # Trupp der Horde -> Ort, an dem er zuletzt gesehen wurde
var _last := PackedFloat32Array() # wann dieses Feld zuletzt gesehen wurde
var _clock := 0.0
var _t := 0.0


func setup(b: Battle) -> void:
	battle = b
	clear()


func clear() -> void:
	known.clear()
	_clock = 0.0
	_last.resize(N * N)
	_last.fill(-300.0)


func step(delta: float) -> void:
	_clock += delta
	_t -= delta
	if _t > 0.0:
		return
	_t = EVERY
	var mine: Array[Squad] = []
	for s in battle.squads:
		if s.scouting and not s.dead:
			mine.append(s)
	if mine.is_empty():
		return
	_remember()
	for s in mine:
		s.flee_t = 1.0 # laesst sich auf keinen Kampf ein
		_lead(s)


func _middle(i: int) -> Vector2:
	return (Vector2(i % N, i / N) + Vector2(0.5, 0.5)) * CELL - Vector2.ONE * Terrain.HALF


func _remember() -> void:
	for e in battle.squads:
		if e.side == Squad.EVIL and not e.dead and e.seen:
			known[e] = e.pos
	for e: Variant in known.keys():
		if not is_instance_valid(e) or e.dead:
			known.erase(e)
	for s in battle.squads:
		if s.side != Squad.GOOD or s.dead:
			continue
		for i in N * N:
			if _middle(i).distance_to(s.pos) < VIEW:
				_last[i] = _clock
		for e: Squad in known.keys():
			if not e.seen and s.pos.distance_to(known[e]) < 26.0:
				known.erase(e) # dort steht er nicht mehr


func _gap(p: Vector2) -> float:
	var best := INF
	for at: Vector2 in known.values():
		best = minf(best, at.distance_to(p))
	return best


func _lead(s: Squad) -> void:
	if _gap(s.pos) < ALARM or s.combat_t > 0.0:
		if s.path.is_empty() or s.path[-1].distance_to(s.pos) < 6.0 or _gap(s.path[0]) < _gap(s.pos):
			_run(s)
		return
	var stuck := s.pos.distance_to(s.get_meta("was", Vector2.INF)) < 0.3 and not s.path.is_empty()
	s.set_meta("was", s.pos)
	if stuck:
		# Etwas versperrt den Weg, dieses Ziel vorerst vergessen
		_last[_index(s.path[-1])] = _clock
		s.path.clear()
	if not s.path.is_empty():
		var ahead := PackedVector2Array([s.path[0], s.path[mini(1, s.path.size() - 1)], s.path[mini(2, s.path.size() - 1)]])
		for p in ahead:
			if _gap(p) < ALARM:
				s.path.clear()
				break
	if s.path.is_empty():
		_seek(s)


func _index(p: Vector2) -> int:
	var c := Vector2i(((p + Vector2.ONE * Terrain.HALF) / CELL).floor()).clamp(Vector2i.ZERO, Vector2i(N - 1, N - 1))
	return c.y * N + c.x


## Weg von allen bekannten Feinden.
func _run(s: Squad) -> void:
	for far: float in [26.0, 14.0]:
		var list: Array[Vector3] = [] # Wert, Ort
		for i in 16:
			var p := s.pos + Vector2.from_angle(i * TAU / 16.0) * far
			var half := s.pos.lerp(p, 0.5)
			if battle.terrain.open(p) and battle.terrain.open(half):
				list.append(Vector3(minf(_gap(p), 60.0) + 0.6 * minf(_gap(half), 60.0), p.x, p.y))
		list.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x > b.x)
		for spot in list:
			var way := battle.terrain.find_path(s.pos, Vector2(spot.y, spot.z), false)
			if not way.is_empty() and not _barred(s.pos, way):
				_walk(s, way)
				return


## Fuehrt der Weg durch ein Tor der Horde? Dort kommt ein Spaeher nicht durch.
func _barred(from: Vector2, way: PackedVector2Array) -> bool:
	return battle.terrain.gates().any(func(g: Gate) -> bool: return g.side == Squad.EVIL and not g.broken and g.crossed(from, way))


## Das naechste lohnende Ziel, zu dem ein sicherer Weg fuehrt.
func _seek(s: Squad) -> void:
	var list: Array[Vector2] = [] # Wert, Feld
	for i in N * N:
		var p := _middle(i)
		if absf(p.x) > Terrain.HALF - 12.0 or absf(p.y) > Terrain.HALF - 12.0 or not battle.terrain.open(p) or _gap(p) < WIDE + 3.0:
			continue
		var worth := minf(_clock - _last[i], 240.0) - s.pos.distance_to(p) * 0.9 + randf() * 25.0
		for o in battle.squads:
			if o != s and o.scouting and not o.path.is_empty() and o.path[-1].distance_to(p) < 60.0:
				worth -= 120.0
		list.append(Vector2(worth, i))
	list.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x > b.x)
	for k in mini(4, list.size()):
		var i := int(list[k].y)
		var way := _way(s.pos, _middle(i))
		if not way.is_empty() and way[-1].distance_to(_middle(i)) < 6.0 and not _barred(s.pos, way) and not Array(way).any(func(p: Vector2) -> bool: return _gap(p) < ALARM + 1.0):
			_walk(s, way)
			return
		_last[i] = maxf(_last[i], _clock - 180.0) # gerade nicht sicher zu erreichen


## Weg, der einen Bogen um bekannte Feinde macht.
func _way(a: Vector2, b: Vector2) -> PackedVector2Array:
	var t := battle.terrain
	var net := t.outer
	for at: Vector2 in known.values():
		for band: Vector2 in [Vector2(1.0, 0.42), Vector2(0.75, 0.75), Vector2(0.42, 1.0)]:
			var from := t.cell_of(at - band * WIDE)
			net.fill_weight_scale_region(Rect2i(from, t.cell_of(at + band * WIDE) - from + Vector2i.ONE), 25.0)
	var cells := net.get_id_path(t.cell_of(t.outside(a)), t.cell_of(b), true)
	net.fill_weight_scale_region(net.region, 1.0)
	var out := PackedVector2Array()
	for i in range(3, cells.size(), 4):
		out.append(t.cell_pos(cells[i]))
	if not cells.is_empty():
		out.append(t.cell_pos(cells[-1]))
	return out


func _walk(s: Squad, way: PackedVector2Array) -> void:
	if way.is_empty():
		return
	s.path = way
	s.home = way[-1]
	s.foe = null
	s.chasing = false
	s.marching = true
	s.stand_yaw = NAN
	s.limit = INF
	s.wake()
