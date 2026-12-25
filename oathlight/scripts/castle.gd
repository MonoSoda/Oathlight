class_name Castle
extends Node3D
## Die Burg des Wellenmodus: Mauerring mit drei Toren, Wehrgaenge mit Rampen, Tuerme, Graben und Hof.
## Masse in Weltkoordinaten. Kanten der Wehrgaenge liegen auf dem Raster von Terrain.CELL.

const GROUND := 1.2 # Hoehe des Hofs
const HIGH := 3.6 # Mauer und Wehrgang ueber dem Hof
const TOP := GROUND + HIGH
const THICK := 4.8 # breiter als Battle.CONTACT, niemand schlaegt durch die Mauer
const RUN := 11.2 # Laenge der Rampen
const HOLE := 10.4 # halbe Luecke am Tor, daneben stehen die Tortuerme
const EYES := 40.0 # so weit sehen die Wachen auf den Tortuermen
const RING: Array[Vector2] = [Vector2(-46.4, -57.6), Vector2(46.4, -57.6), Vector2(65.6, -38.4), Vector2(65.6, 43.2), Vector2(48, 60.8), Vector2(-48, 60.8), Vector2(-65.6, 43.2), Vector2(-65.6, -38.4)]
# Tor: Mitte und Richtung nach aussen, in der Reihenfolge von "gates" in Levels
const GATES: Array[Array] = [[Vector2(0, 60.8), Vector2(0, 1)], [Vector2(-65.6, -8), Vector2(-1, 0)], [Vector2(65.6, 14.4), Vector2(1, 0)]]
const NAMES: Array[String] = ["Südtor", "Westtor", "Osttor"]
const AXES := 0.35 # so viel richten Trupps ohne Belagerungsgeraet am Tor aus
const MASONS := 14.0 # Lebenspunkte je Sekunde, die ein voller Pioniertrupp repariert
# Wehrgang: Flaeche, Richtung der Rampe, Seite der Mauer
const WALKS: Array[Array] = [
	[Rect2(-35.2, 48, 20.8, 9.6), Vector2(-1, 0), Vector2(0, 1)],
	[Rect2(14.4, 48, 20.8, 9.6), Vector2(1, 0), Vector2(0, 1)],
	[Rect2(-62.4, 6.4, 9.6, 20.8), Vector2(0, 1), Vector2(-1, 0)],
	[Rect2(52.8, -20.8, 9.6, 20.8), Vector2(0, -1), Vector2(1, 0)],
]
const GARDENS: Array[Rect2] = [Rect2(-41.6, -46.4, 14.4, 9.6), Rect2(27.2, -46.4, 14.4, 9.6)]
const PLAZA := 31.0 # gepflasterter Platz um die Ausbildungsstelle
const STONE := Color("83868f")
const PALE := Color("999ca6")
const DARK := Color("62657a")
const BLUE := Color("2f69b3")
const GOLD := Color("e0b85a")
const WOOD := Color("7a5836")

var _t: Terrain
var _walls: Array[PackedVector2Array] = [] # Mauerstuecke zwischen Toren und Ecken
var _towers: Array[Vector3] = [] # x, z, Radius
var gates: Array[Gate] = []
var works := Works.new() # feste Bauplaetze
var beacon := Beacon.new()
var garrison := Garrison.new() # was die Belohnungen an die Burg bringen
var _fires: Array[MeshInstance3D] = [] # Warnfeuer je Tor
var _ring := PackedVector2Array(RING)


func _init(t: Terrain) -> void:
	_t = t
	for i in RING.size():
		var a := RING[i]
		var b := RING[(i + 1) % RING.size()]
		var way := (b - a).normalized()
		_towers.append(Vector3(a.x, a.y, 4.6))
		var from := a
		for g: Array in GATES:
			if absf((g[0] - a).cross(way)) < 0.1 and (g[0] - a).dot(b - a) > 0.0 and a.distance_to(g[0]) < a.distance_to(b):
				_walls.append(PackedVector2Array([from, g[0] - way * HOLE]))
				_towers.append(Vector3(_walls[-1][1].x, _walls[-1][1].y, 3.6))
				from = g[0] + way * HOLE
				_towers.append(Vector3(from.x, from.y, 3.6))
		_walls.append(PackedVector2Array([from, b]))


## Abstand zum Mauerring, innen negativ. Weit draussen nur grob.
func dist(p: Vector2) -> float:
	var rough := maxf(absf(p.x) - 65.6, absf(p.y) - 60.8)
	if rough > 26.0:
		return rough
	var best := INF
	for i in RING.size():
		best = minf(best, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, RING[i], RING[(i + 1) % RING.size()])))
	return -sqrt(best) if Geometry2D.is_point_in_polygon(p, _ring) else sqrt(best)


func inside(p: Vector2) -> bool:
	return dist(p) < 0.0


## Darf hier nichts wachsen? Im Hof bleiben Pflaster, Wege, Bauplaetze und Wehrgaenge kahl.
func bare(p: Vector2) -> bool:
	var d := dist(p)
	if d > 0.0:
		return false
	return d > -9.5 or p.length() < PLAZA + 1.0 or _t.road_dist(p) < 6.4 or _lift(p) > 0.0 or _path(p) < 2.6 or (p.y < -37.0 and absf(p.x) < 16.0) or GARDENS.any(func(g: Rect2) -> bool: return g.grow(0.5).has_point(p)) or Works.SPOTS.slice(0, 6).any(func(s: Vector2) -> bool: return s.distance_to(p) < 5.4)


## Abstand zum naechsten Fussweg zwischen Platz und Bauplaetzen
func _path(p: Vector2) -> float:
	var best := INF
	for a: Vector2 in Works.SPOTS:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, a.normalized() * PLAZA)))
	return best


## Mauerwerk aus grossen Quadern, auch von weiter oben zu erkennen
static func _ashlar() -> ShaderMaterial:
	var mat: ShaderMaterial = MeshKit.paint_material().duplicate()
	mat.set_shader_parameter("mason", 1.0)
	return mat


func _to_wall(p: Vector2) -> float:
	var best := INF
	for w in _walls:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, w[0], w[1])))
	return best


## 1 auf den Wehrgaengen, auf den Rampen gleichmaessig dazwischen.
func _lift(p: Vector2) -> float:
	var up := 0.0
	for w: Array in WALKS:
		var r: Rect2 = w[0]
		var dir: Vector2 = w[1]
		var d := p - r.get_center()
		var half := r.size / 2.0
		var across := absf(d.dot(dir.orthogonal())) - absf(half.dot(dir.orthogonal()))
		var along := d.dot(dir) - absf(half.dot(dir))
		if across < 0.1 and d.dot(dir) > -absf(half.dot(dir)) - 0.1:
			up = maxf(up, clampf(1.0 - along / RUN, 0.0, 1.0))
	return up


## Formt Hof, Mauern, Wehrgaenge und Graben in das Gelaende.
func height(p: Vector2, natural: float, to_road: float) -> float:
	var d := dist(p)
	if d > 25.0:
		return natural
	var h := lerpf(GROUND, natural, smoothstep(15.0, 25.0, d))
	h = lerpf(h, -2.6, smoothstep(5.0, 7.5, d) * (1.0 - smoothstep(12.0, 15.0, d)) * smoothstep(6.5, 9.0, to_road))
	if d < 5.0:
		h = GROUND + HIGH * (1.0 if _to_wall(p) < 1.0 else _lift(p))
	return h


## Sperrt Mauern, Tuerme und die Kanten der Wehrgaenge.
func mark(cliff: PackedByteArray) -> void:
	for z in Terrain.N:
		for x in Terrain.N:
			var p := _t.cell_pos(Vector2i(x, z))
			var d := dist(p)
			if d > 16.0 or d < -24.0:
				continue
			var i := z * (Terrain.N + 1) + x
			var low := minf(minf(_t.heights[i], _t.heights[i + 1]), minf(_t.heights[i + Terrain.N + 1], _t.heights[i + Terrain.N + 2]))
			var high := maxf(maxf(_t.heights[i], _t.heights[i + 1]), maxf(_t.heights[i + Terrain.N + 1], _t.heights[i + Terrain.N + 2]))
			if high - low > 0.9 or _to_wall(p) < THICK / 2.0 + 0.2 or _towers.any(func(o: Vector3) -> bool: return p.distance_to(Vector2(o.x, o.y)) < o.z + 0.3):
				cliff[z * Terrain.N + x] |= 1
				_t.grid.set_point_solid(Vector2i(x, z))


## Pflaster im Hof und Stein auf Wehrgaengen und Rampen.
func tint(at: Vector3, col: Color, road: bool) -> Color:
	var p := Vector2(at.x, at.z)
	var d := dist(p)
	if d > 2.4 and d < 16.0 and at.y < 1.0 and not road:
		return Color("6f6350").lerp(Color("4c5a52"), smoothstep(0.6, -1.2, at.y))
	if d > 2.4 or (d > -2.4 and _to_wall(p) > 9.0):
		return col
	var lot := fposmod(sin(floorf(p.x / 3.2) * 12.9 + floorf(p.y / 3.2) * 78.2) * 43758.5, 1.0)
	if _lift(p) > 0.02:
		return Color("93958f").lerp(Color("7f8288"), lot)
	if road:
		return Color("b59c70").darkened(lot * 0.1)
	if p.length() < 14.0:
		return col
	for g in GARDENS:
		if g.has_point(p):
			return [Color("6b4d31"), Color("5f9a45"), Color("7a5836")][posmod(floori(p.y / Terrain.CELL), 3)]
	# Pflaster rund um die Ausbildungsstelle, zu den Toren und am Mauerfuss, dazwischen Gras
	if p.length() < PLAZA or _t.road_dist(p) < 5.5 or d > -8.6 or _path(p) < 1.7 or Works.SPOTS.slice(0, 6).any(func(s: Vector2) -> bool: return s.distance_to(p) < 4.4) or (p.y < -38.0 and absf(p.x) < 15.0):
		return Color("918d84").lerp(Color("7c7a78"), lot)
	return col


## Das aufgeschuettete Gelaende verschwindet unter Mauern und Bruestungen.
func build() -> void:
	var kit := MeshKit.new()
	var flags := MeshKit.new()
	for w in _walls:
		_wall(kit, w[0], w[1])
	for i in _towers.size():
		_tower(kit, flags, _towers[i])
	for w: Array in WALKS:
		_walk(kit, w)
	for i in GATES.size():
		_gate(kit, flags, GATES[i][0], GATES[i][1])
		var g := Gate.new()
		add_child(g)
		g.setup(GATES[i][0], GATES[i][1], NAMES[i])
		gates.append(g)
	add_child(works)
	works.setup(_t, gates)
	add_child(garrison)
	garrison.setup(_t, gates)
	add_child(beacon)
	beacon.setup(gates)
	_hang_banners(flags)
	_keep(kit, flags)
	_yard(kit)
	Bailey.new().build(_t, kit, flags)
	for part: MeshKit in [kit, flags]:
		var m := MeshInstance3D.new()
		m.mesh = part.build(_ashlar() if part == kit else MeshKit.paint_material())
		add_child(m)
	for z in Terrain.N:
		for x in Terrain.N:
			var p := _t.cell_pos(Vector2i(x, z))
			if dist(p) < 5.0 and (_to_wall(p) < 2.6 or _towers.any(func(o: Vector3) -> bool: return p.distance_to(Vector2(o.x, o.y)) < o.z)):
				_t.map_image.set_pixel(x, z, Color("e4e6ee"))


## Quader mit beliebiger Drehung, y ist die Unterkante.
static func _slab(kit: MeshKit, at: Vector2, y: float, size: Vector3, yaw: float, color: Color) -> void:
	var m := BoxMesh.new()
	m.size = size
	kit.add(m, Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, y + size.y / 2.0, at.y)), color)


func _wall(kit: MeshKit, a: Vector2, b: Vector2) -> void:
	var way := (b - a).normalized()
	var out := way.orthogonal() if dist((a + b) / 2.0 + way.orthogonal() * 3.0) > 0.0 else -way.orthogonal()
	var yaw := atan2(-way.y, way.x)
	var mid := (a + b) / 2.0
	var long := a.distance_to(b)
	_slab(kit, mid, -0.8, Vector3(long, TOP + 0.85, THICK), yaw, STONE)
	_slab(kit, mid, -0.8, Vector3(long, 3.2, THICK + 0.7), yaw, DARK)
	_slab(kit, mid + out * 0.2, TOP + 0.03, Vector3(long, 0.06, THICK - 1.6), yaw, PALE)
	var n := int(long / 2.6)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		_slab(kit, p + out * (THICK / 2.0 - 0.4), TOP, Vector3(1.5, 1.15, 0.9), yaw, STONE if i % 2 else PALE)
		# Einzelne vorstehende Steine beleben die glatten Flaechen
		for side: float in [-1.0, 1.0]:
			var high := 2.7 + 1.5 * fposmod(sin(i * 7.7 + side * 3.0 + a.x) * 43.7, 1.0)
			_slab(kit, p + out * side * THICK / 2.0 + way * sin(i * 5.1), high, Vector3(1.1, 0.5, 0.24), yaw, PALE if i % 3 else DARK)
		if i % 5 == 2:
			# Strebepfeiler aussen
			_slab(kit, p + out * (THICK / 2.0 + 0.45), -0.8, Vector3(1.5, 4.3, 1.5), yaw, DARK if i % 2 else STONE)
			_slab(kit, p + out * (THICK / 2.0 + 0.25), 3.5, Vector3(1.3, 0.5, 1.0), yaw, PALE)
		elif i % 5 == 0:
			_slab(kit, p + out * (THICK / 2.0 + 0.02), 2.6, Vector3(0.34, 1.3, 0.14), yaw, Color("2a2834"))
		elif fposmod(sin(i * 3.3 + b.x) * 91.7, 1.0) > 0.6:
			# Efeu rankt an der Mauer
			for face: float in [-1.0, 1.0]:
				for k in 7:
					var leaf := p + way * sin(k * 2.4 + i) * 1.1 + out * face * (THICK / 2.0 + 0.42)
					_slab(kit, leaf, 0.6 + k * 0.52, Vector3(1.25 - k * 0.12, 0.62, 0.3), yaw, [Color("4f8a3c"), Color("3f7434"), Color("6aa045")][k % 3])
		if _lift(p - out * 4.0) < 0.05:
			_slab(kit, p - out * (THICK / 2.0 - 0.25), TOP, Vector3(long / n, 0.4, 0.5), yaw, DARK)


## Runde Tuerme. Nur im Norden tragen sie hohe Daecher, dort verdecken sie nichts.
func _tower(kit: MeshKit, flags: MeshKit, o: Vector3) -> void:
	var at := Vector3(o.x, 0, o.y)
	var big := o.z > 4.0
	var roof := big and o.y < 0.0
	var tall := TOP + (4.6 if roof else (1.6 if big else 2.2))
	kit.cone(at + Vector3(0, 0.6, 0), o.z + 0.5, o.z + 0.2, 3.6, 10, DARK)
	kit.cone(at + Vector3(0, tall / 2.0, 0), o.z, o.z - 0.2, tall, 10, STONE)
	kit.cone(at + Vector3(0, tall + 0.2, 0), o.z - 0.1, o.z + 0.4, 0.6, 10, PALE)
	for i in 10:
		var a := (i + 0.5) * TAU / 10.0
		_slab(kit, Vector2(o.x + sin(a) * o.z, o.y + cos(a) * o.z), tall + 0.5, Vector3(1.1, 0.9, 0.7), a, PALE if i % 2 else STONE)
	if roof:
		kit.cone(at + Vector3(0, tall + 3.4, 0), o.z + 0.1, 0.0, 6.0, 10, BLUE)
		kit.cone(at + Vector3(0, tall + 6.4, 0), 0.4, 0.0, 1.4, 5, GOLD)
	elif big:
		_flag(kit, flags, at + Vector3(0, tall, 0))


func _flag(kit: MeshKit, flags: MeshKit, at: Vector3) -> void:
	kit.box(at + Vector3(0, 2.6, 0), Vector3(0.2, 5.2, 0.2), WOOD)
	flags.box(at + Vector3(1.4, 4.2, 0), Vector3(2.6, 1.6, 0.1), BLUE)
	flags.box(at + Vector3(1.4, 4.2, 0), Vector3(0.8, 0.8, 0.16), GOLD)


## Bruestung rund um einen Wehrgang, offen nur zur Rampe.
func _walk(kit: MeshKit, w: Array) -> void:
	var r: Rect2 = w[0]
	var dir: Vector2 = w[1]
	var free: Vector2 = -w[2] # Hofseite
	var mid := r.get_center()
	var long := absf(r.size.dot(dir))
	var deep := absf(r.size.dot(free))
	var yaw := atan2(-dir.y, dir.x)
	var side := mid + free * (deep / 2.0 + 0.8)
	_slab(kit, side, 0.0, Vector3(long + 0.2, TOP + 0.55, 1.7), yaw, STONE)
	_slab(kit, mid - dir * (long / 2.0 + 0.8) + free * 0.8, 0.0, Vector3(1.7, TOP + 0.55, deep + 1.6), yaw, STONE)
	for i in 7:
		_slab(kit, side + dir * (long / 7.0 * (i - 3)), TOP + 0.55, Vector3(1.4, 0.3, 1.1), yaw, PALE)
		_slab(kit, side + dir * (long / 7.0 * (i - 3)) + free * 0.85, 2.0 + 1.4 * (i % 2), Vector3(1.2, 0.5, 0.2), yaw, PALE if i % 3 else DARK)
	# Schraege Wange der Rampe, dazu Stufenkanten
	var from := side + dir * long / 2.0
	for i in 8:
		var top := TOP + 0.45 - HIGH * (i + 0.5) / 8.0
		_slab(kit, from + dir * RUN * (i + 0.5) / 8.0, 0.0, Vector3(RUN / 8.0 + 0.02, top, 1.7), yaw, STONE if i % 2 else PALE)
		_slab(kit, mid + dir * (long / 2.0 + RUN * (i + 0.5) / 8.0), top - 0.65, Vector3(0.25, 0.32, deep), yaw, DARK)


## Tortuerme mit Bannern. Nur das Suedtor hat einen Sturz, bei den anderen wuerde er Kaempfende verdecken.
func _gate(kit: MeshKit, flags: MeshKit, at: Vector2, out: Vector2) -> void:
	var across := out.orthogonal()
	var yaw := atan2(-across.y, across.x)
	if absf(out.y) > 0.5:
		_slab(kit, at, TOP + 0.9, Vector3(HOLE * 2.0 - 5.0, 1.1, 1.5), yaw, STONE)
		for i in 5:
			_slab(kit, at + across * (i - 2) * 3.0, TOP + 2.0, Vector3(1.3, 0.7, 1.3), yaw, PALE)
	for side: float in [-1.0, 1.0]:
		var hinge := at + across * side * (HOLE - 3.9)
		for n in 3:
			_t.block(hinge - out * (3.4 + n * 1.6), 0.9)
		# Lange Banner an den Tortuermen, dem Hof und dem Feld zugewandt
		for face: float in [-1.0, 1.0]:
			var p := at + across * side * HOLE + out * face * 3.65
			_banner(flags, p, TOP + 1.2, yaw)
	var warn := Flame.new()
	for side: float in [-1.0, 1.0]:
		var p := at + across * side * HOLE
		var tall := TOP + 2.7
		kit.cone(Vector3(p.x, tall + 0.4, p.y), 0.5, 1.3, 1.0, 7, Color("4b4f5e"))
		kit.cone(Vector3(p.x, tall + 1.0, p.y), 0.9, 0.5, 0.4, 6, Color("a8683a"))
		warn.place(Vector3(p.x, tall + 0.9, p.y), 2.7, 4.6)
		_t.glows.append(Vector4(p.x, p.y, 13.0, 4))
	var fire := warn.done()
	fire.visible = false
	add_child(fire)
	_fires.append(fire)


func reset(strength: float) -> void:
	for g in gates:
		g.reset(Gate.FULL * strength)
	works.reset()


## Belohnungen, die sofort etwas an der Burg aendern
func gain(id: String, b: Battle) -> void:
	match id:
		"gates":
			for g in gates:
				g.strengthen(1.34)
		"plots":
			works.widen(true)
	garrison.refill(b)


## Nachtschicht: Nach der Welle wird geflickt.
func patch(share: float) -> void:
	for g in gates:
		g.repair(g.full * share)
	for s in works.sites:
		if s.ready():
			s.life = minf(s.life + share, 1.0)


## Naechster Platz auf dem Wehrgang neben einem Tor.
func dais(g: Gate, near: Vector2) -> Vector2:
	var best := near
	var d := INF
	for i in 41:
		for deep: float in [6.0, 7.5, 9.0]:
			var p := g.at - g.out * deep + g.across * (i - 20) * 2.0
			if _t.height(p.x, p.y) > GROUND + 2.2 and _t.walkable(p) and p.distance_to(near) < d:
				d = p.distance_to(near)
				best = p
	return best


## Nach dem Laden
func restored(b: Battle) -> void:
	for g in gates:
		g.show_pitch(b.boon("pitch") > 0)
		g._look()
	for s in works.sites:
		works._dress(s)
	works.widen(b.boon("plots") > 0)
	garrison.show_all(b)


## Fertige Bauten an diesem Tor.
func built(g: Gate) -> int:
	return works.built(g)


## Felsen der Horde schlagen ein.
func shake(p: Vector2) -> void:
	for g in gates:
		if g.at.distance_to(p) < 6.0:
			g.hit(30.0, true)
	works.strike(p, 0.25)


## Eidlicht: verletzt und blendet Feinde rund um alle Tore.
func shine(b: Battle, power: int) -> void:
	beacon.flash()
	for g in gates:
		if power > 1:
			g.repair(g.full * 0.2)
		for s in b.squads:
			if s.side == Squad.EVIL and not s.dead and s.pos.distance_to(g.at) < Beacon.REACH and near(s.pos) == g:
				b._wound(s, 55.0 * power)
				s.shaken_t = maxf(s.shaken_t, 6.0)


## Naechstes Tor
func near(p: Vector2) -> Gate:
	var best := gates[0]
	for g in gates:
		if g.at.distance_to(p) < best.at.distance_to(p):
			best = g
	return best


## Haelt ein geschlossenes Tor diesen Schritt auf?
func bars(s: Squad, to: Vector2) -> bool:
	return gates.any(func(g: Gate) -> bool: return g.bars(s, to))


## Das Tor, zu dem ein Ort gehoert, oder null.
func gate_at(p: Vector2, deep := 4.5) -> Gate:
	for g in gates:
		if absf(g.depth(p)) < deep and g.aside(p) < HOLE:
			return g
	return null


## Niemand soll im Tor stehen bleiben: Ziele dort rutschen in den Hof.
func clear_way(p: Vector2) -> Vector2:
	var g := gate_at(p)
	return p - g.out * (g.depth(p) + 8.0) if g else p


## Darf ein Trupp einer Armee mit diesem Ziel hier stehen? Nicht jenseits der Mauer und nicht im Tor.
func fits(p: Vector2, target: Vector2) -> bool:
	return inside(p) == inside(target) and gate_at(p) == null


## Naechster freier Pioniertrupp.
func crew(b: Battle, to: Vector2) -> Squad:
	var best: Squad = null
	for s in b.squads:
		if s.kind == "engineer" and not s.dead and s.combat_t <= 0.0 and s.skill_t <= 0.0 and (best == null or s.pos.distance_to(to) < best.pos.distance_to(to)):
			best = s
	return best


## Tore, Belagerer und Pioniere. Liefert das Tor, das gerade zerbrochen ist.
func step(delta: float, b: Battle) -> Gate:
	var fell: Gate = null
	for g in gates:
		g.step(delta, b.squads)
		g.show_pitch(b.boon("pitch") > 0)
		for s in b.squads:
			if s.dead or g.aside(s.pos) > HOLE:
				continue
			var d := g.depth(s.pos)
			if s.side == Squad.EVIL:
				if b.boon("pitch") > 0 and absf(d) < 10.0:
					g.pitch = 0.5
					s.burn_t = 3.0
					s.burn = 5.0 * b.boon("pitch")
				if d > 0.0 and d < 9.5 and g.shut() and not s.fighting:
					if _batter(s, g, d, delta):
						fell = g
		_mend(g, b, delta)
	works.step(delta, b)
	garrison.step(delta, b)
	for s in b.squads:
		if not s.dead and s.path.is_empty() and s.post == null and s.inside == null and not _t.walkable(s.pos):
			_free(s, delta)
	beacon.step(delta)
	return fell


func _batter(s: Squad, g: Gate, d: float, delta: float) -> bool:
	s.fighting = true
	s.face(s.pos - g.out * 5.0, delta)
	if d < Gate.STAND + 0.7:
		s.path.clear()
	if s.stats.has("siege"):
		# Der Rammbock holt aus und trifft alle zwei Sekunden
		if d > Gate.STAND + 0.7:
			return false
		s.volley_t -= delta
		if s.volley_t > 0.0:
			return false
		s.volley_t = 2.0
		return g.hit(float(s.stats["siege"]) * 2.0, true)
	return g.hit(s.men * float(s.stats["atk"]) * AXES * delta)


## Im Gedraenge an Turm oder Graben hineingeschoben: Von dort findet niemand einen Weg.
func _free(s: Squad, delta: float) -> void:
	for far: float in [1.6, 2.4, 3.2, 4.8]:
		for i in 8:
			var p := s.pos + Vector2.from_angle(i * TAU / 8.0) * far
			if _t.walkable(p) and gate_at(p) == gate_at(s.pos):
				s.pos = s.pos.move_toward(p, 3.0 * delta)
				s.wake()
				return


## Pioniere vor einem beschaedigten Tor reparieren von selbst, unter Beschuss langsamer.
func _mend(g: Gate, b: Battle, delta: float) -> void:
	if g.hp >= g.full:
		return
	for s in b.squads:
		if s.kind == "engineer" and not s.dead and s.path.is_empty() and s.skill_t <= 0.0 and s.combat_t <= 0.0 and s.pos.distance_to(g.bench()) < 9.0:
			s.work = "repariert"
			g.repair(MASONS * b.haste() * delta * s.men / float(s.stats["men"]) * (0.3 if g.harried > 0.0 else 1.0))


## Warnfeuer brennen ueber den Toren, die als Naechstes angegriffen werden.
func warn(gates: Array[Dictionary], clock: float) -> void:
	for i in _fires.size():
		_fires[i].visible = gates.any(func(g: Dictionary) -> bool: return g["name"] == _t.level["gates"][i]["name"])


static func _banner(flags: MeshKit, p: Vector2, top: float, yaw: float) -> void:
	_slab(flags, p, top - 3.6, Vector3(1.9, 3.6, 0.16), yaw, BLUE)
	_slab(flags, p, top - 0.2, Vector3(2.3, 0.3, 0.4), yaw, GOLD)
	_slab(flags, p, top - 3.7, Vector3(1.9, 0.3, 0.2), yaw, GOLD)
	var gem := BoxMesh.new()
	gem.size = Vector3(0.95, 0.95, 0.3)
	flags.add(gem, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI / 4.0), Vector3(p.x, top - 1.8, p.y)), GOLD)


## Banner dort, wo die Kamera von Sueden aus Mauerflaechen sieht.
func _hang_banners(flags: MeshKit) -> void:
	for x: float in [-38.0, -25.0, 25.0, 38.0]:
		_banner(flags, Vector2(x, 60.8 + THICK / 2.0 + 0.1), TOP - 0.1, 0.0)
		_banner(flags, Vector2(x, -57.6 + THICK / 2.0 + 0.1), TOP - 0.1, 0.0)


## Der Bergfried an der Nordmauer.
func _keep(kit: MeshKit, flags: MeshKit) -> void:
	var at := Vector2(0, -50.4)
	_slab(kit, at, 0.0, Vector3(21, 3.0, 11), 0.0, DARK)
	_slab(kit, at, 0.0, Vector3(20, 9.0, 10), 0.0, STONE)
	_slab(kit, at, 9.0, Vector3(21, 0.6, 11), 0.0, PALE)
	var roof := PrismMesh.new()
	roof.size = Vector3(11, 5.0, 20)
	kit.add(roof, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(at.x, 12.1, at.y)), BLUE)
	_slab(kit, at, 14.4, Vector3(20.6, 0.4, 0.5), 0.0, GOLD)
	for x: float in [-10.0, 10.0]:
		var p := Vector3(x, 0, at.y + 4.0)
		kit.cone(p + Vector3(0, 6.0, 0), 2.7, 2.5, 12.0, 8, STONE)
		kit.cone(p + Vector3(0, 12.2, 0), 2.6, 3.0, 0.6, 8, PALE)
		kit.cone(p + Vector3(0, 14.8, 0), 3.1, 0.0, 4.6, 8, BLUE)
		kit.cone(p + Vector3(0, 17.2, 0), 0.35, 0.0, 1.2, 5, GOLD)
	var front := at.y + 5.0
	_slab(kit, Vector2(0, front), GROUND, Vector3(4.4, 4.2, 0.5), 0.0, PALE)
	_slab(kit, Vector2(0, front + 0.1), GROUND, Vector3(3.2, 3.5, 0.6), 0.0, Color("6b4d31"))
	for i in 3:
		_slab(kit, Vector2(0, front + 1.4 - i * 0.5), 0.4, Vector3(6.0 - i, 1.1 + i * 0.3, 1.6), 0.0, PALE)
	for x: float in [-4.6, 4.6]:
		_banner(flags, Vector2(x, front + 0.1), 8.4, 0.0)
	for x: float in [-6.9, -2.2, 2.2, 6.9]:
		_slab(kit, Vector2(x, front), 6.3, Vector3(0.8, 1.6, 0.3), 0.0, Color("ffd98a"))
	_block(Rect2(-13.5, -58, 27, 14.6))


## Schmiede, Stall und Uebungsplatz in den Ecken, damit der Hof frei bleibt.
func _yard(kit: MeshKit) -> void:
	for h: Array in [[Vector2(-49, -43), PI / 4.0, Color("8f4a3a")], [Vector2(49, -43), -PI / 4.0, Color("4f6683")]]:
		var p: Vector2 = h[0]
		_slab(kit, p, 0.6, Vector3(9.0, 3.6, 5.6), h[1], Color("c7ab7c"))
		var roof := PrismMesh.new()
		roof.size = Vector3(7.0, 3.0, 10.2)
		kit.add(roof, Transform3D(Basis(Vector3.UP, h[1] + PI / 2.0), Vector3(p.x, 5.6, p.y)), h[2])
		var door := p + Vector2(sin(h[1]), cos(h[1])) * 2.8
		_slab(kit, door, GROUND, Vector3(2.6, 2.2, 0.4), h[1], Color("5b4028"))
		_block(Rect2(p - Vector2(4.6, 4.6), Vector2(9.2, 9.2)))
	for h: Array in [[Vector2(-51, 45), BLUE], [Vector2(-41, 41.5), Color("d8cfae")], [Vector2(52, 44), BLUE], [Vector2(-55, -31), Color("d8cfae")], [Vector2(55, -36), BLUE]]:
		# Rundzelte der Besatzung
		var c := Vector3(h[0].x, GROUND, h[0].y)
		kit.cone(c + Vector3(0, 0.8, 0), 2.1, 2.1, 1.7, 8, Color("d8cfae"))
		kit.cone(c + Vector3(0, 2.6, 0), 2.5, 0.0, 2.1, 8, h[1])
		kit.cone(c + Vector3(0, 3.8, 0), 0.2, 0.0, 0.7, 4, GOLD)
		_slab(kit, h[0] + Vector2(0, 2.0), GROUND, Vector3(0.9, 1.4, 0.4), 0.0, Color("5b4028"))
		_t.block(h[0], 2.6)
	for i in 4:
		# Strohpuppen und Zielscheiben
		for side: float in [-1.0, 1.0]:
			var p := Vector2(side * (24.0 + i * 4.6), -51.6)
			var at := Vector3(p.x, GROUND, p.y)
			kit.box(at + Vector3(0, 1.0, 0), Vector3(0.24, 2.0, 0.24), WOOD)
			if side < 0.0:
				kit.box(at + Vector3(0, 1.5, 0), Vector3(1.8, 0.24, 0.24), WOOD)
				kit.cone(at + Vector3(0, 1.4, 0), 0.5, 0.4, 1.2, 7, Color("d9b552"))
				kit.cone(at + Vector3(0, 2.4, 0), 0.32, 0.26, 0.6, 6, Color("d9b552"))
			else:
				for k in 3:
					var disc := CylinderMesh.new()
					disc.top_radius = 1.0 - k * 0.3
					disc.bottom_radius = disc.top_radius
					disc.height = 0.2 + k * 0.08
					disc.radial_segments = 10
					disc.rings = 0
					kit.add(disc, Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.25), at + Vector3(0, 1.8, 0.2)), [Color("ede3c8"), BLUE, Color("c02a36")][k])
			_t.block(p, 1.2)
	for i in 10:
		# Faesser und Kisten am Mauerfuss
		var p := [Vector2(-60.5, -22), Vector2(-60, -24.5), Vector2(-58.6, -21.6), Vector2(60, 31), Vector2(58, 32.6), Vector2(60.2, 33.8), Vector2(-18, -50), Vector2(-16.4, -51.6), Vector2(18, -50), Vector2(16.6, -52)][i] as Vector2
		if i % 3 == 2:
			_slab(kit, p, GROUND, Vector3(1.6, 1.4, 1.6), i, WOOD)
		else:
			kit.cone(Vector3(p.x, GROUND + 0.8, p.y), 0.75, 0.7, 1.6, 8, Color("7a5836"))
			kit.cone(Vector3(p.x, GROUND + 0.9, p.y), 0.8, 0.8, 0.2, 8, Color("4b4f5e"))
		_t.block(p, 1.2)


func _block(r: Rect2) -> void:
	for z in range(_t.cell_of(r.position).y, _t.cell_of(r.end).y + 1):
		for x in range(_t.cell_of(r.position).x, _t.cell_of(r.end).x + 1):
			_t.grid.set_point_solid(Vector2i(x, z))
