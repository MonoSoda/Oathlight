class_name Rampart
extends Node3D
## Aussenposten auf dem Feld: Erdwall mit Pfahlzaun, begehbarem Laufgang, Rampen und Toren.
## Er gehoert dem, dem das Lager darin gehoert. Nur dessen Trupps oeffnen die Tore.
## In levels.gd: "rampart": {"at", "ring" (Ecken, von at aus), "gates": [[Ort, Richtung nach aussen, Name, Staerke (freiwillig, sonst 1)]],
## "ramps": [Ort am Zaun], "towers": [Ort am Zaun, Turm fuer Schuetzen], "place": Name des Lagers}. Tore liegen auf geraden Stuecken, die laengs der Achsen laufen.

const TOP := Castle.TOP # Hoehe des Laufgangs
const POSTS := 1.4 # so dick ist der Pfahlzaun, von der Linie nach innen
const WALK := 8.4 # bis hierhin reicht der Laufgang nach innen
const MID := 4.8 # Mitte des Laufgangs
const GAP := 8.2 # halbe Luecke im Zaun am Tor
const RUN := 11.0 # Laenge der Rampen
const BROAD := 3.8 # halbe Breite der Rampen
const STRENGTH := 620.0 # Lebenspunkte eines Tors
const NEAR := 11.0 # so nah am Tor reparieren Pioniere
const MASONS := 16.0 # Lebenspunkte je Sekunde, die ein voller Pioniertrupp schafft
const COVER := 0.5 # so viel Schaden durch Pfeile bleibt hinter den Pfaehlen uebrig
const NEST := 6.9 # Hoehe der Plattform auf den Tuermen am Tor
const HIGH_NEST := 8.6 # auf den Tuermen mitten im Zaun
const BARK := Color("6f4a2a")
const PALE := Color("c79a5e")
const PLANK := Color("a8794a")
const ROPE := Color("d9c08a")

signal told(text: String)
signal fell(g: Gate)

var side := Squad.EVIL
var gates: Array[Gate] = []
var nests: Array[Outpost] = [] # Tuerme fuer Schuetzen: je zwei neben jedem Tor, danach die im Zaun
var at := Vector2.ZERO
var place := "" # Name des Lagers darin
var _t: Terrain
var _data := {}
var _ring := PackedVector2Array()
var _ramps: Array[Array] = [] # Ort am Zaun, Richtung nach innen
var _far := 0.0


func _init(t: Terrain, data: Dictionary) -> void:
	_t = t
	_data = data
	at = data["at"]
	place = data["place"]
	for p: Vector2 in data["ring"]:
		_ring.append(at + p)
		_far = maxf(_far, p.length())
	for p: Vector2 in data["ramps"]:
		var foot := edge(at + p)
		_ramps.append([foot[0], foot[1]])


## Naechster Punkt auf der Zaunlinie und die Richtung von dort nach innen.
func edge(p: Vector2) -> Array:
	var best := INF
	var out := [at, Vector2.UP]
	for i in _ring.size():
		var a := _ring[i]
		var b := _ring[(i + 1) % _ring.size()]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		if q.distance_squared_to(p) < best:
			best = q.distance_squared_to(p)
			var n := (b - a).normalized().orthogonal()
			out = [q, n if n.dot(at - a) > 0.0 else -n]
	return out


## Abstand zur Zaunlinie, innen negativ.
func dist(p: Vector2) -> float:
	var rough := p.distance_to(at) - _far
	if rough > 26.0:
		return rough
	var d: float = p.distance_to(edge(p)[0])
	return -d if Geometry2D.is_point_in_polygon(p, _ring) else d


func inside(p: Vector2) -> bool:
	return p.distance_to(at) < _far and Geometry2D.is_point_in_polygon(p, _ring)


## Steht dieser Ort in der Luecke eines Tors?
func _gap(p: Vector2) -> bool:
	return _data["gates"].any(func(g: Array) -> bool: return absf((p - at - g[0]).dot(g[1])) < 13.0 and absf((p - at - g[0]).cross(g[1])) < GAP)


## 1 auf dem Laufgang, auf den Rampen gleichmaessig dazwischen.
func _lift(p: Vector2, d: float) -> float:
	if d > -0.7 or _gap(p):
		return 0.0
	if d > -WALK:
		return 1.0
	for r: Array in _ramps:
		var off: Vector2 = p - r[0]
		if absf(off.cross(r[1])) < BROAD and off.dot(r[1]) > 0.0:
			return clampf(1.0 - (off.dot(r[1]) - WALK) / RUN, 0.0, 1.0)
	return 0.0


## Formt Wall und Platz in das Gelaende.
func height(p: Vector2, natural: float) -> float:
	var d := dist(p)
	if d > 22.0:
		return natural
	return lerpf(Castle.GROUND, natural, smoothstep(9.0, 22.0, d)) if d > 0.5 else lerpf(Castle.GROUND, TOP, _lift(p, d))


func on_walk(p: Vector2) -> bool:
	var d := dist(p)
	return d < -POSTS and d > -WALK - 0.6 and not _gap(p)


## Nichts waechst auf dem Wall und dicht davor. Im Hof bleibt Gras.
func bare(p: Vector2) -> bool:
	var d := dist(p)
	return d < 3.0 and d > -WALK - 2.0 or (d < 0.0 and _lift(p, d) > 0.0)


## Sperrt Zaun und Boeschung. Der Laufgang bleibt frei.
func mark(cliff: PackedByteArray) -> void:
	for z in Terrain.N:
		for x in Terrain.N:
			var p := _t.cell_pos(Vector2i(x, z))
			if p.distance_to(at) > _far + 6.0:
				continue
			var d := dist(p)
			if d > 4.0 or d < -WALK - RUN - 4.0:
				continue
			var i := z * (Terrain.N + 1) + x
			var h := [_t.heights[i], _t.heights[i + 1], _t.heights[i + Terrain.N + 1], _t.heights[i + Terrain.N + 2]]
			var fence := d < 1.7 and d > -POSTS and not _gap(p)
			if fence or h.max() - h.min() > 1.1:
				cliff[z * Terrain.N + x] |= 1
				_t.grid.set_point_solid(Vector2i(x, z))


## Erde und Bohlen statt Fels.
func tint(p: Vector3, col: Color, up: float) -> Color:
	var q := Vector2(p.x, p.z)
	if q.distance_to(at) > _far + 4.0:
		return col
	var d := dist(q)
	if d > 1.6 or _gap(q):
		return col
	if d > -WALK - 2.4 or _lift(q, d) > 0.02:
		return Color("8a6a44").lerp(Color("6d5236"), clampf((0.95 - up) * 3.0, 0.0, 1.0))
	return col


func build() -> void:
	var kit := MeshKit.new()
	for i in _ring.size():
		_fence(kit, _ring[i], _ring[(i + 1) % _ring.size()])
	for r: Array in _ramps:
		_ramp(kit, r[0], r[1])
	for data: Array in _data["gates"]:
		var g := Gate.new()
		add_child(g)
		g.rustic = true
		g.setup(at + data[0], data[1], data[2])
		gates.append(g)
		_door(kit, g)
	for p: Vector2 in _data.get("towers", []):
		var spot := edge(at + p)
		var n: Vector2 = spot[1]
		_tower(kit, spot[0] + n * 0.4, -n, HIGH_NEST, TOP, spot[0] + n * MID)
	var m := MeshInstance3D.new()
	m.mesh = kit.build(MeshKit.paint_material())
	add_child(m)
	for z in Terrain.N:
		for x in Terrain.N:
			var p := _t.cell_pos(Vector2i(x, z))
			if p.distance_to(at) < _far + 3.0 and absf(dist(p) + 0.6) < 1.5 and not _gap(p):
				_t.map_image.set_pixel(x, z, Color("5a3a20"))


static func _beam(kit: MeshKit, a: Vector3, b: Vector3, thick: float, color: Color) -> void:
	var m := BoxMesh.new()
	m.size = Vector3(thick, thick, a.distance_to(b))
	var way := (b - a).normalized()
	kit.add(m, Transform3D(Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT), (a + b) / 2.0), color)


## Angespitzte Pfaehle, dahinter Bohlen und eine Boeschung aus kurzen Pfosten.
func _fence(kit: MeshKit, a: Vector2, b: Vector2) -> void:
	var way := (b - a).normalized()
	var n: Vector2 = edge((a + b) / 2.0)[1]
	var yaw := atan2(-way.y, way.x)
	var many := maxi(1, int(a.distance_to(b) / 0.92))
	for i in many:
		var p := a.lerp(b, (i + 0.5) / many)
		if _gap(p):
			continue
		var luck := fposmod(sin(i * 12.9 + a.x * 3.1) * 43758.5, 1.0)
		var tall := TOP + 1.15 + 0.4 * luck
		var bark := BARK.lerp(Color("8a6238"), luck)
		p -= n * 0.95 # vor der Boeschung
		var q := Vector3(p.x, 0, p.y)
		kit.cone(q + Vector3(0, tall / 2.0 - 0.3, 0), 0.56, 0.5, tall + 0.6, 6, bark)
		kit.cone(q + Vector3(0, tall + 0.42, 0), 0.5, 0.0, 0.85, 6, PALE)
		if i % 4 == 0:
			kit.cone(q + Vector3(0, 3.4, 0), 0.68, 0.68, 0.3, 6, ROPE)
	# Querbalken aussen halten die Pfaehle zusammen, innen liegen Bohlen
	var steps := maxi(1, int(a.distance_to(b) / 2.0))
	for i in steps:
		var p := a.lerp(b, (i + 0.5) / steps)
		if _gap(p) or _gap(p - way * 1.2) or _gap(p + way * 1.2):
			continue
		var long := a.distance_to(b) / steps
		for y: float in [2.0, 4.4]:
			Castle._slab(kit, p - n * 1.55, y, Vector3(long + 0.04, 0.36, 0.3), yaw, Color("5b3d22"))
		for k in 8:
			# Lange Bohlen laengs des Zauns, die Stoesse sind versetzt
			var q := p + n * (0.7 + k * 0.96)
			if dist(q) < -0.4 and dist(q) > -WALK + 0.2 and absf(dist(q) + 0.7 + k * 0.96) < 0.2 and not _gap(q):
				Castle._slab(kit, q, TOP - 0.05, Vector3(long + 0.02, 0.12, 0.88), yaw, PLANK.darkened(0.05 + 0.13 * fposmod(sin(k * 7.3 + (i + k * 2) / 4 * 3.7) * 9.1, 1.0)))
		var back := p + n * WALK
		if absf(dist(back) + WALK) < 0.3 and not _gap(back) and not _ramps.any(func(r: Array) -> bool: return absf((back - r[0]).cross(r[1])) < BROAD + 0.4 and back.distance_to(r[0]) < WALK + 3.0):
			Castle._slab(kit, back, TOP - 0.55, Vector3(long + 0.04, 0.5, 0.45), yaw, Color("5b3d22"))
			kit.cone(Vector3(back.x, TOP / 2.0, back.y), 0.34, 0.3, TOP, 6, BARK)


func _ramp(kit: MeshKit, foot: Vector2, n: Vector2) -> void:
	var way := n.orthogonal()
	var yaw := atan2(-way.y, way.x)
	for i in 9:
		var part := (i + 0.5) / 9.0
		var p := foot + n * (WALK + RUN * part)
		Castle._slab(kit, p, lerpf(TOP, Castle.GROUND, part) - 0.02, Vector3(BROAD * 2.0 - 1.0, 0.2, 0.55), yaw, PLANK.darkened(0.1 * (i % 2)))
	for s: float in [-1.0, 1.0]:
		var a := foot + n * WALK + way * s * BROAD
		var b := foot + n * (WALK + RUN) + way * s * BROAD
		_beam(kit, Vector3(a.x, TOP + 0.1, a.y), Vector3(b.x, Castle.GROUND + 0.1, b.y), 0.4, Color("5b3d22"))


## Zwei Tuerme neben dem Tor. Schuetzen koennen hinauf.
func _door(kit: MeshKit, g: Gate) -> void:
	for s: float in [-1.0, 1.0]:
		_tower(kit, g.at + g.across * s * (Gate.LEAF + 2.1), g.out, NEST, Castle.GROUND, g.at + g.across * s * 5.4 - g.out * 5.4)
	for i in 3:
		_t.block(g.at + g.across * (GAP + 0.4) - g.out * i * 1.6, 0.9)
		_t.block(g.at - g.across * (GAP + 0.4) - g.out * i * 1.6, 0.9)


## Turm im Zaun, hoeher als der Laufgang: vier Staemme, Plattform mit Bruestung, Leiter zur Hofseite.
func _tower(kit: MeshKit, mid: Vector2, out: Vector2, tall: float, low_y: float, stair: Vector2) -> void:
	var across := out.orthogonal()
	var yaw := atan2(-across.y, across.x)
	for a: float in [-1.0, 1.0]:
		for b: float in [-1.0, 1.0]:
			var p := mid + across * a * 1.9 + out * b * 1.9
			kit.cone(Vector3(p.x, tall / 2.0, p.y), 0.46, 0.38, tall, 6, BARK)
			kit.cone(Vector3(p.x, tall + 1.4, p.y), 0.17, 0.15, 2.8, 5, BARK)
	for i in 5:
		Castle._slab(kit, mid + out * (i - 2) * 1.0, tall - 0.2, Vector3(5.0, 0.3, 0.96), yaw, PLANK.darkened(0.12 * (i % 2)))
	for b: float in [-1.0, 1.0]:
		Castle._slab(kit, mid + out * b * 2.45, tall + 0.1, Vector3(5.0, 0.8, 0.26), yaw, PALE)
		Castle._slab(kit, mid + across * b * 2.45, tall + 0.1, Vector3(0.26, 0.8, 5.0), yaw, PALE)
		# Kreuzstreben tragen die Plattform
		for u: Array in [[out * 1.9 + across * b * 1.9, out * 1.9 - across * b * 1.9], [across * 1.9 * b + out * 1.9, across * 1.9 * b - out * 1.9]]:
			var p: Vector2 = mid + u[0]
			var q: Vector2 = mid + u[1]
			_beam(kit, Vector3(p.x, 1.6, p.y), Vector3(q.x, tall - 0.9, q.y), 0.24, Color("5b3d22"))
	var low := mid - out * 3.4
	var high := mid - out * 2.5
	for a: float in [-0.5, 0.5]:
		_beam(kit, Vector3((low + across * a).x, low_y, (low + across * a).y), Vector3((high + across * a).x, tall + 0.6, (high + across * a).y), 0.16, Color("5b3d22"))
	var steps := int((tall - low_y) / 0.7)
	for i in steps:
		var q := low.lerp(high, float(i) / steps)
		Castle._slab(kit, q, lerpf(low_y + 0.4, tall, float(i) / steps), Vector3(1.1, 0.13, 0.13), yaw, PALE)
	var nest := Outpost.new()
	add_child(nest)
	nest.rig(_t, self, mid, stair, tall, _hat(tall, across, out))
	nests.append(nest)


## Flaches Lattendach auf vier Pfosten. Es ist offen, darum sieht man die Schuetzen darunter.
func _hat(tall: float, across: Vector2, out: Vector2) -> MeshKit:
	var k := MeshKit.new()
	var side := Vector3(across.x, 0, across.y)
	var ahead := Vector3(out.x, 0, out.y)
	var mid := Vector3(0, tall + 2.8, 0)
	for b: float in [-1.0, 1.0]:
		_beam(k, mid + ahead * b * 1.9 - side * 3.3, mid + ahead * b * 1.9 + side * 3.3, 0.3, BARK)
		for a: float in [-1.0, 1.0]:
			var post := mid + ahead * b * 1.9 + side * a * 1.9
			k.cone(post, 0.3, 0.3, 0.42, 6, ROPE) # Bindung am Pfosten
			_beam(k, post - Vector3(0, 1.0, 0), post - side * a * 0.95, 0.15, Color("5b3d22"))
	# Grobe Stangen, jede etwas anders lang und schief
	for i in 11:
		var luck := fposmod(sin(i * 12.9 + tall) * 437.5, 1.0)
		var more := fposmod(sin(i * 7.7 + tall) * 291.3, 1.0)
		var x := side * ((i - 5) * 0.6 + 0.14 * (luck - 0.5))
		var skew := side * 0.24 * (more - 0.5)
		_beam(k, mid + Vector3(0, 0.24, 0) + x - skew - ahead * (2.6 + 0.6 * luck), mid + Vector3(0, 0.24, 0) + x + skew + ahead * (2.6 + 0.6 * more), 0.2, PALE.lerp(PLANK, luck))
	for b: float in [-1.0, 1.0]:
		_beam(k, mid + Vector3(0, 0.44, 0) + ahead * b * 1.2 - side * 3.1, mid + Vector3(0, 0.44, 0) + ahead * b * 1.2 + side * 3.1, 0.16, PLANK.darkened(0.15))
	return k


## Freier Torturm des Lichts unter dem Finger oder null. Die Tuerme sind hoch, also zaehlt das Bild, nicht der Boden.
func nest_under(cam: Camera3D, finger: Vector2) -> Outpost:
	var best: Outpost = null
	var close := INF
	for n in nests:
		var low := n.position + Vector3(0, 1.6, 0)
		var top := n.position + Vector3(0, n.floor_y + 3.0, 0)
		if cam.is_position_behind(low):
			continue
		var a := cam.unproject_position(low)
		var wide := maxf(a.distance_to(cam.unproject_position(low + cam.global_basis.x * 2.9)), 22.0)
		var d := finger.distance_to(Geometry2D.get_closest_point_to_segment(finger, a, cam.unproject_position(top)))
		if d < wide and d < close:
			close = d
			best = n
	return best


## Freie Tuerme von diesem aus, der naechste zuerst
func free_from(n: Outpost) -> Array[Outpost]:
	var out: Array[Outpost] = nests.filter(func(o: Outpost) -> bool: return o.crew == null)
	out.sort_custom(func(a: Outpost, b: Outpost) -> bool: return a.at.distance_to(n.at) < b.at.distance_to(n.at))
	return out


func reset(owner: int) -> void:
	for n in nests:
		n.crew = null
	for i in gates.size():
		var g: Array = _data["gates"][i]
		gates[i].reset(STRENGTH * (g[3] if g.size() > 3 else 1.0))
	claim(owner)


## Das Lager hat einen neuen Besitzer, die Tore gehorchen ihm.
func claim(owner: int) -> void:
	side = owner
	for g in gates:
		g.side = owner
	for n in nests:
		if n.crew and n.crew.side != owner:
			n.crew.climb_down() # der Hof ist verloren, oben haelt sich niemand


func breached() -> bool:
	return gates.any(func(g: Gate) -> bool: return g.broken)


func near(p: Vector2) -> Gate:
	var best := gates[0]
	for g in gates:
		if g.at.distance_to(p) < best.at.distance_to(p):
			best = g
	return best


func gate_at(p: Vector2, deep := 4.5) -> Gate:
	for g in gates:
		if absf(g.depth(p)) < deep and g.aside(p) < GAP:
			return g
	return null


## Ziele auf dem Zaun rutschen auf die Mitte des Laufgangs, Ziele im Tor in den Hof.
func settle(p: Vector2) -> Vector2:
	var g := gate_at(p)
	if g:
		return p - g.out * (g.depth(p) + 8.0)
	var d := dist(p)
	if d > 1.6 or d < -WALK - 0.6:
		return p
	var foot := edge(p)
	var q: Vector2 = foot[0] + foot[1] * MID
	return q if _t.walkable(q) else p


## Blickrichtung nach draussen fuer jemanden auf dem Laufgang.
func outlook(p: Vector2) -> float:
	var n: Vector2 = edge(p)[1]
	return atan2(-n.x, -n.y)


## Passt dieser Platz zum Ziel: oben zu oben, Hof zu Hof und niemand im Tor?
func fits(p: Vector2, target: Vector2) -> bool:
	return inside(p) == inside(target) and on_walk(p) == on_walk(target) and gate_at(p) == null and (not on_walk(p) or absf(dist(p) + MID) < 1.3)


## Haelt ein geschlossenes Tor diesen Schritt auf? Fremde merken es sich und schlagen darauf ein.
func bars(s: Squad, to: Vector2) -> bool:
	for g in gates:
		if g.bars(s, to):
			if s.side != side and s.breach == null:
				s.breach = g
				s.beyond = s.path[-1] if not s.path.is_empty() else s.home
			return true
	return false


func step(delta: float, b: Battle) -> void:
	for n in nests:
		if n.crew and n.crew.dead:
			n.crew = null
		n.step(delta)
	for g in gates:
		g.step(delta, b.squads)
		_mend(g, b, delta)
	for s in b.squads:
		if s.breach == null or s.dead:
			continue
		var g := s.breach
		if g.broken or s.side == side:
			# Der Weg ist frei: weiter zum alten Ziel
			s.breach = null
			if s.foe == null and not s.fighting:
				if s.side == Squad.GOOD:
					s.order(_spread(b, s))
				else:
					s.go(s.beyond)
			continue
		if s.fighting or s.stats.has("shy") or g.depth(s.pos) < 0.0:
			continue
		var d := g.depth(s.pos)
		if d > Gate.STAND + 0.9:
			if s.path.is_empty() and s.foe == null:
				s.breach = null
			continue
		s.path.clear()
		s.marching = false
		s.face(s.pos - g.out * 5.0, delta)
		s.fighting = true
		s.home = s.pos
		if _strike(s, g, delta):
			_crash(g)


func _strike(s: Squad, g: Gate, delta: float) -> bool:
	if s.stats.has("siege"):
		s.volley_t -= delta
		if s.volley_t > 0.0:
			return false
		s.volley_t = 2.0
		return g.hit(float(s.stats["siege"]) * 2.0, true)
	return g.hit(s.men * float(s.stats["atk"]) * Castle.AXES * delta)


func _crash(g: Gate) -> void:
	Sound.play("turm_faellt", g.at)
	told.emit(tr("Das %s ist aufgebrochen! Der Weg hinein ist frei.") % tr(g.title) if side == Squad.EVIL else tr("Das %s ist zerschlagen! Haltet die Lücke.") % tr(g.title))
	fell.emit(g)


## Nach dem Durchbruch nicht alle auf denselben Fleck
func _spread(b: Battle, s: Squad) -> Vector2:
	for i in 40:
		var p := s.beyond + Vector2.from_angle(i * 2.4) * sqrt(i) * 1.9
		if _t.open(p) and fits(p, s.beyond) and not b.squads.any(func(o: Squad) -> bool: return o != s and not o.dead and (o.pos if o.path.is_empty() else o.path[-1]).distance_to(p) < 5.5):
			return p
	return s.beyond


## Ein Felsen trifft den Zaun: Nur Tore nehmen Schaden.
func smash(p: Vector2, by: int, force: float) -> void:
	for g in gates:
		if by != side and not g.broken and g.at.distance_to(p) < 7.0 and g.hit(force, true):
			_crash(g)


## Nur Pioniere flicken, von selbst heilt nichts. Auch von draussen, solange niemand sie angreift.
func _mend(g: Gate, b: Battle, delta: float) -> void:
	if g.hp >= g.full:
		return
	for s in b.squads:
		if s.kind != ("engineer" if side == Squad.GOOD else "sapper") or s.dead or not s.path.is_empty() or s.skill_t > 0.0 or s.combat_t > 0.0 or not s.craft.is_empty() or s.pos.distance_to(g.bench()) > NEAR:
			continue
		s.work = "repariert"
		s.face(g.at, delta)
		var was := g.broken
		g.repair(MASONS * b.haste() * delta * s.men / float(s.stats["men"]) * (0.3 if g.harried > 0.0 else 1.0))
		if s.side == Squad.GOOD and was and not g.broken:
			told.emit(tr("Das %s steht wieder und lässt sich schließen.") % tr(g.title))
		if s.side == Squad.GOOD and g.hp >= g.full:
			told.emit(tr("Das %s ist wieder ganz heil.") % tr(g.title))


## Naechster freier Pioniertrupp.
func crew(b: Battle, to: Vector2) -> Squad:
	var best: Squad = null
	for s in b.squads:
		if s.kind == "engineer" and not s.dead and s.combat_t <= 0.0 and s.skill_t <= 0.0 and (best == null or s.pos.distance_to(to) < best.pos.distance_to(to)):
			best = s
	return best
