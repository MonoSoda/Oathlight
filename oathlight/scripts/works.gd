class_name Works
extends Node3D
## Feste Bauplaetze der Burg, zwei hinter jedem Tor. Pioniere bauen dort fuer Dorfbewohner aus.

signal told(text: String)

const NEAR := 8.5 # so nah muessen Pioniere stehen
const LIST := {
	"catapult": {"name": "Wallschleuder", "icon": "catapult", "cost": 18, "time": 16.0, "text": "Wirft Felsen weit über die Mauer. Stark gegen Gruppen und Rammböcke, trifft nicht dicht am Tor."},
	"ballista": {"name": "Großarmbrust", "icon": "ballista", "cost": 14, "time": 12.0, "text": "Schießt schnell schwere Bolzen auf einzelne Ziele. Stark gegen Kriegsgerät und Oger."},
	"moat": {"name": "Pfahlgraben", "icon": "spikes", "cost": 8, "time": 9.0, "text": "Pfähle vor dem Tor bremsen und verletzen Feinde. Einer je Tor."},
	"tent": {"name": "Lazarett", "icon": "tent", "cost": 10, "time": 10.0, "text": "Verarztet Trupps in der Nähe, sobald sie nicht kämpfen."},
}


# Je Tor zwei Plaetze, danach je Tor der dritte, der erst mit einer Belohnung kommt
const SPOTS: Array[Vector2] = [Vector2(-15, 40), Vector2(15, 40), Vector2(-45, -22), Vector2(-45, 6), Vector2(45, 0.4), Vector2(45, 28.4), Vector2(-27, 37), Vector2(-39, -30), Vector2(39, -9)]


class Site:
	var at := Vector2.ZERO
	var gate: Gate
	var kind := ""
	var left := 0.0 # Bauzeit, die noch fehlt
	var life := 1.0
	var wait := 0.0
	var open := true # der dritte Platz je Tor kommt erst mit einer Belohnung
	var cells: Array[Vector2i] = [] # Felder, die er dann sperrt
	var node := Node3D.new()
	var arm: Node3D
	var rise: Rise # solange gebaut wird
	var field: MeshInstance3D # Pfaehle vor dem Tor


	func ready() -> bool:
		return kind != "" and left <= 0.0


var sites: Array[Site] = []
var battle: Battle
var _t: Terrain


func setup(t: Terrain, gates: Array[Gate]) -> void:
	_t = t
	for i in gates.size():
		for p in SPOTS.slice(i * 2, i * 2 + 2):
			var s := Site.new()
			s.at = p
			s.gate = gates[i]
			add_child(s.node)
			s.node.position = Vector3(p.x, Castle.GROUND, p.y)
			s.node.rotation.y = atan2(s.gate.out.x, s.gate.out.y)
			_t.block(p, 2.4)
			sites.append(s)
			_dress(s)
	# Hinten angehaengt, damit aeltere Spielstaende ihre Plaetze wiederfinden
	for i in gates.size():
		var s := Site.new()
		s.at = SPOTS[6 + i]
		s.gate = gates[i]
		s.open = false
		add_child(s.node)
		s.node.position = Vector3(s.at.x, Castle.GROUND, s.at.y)
		s.node.rotation.y = atan2(s.gate.out.x, s.gate.out.y)
		_t._fell(s.at, 4.8)
		var c := _t.cell_of(s.at)
		for z in range(-2, 3):
			for x in range(-2, 3):
				var q := c + Vector2i(x, z)
				if _t.cell_pos(q).distance_to(s.at) < 2.4 and not _t.grid.is_point_solid(q):
					s.cells.append(q)
		sites.append(s)
		_dress(s)
		s.node.visible = false


## Gibt die zusaetzlichen Plaetze frei oder nimmt sie wieder weg.
func widen(on: bool) -> void:
	for s in sites:
		if s.cells.is_empty():
			continue
		s.open = on
		s.node.visible = on
		for q in s.cells:
			for net: AStarGrid2D in [_t.grid, _t.outer, _t.meadow]:
				if net.is_in_boundsv(q):
					net.set_point_solid(q, on)


func reset() -> void:
	for s in sites:
		_raze(s)
	widen(false)


func _empty(s: Site) -> void:
	s.kind = ""
	s.left = 0.0
	s.life = 1.0
	_dress(s)


static func model(kind: String) -> MeshKit:
	var k := MeshKit.new()
	match kind:
		"ballista":
			k.cone(Vector3(0, 0.9, 0), 1.7, 1.1, 1.8, 8, Color("999ca6"))
			_bow(k)
		"tent":
			var roof := PrismMesh.new()
			roof.size = Vector3(5.0, 2.6, 4.6)
			k.add(roof, Transform3D(Basis(), Vector3(0, 2.7, 0)), Color("f4ecd8"))
			k.box(Vector3(0, 0.75, 0), Vector3(4.3, 1.5, 4.2), Color("e2d6bd"))
			k.box(Vector3(0, 0.8, 2.12), Vector3(1.3, 1.6, 0.1), Color("6b4a34"))
			k.box(Vector3(0, 4.1, 0), Vector3(0.3, 0.3, 5.0), Machines.GOLD)
			# Gruenes Blatt als Zeichen der Heiler
			for q: Array in [[0.0, 2.6, 0.9, 1.5], [0.0, 2.6, 1.5, 0.9]]:
				k.box(Vector3(q[0], q[1], 2.36), Vector3(q[2], q[3], 0.12), Color("3f9a4a"))
			for x: float in [-1.8, 1.8]:
				k.box(Vector3(x, 0.45, 3.2), Vector3(1.0, 0.9, 1.0), Machines.WOOD)
		"moat":
			return Machines.trap("spikes")
	return k


static func _bow(k: MeshKit) -> void:
	k.box(Vector3(0, 2.2, 0.2), Vector3(0.6, 0.5, 4.4), Machines.WOOD)
	for x: float in [-1.0, 1.0]:
		var limb := BoxMesh.new()
		limb.size = Vector3(2.6, 0.4, 0.4)
		k.add(limb, Transform3D(Basis(Vector3.UP, x * 0.42), Vector3(x * 1.35, 2.3, 1.5)), Machines.IRON)
		var string := BoxMesh.new()
		string.size = Vector3(2.9, 0.12, 0.12)
		k.add(string, Transform3D(Basis(Vector3.UP, -x * 0.62), Vector3(x * 1.25, 2.4, 0.1)), Machines.BONE)
	k.box(Vector3(0, 2.6, 0.9), Vector3(0.26, 0.26, 4.0), Machines.BONE)
	k.cone(Vector3(0, 2.6, 0.0), 0.0, 0.0, 0.1, 4, Machines.BONE)
	k.box(Vector3(0, 2.6, 2.9), Vector3(0.5, 0.5, 0.7), Machines.GOLD)
	k.box(Vector3(0, 1.8, 0.8), Vector3(1.3, 0.8, 0.14), Machines.BLUE)


## Leerer Platz mit Holzstapel, Geruest oder fertiger Bau.
func _dress(s: Site) -> void:
	for c in s.node.get_children():
		c.queue_free()
	s.arm = null
	s.field = null
	s.rise = null
	var k := MeshKit.new()
	# Bodenplatte mit vier Pfloecken
	k.box(Vector3(0, 0.12, 0), Vector3(5.6, 0.24, 5.6), Color("a08a62"))
	for x: float in [-2.7, 2.7]:
		for z: float in [-2.7, 2.7]:
			k.box(Vector3(x, 0.6, z), Vector3(0.3, 1.2, 0.3), Machines.GOLD)
	if s.kind == "" or s.left > 0.0:
		for i in 3:
			k.box(Vector3(-0.9 + i * 0.75, 0.5, -0.9), Vector3(0.6, 0.5, 3.2), Machines.WOOD if i % 2 else Color("a97a48"))
		k.box(Vector3(-0.15, 1.0, -0.9), Vector3(0.6, 0.5, 3.2), Machines.WOOD)
		if s.kind == "":
			# Schild mit Hammer
			k.box(Vector3(1.5, 1.0, 1.6), Vector3(0.24, 2.0, 0.24), Machines.DARK)
			k.box(Vector3(1.5, 2.5, 1.6), Vector3(2.0, 1.6, 0.2), Machines.BLUE)
			k.box(Vector3(1.5, 2.35, 1.74), Vector3(0.22, 1.0, 0.1), Machines.BONE)
			k.box(Vector3(1.5, 2.85, 1.74), Vector3(0.9, 0.4, 0.14), Machines.GOLD)
		else:
			var raw := model(s.kind)
			if s.kind == "moat":
				raw = MeshKit.new()
				for i in 4:
					raw.cone(Vector3(-1.5 + i, 1.4, 0), 0.26, 0.0, 2.6, 5, Color("f2d08c") if i % 2 else Color("c98f50"))
				raw.box(Vector3(0, 0.6, 0), Vector3(4.4, 0.5, 0.5), Machines.DARK)
			elif s.kind == "catapult":
				raw = Machines.engine("catapult", false)
			s.rise = Rise.new()
			s.node.add_child(s.rise)
			s.rise.setup(raw)
			s.rise.show_share(1.0 - s.left / float(LIST[s.kind]["time"]))
	elif s.kind == "catapult":
		var arm := MeshKit.new()
		Machines.catapult(k, arm, false)
		s.arm = _mesh(arm, s.node)
	elif s.kind == "ballista":
		k.cone(Vector3(0, 0.9, 0), 1.7, 1.1, 1.8, 8, Color("999ca6"))
		var bow := MeshKit.new()
		_bow(bow)
		s.arm = _mesh(bow, s.node)
	elif s.kind == "moat":
		for i in 4:
			k.cone(Vector3(-1.5 + i, 1.4, 0), 0.26, 0.0, 2.6, 5, Color("f2d08c") if i % 2 else Color("c98f50"))
		k.box(Vector3(0, 0.6, 0), Vector3(4.4, 0.5, 0.5), Machines.DARK)
		s.field = _mesh(Machines.trap("spikes"), self)
		s.field.scale = Vector3(1.3, 1.0, 1.2)
		var p := s.gate.at + s.gate.out * 12.0
		s.field.position = Vector3(p.x, _t.height(p.x, p.y), p.y)
		s.field.rotation.y = s.node.rotation.y
	else:
		k = model(s.kind)
	_mesh(k, s.node)


func _mesh(k: MeshKit, on: Node3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = k.build(MeshKit.paint_material())
	on.add_child(m)
	return m


func site_at(p: Vector2) -> Site:
	for s in sites:
		if s.open and s.at.distance_to(p) < 5.0:
			return s
	return null


## Warum hier nicht gebaut werden kann, sonst leer.
func refusal(s: Site, kind: String, folk: float) -> String:
	if kind == "moat" and sites.any(func(o: Site) -> bool: return o != s and o.gate == s.gate and o.kind == "moat"):
		return tr("Vor diesem Tor liegt schon ein Pfahlgraben.")
	if folk < LIST[kind]["cost"]:
		return tr("Es fehlen Dorfbewohner: %d von %d.") % [int(folk), LIST[kind]["cost"]]
	return ""


func order(s: Site, kind: String) -> void:
	s.kind = kind
	s.left = LIST[kind]["time"]
	s.life = 1.0
	_dress(s)


## Gibt den Platz frei, liefert die Haelfte der Leute zurueck.
func clear(s: Site) -> int:
	var back := int(LIST[s.kind]["cost"]) if s.left >= float(LIST[s.kind]["time"]) else int(LIST[s.kind]["cost"] / 2.0)
	_raze(s)
	return back


func _raze(s: Site) -> void:
	if s.field:
		s.field.queue_free()
	_empty(s)


func built(g: Gate) -> int:
	return sites.filter(func(s: Site) -> bool: return s.gate == g and s.kind in ["catapult", "ballista"] and s.ready()).size()


## Bremst ein Pfahlgraben diesen Trupp?
func slows(p: Vector2) -> bool:
	return sites.any(func(s: Site) -> bool: return s.field != null and s.gate.aside(p) < 7.8 and absf(s.gate.depth(p) - 12.0) < 5.5)


func strike(p: Vector2, share: float) -> void:
	for s in sites:
		if s.kind != "" and s.at.distance_to(p) < 5.0:
			_wear(s, share)


func _wear(s: Site, share: float) -> void:
	s.life -= share
	if s.life <= 0.0:
		told.emit(tr("%s ist zerstört!") % tr(LIST[s.kind]["name"]))
		_raze(s)


func step(delta: float, b: Battle) -> void:
	battle = b
	var speed := 1.0 + 0.2 * b.boon("crew")
	for s in sites:
		if s.kind == "":
			continue
		var foes := 0
		for q in b.squads:
			if q.dead or q.pos.distance_to(s.at) > NEAR:
				continue
			if q.side == Squad.EVIL:
				foes += int(b.nearby(q.pos, 8.0, Squad.GOOD) == 0)
			elif q.kind == "engineer" and q.path.is_empty() and q.combat_t <= 0.0 and q.craft.is_empty():
				if s.left > 0.0:
					q.work = "baut"
					s.left -= delta * b.haste() * q.men / float(q.stats["men"])
					if s.rise:
						s.rise.show_share(1.0 - s.left / float(LIST[s.kind]["time"]))
					if s.left <= 0.0:
						_dress(s)
						Sound.play("turm_fertig", s.at, 1.2)
						told.emit(tr("%s fertig.") % tr(LIST[s.kind]["name"]))
				elif s.life < 1.0:
					q.work = "repariert"
					s.life = minf(s.life + delta / 12.0, 1.0)
		if foes > 0:
			_wear(s, delta * foes / 14.0)
		if not s.ready():
			continue
		match s.kind:
			"tent":
				for q in b.squads:
					if q.side == Squad.GOOD and not q.dead and q.combat_t <= 0.0 and q.pos.distance_to(s.at) < 22.0 and q.hp < q.cap():
						q.heal(3.0 * delta)
						q.mend_t = 0.4
			"moat":
				for q in b.squads:
					if q.side == Squad.EVIL and not q.dead and s.gate.aside(q.pos) < 7.8 and absf(s.gate.depth(q.pos) - 12.0) < 5.5:
						b._wound(q, 3.0 * delta)
			_:
				_shoot(s, delta * speed)


func _shoot(s: Site, delta: float) -> void:
	var stone := s.kind == "catapult"
	s.wait -= delta
	if s.arm and stone:
		# Der Arm schnellt hoch und wird langsam wieder gespannt
		var q := 7.0 - s.wait
		s.arm.rotation.x = 0.0 if q > 3.0 else -(minf(q / 0.25, 1.0) * 1.1 * (1.0 - maxf(q - 0.25, 0.0) / 2.75))
	if s.wait > 0.0:
		return
	var best: Squad = null
	var score := 0.0
	for q in battle.squads:
		var d := q.pos.distance_to(s.at)
		if q.side != Squad.EVIL or q.dead or not q.seen or d > (75.0 if stone else 52.0) or (stone and d < 13.0):
			continue
		var big := q.stats.has("machine")
		var v := (float(battle.nearby(q.pos, 7.0, Squad.EVIL)) + (3.0 if big else 0.0)) if stone else (1.0 + (4.0 if big else 0.0) + (3.0 if q.kind == "ogre" else 0.0) - d / 60.0)
		if stone and battle.nearby(q.pos, 5.0, Squad.GOOD) > 0:
			v *= 0.6
		if v > score:
			score = v
			best = q
	if best == null:
		s.wait = 0.4
		return
	var way := best.pos - s.at
	s.node.rotation.y = atan2(way.x, way.y)
	var from := Vector3(s.at.x, Castle.GROUND + (4.5 if stone else 2.6), s.at.y)
	if stone:
		s.wait = 7.0
		# Vorhalten: dorthin zielen, wo der Trupp beim Einschlag sein wird
		var to := best.pos
		if not best.path.is_empty() and not best.fighting:
			to = best.pos.move_toward(best.path[0], Shots.flight(way.length(), true) * float(best.stats["speed"]) * best.pace * 0.8)
		battle.crafts.shots.launch(from, to, true, func(p: Vector2) -> void: battle.crafts.smash(p, Squad.GOOD, 1.2))
	else:
		s.wait = 3.6
		var foe := best
		battle.crafts.shots.launch(from, best.pos, false, func(_p: Vector2) -> void:
			if is_instance_valid(foe) and not foe.dead:
				battle._wound(foe, 110.0 if foe.stats.has("machine") else (70.0 if foe.kind == "ogre" else 34.0)), foe)
