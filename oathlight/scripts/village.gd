class_name Village
extends Node3D
## Ein Dorf mit Zaun, Toren, Haeusern und Bewohnern, aus denen Truppen ausgehoben werden.

const NONE := -1
const MAX_FOLK := 72.0
const GROWTH := 0.42 # neue Bewohner je Sekunde
const COLORS := {NONE: Color("e9e2cc"), Squad.GOOD: Color("2f69b3"), Squad.EVIL: Color("7a2f5c")}
const FENCE := 14.6
const FENCE_FORT := 20.5

var title := ""
var at := Vector2.ZERO
var side := NONE: set = _set_side
var folk := 40.0
var progress := 0.0 # Einnahme von 0 bis 1
var taker := NONE
var queue: Array[Dictionary] = [] # Trupps in Ausbildung: Art, Restzeit, Dauer
var dwarven := false # Bauweise der Zwerge
var beastfolk := false # Dorf der Tiermenschen
var horde := false # von der Horde erbaut
var style := "" # besondere Bauweise, siehe VillageLook
var camp := false # Lager in einem Aussenposten, siehe Bivouac
var main := false # um dieses Dorf dreht sich die Mission
var damage := 0.0: set = _set_damage # verlorener Anteil der Lebenspunkte, senkt Nachwuchs und Ausbildung
var full := 500.0 # Lebenspunkte
var leader: Squad # Hauptmann oder Unterhauptmann im Dorf
var yard := 0.0 # bis hierhin kommen nur Anfuehrer
var rally := Vector2.INF # Sammelpunkt fuer neue Trupps, sonst vor dem Tor
var _seat: MeshInstance3D # Banner und Licht am Haupthaus, solange ein Anfuehrer darin wohnt
var _mast := Node3D.new() # Flaggenturm, der das Dorf fuer den Bund beansprucht
var _towers := {} # Seite -> Flaggenturm in deren Bauart
var _look: int = Squad.GOOD # wessen Bauart gerade steht
var _pennants := {} # Seite -> Fahne am Turm
var post := Vector2.INF # hier steht der Flaggenturm
var towered := true # im Wellenmodus gibt es keinen, dort zaehlt der Hof selbst
var lost := false # die Horde hat den Turm eingerissen und will ihren eigenen bauen
var sally_t := 0.0 # bis die Besatzung wieder einen Ausfall macht
var _grown := 0.0
var known := NONE # Besitzer, den der Spieler zuletzt gesehen hat
var near := true # gerade in Sichtweite
var _whole: MeshInstance3D
var _huts: Array[MeshInstance3D] = [] # Huetten im Original und im Alten Wald, siehe wear()
var _hut_kits: Array[MeshKit] = []
var _flags: MeshInstance3D
var _aura := MeshInstance3D.new() # Lichtkreis um eigene Doerfer
var _aura_mat := ShaderMaterial.new()
var _shine := 0.0
var _rubble := MeshInstance3D.new()
var _posts: Array[Vector3] = []
var _roofs: Array[Vector3] = [] # hier brennt es
var _flames: Array[MeshInstance3D] = []
var _smoke := CPUParticles3D.new()
var _cloth := ShaderMaterial.new()
var _t: Terrain
var _ring := MeshInstance3D.new()
var _ring_mat := StandardMaterial3D.new()


func setup(t: Terrain, text: String, data: Dictionary) -> void:
	_t = t
	title = text
	at = data["at"]
	main = data.get("main", false)
	dwarven = data.get("dwarven", false)
	beastfolk = data.get("beastfolk", false)
	horde = data.get("horde", data["side"] == Squad.EVIL)
	style = data.get("style", "")
	position = Vector3(at.x, t.height(at.x, at.y), at.y)
	var fort: bool = data.get("fort", false)
	full = 900.0 if fort else 500.0
	camp = data.get("camp", false)
	var reach := Bivouac.REACH if camp else (FENCE_FORT if fort else FENCE)
	yard = reach + (1.6 if camp else 4.0)
	t.yards.append(Vector3(at.x, at.y, yard))
	_cloth.shader = load("res://scripts/cloth.gdshader")
	var kit := MeshKit.new()
	var flags := MeshKit.new()
	_choose_hall(fort)
	_hut_kits.assign([MeshKit.new(), MeshKit.new()])
	var look_of := VillageLook.new(self, kit, flags) if style != "" else null
	var armory: Barracks = Barracks.new(self, kit, flags) if t.castle else null # in der Burg steht kein Dorf
	var tents := Bivouac.new(self, kit, flags) if camp else null
	if tents:
		hall_at = at + Vector2(Bivouac.HALL.x, Bivouac.HALL.z)
		tents.build()
		_make_seat(tents)
	elif armory:
		hall_at = at + Vector2(Barracks.HALL.x, Barracks.HALL.z)
		armory.build()
		_make_seat(armory)
	elif look_of:
		look_of.build()
	else:
		_fence(kit, flags, FENCE_FORT if fort else FENCE, fort)
		_houses(kit, 14.0 if fort else 9.8, fort)
		_square(kit)
	if armory == null and tents == null:
		_hall(kit, flags, fort, look_of)
	kit.box(Vector3(0, 3.5, 0), Vector3(0.16, 7.0, 0.16), Color("6b4d31"))
	for i in 8: # in Streifen, damit das Tuch wehen kann (UV.x = 1)
		flags.box(Vector3(0.2 + i * 0.3, 6.1, 0), Vector3(0.3, 1.5, 0.08), Color.WHITE, Vector2(1, 0))
	var node := MeshInstance3D.new()
	node.mesh = kit.build(MeshKit.paint_material())
	add_child(node)
	_whole = node
	for k in _hut_kits:
		var huts := MeshInstance3D.new()
		if k.parts() > 0:
			huts.mesh = k.build(MeshKit.paint_material())
		add_child(huts)
		_huts.append(huts)
	_hut_kits.clear()
	add_to_group("villages")
	var cloth := MeshInstance3D.new()
	cloth.mesh = flags.build(_cloth)
	add_child(cloth)
	_flags = cloth
	_make_rubble()
	wear()
	towered = t.castle == null
	post = at
	if towered:
		_find_post()
		_make_mast()
		_roofs.clear()
		for q: Vector3 in [Vector3(-1.2, 1.0, 1.5), Vector3(1.4, 2.6, 1.2), Vector3(0.2, 5.0, 1.7), Vector3(-1.3, 6.6, 0.4)]:
			_roofs.append(_mast.position + q)
	_make_fire()
	var loop := TorusMesh.new()
	loop.inner_radius = reach + 1.4
	loop.outer_radius = loop.inner_radius + 0.7
	loop.rings = 48
	loop.ring_segments = 4
	var span := loop.inner_radius + 12.0
	var disc := PlaneMesh.new()
	disc.size = Vector2(span, span) * 2.0
	_aura_mat.shader = load("res://scripts/aura.gdshader")
	_aura_mat.set_shader_parameter("rim", (loop.inner_radius + 0.6) / span)
	disc.material = _aura_mat
	_aura.mesh = disc
	_aura.position.y = 0.55
	_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aura.visible = false
	add_child(_aura)
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.no_depth_test = true
	loop.material = _ring_mat
	_ring.mesh = loop
	_ring.position.y = 0.5
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)
	Looks.sign(_ring, Color("ffe9a0"), Vector2(loop.inner_radius + 0.35, 0.17), 36.0, false, 0.34)


## Platz des Flaggenturms: dicht am Zaun, neben dem Weg und auf derselben Hoehe wie das Dorf.
func _find_post() -> void:
	var best := INF
	for far: float in [3.6, 4.6, 6.0, 8.0, 10.0]:
		for i in 72:
			var p := at + Vector2.from_angle(i * TAU / 72.0) * (yard + far)
			var way := _t.road_dist(p)
			if way < 4.6 or _t.trail_dist(p) < 4.6 or absf(p.x) > Terrain.HALF - 14.0 or absf(p.y) > Terrain.HALF - 14.0 or absf(_t.height(p.x, p.y) - position.y) > 1.6:
				continue
			var free := true
			for k in 16:
				var q := p + Vector2.from_angle(k * TAU / 8.0) * (1.6 if k < 8 else 3.2)
				free = free and _t.walkable(q) and _t.height(q.x, q.y) > 0.3 and absf(_t.height(q.x, q.y) - _t.height(p.x, p.y)) < 1.2
			if not free:
				continue
			var cost := way + (12.0 if _t.in_forest(p) else 0.0)
			if _t.near_field(p, 3.8):
				cost += 1000.0 # nur wenn sonst nirgends Platz ist
			if cost < best:
				best = cost
				post = p
		if best < 1000.0:
			break
	if best == INF:
		post = at + Vector2.from_angle(PI / 2.0) * (yard + 5.0)


## Flaggenturm vor dem Dorf. Wem er gehoert, dem gehoert das Dorf. Er waechst beim Bauen,
## zuletzt steigt die Fahne auf. Ohne Turm liegt dort nur ein Steinkranz.
func _make_mast() -> void:
	_mast.position = _on_ground(post)
	add_child(_mast)
	var stones := MeshKit.new()
	for i in 10:
		var q := Vector2.from_angle(i * TAU / 10.0) * 2.7
		stones.box(Vector3(q.x, 0.25, q.y), Vector3(0.9, 0.7 + 0.2 * (i % 3), 0.9), Color("9c9aa6") if i % 2 else Color("848292"))
	var base := MeshInstance3D.new()
	base.mesh = stones.build(MeshKit.paint_material())
	_mast.add_child(base)
	for who: int in [Squad.GOOD, Squad.EVIL]:
		var tower := Rise.new()
		_mast.add_child(tower)
		tower.setup(TowerLook.post(who))
		_towers[who] = tower
		var good := who == Squad.GOOD
		var cloth := MeshKit.new()
		cloth.box(Vector3(1.9, 0, 0), Vector3(3.6, 2.3, 0.12), Color("2f69b3") if good else Color("8c1f2c"))
		cloth.box(Vector3(1.9, 0.9, 0), Vector3(3.6, 0.35, 0.16), Color("ffd45c") if good else Color("2a1a26"))
		cloth.box(Vector3(1.9, -0.1, 0), Vector3(1.0, 1.0, 0.2), Color("fff3c4") if good else Color("ff7a24"))
		var node := MeshInstance3D.new()
		node.mesh = cloth.build(MeshKit.paint_material())
		_mast.add_child(node)
		_pennants[who] = node
	_t.block(post, 2.2)


## Verkohlte Reste, die ein zerstoertes Dorf zeigt.
func _make_rubble() -> void:
	var kit := MeshKit.new()
	var coal := [Color("3a3036"), Color("4a3b38"), Color("2c262e")]
	for i in _posts.size():
		if i % 3 != 1:
			kit.cone(_posts[i] + Vector3(0, 0.3, 0), 0.26, 0.12, 0.5 + 0.35 * (i % 4), 5, coal[i % 3])
	for i in _roofs.size():
		var c := _roofs[i] - Vector3(0, 2.9, 0)
		kit.cone(c + Vector3(0, 0.25, 0), 2.6, 1.7, 0.7, 7, coal[i % 3])
		for n in 4:
			var beam := BoxMesh.new()
			beam.size = Vector3(0.24, 0.24, 2.8)
			kit.add(beam, Transform3D(Basis(Vector3.UP, n * 1.7 + i) * Basis(Vector3.RIGHT, 0.5 + 0.2 * n), c + Vector3(sin(n * 1.9) * 0.9, 0.9, cos(n * 1.9) * 0.9)), coal[(i + n) % 3])
	_rubble.mesh = kit.build(MeshKit.paint_material())
	_rubble.visible = false
	add_child(_rubble)


## Im Alten Wald stehen andere Haeuser an denselben Stellen.
func wear() -> void:
	for i in _huts.size():
		_huts[i].visible = damage < 1.0 and (i == 1) == (Looks.now == Looks.WILDS)


func _set_damage(to: float) -> void:
	damage = clampf(to, 0.0, 1.0)
	if _whole:
		_whole.visible = damage < 1.0
		_flags.visible = damage < 1.0
		wear()
		_rubble.visible = damage >= 1.0


func ruined() -> bool:
	return damage >= 1.0


## Der Spieler sieht das Dorf und merkt sich, wem es gehoert.
func look() -> void:
	known = side
	_cloth.set_shader_parameter("tint", COLORS[known])


func _make_fire() -> void:
	for p in _roofs:
		var f := Flame.fire(Vector3.ZERO, 3.2, 4.6, "camp", _flames.size() % 2 == 0)
		f.position = p - Vector3(0, 0.3, 0)
		f.visible = false
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f)
		_flames.append(f)
	# Weiche Rauchwolken statt Kugeln
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	fade.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var round_shape := GradientTexture2D.new()
	round_shape.gradient = fade
	round_shape.fill = GradientTexture2D.FILL_RADIAL
	round_shape.fill_from = Vector2(0.5, 0.5)
	round_shape.fill_to = Vector2(0.5, 0.0)
	var puff := QuadMesh.new()
	puff.size = Vector2(3.4, 3.4)
	var grey := StandardMaterial3D.new()
	grey.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grey.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grey.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	grey.albedo_color = Color(0.2, 0.18, 0.21, 0.6)
	grey.albedo_texture = round_shape
	puff.material = grey
	_smoke.mesh = puff
	_smoke.amount = 18
	_smoke.lifetime = 4.0
	_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_smoke.emission_box_extents = Vector3(8, 0.5, 8)
	_smoke.direction = Vector3(0.3, 1, 0)
	_smoke.gravity = Vector3.ZERO
	_smoke.initial_velocity_min = 1.6
	_smoke.initial_velocity_max = 2.6
	_smoke.position.y = 3.5
	_smoke.emitting = false
	add_child(_smoke)


## Je mehr verbrannt ist, desto mehr Daecher stehen in Flammen.
func flicker(clock: float) -> void:
	var lit := ceili(damage * _flames.size()) if damage > 0.04 and near else 0
	for i in _flames.size():
		_flames[i].visible = i < lit
	_smoke.emitting = damage > 0.15 and near


## So gut arbeitet das Dorf noch.
func vigor() -> float:
	return 1.0 - 0.75 * damage


## Eigene Doerfer leuchten sanft auf, sobald sie eingenommen sind.
func _process(delta: float) -> void:
	_seat.visible = leader != null and not ruined()
	if towered:
		# Fremde Tuerme zeigen im Dunkeln den zuletzt gesehenen Stand
		var who := (side if side != NONE else taker) if near else known
		var goal := progress if near and side == NONE else float(who != NONE and (near or known != NONE))
		if _grown != goal or who not in [NONE, _look]:
			_grown = goal if goal == 0.0 else move_toward(_grown, goal, delta * 0.8)
			_look = who if who != NONE else _look
			_towers[_look].show_share(_grown / 0.8)
		for w: int in _towers:
			_towers[w].visible = _grown > 0.01 and w == _look
		for w: int in _pennants:
			_pennants[w].visible = _grown > 0.8 and w == who
			_pennants[w].position.y = lerpf(7.0, TowerLook.FLAG, clampf((_grown - 0.8) / 0.2, 0.0, 1.0))
	var want := 1.0 if side == Squad.GOOD and not ruined() else 0.0
	if _shine != want:
		_shine = move_toward(_shine, want, delta * 0.8)
		_aura.visible = _shine > 0.0
		_aura_mat.set_shader_parameter("power", _shine)


## So weit ist es um das eigene Dorf hell.
func light() -> float:
	return (FENCE_FORT if full > 600.0 else FENCE) + 22.0


## Leuchtender Rand, der zu Beginn einer Mission fremde Doerfer verraet.
func show_ring(power: float) -> void:
	_ring.visible = power > 0.0
	_ring_mat.albedo_color = Color(Color("ff9a7a") if side == Squad.EVIL else Color("ffe9a0"), 0.85 * power)
	Looks.dye(_ring, _ring_mat.albedo_color)


func _set_side(to: int) -> void:
	if side != to:
		queue.clear()
		rally = Vector2.INF
	side = to


## Ort auf dem Boden, vom Dorfplatz aus gemessen.
func _on_ground(p: Vector2) -> Vector3:
	return Vector3(p.x - at.x, _t.height(p.x, p.y) - position.y, p.y - at.y)


## Zaun aus spitzen Pfaehlen und Querbalken. Wo Wege kreuzen, stehen Tore mit Fahnen.
func _fence(kit: MeshKit, flags: MeshKit, r: float, fort: bool) -> void:
	var wood := Color("7a5836")
	var dark := Color("5b4028")
	var n := int(r * TAU / (0.95 if fort else 1.35))
	if horde:
		wood = Color("5a4650")
		dark = Color("41333c")
	elif dwarven:
		wood = Color("8f959c")
		dark = Color("767d86")
	var tall := 3.2 if fort else 1.9
	var open: Array[bool] = []
	for i in n:
		open.append(_t.way_dist(at + Vector2.from_angle(i * TAU / n) * r) < 4.6)
	for i in n:
		var p := at + Vector2.from_angle(i * TAU / n) * r
		var next := (i + 1) % n
		if open[i]:
			continue
		var g := _on_ground(p)
		var gate := open[next] or open[(i + n - 1) % n]
		if gate:
			# Torpfosten in der Farbe des Besitzers
			kit.box(g + Vector3(0, tall * 0.9, 0), Vector3(0.6, tall * 1.8 + 0.4, 0.6), dark)
			kit.cone(g + Vector3(0, tall * 1.8 + 0.6, 0), 0.55, 0.0, 0.8, 4, wood)
			flags.box(g + Vector3(0, tall * 1.25, 0), Vector3(0.75, 1.3, 0.75), Color.WHITE)
		else:
			kit.cone(g + Vector3(0, tall / 2.0 - 0.2, 0), 0.26 if not fort else 0.45, 0.2 if not fort else 0.36, tall, 5, wood if i % 2 else dark)
			kit.cone(g + Vector3(0, tall - 0.05, 0), 0.2 if not fort else 0.36, 0.0, 0.9 if horde else 0.5, 5, Color("ede3c8") if horde else Color("c9a26a"))
		_t.block(p, 1.3)
		_posts.append(g)
		if not open[next]:
			var q := _on_ground(at + Vector2.from_angle(next * TAU / n) * r)
			for y: float in [0.45, 0.75]:
				var a := g + Vector3(0, tall * y, 0)
				var b := q + Vector3(0, tall * y, 0)
				var bar := BoxMesh.new()
				bar.size = Vector3(0.14, 0.2, a.distance_to(b))
				kit.add(bar, Transform3D(Basis.looking_at(b - a), (a + b) / 2.0), wood)


func _houses(kit: MeshKit, ring: float, fort: bool) -> void:
	var count := 9 if fort else 7
	for i in count:
		var p := at + Vector2.from_angle(i * TAU / count + 0.4) * ring
		if _t.way_dist(p) < 4.4:
			continue
		_hut(kit, _on_ground(p), i)
		_t.block(p, 2.5)


## Ein Haus in der Bauweise des Dorfes, die Tuer zeigt zum Dorfplatz.
func _hut(kit: MeshKit, c: Vector3, i: int) -> void:
	var clay := [Color("d8c69a"), Color("c7ab7c"), Color("e2d4b0")]
	var straw := [Color("b98f43"), Color("a57a3a"), Color("8f6f42")]
	if dwarven:
		clay = [Color("a3a9b0"), Color("8f969e"), Color("b3b7bb")]
		straw = [Color("4f6683"), Color("5b7494"), Color("445a75")]
	if Levels.now().get("snow", false):
		straw.assign(straw.map(func(tone: Color) -> Color: return tone.lerp(Color("e6eef8"), 0.85)))
	elif _t.salt:
		straw.assign(straw.map(func(tone: Color) -> Color: return tone.lerp(Color("d9cfc3"), 0.6)))
	var wood := Color("6b4d31")
	var turn := Basis(Vector3.UP, atan2(-c.x, -c.z)) # Tuer zum Dorfplatz
	_roofs.append(c + Vector3(0, 2.9, 0))
	var wall: Color = clay[i % 3]
	var roof: Color = straw[(i + 1) % 3]
	if horde:
		_tent(kit, c, i)
		return
	OldHome.new(_hut_kits[1], c, i)
	kit = _hut_kits[0]
	if i % 3 == 0:
		# Langhaus
		var body := BoxMesh.new()
		body.size = Vector3(5.2, 1.9, 3.2)
		kit.add(body, Transform3D(turn, c + Vector3(0, 0.85, 0)), wall)
		var top := PrismMesh.new()
		top.size = Vector3(4.4, 2.1, 6.0)
		kit.add(top, Transform3D(turn * Basis(Vector3.UP, PI / 2.0), c + Vector3(0, 2.8, 0)), roof)
		var beam := BoxMesh.new()
		beam.size = Vector3(6.3, 0.22, 0.22)
		kit.add(beam, Transform3D(turn, c + Vector3(0, 3.85, 0)), wood)
	else:
		var s := 0.85 + 0.2 * (i % 2)
		kit.cone(c + Vector3(0, 0.8, 0), 1.9 * s, 1.8 * s, 1.9, 9, wall)
		kit.cone(c + Vector3(0, 2.6, 0), 2.7 * s, 0.5, 2.0, 9, roof)
		kit.cone(c + Vector3(0, 3.8, 0), 0.6, 0.0, 0.7, 6, wood)
	var door := BoxMesh.new()
	door.size = Vector3(0.9, 1.4, 0.7)
	kit.add(door, Transform3D(turn, c + turn * Vector3(0, 0.65, 1.5)), wood)


var hall_at := Vector2.INF


## Platz fuer das Haupthaus: hinten am Dorfplatz und neben den Wegen.
func _choose_hall(fort: bool) -> void:
	var spot := Vector2(0, -4.7)
	for a: float in [-PI / 2, -PI / 3, -PI * 2 / 3, 0.0, PI, -PI / 6, -PI * 5 / 6]:
		var q := Vector2.from_angle(a) * (6.6 if fort else 4.7)
		if _t.way_dist(at + q) > (4.6 if style == "lake" else 3.4):
			spot = q
			break
	if style == "lake" and _t.way_dist(at + spot) < 4.6:
		# Am Wasser den freiesten Platz suchen, damit das Haus auf keinem Steg steht
		var best := 0.0
		for i in 48:
			var q := Vector2.from_angle(i * TAU / 24.0) * (6.4 if i < 24 else 7.8)
			var free := minf(_t.way_dist(at + q), 5.4) - (0.6 if q.y > 1.0 else 0.0)
			if free > best + 0.05:
				best = free
				spot = q
	hall_at = at + spot


## Haupthaus am Dorfplatz. Hier wohnt der Anfuehrer, dann weht sein Banner und die Fenster leuchten.
func _hall(kit: MeshKit, flags: MeshKit, fort: bool, look_of: VillageLook = null) -> void:
	var spot := hall_at - at
	if _t.road_dist(at + spot) > 3.4:
		_t.block(at + spot, 2.2)
	var big := 1.35 if fort else 1.0
	var place := Transform3D(Basis(Vector3.UP, 0.0).scaled(Vector3.ONE * big), _on_ground(at + spot))
	if style == "terrace":
		place.origin.y += 2.0
		kit.cone(place.origin - Vector3(0, 1.0, 0), 4.4, 3.9, 2.2, 7, look_of.stone)
		for i in 5:
			kit.box(place.origin + Vector3(0, -0.35 - i * 0.4, 3.2 + i * 0.36), Vector3(2.4, 0.5, 0.6), look_of.stone.lightened(0.2))
	elif style == "lake":
		place.origin.y = 0.8
		look_of._stilts(place.origin, 6.6)
	elif style == "ruin":
		kit.box(place.origin + Vector3(0, 0.25, 0.2), Vector3(7.6, 0.7, 5.6), look_of.stone.darkened(0.06))
	var part := func(to: MeshKit, center: Vector3, size: Vector3, color: Color) -> void:
		var b := BoxMesh.new()
		b.size = size
		to.add(b, place * Transform3D(Basis(), center), color)
	var stone := Color("8b8f98")
	var wall := Color("efe2c0")
	var wood := Color("5f4229")
	var roof := Color("9a4b3a")
	if dwarven:
		wall = Color("b9bec6")
		roof = Color("3f5877")
	elif beastfolk:
		wall = Color("d9c08a")
		roof = Color("5f7f3a")
	elif horde:
		stone = Color("4b4248")
		wall = Color("7a5648")
		roof = Color("4d3550")
	if Levels.now().get("snow", false):
		roof = roof.lerp(Color("e6eef8"), 0.8)
	elif _t.salt:
		roof = roof.lerp(Color("d9cfc3"), 0.45)
	var body := kit
	if style in ["tree", "mound"]:
		body = MeshKit.new() # statt des Hauses steht hier ein Baum oder ein Huegel
		if style == "tree":
			look_of.tree(place.origin)
		else:
			look_of._mound(place.origin - Vector3(0, 0, 1.9), 3.8, 4.4, Color("c8452f"), Vector3.BACK)
	kit = body
	part.call(kit, Vector3(0, 0.3, 0), Vector3(5.2, 0.9, 3.8), stone)
	part.call(kit, Vector3(0, 2.0, 0), Vector3(4.6, 2.7, 3.2), wall)
	for x: float in [-2.25, -0.95, 0.95, 2.25]:
		part.call(kit, Vector3(x, 2.0, 1.62), Vector3(0.24, 2.8, 0.16), wood)
	part.call(kit, Vector3(0, 3.3, 1.62), Vector3(4.8, 0.26, 0.18), wood)
	part.call(kit, Vector3(0, 1.45, 1.66), Vector3(1.2, 1.9, 0.16), wood)
	part.call(kit, Vector3(0, 0.25, 2.3), Vector3(1.9, 0.4, 1.0), stone)
	var top := PrismMesh.new()
	top.size = Vector3(4.4, 2.5, 5.6)
	kit.add(top, place * Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, 4.55, 0)), roof)
	# Turm mit Spitze, daran erkennt man das Haus von weitem
	part.call(kit, Vector3(1.75, 4.2, -0.3), Vector3(1.7, 4.4, 1.7), wall)
	var spire := CylinderMesh.new()
	spire.bottom_radius = 1.6
	spire.top_radius = 0.0
	spire.height = 2.4
	spire.radial_segments = 4
	spire.rings = 0
	kit.add(spire, place * Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3(1.75, 7.5, -0.3)), Color("ede3c8") if horde else roof)
	for x: float in [-1.6, 1.6]:
		part.call(flags, Vector3(x, 2.1, 1.75), Vector3(0.75, 1.7, 0.08), Color.WHITE)
	var glow := MeshKit.new()
	var gold := Color("ffd45c")
	part.call(glow, Vector3(0, 1.4, 1.78), Vector3(0.85, 1.5, 0.06), gold)
	for x: float in [-1.6, 1.6]:
		part.call(glow, Vector3(x, 1.0, 1.8), Vector3(0.6, 0.5, 0.06), gold)
	if style not in ["tree", "mound"]:
		part.call(glow, Vector3(1.75, 5.3, 0.58), Vector3(0.7, 0.9, 0.06), gold)
	# Das rote Banner des Anfuehrers, am Lichtbaum unter der Krone
	var staff := Vector3(-2.0, -1.9, 2.4) if style == "tree" else Vector3.ZERO
	part.call(glow, staff + Vector3(-1.3, 6.0, 0), Vector3(0.18, 6.6, 0.18), Color("e9c46a"))
	part.call(glow, staff + Vector3(-2.6, 8.3, 0), Vector3(2.5, 1.9, 0.12), Color("d8262e"))
	part.call(glow, staff + Vector3(-2.6, 8.3, 0), Vector3(1.0, 0.8, 0.2), gold)
	_light_seat(glow)


func _make_seat(armory: RefCounted) -> void:
	var glow := MeshKit.new()
	armory.seat(glow)
	_light_seat(glow)


## Banner und helle Fenster, solange der Anfuehrer im Haus ist
func _light_seat(glow: MeshKit) -> void:
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.vertex_color_use_as_albedo = true
	_seat = MeshInstance3D.new()
	_seat.mesh = glow.build(lit)
	_seat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seat.visible = false
	add_child(_seat)
	Looks.sign(_seat, Color("8f7a6a"), Vector2.ZERO, 0.0)


## Fellzelt der Horde mit herausragenden Stangen und Knochen.
func _tent(kit: MeshKit, c: Vector3, i: int) -> void:
	var skins := [Color("8a5f4c"), Color("6d4a5c"), Color("96704f")]
	kit.cone(c + Vector3(0, 1.6, 0), 2.6, 0.25, 3.6, 6, skins[i % 3])
	for n in 5:
		var dir := Vector3(sin(n * TAU / 5.0 + i), 0, cos(n * TAU / 5.0 + i))
		var pole := CylinderMesh.new()
		pole.bottom_radius = 0.14
		pole.top_radius = 0.0
		pole.height = 1.7
		pole.radial_segments = 4
		pole.rings = 0
		kit.add(pole, Transform3D(Basis(dir.cross(Vector3.UP), -0.7), c + dir * 0.55 + Vector3(0, 3.8, 0)), Color("4a3a30"))
		kit.add(pole, Transform3D(Basis(dir.cross(Vector3.UP), -0.9), c + dir * 2.6 + Vector3(0, 0.6, 0)), Color("ede3c8"))


## Brunnen, Heu und Holzstapel am Dorfplatz.
func _square(kit: MeshKit) -> void:
	if horde:
		# Klobiger Totempfahl und Feuerstelle
		var t := Vector3(3.6, 0, 3.0)
		for i in 4:
			kit.box(t + Vector3(0, 0.6 + i * 1.1, 0), Vector3(1.1 - i * 0.12, 1.0, 1.1 - i * 0.12), [Color("5d4631"), Color("7a2f5c"), Color("7d5a3a"), Color("8f4a2e")][i])
			for x: float in [-0.22, 0.22]:
				kit.box(t + Vector3(x, 0.75 + i * 1.1, 0.56 - i * 0.06), Vector3(0.18, 0.18, 0.06), Color("ffcf5a"))
		for x: float in [-1.0, 1.0]:
			kit.box(t + Vector3(x * 0.8, 4.5, 0), Vector3(1.0, 0.24, 0.24), Color("ede3c8"))
			kit.cone(t + Vector3(x * 1.25, 4.95, 0), 0.16, 0.0, 0.9, 4, Color("ede3c8"))
		kit.cone(Vector3(-3.8, 0.2, 3.0), 1.1, 0.9, 0.4, 7, Color("5b5a60"))
		kit.cone(Vector3(-3.8, 0.9, 3.0), 0.6, 0.0, 1.4, 5, Color("ff9a3c"))
		return
	var stone := Color("a8a498")
	var w := Vector3(3.4, 0, 3.0)
	kit.cone(w + Vector3(0, 0.45, 0), 1.0, 0.95, 0.95, 8, stone)
	kit.cone(w + Vector3(0, 0.94, 0), 0.7, 0.7, 0.06, 8, Color("3f6f80"))
	for x: float in [-0.9, 0.9]:
		kit.box(w + Vector3(x, 1.2, 0), Vector3(0.14, 2.2, 0.14), Color("6b4d31"))
	kit.cone(w + Vector3(0, 2.6, 0), 1.5, 0.0, 0.9, 4, Color("8f6f42"))
	for h: Vector3 in [Vector3(-3.8, 0, 3.4), Vector3(-4.9, 0, 2.2)]:
		kit.cone(h + Vector3(0, 0.55, 0), 0.8, 0.45, 1.2, 7, Color("d9b552"))
