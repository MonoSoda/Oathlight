class_name Terrain
extends Node3D
## Gelaende einer Mission aus Levels: Fluss mit Furten, Wege, Waelder, Felder und Plateaus
## mit Steilhaengen und Rampen. Liefert Hoehen und Wege.

const SIZE := 336.0
const N := 210
const CHUNKS := 6
const CELL := SIZE / N
const HALF := SIZE / 2.0
const WATER := -0.7
const DEEP := -1.25
const EDGE := 2.6 # Breite der Steilhaenge
const RAMP := 16.0
const GROVE := 70 # kleinster Wald in Feldern
const GLADE := 190 # kleinste Lichtung, rund 25 m im Durchmesser
const PARTS := 3 # so fein sind Felder an Steilhaengen unterteilt
const GREENS := 26000 # Bueschel auf der hoechsten Grafikstufe


var level := {}
var snow := false
var rain := false
var start := Vector2.ZERO
var places: Array[Vector2] = []
var fields: Array[Rect2] = []
var heights := PackedFloat32Array()
var grid := AStarGrid2D.new()
var outer := AStarGrid2D.new() # wie grid, aber ohne die Doerfer: dort duerfen nur Anfuehrer hinein
var meadow := AStarGrid2D.new() # wie outer, aber ohne Wald: fuer Reiter
var yards: Array[Vector3] = [] # Doerfer mit Zaun: x, z, Radius
var homes: Array[Vector3] = [] # eigene Doerfer, in denen noch kein Anfuehrer wohnt
var tree_material := ShaderMaterial.new()
var greens: Array[MultiMesh] = [] # Gras und Blumen, Gfx zeigt je nach Stufe mehr oder weniger davon
var _forest := PackedByteArray()
var map_image: Image # Vogelperspektive fuer die Uebersichtskarte
var glows: Array[Vector4] = [] # Orte, die nachts leuchten: x, z, Radius, Farbton
var _cliff := PackedByteArray() # 1 = Steilhang, 2 = Rand der Hochflaeche, 4 = Steilhang in der Naehe
var _road := PackedFloat32Array()
var _noise := FastNoiseLite.new()
var castle: Castle # nur im Wellenmodus
var hurdles: Array[Trap] = [] # Fallen der Pioniere


func _ready() -> void:
	level = Levels.now()
	start = level["start"]
	snow = level.get("snow", false)
	rain = level.get("rain", false)
	for place: Dictionary in level["places"].values():
		places.append(place["at"])
	if level.get("castle", false):
		castle = Castle.new(self)
		add_child(castle)
	_lay_fields()
	_noise.seed = level["seed"]
	_noise.frequency = 0.03
	heights.resize((N + 1) * (N + 1))
	_road.resize((N + 1) * (N + 1))
	for z in N + 1:
		for x in N + 1:
			_road[z * (N + 1) + x] = road_dist(Vector2(x * CELL - HALF, z * CELL - HALF))
			heights[z * (N + 1) + x] = _shape(x * CELL - HALF, z * CELL - HALF, _road[z * (N + 1) + x])
	grid.region = Rect2i(0, 0, N, N)
	grid.cell_size = Vector2(CELL, CELL)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for z in N:
		for x in N:
			var p := cell_pos(Vector2i(x, z))
			var slope := absf(height(p.x + 0.8, p.y) - height(p.x - 0.8, p.y)) + absf(height(p.x, p.y + 0.8) - height(p.x, p.y - 0.8))
			var border := x < 2 or z < 2 or x > N - 3 or z > N - 3
			if border or height(p.x, p.y) < DEEP or slope > 2.6:
				grid.set_point_solid(Vector2i(x, z))
	_mark_cliffs()
	_plan_forest()
	_build_ground()
	_build_water()
	_build_trees()
	_build_greens()
	_build_wonders()
	if castle:
		castle.build()
	_build_halos()


## Sperrt jede Zelle, durch die ein Steilhang laeuft. Frei bleibt nur, was auf einer Rampe liegt.
func _mark_cliffs() -> void:
	_cliff.resize(N * N)
	for plateau: Array in level["plateaus"]:
		var v: Vector4 = plateau[0]
		var mid := cell_of(Vector2(v.x, v.y))
		var reach := ceili((v.z + RAMP + 8.0) / CELL)
		for z in range(maxi(0, mid.y - reach), mini(N, mid.y + reach + 1)):
			for x in range(maxi(0, mid.x - reach), mini(N, mid.x + reach + 1)):
				var low := 1.0
				var high := 0.0
				for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
					var l := _lift((Vector2(x, z) + c) * CELL - Vector2(HALF, HALF), plateau)
					low = minf(low, l)
					high = maxf(high, l)
				var d := cell_pos(Vector2i(x, z)) - Vector2(v.x, v.y)
				var ramp := (plateau[1] as Array).any(func(dir: Vector2) -> bool: return d.dot(dir) > 0.0 and absf(d.cross(dir)) < 4.4)
				if high - low > 0.2 or (not ramp and high > 0.12 and low < 0.88):
					_cliff[z * N + x] |= 1
					grid.set_point_solid(Vector2i(x, z))
				elif low > 0.88 and d.length() > v.z - 3.4:
					_cliff[z * N + x] |= 2
	if castle:
		castle.mark(_cliff)
	for z in N:
		for x in N:
			if _cliff[z * N + x] & 1:
				for dz in range(-5, 6):
					for dx in range(-5, 6):
						if x + dx >= 0 and x + dx < N and z + dz >= 0 and z + dz < N:
							_cliff[(z + dz) * N + x + dx] |= 4


func _cliff_at(p: Vector2) -> int:
	var c := cell_of(p)
	return _cliff[c.y * N + c.x]


func is_cliff(p: Vector2) -> bool:
	return _cliff_at(p) & 1 == 1


func near_cliff(p: Vector2) -> bool:
	return _cliff_at(p) & 4 == 4


## Rueckt den Platz eines Soldaten so nah an seinen Trupp, dass er nicht am Hang klebt
## oder auf der anderen Hoehe steht.
func keep(mid: Vector2, p: Vector2) -> Vector2:
	var h := height(mid.x, mid.y)
	for f: float in [1.0, 0.7, 0.45, 0.2]:
		var q := mid.lerp(p, f)
		if not is_cliff(q) and absf(height(q.x, q.y) - h) < 2.4:
			return q
	return mid


## Verdeckt das Gelaende den Blick von oben auf diesen Ort?
func blocks_view(eye: Vector3, at: Vector3) -> bool:
	var way := (eye - at).normalized()
	for i in range(2, 16):
		var q := at + way * i * 1.6
		if q.y < height(q.x, q.z):
			return true
	return false


func river_x(z: float) -> float:
	var v: Vector3 = level["river"]
	return v.x + sin(z * v.z) * v.y


func road_dist(p: Vector2) -> float:
	var best := INF
	for road: Array in level["roads"]:
		for i in road.size() - 1:
			best = minf(best, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, road[i], road[i + 1])))
	return sqrt(best)


func _shape(x: float, z: float, to_road: float) -> float:
	var p := Vector2(x, z)
	var h := 0.9 + _noise.get_noise_2d(x, z) * 2.4
	for hill: Vector4 in level["hills"]:
		var d := Vector2(x - hill.x, z - hill.y).length() / hill.z
		h += hill.w * exp(-d * d * 1.6)
	h = lerpf(clampf(h, 0.2, 1.4), h, smoothstep(1.5, 9.0, to_road))
	for place: Vector2 in places:
		h = lerpf(1.0, h, smoothstep(17.0, 25.0, p.distance_to(place)))
	var bed := lerpf(-1.0, -2.8, smoothstep(4.0, 7.0, to_road))
	h = lerpf(bed, h, smoothstep(2.5, 9.0, absf(x - river_x(z))))
	for plateau: Array in level["plateaus"]:
		h = lerpf(h, plateau[0].w, _lift(p, plateau))
	return castle.height(p, h, to_road) if castle else h


## Zu jedem Dorf gehoeren zwei Felder abseits der Wege.
func _lay_fields() -> void:
	for at in places:
		var found := 0
		for i in 12:
			var mid := at + Vector2.from_angle(i * TAU / 12.0 + 0.3) * 25.0
			var rect := Rect2(mid - Vector2(7, 5), Vector2(14, 10))
			if found >= 2 or road_dist(mid) < 11.0 or on_plateau(mid, 9.0) or on_plateau(at) or absf(mid.x - river_x(mid.y)) < 19.0:
				continue
			if fields.any(func(f: Rect2) -> bool: return f.grow(1.0).intersects(rect)):
				continue
			fields.append(rect)
			found += 1


func _in_field(p: Vector2) -> bool:
	return fields.any(func(f: Rect2) -> bool: return f.has_point(p))


## 1 auf dem Plateau, 0 im Tal, auf den Rampen gleichmaessig dazwischen.
func _lift(p: Vector2, plateau: Array) -> float:
	var v: Vector4 = plateau[0]
	var d := p - Vector2(v.x, v.y)
	if d.length() > v.z + RAMP + 6.0:
		return 0.0
	var wobble := _noise.get_noise_2d(p.x * 4.0, p.y * 4.0) * 1.0
	for dir: Vector2 in plateau[1]:
		# Vor einer Rampe keine Ausbuchtung, sonst entsteht dort eine Stufe
		if d.dot(dir) > 0.0:
			wobble = lerpf(wobble, 1.0, 1.0 - smoothstep(4.5, 4.5 + EDGE, absf(d.cross(dir))))
	var lift := 1.0 - smoothstep(0.0, EDGE, d.length() - v.z + wobble)
	for dir: Vector2 in plateau[1]:
		var along := d.dot(dir)
		if along > 0.0:
			var side := 1.0 - smoothstep(4.5, 4.5 + EDGE, absf(d.cross(dir)))
			lift = maxf(lift, side * clampf(1.0 - (along - v.z + 2.0) / RAMP, 0.0, 1.0))
	return lift


func on_plateau(p: Vector2, margin := 0.0) -> bool:
	if castle and castle.dist(p) < 12.0 + margin:
		return true
	for plateau: Array in level["plateaus"]:
		if p.distance_to(Vector2(plateau[0].x, plateau[0].y)) < plateau[0].z + margin:
			return true
	return false


## Sperrt den Boden unter einem Gebaeude.
func block(p: Vector2, radius: float) -> void:
	var c := cell_of(p)
	for z in range(-2, 3):
		for x in range(-2, 3):
			var q := c + Vector2i(x, z)
			if grid.is_in_boundsv(q) and cell_pos(q).distance_to(p) < radius:
				grid.set_point_solid(q)
				if outer.is_in_boundsv(q):
					outer.set_point_solid(q)
				if meadow.is_in_boundsv(q):
					meadow.set_point_solid(q)


## Wenn alle Doerfer stehen: zweites Wegenetz, das um sie herumfuehrt.
func seal() -> void:
	for net: AStarGrid2D in [outer, meadow]:
		net.region = grid.region
		net.cell_size = grid.cell_size
		net.diagonal_mode = grid.diagonal_mode
		net.update()
	for z in N:
		for x in N:
			var c := Vector2i(x, z)
			if grid.is_point_solid(c) or yard(cell_pos(c)) != Vector3.ZERO:
				outer.set_point_solid(c)
				meadow.set_point_solid(c)
			elif _forest[z * N + x] == 1:
				meadow.set_point_solid(c)


## Das Dorf, in dessen Zaun dieser Ort liegt, sonst Vector3.ZERO.
func yard(p: Vector2) -> Vector3:
	for y in yards:
		if p.distance_to(Vector2(y.x, y.y)) < y.z:
			return y
	return Vector3.ZERO


## Orte in einem Dorf werden vor den Zaun verlegt, auf die Seite, von der jemand kommt.
func outside(p: Vector2, from := Vector2.INF) -> Vector2:
	var y := yard(p)
	if y == Vector3.ZERO:
		return p
	var mid := Vector2(y.x, y.y)
	var way := p - mid
	if from != Vector2.INF and way.length() < y.z * 0.6 and from.distance_to(mid) > 1.0:
		way = from - mid
	if way.length() < 0.1:
		way = Vector2.DOWN
	for i in 48:
		var q := mid + way.normalized().rotated((i + 1) / 2 * (0.13 if i % 2 else -0.13)) * (y.z + 1.6)
		if open(q):
			return q
	return p


## Darf ein Trupp hier stehen? Innerhalb der Zaeune nur Anfuehrer, im Wald keine Reiter (horse).
func open(p: Vector2, inner := false, horse := false) -> bool:
	return not (meadow if horse else (grid if inner else outer)).is_point_solid(cell_of(p))


func height(x: float, z: float) -> float:
	var gx := clampf((x + HALF) / CELL, 0.0, N - 0.001)
	var gz := clampf((z + HALF) / CELL, 0.0, N - 0.001)
	var ix := int(gx)
	var iz := int(gz)
	var fx := gx - ix
	var fz := gz - iz
	var i := iz * (N + 1) + ix
	var a := heights[i]
	var c := heights[i + N + 2]
	if fx >= fz:
		var b := heights[i + 1]
		return a + (b - a) * fx + (c - b) * fz
	var d := heights[i + N + 1]
	return a + (d - a) * fz + (c - d) * fx


func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(((p + Vector2(HALF, HALF)) / CELL).floor()).clamp(Vector2i.ZERO, Vector2i(N - 1, N - 1))


func cell_pos(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * CELL - Vector2(HALF, HALF)


## Wald ist begehbar, bremst und verbirgt Trupps.
func in_forest(p: Vector2) -> bool:
	var c := cell_of(p)
	return _forest[c.y * N + c.x] == 1


func on_road(p: Vector2) -> bool:
	var c := cell_of(p)
	return _road[c.y * (N + 1) + c.x] < 2.4


## Steht jemand in einer der Nebelbaenke?
func in_fog(p: Vector2) -> bool:
	for bank: Vector3 in level.get("fog", []):
		if p.distance_to(Vector2(bank.x, bank.y)) < bank.z:
			return true
	return false


## Haelt etwas diesen Trupp auf dem naechsten Schritt auf: ein geschlossenes Tor oder eine Barrikade?
func bars(s: Squad, to: Vector2) -> bool:
	return (castle and castle.bars(s, to)) or hurdles.any(func(t: Trap) -> bool: return t.bars(s, to))


func walkable(p: Vector2) -> bool:
	return not grid.is_point_solid(cell_of(p))


## Weg von a nach b. Ist b unerreichbar, geht es so nah wie moeglich heran.
## Nur Anfuehrer duerfen durch Doerfer (inner), alle anderen gehen aussen herum.
func find_path(a: Vector2, b: Vector2, inner := true, horse := false) -> PackedVector2Array:
	var out := PackedVector2Array()
	if not inner:
		b = outside(b, a)
		if yard(a) != Vector3.ZERO:
			a = outside(a)
			out.append(a)
	if open(b, inner, horse) and _clear(a, b, inner, horse):
		out.append(b)
		return out
	var cells := (meadow if horse else (grid if inner else outer)).get_id_path(cell_of(a), cell_of(b), true)
	if cells.is_empty():
		return out
	var pts := PackedVector2Array()
	for c in cells:
		pts.append(cell_pos(c))
	if cells[-1] == cell_of(b) and open(b, inner, horse):
		pts[-1] = b
	var from := a
	var i := 0
	while i < pts.size():
		var k := i
		while k + 1 < pts.size() and from.distance_to(pts[k + 1]) < 45.0 and _clear(from, pts[k + 1], inner, horse):
			k += 1
		out.append(pts[k])
		from = pts[k]
		i = k + 1
	return out


func _clear(a: Vector2, b: Vector2, inner := true, horse := false) -> bool:
	var side := (b - a).normalized().orthogonal() * 1.2
	# Fuehrt der Weg nur an einem Wald vorbei, nicht mitten hindurch abkuerzen
	var skirt := not in_forest(a) and not in_forest(b)
	var steps := maxi(1, int(a.distance_to(b) / 0.8))
	for i in range(1, steps + 1):
		var p := a.lerp(b, float(i) / steps)
		if not open(p, inner, horse) or not open(p + side, inner, horse) or not open(p - side, inner, horse):
			return false
		if skirt and in_forest(p):
			return false
	return true


## Trifft einen Sichtstrahl mit dem Gelaende. Vector3.INF, wenn er daneben geht.
func hit(origin: Vector3, dir: Vector3) -> Vector3:
	var prev := 0.0
	var t := 0.0
	while t < 420.0:
		var p := origin + dir * t
		if p.y < 14.0 and p.y < height(p.x, p.z):
			for i in 10:
				var mid := (prev + t) / 2.0
				var q := origin + dir * mid
				if q.y < height(q.x, q.z):
					t = mid
				else:
					prev = mid
			p = origin + dir * t
			return p if absf(p.x) < HALF and absf(p.z) < HALF else Vector3.INF
		prev = t
		t += 0.6
	return Vector3.INF


func _build_ground() -> void:
	map_image = Image.create(N, N, false, Image.FORMAT_RGB8)
	var flat := Image.create(N, N, false, Image.FORMAT_RGB8)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/ground.gdshader")
	var floor_map := Image.create_empty(N, N, false, Image.FORMAT_L8)
	for i in N * N:
		if _forest[i]:
			floor_map.set_pixel(i % N, i / N, Color.WHITE)
	mat.set_shader_parameter("wood", ImageTexture.create_from_image(floor_map))
	var w := N / CHUNKS
	for cz in CHUNKS:
		for cx in CHUNKS:
			var kit := MeshKit.new()
			for z in range(cz * w, (cz + 1) * w):
				for x in range(cx * w, (cx + 1) * w):
					var a := _corner(x, z)
					var b := _corner(x + 1, z)
					var c := _corner(x + 1, z + 1)
					var d := _corner(x, z + 1)
					var road := _road[z * (N + 1) + x] < 2.0
					var col := _tint(a, b, c, road)
					if _rocky(x, z):
						_carve(kit, x, z, road)
					else:
						kit.tri(a, b, c, col)
						kit.tri(a, c, d, _tint(a, c, d, road))
					flat.set_pixel(x, z, col if (c - a).cross(b - a).normalized().y > 0.9 else _tint(a, Vector3(b.x, a.y, b.z), Vector3(c.x, a.y, c.z), road))
					var spot := Color("4a8396") if a.y < WATER else col
					if in_fog(Vector2(a.x, a.z)):
						spot = spot.lerp(Color("e6f0f3"), 0.6)
					map_image.set_pixel(x, z, spot)
			var m := MeshInstance3D.new()
			m.mesh = kit.build(mat)
			# Die Steilhaenge sollen Schatten werfen
			add_child(m)
	mat.set_shader_parameter("ground_map", ImageTexture.create_from_image(flat))
	mat.set_shader_parameter("size", float(SIZE))
	mat.set_shader_parameter("cell", float(CELL))
	mat.set_shader_parameter("snow", snow)


## Liegt hier oder gleich daneben ein Steilhang? Dort ist das Gelaende feiner unterteilt.
func _rocky(x: int, z: int) -> bool:
	if castle or x < 1 or z < 1 or x > N - 2 or z > N - 2:
		return false
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if _cliff[(z + dz) * N + x + dx] & 1:
				return true
	return false


## Unterteilt ein Feld, damit Felskanten rund statt gezackt verlaufen. An der Grenze zu groben
## Feldern bleiben die Punkte auf deren Kante, sonst entstuenden Loecher.
func _carve(kit: MeshKit, x: int, z: int, road: bool) -> void:
	var pts: Array[Vector3] = []
	var free := [_rocky(x, z - 1), _rocky(x + 1, z), _rocky(x, z + 1), _rocky(x - 1, z)]
	for j in PARTS + 1:
		for i in PARTS + 1:
			var p := Vector2(x + float(i) / PARTS, z + float(j) / PARTS) * CELL - Vector2(HALF, HALF)
			var rim: bool = (j == 0 and not free[0]) or (i == PARTS and not free[1]) or (j == PARTS and not free[2]) or (i == 0 and not free[3])
			var corner := i % PARTS == 0 and j % PARTS == 0
			var h := height(p.x, p.y) if rim or corner else _shape(p.x, p.y, road_dist(p))
			pts.append(Vector3(p.x, h, p.y))
	for j in PARTS:
		for i in PARTS:
			var a := pts[j * (PARTS + 1) + i]
			var b := pts[j * (PARTS + 1) + i + 1]
			var c := pts[(j + 1) * (PARTS + 1) + i + 1]
			var d := pts[(j + 1) * (PARTS + 1) + i]
			kit.tri(a, b, c, _tint(a, b, c, road))
			kit.tri(a, c, d, _tint(a, c, d, road))


func _corner(x: int, z: int) -> Vector3:
	return Vector3(x * CELL - HALF, heights[z * (N + 1) + x], z * CELL - HALF)


func _tint(a: Vector3, b: Vector3, c: Vector3, road: bool) -> Color:
	var p := (a + b + c) / 3.0
	var up := (c - a).cross(b - a).normalized().y
	var speck := fposmod(sin(p.x * 12.9 + p.z * 78.2) * 43758.5, 1.0)
	var col := Color("5a9a68").lerp(Color("93b765"), clampf(_noise.get_noise_2d(p.x * 2.0, p.z * 2.0) + 0.4, 0.0, 1.0))
	col = col.lerp(Color("a9bd8a"), clampf((p.y - 2.5) / 5.0, 0.0, 0.45))
	var flat := Vector2(p.x, p.z)
	for at in places:
		# Festgetretener Boden macht das Dorf auch von weit oben erkennbar
		if flat.distance_to(at) < 14.0:
			col = Color("b39a68")
	if _in_field(flat):
		col = [Color("d6b24a"), Color("a9853f"), Color("c9a545")][posmod(floori(p.z / CELL), 3)]
	if road:
		col = Color("c2a873")
	if snow:
		# Wege und Dorfplaetze sind freigetreten, auf Steilhaengen haelt der Schnee nicht
		var trodden := road or col == Color("b39a68")
		col = col.lerp(Color("b2c3dc"), 0.35 if trodden else (0.72 if _in_field(flat) else 0.92))
	var edge := _cliff_at(flat)
	if edge & 1 and up < 0.9:
		# Felswand: unten dunkel, zur Kante hin heller, damit man Hoehen sofort erkennt
		col = Color("5d4f5e").lerp(Color("a08a80"), clampf((p.y - 0.5) / 6.0, 0.0, 1.0))
	elif up < 0.75:
		col = Color("837f93")
	elif edge & 2:
		col = col.lerp(Color("e6dca0"), 0.3)
	if p.y < -0.3:
		col = Color("bda878") if p.y > -1.3 else Color("6d7a5c")
	if castle:
		col = castle.tint(p, col, road)
	return col.darkened(speck * 0.09)


func _build_water() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(SIZE, SIZE)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/water.gdshader")
	var bed := Image.create_empty(N + 1, N + 1, false, Image.FORMAT_L8)
	for z in N + 1:
		for x in N + 1:
			var g := clampf(1.0 - (WATER - heights[z * (N + 1) + x]) / 2.0, 0.0, 1.0)
			bed.set_pixel(x, z, Color(g, g, g))
	mat.set_shader_parameter("bed", ImageTexture.create_from_image(bed))
	plane.material = mat
	var m := MeshInstance3D.new()
	m.mesh = plane
	m.position.y = WATER
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## Grasbueschel und Blumen auf freiem Boden, in lockeren Flecken.
func _build_greens() -> void:
	var tuft := MeshKit.new()
	for i in 5:
		var a := i * TAU / 5.0
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(out.z, 0, -out.x) * 0.07
		var foot := out * 0.1
		tuft.tri(foot - side, foot + out * 0.2 + Vector3(0, 0.42 + 0.12 * (i % 3), 0), foot + side, Color.WHITE)
	var bloom := MeshKit.new()
	for i in 3:
		var a := i * TAU / 3.0 + 0.4
		var at := Vector3(sin(a) * 0.24, 0, cos(a) * 0.24)
		var top := at + Vector3(0, 0.34 + 0.08 * i, 0)
		bloom.tri(at - Vector3(0.03, 0, 0), top, at + Vector3(0.03, 0, 0), Color(0.35, 0.55, 0.3))
		for k in 5:
			var b := k * TAU / 5.0
			var c := (k + 0.8) * TAU / 5.0
			bloom.tri(top, top + Vector3(sin(b), 0.25, cos(b)) * 0.15, top + Vector3(sin(c), 0.25, cos(c)) * 0.15, Color.WHITE)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/grass.gdshader")
	var meshes: Array[Mesh] = [tuft.build(mat), bloom.build(mat)]
	var rng := RandomNumberGenerator.new()
	rng.seed = level["seed"] + 91
	var chunks := {}
	var w := SIZE / CHUNKS
	for i in GREENS:
		var p := Vector2(rng.randf_range(4.0 - HALF, HALF - 4.0), rng.randf_range(4.0 - HALF, HALF - 4.0))
		var h := height(p.x, p.y)
		var patch := _noise.get_noise_2d(p.x * 2.6 + 90.0, p.y * 2.6)
		var skip := patch < -0.05 and rng.randf() < 0.75
		if skip or h < -0.2 or near_road(p, 2.6) or _in_field(p) or is_cliff(p) or (castle and castle.inside(p)):
			continue
		if places.any(func(v: Vector2) -> bool: return p.distance_to(v) < 16.0):
			continue
		var flower := not snow and patch > 0.12 and rng.randf() < 0.3
		var s := rng.randf_range(0.8, 1.5)
		var tone := Color("5f9a4f").lerp(Color("a9c25c"), rng.randf())
		if flower:
			tone = [Color("f4f0ff"), Color("ffd45c"), Color("d58bff"), Color("ff8fa8")][posmod(int(patch * 40.0) + int(p.x / 14.0), 4)]
		elif snow:
			tone = Color("a9bccb").lerp(Color("dfe9f5"), rng.randf())
		var key := Vector3i(int((p.x + HALF) / w), int((p.y + HALF) / w), int(flower))
		chunks.get_or_add(key, []).append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(p.x, h - 0.02, p.y)), tone])
	for key: Vector3i in chunks:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes[key.z]
		mm.instance_count = chunks[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, chunks[key][i][0])
			mm.set_instance_color(i, chunks[key][i][1])
		greens.append(mm)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func near_road(p: Vector2, far: float) -> bool:
	var c := cell_of(p)
	return _road[c.y * (N + 1) + c.x] < far


## Waelder sind geschlossene Flaechen mit klarem Rand: keine Loecher, keine einzelnen Baumreste.
## Lichtungen bleiben nur, wenn sie gross genug sind, um sie als solche zu erkennen.
func _plan_forest() -> void:
	var may := PackedByteArray() # hier darf Wald stehen
	var never := PackedByteArray() # hier auch dann nicht, wenn rundherum Wald ist
	_forest.resize(N * N)
	may.resize(N * N)
	never.resize(N * N)
	for z in N:
		for x in N:
			var i := z * N + x
			var p := cell_pos(Vector2i(x, z))
			var bare := _road[z * (N + 1) + x] < 5.5 or p.distance_to(start) < 14.0 or _in_field(p) or on_plateau(p, 4.0) or x < 1 or z < 1 or x > N - 2 or z > N - 2
			if bare or places.any(func(v: Vector2) -> bool: return p.distance_to(v) < 18.0) or (castle and castle.inside(p)):
				never[i] = 1
				continue
			if height(p.x, p.y) < 0.1 or grid.is_point_solid(Vector2i(x, z)):
				continue
			may[i] = 1
			var wood := _noise.get_noise_2d(p.x + 300.0, p.y) > 0.2
			for grove: Vector3 in level["groves"]:
				wood = wood or p.distance_to(Vector2(grove.x, grove.y)) < grove.z * 1.2
			_forest[i] = int(wood)
	# Schmale Luecken schliessen, danach duenne Auslaeufer abschneiden
	_grow(1, 3)
	_grow(0, 3)
	_grow(0, 2)
	_grow(1, 2)
	for i in N * N:
		_forest[i] &= may[i]
	_drop_patches(1, GROVE, never)
	_drop_patches(0, GLADE, never)


## Weitet alle Felder mit dem Wert what um reach Felder aus.
func _grow(what: int, reach: int) -> void:
	var old := _forest.duplicate()
	for z in N:
		for x in N:
			var i := z * N + x
			if old[i] != what or not ((x > 0 and old[i - 1] != what) or (x < N - 1 and old[i + 1] != what) or (z > 0 and old[i - N] != what) or (z < N - 1 and old[i + N] != what)):
				continue
			for dz in range(maxi(-reach, -z), mini(reach, N - 1 - z) + 1):
				for dx in range(maxi(-reach, -x), mini(reach, N - 1 - x) + 1):
					if dx * dx + dz * dz <= reach * reach + 1:
						_forest[i + dz * N + dx] = what


## Zusammenhaengende Flaechen mit dem Wert what, die kleiner als least sind, wechseln ihren Wert.
## Wege, Felder und Doerfer (never) werden dabei nie zu Wald.
func _drop_patches(what: int, least: int, never: PackedByteArray) -> void:
	var seen := PackedByteArray()
	seen.resize(N * N)
	for first in N * N:
		if seen[first] or _forest[first] != what:
			continue
		var patch := PackedInt32Array([first])
		seen[first] = 1
		var k := 0
		while k < patch.size():
			var i := patch[k]
			k += 1
			var x := i % N
			for j: int in [i - 1 if x > 0 else -1, i + 1 if x < N - 1 else -1, i - N, i + N]:
				if j >= 0 and j < N * N and not seen[j] and _forest[j] == what:
					seen[j] = 1
					patch.append(j)
		if patch.size() < least:
			for i in patch:
				_forest[i] = 0 if never[i] else 1 - what


func _build_trees() -> void:
	var frost := 0.55 if snow else 0.0
	var white := Color("f2f7fd")
	var fir := MeshKit.new()
	fir.cone(Vector3(0, 0.5, 0), 0.22, 0.16, 1.0, 5, Color("6b4d31"))
	fir.cone(Vector3(0, 2.0, 0), 1.25, 0.0, 2.4, 6, Color("2f6f62").lerp(white, frost * 0.6))
	fir.cone(Vector3(0, 3.3, 0), 0.9, 0.0, 2.0, 6, Color("44917c").lerp(white, frost * 1.4))
	var oak := MeshKit.new()
	oak.cone(Vector3(0, 0.7, 0), 0.26, 0.2, 1.4, 5, Color("6b4d31"))
	var ball := SphereMesh.new()
	ball.radius = 1.25
	ball.height = 2.2
	ball.radial_segments = 6
	ball.rings = 3
	oak.add(ball, Transform3D(Basis(), Vector3(0, 2.3, 0)), Color.WHITE)
	tree_material.shader = load("res://scripts/tree.gdshader")
	var chunks := {} # Vector3i(Teil x, Teil z, Baumart) -> Lagen
	var w := N / CHUNKS
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for z in range(1, N - 1):
		for x in range(1, N - 1):
			var cell := Vector2i(x, z)
			var p := cell_pos(cell)
			var h := height(p.x, p.y)
			if _forest[z * N + x] == 0:
				continue
			map_image.set_pixel(x, z, Color("3f6b3a").lerp(white, frost * 0.5))
			grid.set_point_weight_scale(cell, 1.7)
			# Schachbrett, damit sich die Kronen ueberall beruehren
			if (x + z) % 2 == 0 and h > -0.2 and not grid.is_point_solid(cell):
				var q := p + Vector2(rng.randf_range(-0.45, 0.45), rng.randf_range(-0.45, 0.45))
				var s := rng.randf_range(0.95, 1.3)
				var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.2), s))
				var key := Vector3i(x / w, z / w, 0 if rng.randf() < 0.6 else 1)
				chunks.get_or_add(key, []).append(Transform3D(b, Vector3(q.x, height(q.x, q.y) - 0.1, q.y)))
	var meshes: Array[Mesh] = [fir.build(tree_material), oak.build(tree_material)]
	for key: Vector3i in chunks:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes[key.z]
		mm.instance_count = chunks[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, chunks[key][i])
			# Laubbaeume in Gruen, Violett und Gold
			var shade := Color.WHITE
			if key.z == 1:
				var pick := fposmod(sin(chunks[key][i].origin.x * 0.09) * 2.0 + cos(chunks[key][i].origin.z * 0.11) + 0.37 * i, 3.0)
				shade = Color("6fa04a") if pick < 1.6 else (Color("a87cc4") if pick < 2.4 else Color("d9b04e"))
				shade = shade.lerp(white, frost)
			mm.set_instance_color(i, shade)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		add_child(node)


## Leuchtkristalle, Pilze, Ruinen, Riesenbaeume und am Kartenrand schwebende Felsen.
func _build_wonders() -> void:
	var glow := MeshKit.new()
	var solid := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = level["seed"] + 5
	var stone := Color("b4b0bf")
	var crystals := 0
	var ruins := 0
	for i in 1550:
		var p := Vector2(rng.randf_range(12.0 - HALF, HALF - 12.0), rng.randf_range(12.0 - HALF, HALF - 12.0))
		var edge := maxf(absf(p.x), absf(p.y)) > HALF - 30.0
		var wood := in_forest(p)
		if not walkable(p) or height(p.x, p.y) < 0.2 or road_dist(p) < 8.0 or on_plateau(p, 5.0) or _in_field(p) or p.distance_to(start) < 18.0:
			continue
		if places.any(func(v: Vector2) -> bool: return p.distance_to(v) < 24.0):
			continue
		var at := Vector3(p.x, height(p.x, p.y), p.y)
		if wood:
			if i % 3 == 0:
				_mushroom(glow, solid, at, rng.randf_range(0.7, 1.3))
		elif edge and i % 4 == 0:
			_floating_rock(solid, glow, at + Vector3(0, rng.randf_range(9.0, 14.0), 0), rng.randf_range(1.8, 3.4))
		elif edge and i % 4 == 1:
			_giant_tree(solid, at, rng.randf_range(0.8, 1.15))
			block(p, 1.8)
		elif crystals < 44:
			crystals += 1
			_crystals(glow, at, rng)
			block(p, 1.7)
		elif ruins < 15:
			ruins += 1
			_ruin(solid, at, rng, stone)
			block(p, 2.4)
	var shine := ShaderMaterial.new()
	shine.shader = load("res://scripts/glow.gdshader")
	for part: Array in [[solid, MeshKit.paint_material()], [glow, shine]]:
		var m := MeshInstance3D.new()
		m.mesh = part[0].build(part[1])
		add_child(m)


## Lichtscheine am Boden. Sie sind nur nachts zu sehen.
func _build_halos() -> void:
	for at in places:
		glows.append(Vector4(at.x, at.y, 17.0, 4))
	var quad := PlaneMesh.new()
	quad.size = Vector2(2, 2)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/halo.gdshader")
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = glows.size()
	for i in glows.size():
		var g := glows[i]
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(g.z, 1, g.z)), Vector3(g.x, height(g.x, g.y) + 0.45, g.y)))
		mm.set_instance_color(i, [Color("3fd8ff"), Color("a070ff"), Color("5aa0ff"), Color("40e0b8"), Color("ffb060")][int(g.w)])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _spike(kit: MeshKit, at: Vector3, r: float, tall: float, lean: Basis, color: Color) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = 0.0
	c.height = tall
	c.radial_segments = 5
	c.rings = 0
	# Jede Seite etwas anders hell, weil das Material selbst leuchtet und kein Licht annimmt
	var arr := c.get_mesh_arrays()
	var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var t := Transform3D(lean, at + lean * Vector3(0, tall * 0.42, 0))
	for i in range(0, idx.size(), 3):
		kit.tri(t * pts[idx[i]], t * pts[idx[i + 1]], t * pts[idx[i + 2]], color.darkened(0.34 * absf(sin(i * 1.3))))


func _crystals(kit: MeshKit, at: Vector3, rng: RandomNumberGenerator) -> void:
	var pick := rng.randi() % 3
	var tone: Color = [Color("4fe4f5"), Color("a97dff"), Color("6fbcff")][pick]
	glows.append(Vector4(at.x, at.z, 6.5, pick))
	for i in 5:
		var a := i * TAU / 4.0 + rng.randf()
		var out := Vector3(sin(a), 0, cos(a)) * (0.0 if i == 0 else 0.7)
		var lean := Basis(Vector3(cos(a), 0, -sin(a)), 0.0 if i == 0 else 0.45)
		_spike(kit, at + out, 0.45 if i == 0 else 0.3, rng.randf_range(2.6, 3.4) if i == 0 else rng.randf_range(1.2, 2.0), lean, tone)


func _mushroom(glow: MeshKit, solid: MeshKit, at: Vector3, s: float) -> void:
	if glows.size() < 300:
		glows.append(Vector4(at.x, at.z, 3.6, 3))
	solid.cone(at + Vector3(0, 0.4 * s, 0), 0.16 * s, 0.11 * s, 0.9 * s, 5, Color("e8e2d0"))
	glow.cone(at + Vector3(0, 0.95 * s, 0), 0.6 * s, 0.12 * s, 0.4 * s, 7, Color("6fd8c8"))


func _floating_rock(solid: MeshKit, glow: MeshKit, at: Vector3, r: float) -> void:
	solid.cone(at, r * 0.95, r, 0.5, 8, Color("dfe9f5") if snow else Color("7fb56c"))
	solid.cone(at - Vector3(0, 0.25 + r * 0.7, 0), 0.1, r * 0.95, r * 1.4, 8, Color("8a8599"))
	_spike(glow, at + Vector3(r * 0.3, 0.2, 0), 0.3, 1.6, Basis(), Color("7fe9f5"))


func _giant_tree(kit: MeshKit, at: Vector3, s: float) -> void:
	var frost := 0.6 if snow else 0.0
	kit.cone(at + Vector3(0, 3.6, 0) * s, 1.3 * s, 0.6 * s, 7.6 * s, 7, Color("7b6a78"))
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 1.7
	ball.radial_segments = 8
	ball.rings = 4
	for c: Array in [[Vector3(0, 9.0, 0), 4.0, Color("5fae9b").lerp(Color("dfe9f5"), frost)], [Vector3(2.4, 7.6, 1.0), 2.6, Color("4f9a8c").lerp(Color("dfe9f5"), frost)], [Vector3(-2.2, 7.9, -1.0), 2.7, Color("76c0a4").lerp(Color("dfe9f5"), frost)]]:
		kit.add(ball, Transform3D(Basis().scaled(Vector3.ONE * c[1] * s), at + c[0] * s), c[2])


func _ruin(kit: MeshKit, at: Vector3, rng: RandomNumberGenerator, stone: Color) -> void:
	for i in 5:
		var a := i * TAU / 6.0
		var p := Vector2(at.x + sin(a) * 2.2, at.z + cos(a) * 2.2)
		var tall := rng.randf_range(0.8, 3.6)
		var foot := Vector3(p.x, height(p.x, p.y), p.y)
		kit.cone(foot + Vector3(0, 0.15, 0), 0.62, 0.55, 0.4, 6, stone.darkened(0.15))
		kit.cone(foot + Vector3(0, tall / 2.0, 0), 0.42, 0.38, tall, 6, stone)
	kit.box(at + Vector3(0.2, 0.25, 0), Vector3(2.0, 0.5, 0.7), stone.darkened(0.08))
