class_name Garrison
extends Node3D
## Was die Belohnungen des Wellenmodus an die Burg bringen: Schuetzen auf den Tortuermen, Fallgruben
## vor den Toren und Oelfaesser auf der Mauer. Wie viel davon noch bereitsteht, merkt sich jedes Tor.

const REACH := 34.0 # Schussweite von den Tuermen
const REST := 2.6 # Sekunden zwischen zwei Salven
const PITS: Array[float] = [20.0, 27.0] # Abstand der Gruben zum Tor
const WIDE := 7.0 # halbe Breite einer Grube
const DEEP := 3.2 # halbe Tiefe
const CREW := 3 # Schuetzen je Turm und Stufe

var _t: Terrain
var _gates: Array[Gate] = []
var _men: Array[MultiMeshInstance3D] = []
var _covers := [] # je Tor: getarnte Gruben
var _holes := [] # je Tor: aufgebrochene Gruben
var _casks := [] # je Tor: Faesser auf der Mauer


func setup(t: Terrain, gates: Array[Gate]) -> void:
	_t = t
	_gates = gates
	for g in gates:
		_men.append(_crew(g))
		var covers := []
		var holes := []
		var casks := []
		for far in PITS:
			covers.append(_place(_cover(), g, g.at + g.out * far))
			holes.append(_place(_hole(), g, g.at + g.out * far))
		for i in Boons.MAX:
			var side := -1.0 if i == 0 else 1.0
			var p := g.at + g.across * side * (Castle.HOLE + 6.0)
			var cask := _place(cask_kit(), g, p)
			cask.position.y = Castle.TOP + 0.75
			casks.append(cask)
		_covers.append(covers)
		_holes.append(holes)
		_casks.append(casks)


func _place(k: MeshKit, g: Gate, p: Vector2) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = k.build(MeshKit.paint_material())
	m.position = Vector3(p.x, _t.height(p.x, p.y), p.y)
	m.rotation.y = g.rotation.y
	m.visible = false
	add_child(m)
	return m


## Reisig und Laub ueber der Grube, dazu zwei Pfloecke als Zeichen fuer die eigenen Leute
func _cover() -> MeshKit:
	var k := MeshKit.new()
	k.box(Vector3(0, 0.05, 0), Vector3(WIDE * 2.0, 0.1, DEEP * 2.0), Color("3a2b1c"))
	for i in 20:
		var stick := BoxMesh.new()
		stick.size = Vector3(0.22, 0.14, DEEP * 2.0 + 0.8 * sin(i * 2.3))
		k.add(stick, Transform3D(Basis(Vector3.UP, 0.22 * sin(i * 4.1)), Vector3(-WIDE + 0.4 + i * 0.7, 0.16 + 0.04 * (i % 3), 0)), Color("6b4d31") if i % 2 else Color("8a6a40"))
	for i in 60:
		var leaf := BoxMesh.new()
		leaf.size = Vector3(1.0, 0.08, 0.7)
		k.add(leaf, Transform3D(Basis(Vector3.UP, i * 1.7) * Basis(Vector3.RIGHT, 0.2 * sin(i)), Vector3(sin(i * 12.9) * (WIDE - 0.5), 0.28, sin(i * 7.3 + 1.0) * (DEEP - 0.4))), [Color("7d8a3c"), Color("a08a3a"), Color("5f7a38")][i % 3])
	for x: float in [-WIDE - 0.8, WIDE + 0.8]:
		k.box(Vector3(x, 0.8, 0), Vector3(0.24, 1.6, 0.24), Castle.WOOD)
		k.box(Vector3(x, 1.4, 0.2), Vector3(0.7, 0.5, 0.1), Castle.BLUE)
	return k


func _hole() -> MeshKit:
	var k := MeshKit.new()
	k.box(Vector3(0, 0.06, 0), Vector3(WIDE * 2.0 + 0.8, 0.12, DEEP * 2.0 + 0.8), Color("5e4a35"))
	k.box(Vector3(0, 0.10, 0), Vector3(WIDE * 2.0, 0.12, DEEP * 2.0), Color("1f1712"))
	for i in 12:
		k.cone(Vector3(-WIDE + 1.1 + i * 1.08, 0.5, 1.4 * sin(i * 2.4)), 0.2, 0.0, 1.1, 5, Color("c98f50"))
	for i in 7:
		# Zerbrochene Aeste am Rand
		var stick := BoxMesh.new()
		stick.size = Vector3(0.2, 0.16, 2.2)
		k.add(stick, Transform3D(Basis(Vector3.UP, i * 1.3) * Basis(Vector3.RIGHT, 0.3), Vector3(-WIDE + i * 2.3, 0.4, DEEP * (1.0 if i % 2 else -1.0))), Color("8a6a40"))
	return k


static func cask_kit() -> MeshKit:
	var k := MeshKit.new()
	var body := CylinderMesh.new()
	body.top_radius = 0.75
	body.bottom_radius = 0.75
	body.height = 1.9
	body.radial_segments = 10
	body.rings = 0
	var lie := Basis(Vector3.BACK, PI / 2.0)
	k.add(body, Transform3D(lie, Vector3.ZERO), Color("7a5836"))
	for x: float in [-0.6, 0.0, 0.6]:
		var hoop := body.duplicate()
		hoop.top_radius = 0.81
		hoop.bottom_radius = 0.81
		hoop.height = 0.2
		k.add(hoop, Transform3D(lie, Vector3(x, 0, 0)), Color("4b4f5e") if x != 0.0 else Color("d9702a"))
	return k


## Elfen auf den Tortuermen, dem Feld zugewandt
func _crew(g: Gate) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = Squad.figure("archer")
	mm.instance_count = CREW * 2 * Boons.MAX
	for i in mm.instance_count:
		var p := post(g, i)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(g.out.x, g.out.y)), Vector3(p.x, Castle.TOP + 2.7, p.y)))
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(i * 1.3, 0, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.visible = false
	node.add_to_group("figures")
	add_child(node)
	return node


## Stand des i-ten Schuetzen. Erst je drei auf jedem Turm vorn, mit der zweiten Stufe drei dahinter.
static func post(g: Gate, i: int) -> Vector2:
	var side := -1.0 if i % 2 == 0 else 1.0
	var n := i / 2
	var a := (n % CREW - 1) * 0.85 + (0.0 if n < CREW else PI)
	return g.at + g.across * side * Castle.HOLE + (g.out * cos(a) + g.across * sin(a)) * 2.35


## Vor jeder Welle wird nachgelegt.
func refill(b: Battle) -> void:
	for g in _gates:
		g.pits = b.boon("pits")
		g.casks = b.boon("oil")
	show_all(b)


func show_all(b: Battle) -> void:
	for i in _gates.size():
		var had := b.boon("pits")
		_men[i].visible = b.boon("watch") > 0
		_men[i].multimesh.visible_instance_count = CREW * 2 * clampi(b.boon("watch"), 1, Boons.MAX)
		for n in PITS.size():
			_covers[i][n].visible = n < had and n < _gates[i].pits
			_holes[i][n].visible = n < had and n >= _gates[i].pits
			_casks[i][n].visible = n < _gates[i].casks


func step(delta: float, b: Battle) -> void:
	for i in _gates.size():
		var g := _gates[i]
		if g.pits > 0:
			_trap(g, b)
		if g.casks > 0:
			_roll(g, b)
		if b.boon("watch") > 0:
			g.volley_t -= delta
			if g.volley_t <= 0.0:
				g.volley_t = REST if _volley(g, b) else 0.4
			for n in _men[i].multimesh.visible_instance_count:
				_men[i].multimesh.set_instance_custom_data(n, Color(n * 1.3, 0, 0.7 if g.volley_t > REST - 0.7 else 0.0, 0))


## Die aeusserste Grube bricht zuerst ein.
func _trap(g: Gate, b: Battle) -> void:
	var far := PITS[g.pits - 1]
	for s in b.squads:
		if s.side != Squad.EVIL or s.dead or g.aside(s.pos) > WIDE or absf(g.depth(s.pos) - far) > DEEP:
			continue
		g.pits -= 1
		var share := 0.18 if s.stats["men"] == 1 or s.stats.has("machine") else 0.4
		s.shaken_t = maxf(s.shaken_t, 4.0)
		b._wound(s, s.cap() * share)
		Sound.play("fels", s.pos)
		b.crafts.told.emit(tr("Eine Fallgrube hat zugeschnappt!"))
		show_all(b)
		return


## Ein Fass rollt, sobald sich vor dem Tor zwei Trupps draengen oder das Tor schon leidet.
func _roll(g: Gate, b: Battle) -> void:
	if b.crafts.shots.rolling(g):
		return
	var crowd := b.squads.filter(func(s: Squad) -> bool: return s.side == Squad.EVIL and not s.dead and g.aside(s.pos) < Castle.HOLE and g.depth(s.pos) > 0.0 and g.depth(s.pos) < 14.0)
	if crowd.is_empty() or crowd.size() < 2 and g.hp > g.full * 0.6:
		return
	g.casks -= 1
	var side := -1.0 if g.casks == 0 else 1.0
	var from := g.at + g.across * side * (Castle.HOLE + 6.0)
	b.crafts.shots.launch(Vector3(from.x, Castle.TOP + 0.75, from.y), crowd[0].pos, true, func(p: Vector2) -> void:
		b.crafts.smash(p, Squad.GOOD, 1.0, [8.0, 60.0, 120.0, 0.0])
		g.pitch = maxf(g.pitch, 3.0)
		for s in b.squads:
			if s.side == Squad.EVIL and not s.dead and s.pos.distance_to(p) < 9.0:
				s.burn_t = maxf(s.burn_t, 6.0)
				s.burn = maxf(s.burn, 6.0))
	b.crafts.shots.disguise(cask_kit(), g)
	show_all(b)


func _volley(g: Gate, b: Battle) -> bool:
	var best: Squad = null
	var close := REACH + 4.0 * b.boon("reach")
	for s in b.squads:
		var d := s.pos.distance_to(g.at)
		if s.side == Squad.EVIL and not s.dead and s.seen and d < close and s.men > 0:
			close = d
			best = s
	if best == null:
		return false
	Sound.play("pfeil", g.at)
	for i in CREW * 2 * b.boon("watch"):
		if b._arrows.size() >= Battle.ARROWS - 6:
			break
		var a := post(g, i)
		var to := best._men[randi_range(0, best.men - 1)]
		b._arrows.append({
			"a": Vector3(a.x, Castle.TOP + 4.2, a.y), "b": Vector3(to.x, _t.height(to.x, to.y) + 0.8, to.y),
			"t": -randf() * 0.3, "time": 0.5 + a.distance_to(to) / 28.0, "foe": best, "by": null, "dmg": 2.4})
	return true
