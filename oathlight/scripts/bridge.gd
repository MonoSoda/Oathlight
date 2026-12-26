class_name Bridge
extends Node3D
## Eingestuerzte Holzbruecke. Pioniere richten sie Bohle fuer Bohle wieder auf,
## danach koennen beide Seiten hinueber. Beide Seiten koennen sie auch wieder einreissen.

const LONG := 11.5 # halbe Laenge
const WIDE := 4.4 # halbe Breite
const TIME := 22.0 # Bauzeit eines vollen Trupps
const PLANKS := 22
const FELL := 16.0 # so lange braucht ein voller Trupp zum Einreissen
const NEAR := 9.0 # so nah am Brueckenkopf muessen Pioniere stehen
const LEFT_OVER := [0, 1, 2, 20, 21] # Bohlen, die den Einsturz ueberstanden haben

var at := Vector2.ZERO
var along := Vector2.RIGHT # quer ueber den Fluss
var left := TIME # Arbeit, die noch fehlt
var harm := 0.0 # so weit ist sie eingerissen, 1 = sie faellt
var stood := 0.0 # so lange steht sie schon
var _t: Terrain
var _ends := Vector2.ZERO # Hoehe der beiden Ufer
var _node := MeshInstance3D.new()
var _shown := -1
var _shut: Array[Vector2i] = [] # Zellen, die nur mit heiler Bruecke begehbar sind


func setup(t: Terrain, z: float) -> void:
	_t = t
	at = Vector2(t.river_x(z), z)
	along = Vector2(1.0, -(t.river_x(z + 1.0) - t.river_x(z - 1.0)) / 2.0).normalized()
	_ends = Vector2(_bank(-1.0), _bank(1.0))
	position = Vector3(at.x, 0, at.y)
	rotation.y = atan2(-along.y, along.x)
	add_child(_node)
	for side: float in [-1.0, 1.0]:
		t._fell(at + along * side * (LONG + 2.0), 9.0)
	var c := t.cell_of(at)
	for z2 in range(-9, 10):
		for x in range(-9, 10):
			var q := c + Vector2i(x, z2)
			var d := t.cell_pos(q) - at
			if absf(d.dot(along)) < LONG + 0.6 and absf(d.dot(along.orthogonal())) < WIDE - 0.7 and t.grid.is_point_solid(q):
				_shut.append(q)
	_dress()


func _bank(side: float) -> float:
	var p := at + along * side * LONG
	return maxf(_t.height(p.x, p.y), Terrain.WATER + 0.5)


func whole() -> bool:
	return left <= 0.0


func share() -> float:
	return clampf(1.0 - left / TIME, 0.0, 1.0)


## Platz fuer die Pioniere am naeheren Ufer.
func bench(from: Vector2) -> Vector2:
	return at + along * (LONG + 4.0) * (1.0 if (from - at).dot(along) > 0.0 else -1.0)


func _arch(u: float) -> float:
	return lerpf(_ends.x, _ends.y, (u + 1.0) / 2.0) + 0.12 + 0.9 * (1.0 - u * u)


## Hoehe der Fahrbahn oder -INF daneben. Nur eine heile Bruecke traegt.
func deck(p: Vector2) -> float:
	if left > 0.0:
		return -INF
	var d := p - at
	var u := d.dot(along) / LONG
	return -INF if absf(u) > 1.0 or absf(d.dot(along.orthogonal())) > WIDE else _arch(u)


func set_left(v: float) -> void:
	var was := whole()
	left = v
	if not whole():
		harm = 0.0
		stood = 0.0
	if was != whole():
		for net: AStarGrid2D in [_t.grid, _t.outer, _t.meadow]:
			for c in _shut:
				if net.is_in_boundsv(c):
					net.set_point_solid(c, not whole())
	_dress()


## Reisst dieser Trupp gerade die Bruecke ein? Horde auf Befehl, eigene Pioniere als Auftrag.
func _tears(s: Squad) -> bool:
	if s.dead or s.fighting or s.combat_t > 0.0 or not s.path.is_empty() or s.pos.distance_to(bench(s.pos)) > NEAR:
		return false
	return s.has_meta("wreck") if s.side == Squad.EVIL else s.craft.get("what", "") == "raze" and not s.craft.get("walk", false)


## Wer drueben steht oder gerade darauf geht, rettet sich ans naehere Ufer.
func fall(b: Battle) -> void:
	for s in b.squads:
		if s.dead or deck(s.pos) == -INF:
			continue
		s.pos = bench(s.pos)
		s.go(s.pos)
		s.marching = false
		for i in s._men.size():
			s._men[i] = s._slot(i)
		s.hurt(s.hp * 0.15)
	set_left(TIME)
	Sound.play("turm_faellt", at)


## Liefert true, sobald die letzte Bohle liegt.
func step(delta: float, b: Battle) -> bool:
	if whole():
		stood += delta
		var force := 0.0
		for s in b.squads:
			if _tears(s):
				s.work = "baut"
				s.face(at, delta)
				force += s.men / float(s.stats["men"])
		harm = clampf(harm + delta * (force / FELL if force > 0.0 else -0.02), 0.0, 1.0)
		if harm >= 1.0:
			fall(b)
			b.crafts.told.emit(TranslationServer.translate("Die Brücke ist eingestürzt! Pioniere können sie wieder aufbauen."))
		return false
	var work := 0.0
	for s in b.squads:
		if s.side == Squad.GOOD and s.kind == "engineer" and not s.dead and s.path.is_empty() and s.combat_t <= 0.0 and s.skill_t <= 0.0 and s.craft.is_empty() and s.pos.distance_to(bench(s.pos)) < NEAR:
			s.work = "baut"
			s.face(at, delta)
			work += b.haste() * s.men / float(s.stats["men"])
	if work > 0.0:
		set_left(maxf(left - delta * work, 0.0))
	return whole()


## Zeichnet den Bauzustand neu, aber nur, wenn ein Teil dazugekommen ist.
func _dress() -> void:
	var done := int(share() * 40.0) # 22 Bohlen, 14 Gelaenderteile, dann der Abbau der Gerueste
	if done == _shown:
		return
	_shown = done
	var k := MeshKit.new()
	var wood := Machines.WOOD
	var dark := Machines.DARK
	var pale := Color("b98850")
	for u: float in [-0.94, -0.42, 0.42, 0.94]:
		for z: float in [-WIDE + 0.4, WIDE - 0.4]:
			var top := _arch(u) - 0.1
			if absf(u) < 0.5 and done < 4:
				top -= 1.3 if (u > 0.0) == (z > 0.0) else 0.5 # abgebrochene Pfeiler
			k.box(Vector3(u * LONG, (top - 3.4) / 2.0, z), Vector3(0.7, top + 3.4, 0.7), dark)
	var step_x := 2.0 * LONG / PLANKS
	var laid := 0
	for i in PLANKS:
		var u := (i + 0.5) * 2.0 / PLANKS - 1.0
		if i in LEFT_OVER or laid < done:
			var tone := pale if i % 3 == 0 else (wood if i % 2 else wood.lightened(0.08))
			k.box(Vector3(u * LONG, _arch(u) - 0.12, 0.08 * sin(i * 5.0)), Vector3(step_x - 0.06, 0.26, WIDE * 2.0 - 0.25), tone)
		if i not in LEFT_OVER:
			laid += 1
	if done >= 4:
		# Laengsbalken tragen die Bohlen
		for z: float in [-WIDE + 0.5, 0.0, WIDE - 0.5]:
			for i in 8:
				var a := i / 4.0 - 1.0
				_beam(k, Vector3(a * LONG, _arch(a) - 0.42, z), Vector3((a + 0.25) * LONG, _arch(a + 0.25) - 0.42, z), 0.36, dark)
	for i in 14:
		if done < 20 + i:
			break
		var z := (WIDE - 0.2) * (1.0 if i % 2 else -1.0)
		var a := int(i / 2.0) * 2.0 / 7.0 - 1.0
		var e := a + 2.0 / 7.0
		k.box(Vector3(a * LONG + 0.2, _arch(a) + 0.6, z), Vector3(0.36, 1.4, 0.36), dark)
		if i > 11:
			k.box(Vector3(e * LONG - 0.2, _arch(e) + 0.6, z), Vector3(0.36, 1.4, 0.36), dark)
		_beam(k, Vector3(a * LONG, _arch(a) + 1.1, z), Vector3(e * LONG, _arch(e) + 1.1, z), 0.2, pale)
	if whole():
		for x: float in [-1.0, 1.0]:
			for z: float in [-WIDE + 0.2, WIDE - 0.2]:
				k.box(Vector3(x * LONG, _arch(x) + 0.9, z), Vector3(0.6, 2.2, 0.6), dark)
				k.box(Vector3(x * LONG, _arch(x) + 2.1, z), Vector3(0.76, 0.3, 0.76), Machines.GOLD)
	else:
		# Holzstapel an beiden Ufern, er wird beim Bauen kleiner
		for x: float in [-1.0, 1.0]:
			for i in ceili(6.0 * (1.0 - share())):
				k.box(Vector3(x * (LONG + 1.6), (_ends.x if x < 0.0 else _ends.y) + 0.3 + 0.4 * int(i / 3.0), WIDE + 1.6 + 0.6 * (i % 3)), Vector3(4.2, 0.36, 0.5), wood if i % 2 else pale)
		if done == 0:
			# Truemmer im Wasser
			for q: Array in [[-3.2, 0.5, 0.7], [2.4, -1.6, -0.5], [0.4, 2.2, 1.3], [4.6, 1.4, 0.3]]:
				var log := BoxMesh.new()
				log.size = Vector3(4.6, 0.26, 0.8)
				k.add(log, Transform3D(Basis(Vector3.UP, q[2]) * Basis(Vector3.BACK, 0.22), Vector3(q[0], Terrain.WATER + 0.05, q[1])), wood)
		else:
			for z: float in [-WIDE - 0.7, WIDE + 0.7]:
				# Baugeruest neben der Fahrbahn
				for i in 6:
					k.box(Vector3((i / 2.5 - 1.0) * LONG * 0.86, 0.2, z), Vector3(0.22, 5.2, 0.22), pale)
				_beam(k, Vector3(-LONG * 0.86, 2.0, z), Vector3(LONG * 0.86, 2.0, z), 0.18, pale)
	_node.mesh = k.build(MeshKit.paint_material())


static func _beam(k: MeshKit, a: Vector3, b: Vector3, thick: float, c: Color) -> void:
	var m := BoxMesh.new()
	m.size = Vector3(a.distance_to(b), thick, thick)
	k.add(m, Transform3D(Basis(Vector3.BACK, atan2(b.y - a.y, b.x - a.x)), (a + b) / 2.0), c)
