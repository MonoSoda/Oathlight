class_name Lava
extends Node3D
## Lavarinnen einer Karte. Der Stamm glueht immer. An jeder Schleuse teilt er sich in zwei Arme:
## Einer glueht und versperrt den Weg, der andere ist erkaltet und begehbar.

const HOT := 4.3 # halbe Breite, die niemand betreten kann
const WIDE := 6.2 # halbe Breite des Bands, seine Raender verschwinden im Ufer
const FLOOR := -0.27 # Sohle der Rinne
const SPEED := 26.0 # so schnell laeuft frische Lava, Meter je Sekunde
const COOL := 4.0 # Sekunden, bis ein Arm begehbar ist

class Arm:
	var line: Array = []
	var cells: Array[Vector2i] = [] # Zellen, die nur bei erkalteter Lava frei sind
	var mats: Array[ShaderMaterial] = []
	var long := 0.0
	var hot := true
	var heat := 1.0
	var front := 9999.0
	var shut := true

	func show() -> void:
		for m in mats:
			m.set_shader_parameter("heat", heat)
			m.set_shader_parameter("front", front)


var stem: Array[Arm] = []
var sluices: Array[Sluice] = []
var _t: Terrain
var _land := PackedInt32Array() # zusammenhaengendes Land je Zelle, 0 = gesperrt


var _laid := 0 # so viele Linien liegen schon


func _init(t: Terrain) -> void:
	_t = t


func build() -> void:
	var data: Dictionary = _t.level["lava"]
	for line: Array in data["stem"]:
		var a := _arm(line)
		for c in _cells(line):
			_solid(c, true)
		stem.append(a)
	for i in data["gates"].size():
		var g: Dictionary = data["gates"][i]
		var s := Sluice.new()
		add_child(s)
		_t.block(g["at"], 3.6)
		var sets: Array = g["arms"].map(func(line: Array) -> Array: return _cells(line))
		for k in 2:
			var a := _arm(g["arms"][k])
			for c: Vector2i in sets[k]:
				if c in sets[1 - k]:
					_solid(c, true) # direkt am Verteiler ist nie Platz
				elif not _t.grid.is_point_solid(c):
					a.cells.append(c)
			s.arms.append(a)
		s.setup(_t, g["title"], g["at"], g["hot"])
		s.says = g["says"]
		sluices.append(s)
	for line: Array in lines(data):
		for i in line.size() - 1:
			var steps := ceili(line[i].distance_to(line[i + 1]) / 4.0)
			for k in steps + 1:
				_t._fell(line[i].lerp(line[i + 1], float(k) / steps), 9.0)


static func lines(data: Dictionary) -> Array:
	var out: Array = data["stem"].duplicate()
	for g: Dictionary in data["gates"]:
		out.append_array(g["arms"])
	return out


## Nach dem Bau der Doerfer und nach jedem Umstellen: Sperren setzen und Land neu zaehlen.
func settle() -> void:
	for s in sluices:
		for a in s.arms:
			_gate(a, a.hot or a.heat > 0.1)
	_count()


func _gate(a: Arm, shut: bool) -> void:
	a.shut = shut
	for c in a.cells:
		_solid(c, shut)


func _solid(c: Vector2i, on: bool) -> void:
	for net: AStarGrid2D in [_t.grid, _t.outer, _t.meadow]:
		if net.is_in_boundsv(c):
			net.set_point_solid(c, on)


func _cells(line: Array) -> Array:
	var out := {}
	for i in line.size() - 1:
		var steps := ceili(line[i].distance_to(line[i + 1]) / 1.2)
		for k in steps + 1:
			var p: Vector2 = line[i].lerp(line[i + 1], float(k) / steps)
			var c := _t.cell_of(p)
			for z in range(-3, 4):
				for x in range(-3, 4):
					var q := c + Vector2i(x, z)
					if q not in out and _t.grid.is_in_boundsv(q) and _t.cell_pos(q).distance_to(p) < HOT:
						out[q] = true
	return out.keys()


## Fuellt zusammenhaengendes Land mit Nummern.
func _count() -> void:
	var n := Terrain.N
	_land.resize(n * n)
	_land.fill(0)
	var net := _t.outer if _t.outer.is_in_bounds(0, 0) else _t.grid
	var id := 0
	for start in n * n:
		if _land[start] != 0 or net.is_point_solid(Vector2i(start % n, start / n)):
			continue
		id += 1
		var todo := PackedInt32Array([start])
		_land[start] = id
		while not todo.is_empty():
			var i := todo[-1]
			todo.remove_at(todo.size() - 1)
			var x := i % n
			for k: int in [i - 1 if x > 0 else -1, i + 1 if x < n - 1 else -1, i - n, i + n]:
				if k >= 0 and k < n * n and _land[k] == 0 and not net.is_point_solid(Vector2i(k % n, k / n)):
					_land[k] = id
					todo.append(k)


## Nummer des Landes an diesem Ort. Auf gesperrtem Boden zaehlt das naechste freie Feld.
func land(p: Vector2) -> int:
	var c := _t.cell_of(p)
	for r in 16:
		for z in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(z)) != r:
					continue
				var q := c + Vector2i(x, z)
				if q.x >= 0 and q.y >= 0 and q.x < Terrain.N and q.y < Terrain.N and _land[q.y * Terrain.N + q.x] > 0:
					return _land[q.y * Terrain.N + q.x]
	return 0


## Stellt eine Schleuse um. sofort: ohne Fluss, beim Laden und zu Beginn.
func turn(s: Sluice, to: int, sofort := false) -> void:
	s.hot = to
	for k in 2:
		var a := s.arms[k]
		a.hot = k == to
		if sofort:
			a.heat = float(a.hot)
			a.front = 9999.0 if a.hot else 0.0
		elif a.hot:
			a.heat = 1.0
			a.front = 0.0
		a.show()
	s.work = 0.0
	s.look()
	settle()


## Laesst Lava laufen und erkalten. Wer in einer frischen Rinne steht, verbrennt sich und springt ans Ufer.
func step(delta: float, squads: Array[Squad]) -> void:
	for s in sluices:
		for a in s.arms:
			if a.hot and a.front < a.long + 20.0:
				a.front += SPEED * delta
				a.show()
			elif not a.hot and a.heat > 0.0:
				a.heat = maxf(a.heat - delta / COOL, 0.0)
				a.show()
				if a.shut and a.heat <= 0.1:
					settle()
					reroute(squads)
	for q in squads:
		if q.dead or q.inside or q.post:
			continue
		var a := under(q.pos)
		if a:
			q.pos = q.pos.move_toward(shore(q.pos), 9.0 * delta)
			q._settled = false
			if a[1] < a[0].front:
				q.burn_t = maxf(q.burn_t, 3.0)
				q.burn = maxf(q.burn, 9.0)


## [Arm, Meter ab der Schleuse], wenn dieser Ort in einem gluehenden Arm liegt, sonst leer.
func under(p: Vector2) -> Array:
	if not _t.grid.is_point_solid(_t.cell_of(p)):
		return []
	for s in sluices:
		for a in s.arms:
			if not a.shut:
				continue
			var far := 0.0
			for i in a.line.size() - 1:
				var on := Geometry2D.get_closest_point_to_segment(p, a.line[i], a.line[i + 1])
				if p.distance_to(on) < HOT + 0.8:
					return [a, far + on.distance_to(a.line[i])]
				far += a.line[i].distance_to(a.line[i + 1])
	return []


func shore(p: Vector2) -> Vector2:
	for r in range(1, 14):
		for i in 16:
			var q := p + Vector2.from_angle(i * TAU / 16.0) * r * 1.0
			if _t.open(q):
				return q
	return p


## Alle laufenden Wege neu suchen, denn einer ist jetzt offen oder versperrt.
func reroute(squads: Array[Squad]) -> void:
	for s in squads:
		if s.dead or s.inside or s.path.is_empty():
			continue
		s.path = s.way(s.home if s.marching or s.foe == null else s.path[-1])


func _arm(line: Array) -> Arm:
	var a := Arm.new()
	a.line = line
	for i in line.size() - 1:
		a.long += line[i].distance_to(line[i + 1])
	for glow in 2:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://scripts/lava_glow.gdshader" if glow else "res://scripts/lava.gdshader")
		a.mats.append(mat)
		var node := MeshInstance3D.new()
		node.mesh = _ribbon(line, glow == 1)
		node.mesh.surface_set_material(0, mat)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Jede Linie liegt etwas anders hoch, sonst flimmern sie an den Gabelungen. Der Stamm liegt oben
		node.position.y = 0.32 - 0.06 * _laid
		add_child(node)
	_laid += 1
	a.show()
	return a


## Band entlang der Linie. UV: quer 0 bis 1, laengs in Metern.
func _ribbon(line: Array, glow: bool) -> ArrayMesh:
	var spots: Array = [] # [Ort, Querrichtung, Meter]
	var far := 0.0
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var steps := maxi(1, ceili(a.distance_to(b) / 2.5))
		var dir := (b - a).normalized()
		var before: Vector2 = (a - line[i - 1]).normalized() if i > 0 else dir
		var after: Vector2 = (line[i + 2] - b).normalized() if i + 2 < line.size() else dir
		for k in steps + int(i == line.size() - 2):
			var u := float(k) / steps
			var bend := (before + dir).normalized().lerp(dir, clampf(u * 4.0, 0.0, 1.0)).lerp((dir + after).normalized(), clampf(u * 4.0 - 3.0, 0.0, 1.0)).normalized()
			spots.append([a.lerp(b, u), bend.orthogonal(), far + a.distance_to(b) * u])
		far += a.distance_to(b)
	var across := 6 if glow else 1
	var half := 13.0 if glow else WIDE
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in spots.size():
		for k in across + 1:
			var u := float(k) / across
			var p: Vector2 = spots[i][0] + spots[i][1] * (u * 2.0 - 1.0) * half
			st.set_uv(Vector2(u, spots[i][2]))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x, maxf(_t.height(p.x, p.y), FLOOR + 0.15) + 0.28 if glow else FLOOR + 0.13, p.y))
	var row := across + 1
	for i in spots.size() - 1:
		for k in across:
			for q: int in [0, row, 1, 1, row, row + 1]:
				st.add_index(i * row + k + q)
	return st.commit()
