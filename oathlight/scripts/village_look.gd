class_name VillageLook
extends RefCounted
## Bauweisen der Doerfer: Lichtbaum, Terrassen, Pfahldorf, Ruinen und Huegelhaeuser.
## Regeln und Groesse sind bei allen gleich, nur Aussehen und Umgebung unterscheiden sich.

const STYLES: Array[String] = ["tree", "terrace", "lake", "ruin", "mound"]
const POND := 12.4

var v: Village
var kit: MeshKit
var flags: MeshKit
var snow := false
var salt := false
var stone := Color("a9a5b2")
var wood := Color("7a5232")
var green := Color("6fae4e")


func _init(village: Village, solid: MeshKit, cloth: MeshKit) -> void:
	v = village
	kit = solid
	flags = cloth
	snow = v._t.snow
	salt = v._t.salt
	if v.horde:
		stone = Color("6e6474")
		wood = Color("5e4236")
		green = Color("7c8a45")
	if snow:
		stone = stone.lerp(Color("e8eff8"), 0.3)
		green = green.lerp(Color("eaf1fa"), 0.92)
	elif salt:
		stone = stone.lerp(Color("eae2da"), 0.35)
		green = green.lerp(Color("d8ccbe"), 0.94)


func build() -> void:
	_gates()
	match v.style:
		"tree":
			_rim_tree()
		"terrace":
			_rim_terrace()
		"lake":
			_pond()
		"ruin":
			_rim_ruin()
		"mound":
			_rim_mound()
	_homes()
	if v.style == "lake":
		_boats()
	else:
		v._square(kit)


func spot(angle: float, r: float) -> Vector2:
	return v.at + Vector2.from_angle(angle) * r


func clear(p: Vector2, gap := 4.6) -> bool:
	return v._t.way_dist(p) > gap


## Richtungen, in denen Wege ins Dorf fuehren.
func ways(r: float) -> Array[float]:
	var out: Array[float] = []
	var first := 0
	while first < 72 and not clear(spot(first * TAU / 72.0, r)):
		first += 1
	var from := -1
	for i in range(first, first + 73):
		var open := not clear(spot(i * TAU / 72.0, r))
		if open and from < 0:
			from = i
		elif not open and from >= 0:
			out.append((from + i - 1) * PI / 72.0)
			from = -1
	return out


## Ein Banner links und rechts jedes Eingangs zeigt, wem das Dorf gehoert.
func _gates() -> void:
	for a in ways(Village.FENCE):
		if v.style == "lake" and v._t.soaked(spot(a, Village.FENCE + 2.0)) and v._t.road_dist(spot(a, Village.FENCE)) > 5.0:
			continue # Steg eines Schleichwegs, kein Eingang
		for s: float in [-1.0, 1.0]:
			var p := spot(a, Village.FENCE) + Vector2.from_angle(a).orthogonal() * s * 4.4
			if not clear(p, 3.0):
				continue # sonst stuende es auf dem Nachbarweg
			var g := v._on_ground(p)
			kit.cone(g + Vector3(0, 0.4, 0), 0.75, 0.6, 0.9, 6, stone)
			kit.box(g + Vector3(0, 2.2, 0), Vector3(0.34, 4.4, 0.34), wood)
			kit.cone(g + Vector3(0, 4.7, 0), 0.4, 0.0, 0.7, 4, Color("ffd45c"))
			flags.box(g + Vector3(0, 3.1, 0), Vector3(1.0, 1.9, 1.0), Color.WHITE)
			v._t.block(p, 1.0)
			v._posts.append(g)


func _homes() -> void:
	var built: Array[Vector2] = [v.hall_at]
	for i in 7:
		var p := spot(i * TAU / 7.0 + 0.4, 9.8)
		if not clear(p, 5.0 if v.style == "lake" else 4.4):
			continue
		if p.distance_to(v.hall_at) < 6.0:
			continue # sonst klemmt es hinter dem Haupthaus
		var c := v._on_ground(p)
		match v.style:
			"terrace":
				c.y += _step(c.z)
				kit.cone(c - Vector3(0, _step(c.z) / 2.0 + 0.1, 0), 4.3, 3.9, _step(c.z) + 0.2, 7, stone.darkened(0.1 * (i % 2)))
			"lake":
				c.y = 0.8
				_stilts(c, 5.6)
				_plank_way(c)
			"mound":
				_mound(c, 3.1, 2.9, [Color("3f6fc0"), Color("d98a2b"), Color("2f8a5c")][i % 3])
				v._roofs.append(c + Vector3(0, 2.9, 0))
				v._t.block(p, 2.6)
				continue
		v._hut(kit, c, i)
		v._t.block(p, 2.5)
		built.append(p)
	if v.style != "lake":
		return
	# Nehmen Wege viel Platz weg, stehen weitere Haeuser draussen im Wasser
	for i in 72:
		var p := spot(i * TAU / 24.0, 12.0 + floorf(i / 24.0) * 2.2)
		if built.size() >= 5:
			break
		if not clear(p, 5.0) or not v._t.soaked(p) or built.any(func(q: Vector2) -> bool: return p.distance_to(q) < 7.4):
			continue
		if v._t.height(p.x, p.y) > Terrain.WATER:
			continue
		var c := Vector3(p.x - v.at.x, 0.8, p.y - v.at.y)
		_stilts(c, 5.6)
		v._hut(kit, c, i % 7)
		v._t.block(p, 2.5)
		var to: Vector2 = built[0]
		for q in built:
			if q.distance_to(p) < to.distance_to(p):
				to = q
		var out := (to - p).normalized()
		var span := p.distance_to(to)
		if range(1, 10).any(func(k: int) -> bool: return not clear(p.lerp(to, k / 10.0), 2.2)):
			# Dazwischen liegt ein Steg: dann nur bis zu diesem
			span = INF
			for k in 24:
				var d := Vector2.from_angle(k * TAU / 24.0)
				for far in range(3, 9):
					if not clear(p + d * far, 2.0):
						if far + 2.2 < span:
							span = far + 2.2
							out = d
						break
			if span == INF:
				span = 0.0
		var n := int((span - 4.6) / 0.8)
		for k in n + 1:
			var q := p + out * (2.7 + k * 0.8) - v.at
			kit.add(_board(), Transform3D(Basis(Vector3.UP, -out.angle()), Vector3(q.x, 0.68, q.y)), wood.lightened(0.3 if k % 2 else 0.18))
		built.append(p)


## Stufenhoehe: vorn ebenerdig, nach hinten immer hoeher.
func _step(z: float) -> float:
	return [0.4, 1.2, 2.2][clampi(int((8.0 - z) / 6.0), 0, 2)]


func _stilts(c: Vector3, w: float) -> void:
	kit.box(c - Vector3(0, 0.12, 0), Vector3(w, 0.24, w), wood.lightened(0.25))
	for x: float in [-0.45, 0.45]:
		for z: float in [-0.45, 0.45]:
			kit.cone(c + Vector3(x * w, -0.8, z * w), 0.2, 0.2, 2.8, 5, wood.darkened(0.2))


## Grasbewachsener Huegel mit runder Tuer zum Dorfplatz.
func _mound(c: Vector3, r: float, tall: float, door: Color, face := Vector3.ZERO) -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 12
	ball.rings = 6
	kit.add(ball, Transform3D(Basis().scaled(Vector3(r, tall, r)), c), green.lerp(Color("f4f8ff") if snow else Color("e9e1d6") if salt else Color("9ccf5e"), 0.35))
	var out := (face if face != Vector3.ZERO else Vector3(-c.x, 0, -c.z)).normalized()
	var turn := Basis(Vector3.UP, atan2(out.x, out.z)) * Basis(Vector3.RIGHT, PI / 2.0)
	for part: Array in [[0.5, 1.3, stone], [0.37, 1.5, door if not v.horde else Color("8c3f2c")]]:
		var disc := CylinderMesh.new()
		disc.top_radius = r * part[0]
		disc.bottom_radius = r * part[0]
		disc.height = part[1]
		disc.radial_segments = 12
		disc.rings = 0
		kit.add(disc, Transform3D(turn, c + out * (r - 0.55) + Vector3(0, r * 0.4, 0)), part[2])
	kit.cone(c + Vector3(r * 0.35, tall * 0.95, -r * 0.2), 0.34, 0.3, 1.5, 6, stone)


## Wurzeln und Laternen statt eines Zauns.
func _rim_tree() -> void:
	for i in 20:
		var p := spot(i * TAU / 20.0 + 0.1, Village.FENCE + 0.9 * sin(i * 2.3))
		if not clear(p, 5.6):
			continue
		var g := v._on_ground(p)
		if i % 2:
			kit.box(g + Vector3(0, 1.3, 0), Vector3(0.22, 2.6, 0.22), wood)
			kit.cone(g + Vector3(0, 2.8, 0), 0.42, 0.42, 0.7, 6, Color("ffe27a") if not v.horde else Color("c77dff"))
			kit.cone(g + Vector3(0, 3.35, 0), 0.6, 0.0, 0.5, 6, wood.darkened(0.2))
		else:
			var root := BoxMesh.new()
			root.size = Vector3(4.2, 0.9, 0.8)
			kit.add(root, Transform3D(Basis(Vector3.UP, -(i * TAU / 20.0 + 0.1) + PI / 2.0 + 0.3), g + Vector3(0, 0.3, 0)), Color("6d4a35").lerp(green, 0.35))
			kit.cone(g + Vector3(0.6, 0.6, 0.4), 0.9, 0.3, 1.1, 6, green)
		v._t.block(p, 1.0)
		v._posts.append(g)


## Der Lichtbaum selbst. Der Hauptmann wohnt in seinem Stamm. Bei der Horde ist er abgestorben.
func tree(at: Vector3) -> void:
	var bark := Color("6d4a35") if not v.horde else Color("4a3a4c")
	var c := at + Vector3(0, 0, -0.5)
	kit.cone(c + Vector3(0, 4.6, 0), 2.5, 1.2, 9.4, 9, bark)
	for i in 7:
		var a := i * TAU / 7.0 + 0.5
		var out := Vector3(cos(a), 0, sin(a))
		if out.z < 0.75:
			var root := BoxMesh.new()
			root.size = Vector3(0.8, 0.9, 2.6)
			kit.add(root, Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)) * Basis(Vector3.RIGHT, 0.3), c + out * 2.8 + Vector3(0, 0.25, 0)), bark.darkened(0.1))
		var tip := c + out * (3.0 + 0.5 * (i % 2)) + Vector3(0, 9.6 + (i % 3) * 0.7, 0)
		if v.horde:
			var limb := CylinderMesh.new()
			limb.bottom_radius = 0.5
			limb.top_radius = 0.05
			limb.height = 5.4
			limb.radial_segments = 5
			limb.rings = 0
			kit.add(limb, Transform3D(Basis(Vector3(out.z, 0, -out.x), 0.75), c + out * 2.0 + Vector3(0, 9.4 + (i % 3) * 0.6, 0)), bark)
			if i % 2:
				kit.cone(tip + out * 0.8 + Vector3(0, 0.8, 0), 0.9, 0.2, 1.0, 6, Color("8a4fa8"))
		else:
			var leaf := Color("48c9a0").lerp(Color("9be36b"), (i % 3) / 3.0)
			if snow:
				leaf = leaf.lerp(Color("f0f6ff"), 0.55)
			kit.cone(tip + Vector3(0, 0.6, 0), 2.7, 1.2, 2.4, 8, leaf)
			kit.cone(tip + out * 1.5 - Vector3(0, 1.4, 0), 0.26, 0.26, 0.5, 6, Color("fff0a0"))
	if not v.horde:
		kit.cone(c + Vector3(0, 12.4, 0), 3.3, 0.8, 2.9, 8, Color("8fe8a8") if not snow else Color("eef6ff"))


## Niedrige Stuetzmauern, hinten hoeher als vorn.
func _rim_terrace() -> void:
	for i in 26:
		var a := i * TAU / 26.0
		var p := spot(a, Village.FENCE + (0.7 if i % 4 < 2 else -0.5))
		if not clear(p, 5.6):
			continue
		var g := v._on_ground(p)
		var tall := 0.9 + _step(g.z) * 0.8
		var wall := BoxMesh.new()
		wall.size = Vector3(3.7, tall, 1.1)
		kit.add(wall, Transform3D(Basis(Vector3.UP, -a + PI / 2.0), g + Vector3(0, tall / 2.0 - 0.1, 0)), stone.darkened(0.08 * (i % 3)))
		if i % 3 == 0:
			kit.cone(g + Vector3(0, tall + 0.4, 0), 0.7, 0.3, 1.0, 6, green)
		v._t.block(p, 1.2)
		v._posts.append(g)


## Teich mit Stegen von jedem Eingang zur Mitte.
## Das Wasser selbst gehoert zum Gelaende (`_wade` in terrain.gd), hier entstehen Mitte, Stege und Schilf.
func _pond() -> void:
	kit.cone(Vector3(0, 0.15, 0), 3.9, 3.9, 0.24, 10, wood.lightened(0.3))
	for road: Array in v._t.level["roads"]:
		_dock(road, 4.0)
	for trail: Array in v._t.level.get("trails", []):
		_dock(trail, 2.6)
	var c := v._t.cell_of(v.at)
	for z in range(-8, 9):
		for x in range(-8, 9):
			var p := v._t.cell_pos(c + Vector2i(x, z))
			var r := p.distance_to(v.at)
			if r > 4.6 and r < POND - 1.0 and clear(p, 3.4):
				v._t.block(p, 0.4)
	for i in 14:
		var g := v._on_ground(spot(i * TAU / 14.0, Village.FENCE))
		if clear(spot(i * TAU / 14.0, Village.FENCE), 5.6):
			if g.y + v.position.y > Terrain.WATER:
				v._posts.append(g)
				kit.cone(g + Vector3(0, 0.2, 0), 0.8, 0.5, 0.7, 6, stone)
			for k in 4:
				kit.cone(g + Vector3(cos(k * 1.7) * 0.9, 0.9, sin(k * 1.7) * 0.9), 0.12, 0.03, 2.0, 4, Color("8fae4a") if k % 2 else Color("c9b858"))


## Steg entlang eines Weges, vom Dorfplatz bis zum Dorfrand. Dahinter geht es auf Land oder einer Sandbank weiter.
func _dock(line: Array, wide: float) -> void:
	var laid := 0
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var out := (b - a).normalized()
		var steps := int(a.distance_to(b) / 1.06)
		for k in steps + 1:
			var p := a + out * k * 1.06
			var far := p.distance_to(v.at)
			if far < 3.5 or far > POND + 2.0:
				continue
			var over := far < POND + 1.2
			if not over:
				continue
			var g := v._on_ground(p)
			var plank := BoxMesh.new()
			plank.size = Vector3(1.0, 0.2, wide)
			kit.add(plank, Transform3D(Basis(Vector3.UP, -out.angle()), g + Vector3(0, 0.2, 0)), wood.lightened(0.34 if k % 2 else 0.22))
			laid += 1
			if laid % 4 == 2:
				for s: float in [-0.5, 0.5]:
					var e := g + Vector3(-out.y, 0, out.x) * s * wide
					kit.box(e + Vector3(0, 0.4, 0), Vector3(0.22, 2.4, 0.22), wood)
					if laid % 8 == 2:
						kit.cone(e + Vector3(0, 1.8, 0), 0.26, 0.26, 0.44, 6, Color("ffe27a"))


## Schmale Bruecke vom Dorfplatz zu einem Pfahlhaus.
func _plank_way(c: Vector3) -> void:
	var out := Vector3(c.x, 0, c.z).normalized()
	var far := Vector2(c.x, c.z).length() - 2.6
	var steps := maxi(int((far - 3.4) / 0.8), 1)
	for k in steps + 1:
		var q := out * lerpf(3.4, far, float(k) / steps)
		kit.add(_board(), Transform3D(Basis(Vector3.UP, -atan2(out.z, out.x)), q + Vector3(0, lerpf(0.3, 0.72, float(k) / steps), 0)), wood.lightened(0.3 if k % 2 else 0.18))


func _board() -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(0.74, 0.16, 1.7)
	return m


## Zwei Ruderboote liegen im Dorfwasser.
func _boats() -> void:
	var put := 0
	for i in 40:
		var p := spot(i * 2.4, 15.0 + (i % 3) * 1.5)
		if put == 2 or not v._t.soaked(p) or not clear(p, 4.0) or not v._t.walkable(p) or not v._t.walkable(p + Vector2(2.4, 0)) or not v._t.walkable(p - Vector2(2.4, 0)) or v._t.height(p.x, p.y) > Terrain.WATER - 0.2:
			continue
		put += 1
		var c := Vector3(p.x - v.at.x, Terrain.WATER - v.position.y + 0.15, p.y - v.at.y)
		var turn := Basis(Vector3.UP, i * 1.3)
		for part: Array in [[1.0, 0.0, wood], [0.76, 0.12, wood.darkened(0.45)]]:
			var hull := CylinderMesh.new()
			hull.top_radius = part[0]
			hull.bottom_radius = part[0] * 0.7
			hull.height = 0.6
			hull.radial_segments = 8
			hull.rings = 0
			kit.add(hull, Transform3D(turn.scaled_local(Vector3(2.1, 1.0, 0.85)), c + Vector3(0, part[1], 0)), part[2])
		for x: float in [-0.7, 0.5]:
			var seat := BoxMesh.new()
			seat.size = Vector3(0.35, 0.1, 1.4)
			kit.add(seat, Transform3D(turn, c + turn * Vector3(x, 0.46, 0)), wood.lightened(0.35))
		v._t.block(p, 1.7)


## Saeulen und Torboegen eines alten Tempels, vorn nur noch Mauerreste.
func _rim_ruin() -> void:
	var last := Vector3.INF
	var top := 0.0
	for i in 18:
		var a := -PI + i * TAU / 18.0
		var p := spot(a, Village.FENCE)
		if not clear(p, 5.6):
			last = Vector3.INF
			continue
		var g := v._on_ground(p)
		if a < 0.05: # hintere Haelfte
			var tall: float = [6.4, 7.6, 4.2, 8.0, 5.4][i % 5]
			kit.cone(g + Vector3(0, 0.3, 0), 1.15, 1.0, 0.7, 7, stone.darkened(0.15))
			kit.cone(g + Vector3(0, tall / 2.0, 0), 0.8, 0.7, tall, 7, stone)
			if last != Vector3.INF and i % 3 != 0:
				var beam := BoxMesh.new()
				beam.size = Vector3(1.3, 0.9, g.distance_to(last) + 1.2)
				var y := minf(tall, top) + 0.4
				kit.add(beam, Transform3D(Basis.looking_at(last - g), (g + last) / 2.0 + Vector3(0, y, 0)), stone.lightened(0.08))
			last = g
			top = tall
		else:
			var wall := BoxMesh.new()
			wall.size = Vector3(3.4 + (i % 2), 1.0 + 0.5 * (i % 3), 1.0)
			kit.add(wall, Transform3D(Basis(Vector3.UP, -a + PI / 2.0 + 0.12 * (i % 2)), g + Vector3(0, 0.5, 0)), stone.darkened(0.12))
			kit.box(g + Vector3(1.0, 0.3, 1.5), Vector3(0.9, 0.7, 0.8), stone)
		v._t.block(p, 1.2)
		v._posts.append(g)


## Buschhecke rund um die Huegelhaeuser.
func _rim_mound() -> void:
	for i in 34:
		var p := spot(i * TAU / 34.0, Village.FENCE + 0.8 * sin(i * 1.1))
		if not clear(p, 5.6):
			continue
		var g := v._on_ground(p)
		if snow:
			# Verschneite Tannenbuesche: unten Nadeln, obenauf eine dicke Haube
			kit.cone(g + Vector3(0, 0.55, 0), 1.45, 0.95, 1.3, 7, Color("4f6f6a").lightened(0.06 * (i % 3)))
			kit.cone(g + Vector3(0, 1.35, 0), 1.15, 0.35, 0.7, 7, Color("f1f6fd"))
		elif salt:
			# Salzbrocken und duerres Dornengestruepp statt gruener Hecke
			if i % 3 == 0:
				for k in 6:
					var thorn := CylinderMesh.new()
					thorn.bottom_radius = 0.10
					thorn.top_radius = 0.01
					thorn.height = 1.7
					thorn.radial_segments = 4
					thorn.rings = 0
					var lean := Basis(Vector3.UP, k * 1.05 + i) * Basis(Vector3.RIGHT, 0.55)
					kit.add(thorn, Transform3D(lean, g + lean * Vector3(0, 0.7, 0)), Color("8a7462").darkened(0.08 * (k % 3)))
			else:
				kit.cone(g + Vector3(0, 0.45, 0), 1.35, 0.7, 1.2, 6, Color("ddd2c6").darkened(0.07 * (i % 3)))
				kit.cone(g + Vector3(0.6, 0.35, 0.7), 0.6, 0.2, 0.8, 5, Color("f0eae2"))
		else:
			kit.cone(g + Vector3(0, 0.65, 0), 1.5, 0.8, 1.6, 7, green.darkened(0.22 + 0.08 * (i % 3)))
		v._t.block(p, 1.1)
		v._posts.append(g)
