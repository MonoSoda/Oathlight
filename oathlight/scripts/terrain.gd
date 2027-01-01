class_name Terrain
extends Node3D
## Gelaende einer Mission aus Levels: Fluss mit Furten, Wege, Waelder, Felder und Plateaus
## mit Steilhaengen und Rampen. Liefert Hoehen und Wege.

const SIZE := 403.2 # steht auch in sight.gdshaderinc und water.gdshader
const N := 252
const CHUNKS := 6
const CELL := SIZE / N
const HALF := SIZE / 2.0
const RIM := HALF - 6.5 # hier beginnt der Felswall am Rand
const ROUND := 46.0 # so rund sind die Ecken des Spielfelds
const WATER := -0.7
const DEEP := -1.25
const EDGE := 2.6 # Breite der Steilhaenge
const RAMP := 16.0
const GROVE := 70 # kleinster Wald in Feldern
const GLADE := 190 # kleinste Lichtung, rund 25 m im Durchmesser
const PLAZA := 16.5 # festgetretener Boden rund um ein Dorf, dazu die halbe Wegbreite
const WILD := 21.0 # so weit abseits der Wege beginnt dichter Wald
const PARTS := 3 # so fein sind Felder an Steilhaengen unterteilt
const GREENS := 37000 # Bueschel auf der hoechsten Grafikstufe


var level := {}
var lava: Lava # Lavarinnen mit Schleusen
var ash := false # Vulkanland: grau, verbrannt, Ascheregen
var drift: Array[Vector3] = [] # wandernde Nebelbaenke im Moor
var moor := false # Moor: gedaempfte Farben, Tuempel, kahle Baeume
var salt := false # Salzebene: hell, flach, fast ohne Gras und Baeume
var snow := false
var rain := false
var start := Vector2.ZERO
var places: Array[Vector2] = []
var fields: Array[Rect2] = []
var heights := PackedFloat32Array()
var grid := AStarGrid2D.new()
var outer := AStarGrid2D.new() # wie grid, aber ohne die Doerfer: dort duerfen nur Anfuehrer hinein
var meadow := AStarGrid2D.new() # wie outer, aber ohne Wald: fuer Reiter
var broad: AStarGrid2D # wie outer, macht aber einen Bogen um jeden Baum: fuer alles fahrbare Geraet
var _peaks: Array[Vector4] = [] # Berggipfel: x, z, Radius, Hoehe
var looks := {} # Dorf -> besondere Bauweise
var yards: Array[Vector3] = [] # Doerfer mit Zaun: x, z, Radius
var homes: Array[Vector3] = [] # eigene Doerfer, in denen noch kein Anfuehrer wohnt
var tree_material := ShaderMaterial.new()
var _shade_material := ShaderMaterial.new()
var _grass := 1.0
var _thin := 0 # wie weit die Halme gerade gelichtet sind, 0 bis 32
var greens: Array[MultiMesh] = [] # Gras und Blumen, Gfx zeigt je nach Stufe mehr oder weniger davon
var _forest := PackedByteArray()
var _woods := PackedInt32Array() # Nummer des zusammenhaengenden Waldes je Feld, 0 = kein Wald
var map_image: Image # Vogelperspektive fuer die Uebersichtskarte
var glows: Array[Vector4] = [] # Orte, die nachts leuchten: x, z, Radius, Farbton
var _cliff := PackedByteArray() # 1 = Steilhang, 2 = Rand der Hochflaeche, 4 = Steilhang in der Naehe
var _road := PackedFloat32Array()
var _worn := PackedFloat32Array() # wie _road, aber mit Ausbuchtungen und Plaetzen: so weit reicht der festgetretene Boden
var _loners: Array = [] # frei stehende Baeume: [MultiMesh, Nummer, Ort, Deckkraft]
var _noise := FastNoiseLite.new()
var castle: Castle # nur im Wellenmodus
var rampart: Rampart # Aussenposten mit Pfahlzaun
var bridges: Array[Bridge] = []
var fords: Array[Ford] = []
var _lands: Array = [] # Bodenstuecke: [MeshInstance3D, Netz im Original]
var _tops := PackedFloat32Array() # Hoehe der Stufen in der Kloetzchenwelt, sonst leer
var _sprigs: Array[Mesh] = [] # Bewuchs im Original, in der Reihenfolge von _build_greens
var _green_kinds := PackedInt32Array()
var _shades: Array = [] # Schattenformen der Baeume: [MultiMesh, Baumart]
var _crowns := {} # Baeume der Pakete


var sliced := false # macht Pausen beim Bauen, siehe build
var progress := Callable() # bekommt den Fortschritt von 0 bis 1
var _since := 0


## Nach 20 Millisekunden Arbeit ein Bild zeichnen lassen. Ohne sliced wartet hier nichts.
func _breath(part: float) -> void:
	if not sliced or Time.get_ticks_msec() - _since < 20:
		return
	if progress.is_valid():
		progress.call(part)
	await get_tree().process_frame
	_since = Time.get_ticks_msec()


func _ready() -> void:
	if not sliced:
		build() # laeuft ohne Pause durch


## Baut die Karte. Mit sliced in kleinen Haeppchen, damit sich der Ladebildschirm bewegt.
func build() -> void:
	level = Levels.now()
	start = level["start"]
	snow = level.get("snow", false)
	rain = level.get("rain", false)
	ash = level.get("ash", false)
	RenderingServer.global_shader_parameter_set("ash", float(ash))
	RenderingServer.global_shader_parameter_set("frost", float(snow))
	salt = level.get("salt", false)
	moor = level.has("ponds")
	RenderingServer.global_shader_parameter_set("moor", float(moor))
	RenderingServer.global_shader_parameter_set("salt", float(salt))
	for place: Dictionary in level["places"].values():
		places.append(place["at"])
		if place.has("style"):
			looks[place["at"]] = place["style"]
	if level.get("castle", false):
		castle = Castle.new(self)
		add_child(castle)
	if level.has("rampart"):
		rampart = Rampart.new(self, level["rampart"])
		add_child(rampart)
	_lay_fields()
	_noise.seed = level["seed"]
	_noise.frequency = 0.03
	_plan_rims()
	heights.resize((N + 1) * (N + 1))
	_road.resize((N + 1) * (N + 1))
	for z in N + 1:
		await _breath(0.25 * z / N)
		for x in N + 1:
			_road[z * (N + 1) + x] = road_dist(Vector2(x * CELL - HALF, z * CELL - HALF))
			heights[z * (N + 1) + x] = _shape(x * CELL - HALF, z * CELL - HALF, _road[z * (N + 1) + x])
	grid.region = Rect2i(0, 0, N, N)
	grid.cell_size = Vector2(CELL, CELL)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for z in N:
		await _breath(0.25 + 0.1 * z / N)
		for x in N:
			var p := cell_pos(Vector2i(x, z))
			var slope := absf(height(p.x + 0.8, p.y) - height(p.x - 0.8, p.y)) + absf(height(p.x, p.y + 0.8) - height(p.x, p.y - 0.8))
			var border := x < 2 or z < 2 or x > N - 3 or z > N - 3
			if border or height(p.x, p.y) < DEEP or slope > 2.6 or (beyond(p) > 0.0 and (castle == null or wall(p) > 0.7)):
				grid.set_point_solid(Vector2i(x, z))
	await _mark_cliffs()
	await _breath(0.38)
	_weigh_trails()
	await _breath(0.39)
	_plan_peaks()
	_plan_biomes()
	await _breath(0.41)
	await _plan_forest()
	await _breath(0.60)
	await _plan_ways()
	await _breath(0.65)
	await _build_ground()
	await _breath(0.88)
	_build_water()
	_build_ends()
	_build_trees()
	await _breath(0.90)
	await _build_greens()
	await _breath(0.93)
	_build_wonders()
	await _breath(0.95)
	_build_loners()
	await _breath(0.96)
	_build_crops()
	_groves.append_array(outland.plant(_edge_trees, _tree_meshes[0]))
	_edge_trees.clear()
	if salt:
		_build_salt()
	if castle:
		castle.build()
	if rampart:
		rampart.build()
	for z: float in level.get("bridges", []):
		var b := Bridge.new()
		add_child(b)
		b.setup(self, z)
		bridges.append(b)
	for at: Vector4 in _ford_spots():
		var f := Ford.new()
		add_child(f)
		f.setup(self, at)
		fords.append(f)
	if level.has("lava"):
		_build_volcano()
		_shut_volcano()
		lava = Lava.new(self)
		add_child(lava)
		lava.build()
	await _breath(0.98)
	_build_halos()


## Kann man von a nach b gehen, oder liegt Lava dazwischen?
func linked(a: Vector2, b: Vector2) -> bool:
	return lava == null or lava.land(a) == lava.land(b)


func lava_dist(p: Vector2) -> float:
	return _line_dist(p, Lava.lines(level["lava"])) if level.has("lava") else INF


## Hoehe des Vulkans ueber dem Boden, p vom Berg aus gemessen. Der Kamm ist zerklueftet, vorn hat der Krater eine
## Scharte, aus der eine Rinne bis zum Fuss laeuft.
func _slope_of(p: Vector2) -> float:
	var r: float = level["volcano"].z
	var u := p.length() / r
	var way := p.angle()
	# Rippen und Schluchten laufen vom Kamm zum Fuss auseinander
	var rib := sin(way * 9.0 + 1.6 * sin(way * 2.0 + 0.7) + u * 1.5) * 0.6 + sin(way * 17.0 + u * 3.0) * 0.4
	var lump := _noise.get_noise_2d(p.x * 5.0 + 300.0, p.y * 5.0)
	var slope := clampf((1.04 - u) / 0.84, 0.0, 1.0)
	var h := r * 0.92 * pow(slope, 1.55) + r * (0.055 * rib + 0.10 * lump) * smoothstep(0.0, 0.25, slope) * smoothstep(0.10, 0.26, u) - 1.4 * smoothstep(0.92, 1.04, u)
	if u < PIT:
		h = minf(h, lerpf(_pool() - 1.0, r * 0.92, smoothstep(PIT * 0.72, PIT, u)))
	if p.y > 0.0:
		var side := absf(p.x - _gully(p.y))
		var deep := _bed(p.y)
		h = lerpf(minf(h, deep - 0.6), h, smoothstep(GULLY, GULLY + 3.4, side))
		# Erstarrte Raender links und rechts des Stroms
		h += 1.3 * smoothstep(GULLY + 0.5, GULLY + 2.4, side) * (1.0 - smoothstep(GULLY + 2.4, GULLY + 5.5, side)) * smoothstep(0.24, 0.34, u) * (1.0 - smoothstep(0.8, 1.0, u))
	return h


## Spiegel des Lavasees im Krater.
func _pool() -> float:
	return level["volcano"].z * 0.74


## Seitliche Lage der Rinne, z Meter vor der Mitte des Bergs. Am Fuss trifft sie den Stamm der Lava.
func _gully(z: float) -> float:
	var v: Vector3 = level["volcano"]
	var stem: Array = level["lava"]["stem"][0]
	var foot: float = lerpf(stem[0].x, stem[1].x, (v.y + z - stem[0].y) / (stem[1].y - stem[0].y)) - v.x
	return lerpf(sin(z * 0.30) * 1.7, foot, smoothstep(v.z * 0.55, v.z * 0.98, z))


## Hoehe der Lava in der Rinne: vom See ueber die Scharte steil hinab, unten flach in den Stamm.
func _bed(z: float) -> float:
	var r: float = level["volcano"].z
	var low := Lava.FLOOR + 0.62 + 1.0 # ueber dem Sockel des Bergs
	var u := clampf((z / r - 0.20) / 0.78, 0.0, 1.0)
	return lerpf(low, _pool() + 0.3, pow(1.0 - u, 1.45))


const PIT := 0.24 # Halbmesser des Kraters im Verhaeltnis zum Berg
const GULLY := 4.4 # halbe Breite der Rinne


## Der Vulkan am Kartenrand. Aus seinem Krater laeuft der Stamm der Lava.
func _build_volcano() -> void:
	var v: Vector3 = level["volcano"]
	var kit := MeshKit.new()
	var rock := Color("4c4149")
	var base := Vector3(v.x, -1.0, v.y)
	_fell(Vector2(v.x, v.y), v.z + 3.0)
	const AROUND := 84
	var rings: Array[float] = [0.0, 0.10, 0.17, 0.21, 0.24, 0.28, 0.34, 0.41, 0.49, 0.58, 0.68, 0.79, 0.90, 1.0, 1.06]
	var spot := func(i: int, k: int) -> Vector3:
		var way := k * TAU / AROUND + (0.5 * TAU / AROUND if i % 2 else 0.0)
		var p := Vector2.from_angle(way) * rings[i] * v.z
		return base + Vector3(p.x, _slope_of(p), p.y)
	for i in rings.size() - 1:
		for k in AROUND:
			var a: Vector3 = spot.call(i, k)
			var b: Vector3 = spot.call(i, k + 1)
			var c: Vector3 = spot.call(i + 1, k)
			var d: Vector3 = spot.call(i + 1, k + 1)
			for t: Array in ([[a, c, b], [b, c, d]] if i % 2 == 0 else [[a, c, d], [a, d, b]]):
				var mid: Vector3 = (t[0] + t[1] + t[2]) / 3.0 - base
				var p := Vector2(mid.x, mid.z)
				var up := mid.y / v.z
				var tone := rock.darkened(0.16).lerp(Color("6d5a5e"), clampf(up * 0.9 + 0.5 * _noise.get_noise_2d(p.x * 9.0, p.y * 9.0), 0.0, 1.0))
				# Nah an der Glut ist der Fels verbrannt und schimmert rot
				var near := 1.0 - smoothstep(GULLY, GULLY + 4.0, absf(p.x - _gully(p.y))) if p.y > 0.0 and p.length() < v.z * 0.95 else 0.0
				near = maxf(near, 1.0 - smoothstep(PIT * 0.8, PIT * 1.12, p.length() / v.z))
				kit.tri(t[0], t[1], t[2], tone.lerp(Color("8a3420"), near * 0.75))
	var body := MeshInstance3D.new()
	body.mesh = kit.build(MeshKit.paint_material())
	add_child(body)
	# Ein Band vom See im Krater bis in den Stamm. Es liegt ueberall auf der Sohle der Rinne
	var stem: Array = level["lava"]["stem"][0]
	var foot: float = v.z * 1.12
	var joint: float = (v.y + foot - stem[0].y) * stem[0].distance_to(stem[1]) / (stem[1].y - stem[0].y) # Meter im Stamm, an denen das Band endet
	var from := -v.z * PIT * 0.9
	var stream := SurfaceTool.new()
	stream.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ROWS := 70
	const ACROSS := 6
	var long := 0.0
	var last := Vector3.INF
	# Rueckwaerts vom Fuss aus gemessen, damit die Schollen ohne Sprung in den Stamm treiben
	for i in ROWS + 1:
		var z := lerpf(foot, from, float(i) / ROWS)
		var lake := z < v.z * PIT * 0.85
		var y := _pool() if lake else _bed(z) if z < v.z else lerpf(_bed(z), Lava.FLOOR + 0.13 + 0.36 + 1.0, smoothstep(v.z, foot, z))
		var x := _gully(maxf(z, 0.0))
		var half := lerpf(GULLY + 1.2, Lava.WIDE, smoothstep(v.z * 0.8, v.z, z))
		if lake:
			half = maxf(GULLY + 1.2 if z > 0.0 else 0.4, sqrt(maxf(0.0, pow(v.z * PIT * 0.92, 2.0) - z * z)))
			x *= smoothstep(0.0, v.z * PIT, z)
		var here := Vector3(x, y, z)
		if last != Vector3.INF:
			long += here.distance_to(last)
		last = here
		for k in ACROSS + 1:
			var u := float(k) / ACROSS
			stream.set_uv(Vector2(u, joint - long))
			stream.set_normal(Vector3.UP)
			stream.add_vertex(base + here + Vector3((u * 2.0 - 1.0) * half, 0, 0))
	for i in ROWS:
		for k in ACROSS:
			for q: int in [0, 1, ACROSS + 1, 1, ACROSS + 2, ACROSS + 1]:
				stream.add_index(i * (ACROSS + 1) + k + q)
	var molten := ShaderMaterial.new()
	molten.shader = load("res://scripts/lava.gdshader")
	var fall := MeshInstance3D.new()
	fall.mesh = stream.commit()
	fall.material_override = molten
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fall)
	_plume(base + Vector3(0, _pool() + 2.0, 0), v.z * PIT)


## Rauch und Funken ueber dem Krater.
func _plume(at: Vector3, wide: float) -> void:
	for sparks: bool in [false, true]:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.vertex_color_use_as_albedo = true
		var ball := SphereMesh.new()
		ball.radius = 0.22 if sparks else 2.6
		ball.height = ball.radius * 2.0
		ball.radial_segments = 4 if sparks else 8
		ball.rings = 2 if sparks else 4
		ball.material = m
		var p := CPUParticles3D.new()
		p.mesh = ball
		p.amount = 14 if sparks else 16
		p.lifetime = 2.4 if sparks else 9.0
		p.preprocess = p.lifetime
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = wide * 0.5
		p.direction = Vector3(0.25, 1, 0)
		p.spread = 28.0 if sparks else 9.0
		p.gravity = Vector3(0, -5.0, 0) if sparks else Vector3(0.35, 0.1, 0)
		p.initial_velocity_min = 7.0 if sparks else 2.4
		p.initial_velocity_max = 12.0 if sparks else 3.6
		p.scale_amount_min = 0.7
		p.scale_amount_max = 1.5
		var fade := Gradient.new()
		fade.colors = PackedColorArray([Color(1.0, 0.8, 0.3), Color(1.0, 0.35, 0.08, 0.0)] if sparks else [Color(0.42, 0.24, 0.22, 0.0), Color(0.24, 0.20, 0.24, 0.5), Color(0.22, 0.20, 0.25, 0.0)])
		fade.offsets = PackedFloat32Array([0.0, 1.0] if sparks else [0.0, 0.25, 1.0])
		p.color_ramp = fade
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.position = at
		add_child(p)


## Der Fels sperrt das Feld, auf dem er steht.
func _shut_volcano() -> void:
	var v: Vector3 = level["volcano"]
	var reach := ceili(v.z / CELL)
	for z in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var off := Vector2(x, z) * CELL
			var c := cell_of(Vector2(v.x, v.y) + off)
			if off.length() < v.z:
				grid.set_point_solid(c)


## Eingestuerzte Bruecke an diesem Ort oder null.
func wreck_at(p: Vector2) -> Bridge:
	for b in bridges:
		var d := p - b.at
		if not b.whole() and absf(d.dot(b.along)) < Bridge.LONG + 3.0 and absf(d.dot(b.along.orthogonal())) < Bridge.WIDE + 1.5:
			return b
	return null


## Sperrt jede Zelle, durch die ein Steilhang laeuft. Frei bleibt nur, was auf einer Rampe liegt.
func _mark_cliffs() -> void:
	_cliff.resize(N * N)
	for plateau: Array in level["plateaus"]:
		var v: Vector4 = plateau[0]
		var mid := cell_of(Vector2(v.x, v.y))
		var reach := ceili((v.z + RAMP + 8.0) / CELL)
		for z in range(maxi(0, mid.y - reach), mini(N, mid.y + reach + 1)):
			await _breath(0.36)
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
				elif low > 0.88 and d.length() > rim(plateau, d) - 3.4:
					_cliff[z * N + x] |= 2
	if castle:
		castle.mark(_cliff)
	if rampart:
		rampart.mark(_cliff)
	for z in N:
		for x in N:
			if _cliff[z * N + x] & 1:
				for dz in range(-5, 6):
					for dx in range(-5, 6):
						if x + dx >= 0 and x + dx < N and z + dz >= 0 and z + dz < N:
							_cliff[(z + dz) * N + x + dx] |= 4


## Von allein nimmt kaum jemand einen Schleichweg: Die versteckte Furt zaehlt bei der Wegsuche als Umweg.
## Wer sie nutzen will, schickt den Trupp Stueck fuer Stueck dorthin.
func _weigh_trails() -> void:
	if not level.has("trails"):
		return
	for z in N:
		for x in N:
			var p := cell_pos(Vector2i(x, z))
			if height(p.x, p.y) < -0.2 and road_dist(p) > 5.5 and trail_dist(p) < 9.0:
				grid.set_point_weight_scale(Vector2i(x, z), 7.0)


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


## Steht man hier auf derselben Hoehe wie dort, ohne dass ein Steilhang dazwischen liegt?
func level_with(mid: Vector2, p: Vector2) -> bool:
	if is_cliff(p) or absf(height(p.x, p.y) - height(mid.x, mid.y)) > 2.4:
		return false
	var steps := int(mid.distance_to(p) / 1.2)
	for i in range(1, steps):
		if is_cliff(mid.lerp(p, float(i) / steps)):
			return false
	return true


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


## Liegt hier am Fluss keine Bruecke, auch keine kaputte?
func spans(z: float) -> bool:
	return level.get("bridges", []).all(func(b: float) -> bool: return absf(z - b) > 40.0)


## Abstand zu den kurzen Wegstuecken an beiden Koepfen einer Bruecke.
func to_bridge(p: Vector2) -> float:
	var best := INF
	for z: float in level.get("bridges", []):
		var mid := Vector2(river_x(z), z)
		if p.distance_to(mid) > 50.0:
			continue
		var over := Vector2(1.0, -(river_x(z + 1.0) - river_x(z - 1.0)) / 2.0).normalized()
		for side: float in [-1.0, 1.0]:
			var on := Geometry2D.get_closest_point_to_segment(p, mid + over * side * (Bridge.LONG - 1.0), mid + over * side * (Bridge.LONG + 15.0))
			best = minf(best, p.distance_to(on))
	return best


func road_dist(p: Vector2) -> float:
	return _line_dist(p, level["roads"])


func trail_dist(p: Vector2) -> float:
	return _line_dist(p, level.get("trails", []))


func way_dist(p: Vector2) -> float:
	return minf(road_dist(p), trail_dist(p))


func _line_dist(p: Vector2, lines: Array) -> float:
	var best := INF
	for road: Array in lines:
		for i in road.size() - 1:
			best = minf(best, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, road[i], road[i + 1])))
	return sqrt(best)


func _shape(x: float, z: float, to_road: float) -> float:
	var p := Vector2(x, z)
	var h := 0.9 + _noise.get_noise_2d(x, z) * (0.7 if salt else 2.4)
	for hill: Vector4 in level["hills"]:
		var d := Vector2(x - hill.x, z - hill.y).length() / hill.z
		h += hill.w * exp(-d * d * 1.6)
	h = lerpf(clampf(h, 0.2, 1.4), h, smoothstep(1.5, 9.0, to_road))
	if h < 0.3:
		h = 0.3 - 0.4 * (1.0 - exp((h - 0.3) / 0.4)) # flache Mulden statt tiefer Loecher: die Wiese bleibt gruen
	for place: Vector2 in places:
		# Wasserdoerfer liegen knapp ueber dem Wasserspiegel
		h = lerpf(0.2 if looks.get(place, "") == "lake" else 1.0, h, smoothstep(17.0, 25.0, p.distance_to(place)))
	var near := absf(x - river_x(z))
	# Durchs Wasser geht es nur, wo eine Strasse den Fluss ohne Bruecke kreuzt. Schleichwege haben keine Furt
	var ford := to_road if near > 9.0 or spans(p.y) else INF
	var bed := lerpf(-1.0, -2.8, smoothstep(4.0, 7.0, ford))
	h = lerpf(bed, h, smoothstep(2.5, 9.0, near))
	h = _wade(p, h, to_road)
	for q: Vector3 in level.get("ponds", []):
		var rim_ := p.distance_to(Vector2(q.x, q.y)) + _noise.get_noise_2d(p.x * 3.0 + 40.0, p.y * 3.0) * 6.0
		if rim_ < q.z:
			var bank := minf(to_road, trail_dist(p) + 1.0)
			h = lerpf(h, minf(h, -1.1), (1.0 - smoothstep(q.z * 0.55, q.z, rim_)) * smoothstep(4.0, 9.0, bank))
	if level.has("lava"):
		h = lerpf(Lava.FLOOR, h, smoothstep(4.6, 9.5, lava_dist(p)))
	for plateau: Array in level["plateaus"]:
		h = lerpf(h, plateau[0].w, _lift(p, plateau))
	if rampart:
		h = rampart.height(p, h)
	return (castle.height(p, h, to_road) if castle else h) + wall(p, to_road)


## Abstand zum Rand des Spielfelds: ein Rechteck mit leicht runden Ecken, der Rand laeuft etwas unruhig.
## Unter null: im Feld. Ueber null: dahinter.
func beyond(p: Vector2) -> float:
	var q := p.abs() - Vector2.ONE * (RIM - ROUND)
	if maxf(q.x, q.y) < ROUND - 12.0 and minf(q.x, q.y) < 0.0:
		return maxf(q.x, q.y) - ROUND
	return q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - ROUND + 1.8 * _noise.get_noise_2d(p.x * 1.6 + 700.0, p.y * 1.6)


## Felswall rund um das Spielfeld, in zwei Stufen. Vorn bleibt er niedrig, damit er nichts verdeckt.
## Offen ist er nur fuer Fluesse, Lava und in der Burg fuer die drei Strassen, auf denen die Horde kommt.
func wall(p: Vector2, to_road := -1.0) -> float:
	var d := beyond(p)
	if d <= 0.0:
		return 0.0
	var tall := lerpf(8.0, 3.6, smoothstep(-0.2, 0.9, p.y / HALF)) + 1.6 * _noise.get_noise_2d(p.x * 3.0, p.y * 3.0 + 200.0)
	var h := tall * (0.6 * smoothstep(0.0, 2.4, d) + 0.4 * smoothstep(3.4, 5.6, d + 1.5 * _noise.get_noise_2d(p.x * 5.0 + 90.0, p.y * 5.0)))
	h *= smoothstep(9.0, 14.0, absf(p.x - river_x(p.y))) * smoothstep(9.5, 14.0, lava_dist(p))
	if castle:
		h *= smoothstep(13.0, 19.0, road_dist(p) if to_road < 0.0 else to_road)
	return h


## Seichter Bach vom Fluss bis zum Wasserdorf. Am Dorf wird er zu einer flachen Bucht.
## Er ist ueberall begehbar, bremst aber wie eine Furt. Strassen vor dem Dorf bleiben trocken.
func _wade(p: Vector2, h: float, to_road: float, to_trail := -1.0) -> float:
	for stream: Array in level.get("streams", []):
		var at: Vector2 = stream[0]
		var d := p - at
		var far := d.length()
		var line := _line_dist(p, [stream])
		if far > 46.0 and line > 12.0:
			continue
		var wobble := _noise.get_noise_2d(p.x * 3.0 + 70.0, p.y * 3.0) * 5.0
		var wet := 0.0
		if far > 15.0:
			wet = 1.0 - smoothstep(3.6, 7.6, line + wobble * 0.5)
		# Bucht: auf der Bachseite rund um das Dorf, auf der anderen Seite bleibt festes Land
		var facing := d.normalized().dot((stream[1] - at).normalized())
		var bay := smoothstep(-0.25, 0.25, facing) * smoothstep(17.0, 20.5, far) * (1.0 - smoothstep(27.0, 33.0, far + wobble))
		wet = maxf(wet, bay)
		if far < 40.0:
			wet *= smoothstep(4.5, 8.5, to_road)
			# Ein Schleichweg fuehrt auf einer Sandbank ans andere Ufer
			if to_trail < 0.0:
				to_trail = trail_dist(p)
			wet *= smoothstep(1.8, 4.6, to_trail + wobble * 0.35)
		if far < 24.0:
			# Dorfwasser: dasselbe Wasser wie der Bach, mit offenem Abfluss. Stege und Mitte bleiben trocken
			var way := minf(to_road, to_trail + 0.8)
			var pool := smoothstep(4.4, 6.0, far) * (1.0 - smoothstep(VillageLook.POND - 0.8, VillageLook.POND + 1.4, far + wobble * 0.3))
			var outlet := smoothstep(0.05, 0.4, facing) * smoothstep(8.0, 10.0, far)
			wet = maxf(wet, maxf(pool, outlet) * smoothstep(2.4, 4.2, way))
		h = lerpf(h, minf(h, -1.13), wet)
	return h


## Waere hier Wasser, wenn kein Weg hindurchfuehrte?
func soaked(p: Vector2) -> bool:
	return _wade(p, 1.0, 99.0, 99.0) < 0.3


## Zu jedem Dorf gehoeren zwei Felder abseits der Wege.
func _lay_fields() -> void:
	if level.get("ash", false) or level.get("salt", false):
		return # in Asche und Salz waechst kein Korn
	for at in places:
		var found := 0
		for i in 12:
			var mid := at + Vector2.from_angle(i * TAU / 12.0 + 0.3) * 25.0
			var rect := Rect2(mid - Vector2(7, 5), Vector2(14, 10))
			if _wade(mid, 1.0, 99.0) < 0.9 or _wade(mid + (mid - at).normalized() * 6.0, 1.0, 99.0) < 0.9:
				continue
			if found >= 2 or road_dist(mid) < 11.0 or on_plateau(mid, 9.0) or on_plateau(at) or absf(mid.x - river_x(mid.y)) < 19.0:
				continue
			if fields.any(func(f: Rect2) -> bool: return f.grow(1.0).intersects(rect)):
				continue
			fields.append(rect)
			found += 1


func _in_field(p: Vector2) -> bool:
	return fields.any(func(f: Rect2) -> bool: return f.has_point(p))


func near_field(p: Vector2, room: float) -> bool:
	return fields.any(func(f: Rect2) -> bool: return f.grow(room).has_point(p))


## Jeder Huegel hat seine eigene Form: laenglich, eingebuchtet oder mit Nase.
## An den Rampen bleibt er rund, sonst entstehen dort Stufen, und Wege bleiben frei.
func _plan_rims() -> void:
	for k in level["plateaus"].size():
		var plateau: Array = level["plateaus"][k]
		if plateau.size() > 2:
			continue
		var v: Vector4 = plateau[0]
		var mid := Vector2(v.x, v.y)
		var keep_room := places.any(func(q: Vector2) -> bool: return q.distance_to(mid) < 6.0)
		var rng := RandomNumberGenerator.new()
		rng.seed = level["seed"] * 31 + k
		var phase := [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
		var amount := [rng.randf_range(0.12, 0.24), rng.randf_range(0.06, 0.15), rng.randf_range(0.02, 0.07)]
		var table := PackedFloat32Array()
		for i in 90:
			var a := i * TAU / 90.0
			var dir := Vector2.from_angle(a)
			var bulge: float = amount[0] * sin(2.0 * a + phase[0]) + amount[1] * sin(3.0 * a + phase[1]) + amount[2] * sin(6.0 * a + phase[2])
			bulge = clampf(bulge * v.z, 0.0 if keep_room else -4.6, 7.0)
			for ramp: Vector2 in plateau[1]:
				if dir.dot(ramp) > 0.0:
					bulge *= smoothstep(6.5, 12.0, absf(dir.cross(ramp)) * v.z)
			while bulge > 0.0:
				var q := mid + dir * (v.z + bulge)
				if way_dist(q) > 8.0 and absf(q.x - river_x(q.y)) > 9.0 and maxf(absf(q.x), absf(q.y)) < HALF - 8.0 and places.all(func(o: Vector2) -> bool: return keep_room or o.distance_to(q) > 30.0) and level["plateaus"].all(func(o: Array) -> bool: return is_same(o, plateau) or q.distance_to(Vector2(o[0].x, o[0].y)) > o[0].z + 14.0):
					break
				bulge -= 0.5
			table.append(maxf(bulge, 0.0) if bulge > 0.0 else bulge)
		# Glaetten, damit gekappte Stellen keine Zacken bilden
		var soft := PackedFloat32Array()
		for i in 90:
			var sum := 0.0
			for d in range(-3, 4):
				sum += table[posmod(i + d, 90)]
			soft.append(sum / 7.0)
		plateau.append(soft)


## Abstand der Felskante von der Mitte des Huegels in Richtung d.
func rim(plateau: Array, d: Vector2) -> float:
	if plateau.size() < 3:
		return plateau[0].z
	var f := fposmod(d.angle(), TAU) / TAU * 90.0
	var i := int(f) % 90
	return plateau[0].z + lerpf(plateau[2][i], plateau[2][(i + 1) % 90], f - floorf(f))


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
	var lift := 1.0 - smoothstep(0.0, EDGE, d.length() - rim(plateau, d) + wobble)
	for dir: Vector2 in plateau[1]:
		var along := d.dot(dir)
		if along > 0.0:
			var side := 1.0 - smoothstep(4.5, 4.5 + EDGE, absf(d.cross(dir)))
			lift = maxf(lift, side * clampf(1.0 - (along - v.z + 2.0) / RAMP, 0.0, 1.0))
	return lift


func on_plateau(p: Vector2, margin := 0.0) -> bool:
	if (castle and castle.dist(p) < 12.0 + margin) or (rampart and rampart.dist(p) < 8.0 + margin):
		return true
	for plateau: Array in level["plateaus"]:
		var d := p - Vector2(plateau[0].x, plateau[0].y)
		if d.length() < plateau[0].z + 8.0 + margin and d.length() < rim(plateau, d) + margin:
			return true
	return false


## Kampfkreis, Lager und Salzsaeulen: Dort steht kein anderer Schmuck.
func _special(p: Vector2, far: float) -> bool:
	return level.get("pillars", []).any(func(q: Vector2) -> bool: return p.distance_to(q) < far) or level.get("glades", []).any(func(g: Vector3) -> bool: return p.distance_to(Vector2(g.x, g.y)) < g.z)


## Kleine Salzspitzen und Krusten auf der Ebene. Nur Schmuck, begehbar.
func _build_salt() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = level["seed"] + 5
	var kit := MeshKit.new()
	for i in 900:
		var p := Vector2(rng.randf_range(10.0 - HALF, HALF - 10.0), rng.randf_range(10.0 - HALF, HALF - 10.0))
		if near_road(p, 5.0) or not walkable(p) or in_forest(p) or near_cliff(p) or _special(p, 6.0) or _noise.get_noise_2d(p.x * 3.0, p.y * 3.0) < 0.02 or places.any(func(v: Vector2) -> bool: return p.distance_to(v) < 21.0):
			continue
		var g := Vector3(p.x, height(p.x, p.y) - 0.1, p.y)
		var tone := Color("fbf6f0").lerp([Color("f3c9cc"), Color("c9dcf0"), Color("f6e6cf")][i % 3], rng.randf_range(0.2, 0.7))
		kit.cone(g + Vector3(0, 0.12, 0), rng.randf_range(0.9, 1.6), 0.5, 0.3, 7, tone.darkened(0.08))
		for k in rng.randi_range(1, 4):
			var a := rng.randf() * TAU
			_spike(kit, g + Vector3(cos(a), 0, sin(a)) * 0.45 * mini(k, 1), rng.randf_range(0.18, 0.4), rng.randf_range(0.6, 1.7), Basis(Vector3(sin(a), 0, -cos(a)), 0.3 * mini(k, 1)), tone)
	var node := MeshInstance3D.new()
	node.mesh = kit.build(MeshKit.paint_material())
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Sperrt den Boden unter einem Gebaeude.
func block(p: Vector2, radius: float) -> void:
	_fell(p, radius + 2.4)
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
				if broad:
					broad.set_point_solid(q)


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
	_widen()


## Alle Wegenetze, fuer Sperren, die jeden betreffen
func nets() -> Array[AStarGrid2D]:
	var out: Array[AStarGrid2D] = [grid, outer, meadow]
	if broad:
		out.append(broad)
	return out


## Wegenetz fuer hohe, breite Geraete. Nahe an Baeumen kostet jeder Schritt so viel, dass dort nur faehrt, wer schon darin steht.
func _widen() -> void:
	broad = AStarGrid2D.new()
	broad.region = grid.region
	broad.cell_size = grid.cell_size
	broad.diagonal_mode = grid.diagonal_mode
	broad.update()
	for z in N:
		for x in N:
			var c := Vector2i(x, z)
			if outer.is_point_solid(c):
				broad.set_point_solid(c)
			if _forest[z * N + x] == 1:
				var rim := false # nur der Waldrand wirkt nach draussen
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var o := c + d
					rim = rim or o.x >= 0 and o.y >= 0 and o.x < N and o.y < N and _forest[o.y * N + o.x] == 0
				if rim:
					_shy(cell_pos(c), 4.4)
				else:
					broad.set_point_weight_scale(c, 60.0)
	for l: Array in _loners:
		_shy(l[2], 5.2)


func _shy(p: Vector2, far: float) -> void:
	var c := cell_of(p)
	for z in range(-4, 5):
		for x in range(-4, 5):
			var q := c + Vector2i(x, z)
			if broad.is_in_boundsv(q) and cell_pos(q).distance_to(p) < far:
				# in Engstellen lieber dicht vorbei als mitten durch
				var cost := 60.0 if cell_pos(q).distance_to(p) < far - 1.4 else 10.0
				broad.set_point_weight_scale(q, maxf(cost, broad.get_point_weight_scale(q)))


## Ist hier genug Platz fuer einen Belagerungsturm, ohne dass er in Baeumen steckt?
func roomy(p: Vector2) -> bool:
	var c := cell_of(p)
	return broad == null or not broad.is_point_solid(c) and broad.get_point_weight_scale(c) < 2.0


## Kleine Lichtung, die rundum zugewachsen ist: Dorthin kommt kein Geraet, ohne Baeume zu streifen.
func pocket(p: Vector2) -> bool:
	var todo: Array[Vector2i] = [cell_of(p)]
	var seen := {todo[0]: true}
	while not todo.is_empty():
		if seen.size() > 1500:
			return false
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q := c + d
			if q not in seen and broad.is_in_boundsv(q) and not broad.is_point_solid(q) and broad.get_point_weight_scale(q) < 2.0:
				seen[q] = true
				todo.append(q)
	return true


## Ziel fuer ein Geraet: Liegt es im Wald oder auf einer zugewachsenen Lichtung, haelt es davor.
func halt(from: Vector2, to: Vector2) -> Vector2:
	to = clearing(to)
	if not roomy(from) or not pocket(to):
		return to
	var at := from
	for p in find_path(from, to, false, false, true):
		var steps := maxi(1, int(at.distance_to(p)))
		var last := at
		for i in range(1, steps + 1):
			var q := last.lerp(p, float(i) / steps)
			if not roomy(q):
				return at
			at = q
	return to


## Der Ort selbst oder der naechste, an dem kein Baum im Weg ist
func clearing(p: Vector2) -> Vector2:
	for i in 400:
		var q := p + Vector2.from_angle(i * 2.4) * sqrt(i) * 1.6
		if roomy(q):
			return q
	return p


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
	for b in bridges:
		var top := b.deck(Vector2(x, z))
		if top > -10.0:
			return top
	if rampart and not rampart.docks.is_empty():
		var top := rampart.deck(Vector2(x, z))
		if top > -10.0:
			return top
	return soil(x, z)


## Hoehe des Bodens ohne Bruecken und Belagerungstuerme
func soil(x: float, z: float) -> float:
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


## Nummer des Waldes an diesem Ort, 0 = kein Wald. Jeder Wald ist fuer sich, eine Luecke trennt zwei.
func wood_at(p: Vector2) -> int:
	var c := cell_of(p)
	return _woods[c.y * N + c.x]


func on_road(p: Vector2) -> bool:
	var c := cell_of(p)
	return _worn[c.y * (N + 1) + c.x] < 3.4


## Steht jemand in einer der Nebelbaenke?
func in_fog(p: Vector2) -> bool:
	for bank: Vector3 in level.get("fog", []) + drift:
		if p.distance_to(Vector2(bank.x, bank.y)) < bank.z:
			return true
	return false


## Haelt etwas diesen Trupp auf dem naechsten Schritt auf: ein geschlossenes Tor?
func bars(s: Squad, to: Vector2) -> bool:
	return (castle != null and castle.bars(s, to)) or (rampart != null and rampart.bars(s, to))


## Alle Tore der Karte, in Burg oder Aussenposten.
func gates() -> Array[Gate]:
	return castle.gates if castle else (rampart.gates if rampart else ([] as Array[Gate]))


## Liegt dieser Ort hinter Burgmauer oder Pfahlzaun?
func walled(p: Vector2) -> bool:
	return (castle != null and castle.inside(p)) or (rampart != null and rampart.inside(p))


## Darf ein Trupp mit diesem Ziel hier stehen, soweit es um Mauern geht?
func fits(p: Vector2, target: Vector2) -> bool:
	return (castle == null or castle.fits(p, target)) and (rampart == null or rampart.fits(p, target))


func walkable(p: Vector2) -> bool:
	return not grid.is_point_solid(cell_of(p))


## Weg von a nach b. Ist b unerreichbar, geht es so nah wie moeglich heran.
## Nur Anfuehrer duerfen durch Doerfer (inner), alle anderen gehen aussen herum.
func find_path(a: Vector2, b: Vector2, inner := true, horse := false, wide := false) -> PackedVector2Array:
	var out := PackedVector2Array()
	var goal := yard(b)
	if inner and goal != Vector3.ZERO and a.distance_to(Vector2(goal.x, goal.y)) > goal.z + 7.0:
		# Anfuehrer duerfen nur ins Zieldorf: bis davor geht es um alle anderen Doerfer herum
		var door := outside(b, a)
		out = find_path(a, door, false)
		if not out.is_empty() and out[-1].distance_to(door) < 1.0:
			out.append_array(find_path(door, b, true))
			return out
		out.clear()
	if not inner:
		b = outside(b, a)
		if yard(a) != Vector3.ZERO:
			a = outside(a)
			out.append(a)
	if open(b, inner, horse) and _clear(a, b, inner, horse, wide):
		out.append(b)
		return out
	var cells := (broad if wide else (meadow if horse else (grid if inner else outer))).get_id_path(cell_of(a), cell_of(b), true)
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
		while k + 1 < pts.size() and from.distance_to(pts[k + 1]) < 45.0 and _clear(from, pts[k + 1], inner, horse, wide):
			k += 1
		out.append(pts[k])
		from = pts[k]
		i = k + 1
	return out


func _clear(a: Vector2, b: Vector2, inner := true, horse := false, wide := false) -> bool:
	var side := (b - a).normalized().orthogonal() * 1.2
	# Fuehrt der Weg nur an einem Wald vorbei, nicht mitten hindurch abkuerzen
	var skirt := not in_forest(a) and not in_forest(b)
	var steps := maxi(1, int(a.distance_to(b) / 0.8))
	for i in range(1, steps + 1):
		var p := a.lerp(b, float(i) / steps)
		if wide and not roomy(p):
			return false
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
	var relief := Image.create_empty(N + 1, N + 1, false, Image.FORMAT_RH)
	for i in (N + 1) * (N + 1):
		relief.set_pixel(i % (N + 1), i / (N + 1), Color(heights[i], 0, 0))
	mat.set_shader_parameter("relief", ImageTexture.create_from_image(relief))
	var w := N / CHUNKS
	for cz in CHUNKS:
		for cx in CHUNKS:
			var kit := MeshKit.new()
			for z in range(cz * w, (cz + 1) * w):
				await _breath(0.65 + 0.22 * (cz * CHUNKS + cx) / (CHUNKS * CHUNKS))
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
					# Wege malt der Shader glatt darueber
					flat.set_pixel(x, z, _tint(a, b, c, road and castle != null) if (c - a).cross(b - a).normalized().y > 0.9 else _tint(a, Vector3(b.x, a.y, b.z), Vector3(c.x, a.y, c.z), road and castle != null))
					var spot := Color("4a8396") if a.y < WATER else col
					if ash:
						var grey := spot.get_luminance()
						spot = spot.lerp(Color(grey * 0.78, grey * 0.62, grey * 0.64), 0.8)
					if salt:
						spot = Color("a89c9a") if road else Color("e6dedb").darkened(0.12 * absf(_noise.get_noise_2d(a.x * 3.0, a.z * 3.0)))
					if in_fog(Vector2(a.x, a.z)):
						spot = spot.lerp(Color("e6f0f3"), 0.6)
					map_image.set_pixel(x, z, spot if beyond(Vector2(a.x, a.z)) < 0.0 else spot.lerp(Color("2a2c3a"), 0.6))
			var m := MeshInstance3D.new()
			m.mesh = kit.build(mat)
			_lands.append([m, m.mesh])
			# Die Steilhaenge sollen Schatten werfen
			add_child(m)
	mat.set_shader_parameter("ground_map", ImageTexture.create_from_image(flat))
	var ways := Image.create_empty(N + 1, N + 1, false, Image.FORMAT_RG8)
	for z in N + 1:
		for x in N + 1:
			var i := z * (N + 1) + x
			ways.set_pixel(x, z, Color(clampf(_worn[i] / 10.0, 0.0, 1.0), clampf(_road[i] / 10.0, 0.0, 1.0), 0.0))
	mat.set_shader_parameter("ways", ImageTexture.create_from_image(ways))
	mat.set_shader_parameter("size", float(SIZE))
	mat.set_shader_parameter("cell", float(CELL))
	mat.set_shader_parameter("snow", snow)
	mat.set_shader_parameter("paved", castle != null)
	var crops := Image.create_empty(N, N, false, Image.FORMAT_RG8)
	for k in fields.size():
		var from := cell_of(fields[k].position)
		var to := cell_of(fields[k].end)
		for z in range(from.y, to.y + 1):
			for x in range(from.x, to.x + 1):
				if _in_field(cell_pos(Vector2i(x, z))):
					crops.set_pixel(x, z, Color(1.0, float(k % 3 == 1), 0.0))
	mat.set_shader_parameter("crops", ImageTexture.create_from_image(crops))
	add_child(outland)
	outland.build(self, mat)


## Wege sind keine Baender: Sie weiten sich, laufen aus, bilden an Kreuzungen Plaetze und haben Grasinseln.
## Nur das Aussehen aendert sich, die Wegsuche und die Waelder richten sich weiter nach der Wegmitte.
func _plan_ways() -> void:
	_worn = _road.duplicate()
	if castle:
		return
	var forks: Array[Vector2] = []
	for a: Array in level["roads"]:
		for b: Array in level["roads"]:
			for tip: Vector2 in [a[0], a[-1]]:
				if a != b and _line_dist(tip, [b]) < 2.0:
					forks.append(tip)
	for z in N + 1:
		await _breath(0.6 + 0.05 * z / N)
		for x in N + 1:
			var i := z * (N + 1) + x
			var p := Vector2(x * CELL - HALF, z * CELL - HALF)
			var road := _road[i]
			if road < 34.0:
				var wide := 0.8 + _noise.get_noise_2d(p.x * 0.8 + 900.0, p.y * 0.8) * 8.0 + _noise.get_noise_2d(p.x * 3.2, p.y * 3.2 + 900.0) * 3.0
				for fork in forks:
					wide += 5.0 * (1.0 - smoothstep(5.0, 17.0, p.distance_to(fork)))
				var near := road - clampf(wide, -0.4, 7.0)
				# Grasinseln, wo er breit ist
				if road > 3.0:
					near = maxf(near, minf(6.0, 3.0 + (_noise.get_noise_2d(p.x * 2.6 - 700.0, p.y * 2.6) - 0.28) * 24.0))
				_worn[i] = minf(near, to_bridge(p) + 0.6 + _noise.get_noise_2d(p.x * 3.0, p.y * 3.0) * 3.0)
			for at in places:
				_worn[i] = minf(_worn[i], p.distance_to(at) - PLAZA + (_noise.get_noise_2d(p.x * 3.0, p.y * 3.0) * 7.0 if looks.has(at) else 0.0))
			if road > 3.6 and (_in_field(p) or in_forest(p) or height(p.x, p.y) < 0.0):
				_worn[i] = maxf(_worn[i], minf(road, 5.2))


## Einzelne Baeume und lockere Gruppen am Wegrand und auf den Wiesen. Sie stehen mit Abstand zum Wald,
## sind schlank mit freiem Stamm, versperren nichts und sind kein Versteck.
func _build_loners() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = level["seed"] + 404
	var chunks := {}
	var spots: Array[Vector2] = []
	for i in 13000:
		if spots.size() >= (130 if salt else (200 if moor else 440)):
			break
		var p := Vector2(rng.randf_range(8.0 - HALF, HALF - 8.0), rng.randf_range(8.0 - HALF, HALF - 8.0))
		if castle:
			if i >= Bailey.TREES.size():
				break
			p = Bailey.TREES[i]
			spots.append(p)
			var big := rng.randf_range(1.1, 1.4)
			chunks.get_or_add(Vector3i(int((p.x + HALF) / SIZE * CHUNKS), int((p.y + HALF) / SIZE * CHUNKS), 2), []).append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * big), Vector3(p.x, height(p.x, p.y) - 0.1, p.y)), CROWNS[0][i % 3], p])
			continue
		var h := height(p.x, p.y)
		if h < 0.25 or lava_dist(p) < 8.0 or not walkable(p) or near_road(p, 4.6) or road_dist(p) < 4.6 or trail_dist(p) < 3.0 or _in_field(p) or near_cliff(p) or p.distance_to(start) < 10.0:
			continue
		# Am Wegrand und in Gruppen haeufiger, auf der offenen Wiese selten
		var patch := _noise.get_noise_2d(p.x * 2.0 - 400.0, p.y * 2.0)
		if rng.randf() > (0.75 if patch > 0.2 else (0.30 if near_road(p, 9.0) else 0.07)):
			continue
		if (level.get("dens", []) + level.get("bowls", {}).values()).any(func(v: Vector2) -> bool: return p.distance_to(v) < 13.0 or p.distance_to(v + Vector2(0, 11)) < 10.0):
			continue # Lager und Feuerschalen bleiben frei
		if (salt or moor) and _special(p, 12.0):
			continue
		if in_forest(p) or places.any(func(v: Vector2) -> bool: return p.distance_to(v) < 21.0) or spots.any(func(q: Vector2) -> bool: return p.distance_squared_to(q) < 24.0):
			continue
		var apart := true
		for k in 8:
			apart = apart and not in_forest(p + Vector2.from_angle(k * TAU / 8.0) * 6.0)
		if not apart:
			continue
		spots.append(p)
		var land := biome(p, rng.randf())
		var kind := 0 if rng.randf() < [0.2, 0.15, 0.7, 0.1, 0.1, 0.1, 0.5][land + 1] else 2
		var s := rng.randf_range(1.25, 1.85) * (1.15 if kind == 0 else 1.0)
		var tone := Color.WHITE
		if kind == 2:
			tone = CROWNS[land + 1][0 if rng.randf() < 0.6 else (1 if rng.randf() < 0.75 else 2)].lerp(Color("f2f7fd"), 0.55 if snow else 0.0)
		elif not snow:
			tone = FIRS[land + 1]
		var key := Vector3i(int((p.x + HALF) / SIZE * CHUNKS), int((p.y + HALF) / SIZE * CHUNKS), kind)
		chunks.get_or_add(key, []).append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.92, 1.15), s)), Vector3(p.x, h - 0.1, p.y)), tone, p])
	for key: Vector3i in chunks:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _tree_meshes[0][key.z]
		mm.instance_count = chunks[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, chunks[key][i][0])
			mm.set_instance_color(i, chunks[key][i][1])
		_groves.append([mm, key.z])
		var shade := _shaded(mm, key.z)
		for i in mm.instance_count:
			_loners.append([mm, i, chunks[key][i][2], 1.0, shade])


const MARKS := 128 # Felder der Truppenkarte je Seite, gut drei Meter breit
var _marks := {} # Feld -> 0..1
var _mark_map := Image.create(MARKS, MARKS, false, Image.FORMAT_R8)
var _mark_pic: ImageTexture


## Alter Wald: Karte der Trupps im Freien. Pflanzen davor werden durchscheinend (look_plant.gdshaderinc), im Wald bleibt alles dicht.
func _mark_troops(spots: Array[Vector2]) -> void:
	var want := {}
	var side := SIZE / MARKS
	for p in spots:
		if in_forest(p):
			continue
		var c := Vector2i(((p + Vector2.ONE * HALF) / side).floor())
		for z in range(-2, 3):
			for x in range(-2, 3):
				var q := c + Vector2i(x, z)
				if x * x + z * z < 7 and q.x >= 0 and q.y >= 0 and q.x < MARKS and q.y < MARKS:
					want[q] = true
					if not _marks.has(q):
						_marks[q] = 0.0
	var fresh := _mark_pic == null
	for q: Vector2i in _marks.keys():
		var to := move_toward(_marks[q], 1.0 if want.has(q) else 0.0, 0.25)
		if to != _marks[q]:
			fresh = true
			_mark_map.set_pixelv(q, Color(to, 0, 0))
		if to == 0.0:
			_marks.erase(q)
		else:
			_marks[q] = to
	if fresh:
		if _mark_pic == null:
			_mark_pic = ImageTexture.create_from_image(_mark_map)
			RenderingServer.global_shader_parameter_set("troop_map", _mark_pic)
		else:
			_mark_pic.update(_mark_map)


## Freie Kronen verdecken keine Trupps: Steht einer dahinter, werden sie durchscheinend.
## Die Kamera schaut immer nach Norden, eine Krone verdeckt also den Boden noerdlich vom Stamm.
func thin_crowns(spots: Array[Vector2]) -> void:
	if Looks.now == Looks.WILDS:
		_mark_troops(spots)
	for l: Array in _loners:
		var mid: Vector2 = l[2] - Vector2(0, 4.6 if Looks.now == Looks.WILDS else 3.6)
		var want := 1.0
		for p in spots:
			if absf(p.x - mid.x) < 7.0 and absf(p.y - mid.y) < 6.0:
				want = 0.3
				break
		if l[3] != want:
			l[3] = move_toward(l[3], want, 0.18)
			var c: Color = l[0].get_instance_color(l[1])
			c.a = l[3]
			l[0].set_instance_color(l[1], c)
			l[4].set_instance_color(l[1], c)


## In Kamerafahrten verschwinden einzelne Baeume zwischen Kamera und Motiv ganz.
func clear_view(eye: Vector2, look: Vector2) -> void:
	var way := look - eye
	for l: Array in _loners:
		var off: Vector2 = l[2] - eye
		var part := off.dot(way) / way.length_squared()
		var want := 1.0
		if part > -0.3 and part < 1.25 and absf(off.cross(way.normalized())) < 6.0 + way.length() * 0.3 * clampf(part, 0.0, 1.0):
			want = 0.0
		if l[3] != want:
			l[3] = want
			var c: Color = l[0].get_instance_color(l[1])
			c.a = want
			l[0].set_instance_color(l[1], c)
			l[4].set_instance_color(l[1], c)


## Wo gebaut wird, muss ein einzelner Baum weichen.
func _fell(p: Vector2, far: float) -> void:
	for i in range(_loners.size() - 1, -1, -1):
		if p.distance_to(_loners[i][2]) < far:
			for mm: MultiMesh in [_loners[i][0], _loners[i][4]]: # Baum und sein Schatten
				mm.set_instance_transform(_loners[i][1], Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -50, 0)))
			_loners.remove_at(i)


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
		var far := flat.distance_to(at)
		if far < 14.0:
			col = Color("b39a68")
	if col != Color("b39a68") and not _bio.is_empty():
		col = _soil(col, flat, 0.0 if snow else 0.78)
	if _in_field(flat):
		col = [Color("d6b24a"), Color("a9853f"), Color("c9a545")][posmod(floori(p.z / CELL), 3)]
	if road:
		col = Color("c2a873")
	if snow:
		# Wege und Dorfplaetze sind freigetreten, auf Steilhaengen haelt der Schnee nicht
		var trodden := road or col == Color("b39a68")
		col = col.lerp(Color("b2c3dc"), 0.35 if trodden else (0.72 if _in_field(flat) else 0.92))
		if not trodden:
			col = _soil(col, flat, 0.55)
	var edge := _cliff_at(flat)
	if edge & 1 and up < 0.9:
		# Felswand: unten dunkel, zur Kante hin heller, damit man Hoehen sofort erkennt
		col = Color("5d4f5e").lerp(Color("a08a80"), clampf((p.y - 0.5) / 6.0, 0.0, 1.0))
	elif up < 0.75 and p.y < 1.6 and looks.values().has("lake") and _wade(flat, 1.0, 99.0, 99.0) < 0.98:
		col = Color("a89668") # Ufer am Wasserdorf: Sand statt Fels
	elif up < 0.75:
		col = Color("837f93")
	elif edge & 2:
		col = col.lerp(Color("e6dca0"), 0.3)
	if p.y < -0.3:
		col = Color("bda878") if p.y > -1.3 else Color("6d7a5c")
	if castle:
		col = castle.tint(p, col, road)
	if rampart:
		col = rampart.tint(p, col, up)
	if ash and p.y < -0.12:
		col = Color("3a3038")
	return col.darkened(speck * 0.09)


## Wo eine Strasse auf den Felswall trifft, steht ein verschlossenes Tor: Hier geht es nicht weiter.
func _build_ends() -> void:
	if castle:
		return
	var kit := MeshKit.new()
	var ends: Array[Vector2] = []
	for road: Array in level["roads"]:
		for k: Array in [[road[0], road[1]], [road[-1], road[-2]]]:
			var at: Vector2 = k[0]
			var way: Vector2 = (k[0] - k[1]).normalized()
			if beyond(at) < -24.0 or maxf(absf(at.x), absf(at.y)) < HALF - 30.0:
				continue
			# Senkrecht auf die naechste Kante zu
			var out := Vector2(signf(at.x), 0) if absf(at.x) > absf(at.y) else Vector2(0, signf(at.y))
			if way.dot(out) < 0.2:
				continue
			for i in 60:
				if beyond(at) > 0.6:
					break
				at += out * 0.6
			if beyond(at) < 0.0 or absf(at.x - river_x(at.y)) < 16.0 or ends.any(func(q: Vector2) -> bool: return q.distance_to(at) < 12.0):
				continue
			ends.append(at)
			_shut_gate(kit, at, out)
	if ends.is_empty():
		return
	var node := MeshInstance3D.new()
	node.mesh = kit.build(MeshKit.paint_material())
	add_child(node)


func _shut_gate(kit: MeshKit, at: Vector2, out: Vector2) -> void:
	var turn := Basis(Vector3.UP, atan2(-out.x, -out.y)) # blickt ins Feld
	var foot := Vector3(at.x, height(at.x - out.x * 2.0, at.y - out.y * 2.0), at.y)
	var stone := Color("8e8a9c") if not snow else Color("a3a8bc")
	var wood := Color("6b4a30")
	var part := func(size: Vector3, where: Vector3, color: Color) -> void:
		var box := BoxMesh.new()
		box.size = size
		kit.add(box, Transform3D(turn, foot + turn * where), color)
	for side: float in [-1.0, 1.0]:
		var p := foot + turn * Vector3(side * 4.6, 0, 0)
		kit.cone(p + Vector3(0, 0.6, 0), 1.75, 1.6, 2.4, 6, stone.darkened(0.2))
		kit.cone(p + Vector3(0, 3.4, 0), 1.4, 1.15, 4.6, 6, stone)
		kit.cone(p + Vector3(0, 5.9, 0), 1.2, 1.65, 0.7, 6, stone.lightened(0.12))
		kit.cone(p + Vector3(0, 7.3, 0), 1.6, 0.0, 2.2, 6, Color("4a5a86") if not snow else Color("e8eefb"))
		part.call(Vector3(0.7, 1.6, 0.12), Vector3(side * 4.6, 3.6, 1.32), Color("2f5fae"))
		part.call(Vector3(0.26, 0.5, 0.14), Vector3(side * 4.6, 3.8, 1.40), Color("ffd45c"))
	for i in 7: # Bohlen, oben ungleich
		part.call(Vector3(0.98, 4.4 + 0.3 * (i % 3), 0.4), Vector3((i - 3) * 1.0, 1.9 + 0.15 * (i % 3), 0.2), wood.lightened(0.06 * (i % 2)))
	for y: float in [1.0, 3.2]:
		part.call(Vector3(7.2, 0.42, 0.3), Vector3(0, y, 0.52), Color("4a4660"))
	part.call(Vector3(8.0, 0.5, 0.36), Vector3(0, 2.1, 0.74), wood.darkened(0.25)) # Riegel


## Furten: Ort und Richtung der Strasse, die dort durch den Fluss fuehrt.
func _ford_spots() -> Array[Vector4]:
	var out: Array[Vector4] = []
	if absf(level["river"].x) > HALF:
		return out
	for road: Array in level["roads"]:
		for i in road.size() - 1:
			var a: Vector2 = road[i]
			var b: Vector2 = road[i + 1]
			var was := a.x - river_x(a.y)
			for k in range(1, 61):
				var p := a.lerp(b, k / 60.0)
				var now := p.x - river_x(p.y)
				if was * now <= 0.0 and was != now and spans(p.y):
					var way := (b - a).normalized()
					out.append(Vector4(p.x, p.y, way.x, way.y))
				was = now
	return out


func _build_water() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (SIZE + 2.0 * Outland.FAR)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/water.gdshader")
	var bed := Image.create_empty(N + 1, N + 1, false, Image.FORMAT_L8)
	for z in N + 1:
		for x in N + 1:
			var g := clampf(1.0 - (WATER - heights[z * (N + 1) + x]) / 2.0, 0.0, 1.0)
			bed.set_pixel(x, z, Color(g, g, g))
	mat.set_shader_parameter("bed", ImageTexture.create_from_image(bed))
	var spots := _ford_spots()
	mat.set_shader_parameter("ford", spots[0] if not spots.is_empty() else Vector4(9999, 9999, 1, 0))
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
	var meshes: Array[Mesh] = [tuft.build(mat), bloom.build(mat), _brush(mat, 13, 1.0, 0.5), _brush(mat, 7, 1.9, 0.16), _stone()]
	_sprigs = meshes
	var rng := RandomNumberGenerator.new()
	rng.seed = level["seed"] + 91
	var chunks := {}
	var w := SIZE / CHUNKS
	for i in GREENS:
		if i % 200 == 0:
			await _breath(0.91)
		var p := Vector2(rng.randf_range(4.0 - HALF, HALF - 4.0), rng.randf_range(4.0 - HALF, HALF - 4.0))
		var h := height(p.x, p.y)
		var patch := _noise.get_noise_2d(p.x * 2.6 + 90.0, p.y * 2.6)
		var skip := patch < -0.05 and rng.randf() < 0.75
		if salt and (patch < 0.1 or rng.randf() < 0.8):
			continue # nur ein paar zaehe Halme
		if skip or h < -0.2 or near_road(p, 3.9) or _in_field(p) or is_cliff(p) or (castle and castle.bare(p)) or (rampart and rampart.bare(p)):
			continue
		if places.any(func(v: Vector2) -> bool: return p.distance_to(v) < 16.0):
			continue
		var flower := not snow and not salt and patch > 0.12 and rng.randf() < 0.3
		var s := rng.randf_range(0.8, 1.5)
		var tone := Color("5f9a4f").lerp(Color("a9c25c"), rng.randf())
		var land := biome(p, rng.randf())
		if land >= 0:
			tone = tone.lerp(TUFTS[land], 0.8)
			if land in [1, 3, 5] and flower and rng.randf() < 0.8:
				flower = false
			elif land == 4 and not snow and not salt and rng.randf() < 0.3:
				flower = true
		if flower:
			tone = [Color("f4f0ff"), Color("ffd45c"), Color("d58bff"), Color("ff8fa8")][posmod(int(patch * 40.0) + int(p.x / 14.0), 4)]
		elif snow:
			tone = Color("a9bccb").lerp(Color("dfe9f5"), rng.randf())
		var key := Vector3i(int((p.x + HALF) / w), int((p.y + HALF) / w), int(flower))
		chunks.get_or_add(key, []).append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(p.x, h - 0.02, p.y)), tone])
	_scatter(chunks, rng, w)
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
		_green_kinds.append(key.z)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


## Auf den Feldern: Weizen in Reihen, Kohl oder gebundene Garben. Man laeuft einfach hindurch.
func _build_crops() -> void:
	if fields.is_empty():
		return
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/grass.gdshader")
	var wheat := MeshKit.new()
	for i in 4:
		var a := i * 1.7 + 0.3
		var foot := Vector3(sin(a), 0, cos(a)) * 0.17
		var side := Vector3(cos(a), 0, -sin(a)) * 0.05
		var tip := foot * 1.7 + Vector3(0, 0.85 + 0.12 * (i % 2), 0)
		wheat.tri(foot - side, tip, foot + side, Color(0.80, 0.74, 0.42))
		wheat.tri(tip - side * 2.0 - Vector3(0, 0.26, 0), tip + Vector3(0, 0.14, 0), tip + side * 2.0 - Vector3(0, 0.26, 0), Color.WHITE)
	var cabbage := MeshKit.new()
	for i in 6:
		var a := i * TAU / 6.0
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(out.z, 0, -out.x) * 0.24
		cabbage.tri(out * 0.08 - side, out * 0.48 + Vector3(0, 0.34, 0), out * 0.08 + side, Color(0.78, 0.86, 0.7) if i % 2 else Color(0.95, 1.0, 0.85))
	cabbage.cone(Vector3(0, 0.2, 0), 0.2, 0.1, 0.36, 5, Color(1.0, 1.0, 0.8))
	var stook := MeshKit.new()
	for i in 6:
		var a := i * TAU / 6.0
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(out.z, 0, -out.x) * 0.34
		stook.tri(out * 0.55 - side, Vector3(0, 1.05, 0), out * 0.55 + side, Color.WHITE if i % 2 else Color(0.86, 0.82, 0.76))
		stook.tri(Vector3(0, 0.75, 0) - side * 0.4, out * 0.34 + Vector3(0, 1.4, 0), Vector3(0, 0.75, 0) + side * 0.4, Color(1.0, 0.96, 0.8))
	var meshes: Array[Mesh] = [wheat.build(mat), cabbage.build(mat), stook.build(mat)]
	var tones: Array[Color] = [Color("e8bd4c"), Color("7fae58"), Color("dcae48")]
	var rng := RandomNumberGenerator.new()
	rng.seed = level["seed"] + 77
	for k in fields.size():
		var f := fields[k]
		var kind := k % 3
		var gap: Vector2 = [Vector2(0.62, 1.12), Vector2(1.15, 1.12), Vector2(3.4, 3.36)][kind]
		var spots: Array[Vector2] = []
		for j in int((f.size.y - 1.2) / gap.y) + 1:
			for i in int((f.size.x - 1.2) / gap.x) + 1:
				var p := f.position + Vector2(0.7 + i * gap.x, 0.7 + j * gap.y) + Vector2(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.1, 0.1)) * (4.0 if kind == 2 else 1.0)
				if f.has_point(p) and rng.randf() > 0.06 and road_dist(p) > 4.0 and height(p.x, p.y) > 0.0:
					spots.append(p)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes[kind]
		mm.instance_count = spots.size()
		for i in spots.size():
			var s := rng.randf_range(0.85, 1.2) * (1.3 if kind == 2 else 1.0)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(spots[i].x, height(spots[i].x, spots[i].y) - 0.03, spots[i].y)))
			mm.set_instance_color(i, tones[kind].lerp(Color("dfe9f5"), 0.6 if snow else 0.0).darkened(rng.randf() * 0.14))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


## Ein Busch aus langen Halmen: breit als trockenes Gestruepp, schmal und hoch als Schilf.
static func _brush(mat: Material, blades: int, tall: float, wide: float) -> Mesh:
	var kit := MeshKit.new()
	for i in blades:
		var a := i * 2.4
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(out.z, 0, -out.x) * 0.09
		var foot := out * 0.3 * float(i % 4) / 3.0
		kit.tri(foot - side, foot + out * wide * (0.5 + 0.25 * (i % 3)) + Vector3(0, tall * (0.65 + 0.12 * (i % 4)), 0), foot + side, Color.WHITE)
	return kit.build(mat)


static func _stone() -> Mesh:
	var kit := MeshKit.new()
	kit.cone(Vector3(0, 0.16, 0), 0.62, 0.42, 0.5, 6, Color.WHITE)
	kit.cone(Vector3(0.55, 0.06, 0.3), 0.34, 0.2, 0.32, 5, Color(0.88, 0.88, 0.92))
	return kit.build(MeshKit.paint_material())


## Gestruepp am Wegrand und vor den Waeldern, Schilf und Steine am Ufer. Alles nur Schmuck:
## niedrig, begehbar und kein Versteck.
func _scatter(chunks: Dictionary, rng: RandomNumberGenerator, w: float) -> void:
	for i in 21500:
		var p := Vector2(rng.randf_range(6.0 - HALF, HALF - 6.0), rng.randf_range(6.0 - HALF, HALF - 6.0))
		var h := height(p.x, p.y)
		var c := cell_of(p)
		var way := _worn[c.y * (N + 1) + c.x]
		if way < 4.8 or h < WATER - 0.45 or (ash and h < 0.1) or _in_field(p) or is_cliff(p) or in_forest(p) or (rampart and rampart.bare(p)) or (castle and (castle.bare(p) or absf(castle.dist(p)) < 6.0)) or places.any(func(v: Vector2) -> bool: return p.distance_to(v) < 21.0):
			continue
		var what := -1
		var clump := _noise.get_noise_2d(p.x * 5.0 - 200.0, p.y * 5.0)
		var tone := Color.WHITE
		if h < 0.1:
			if clump > 0.0 and h < -0.25:
				what = 3
				tone = Color("8fae4a").lerp(Color("c9b858"), rng.randf())
			elif rng.randf() < 0.55:
				what = 4
				tone = Color("8f8a94").lerp(Color("b5ab9d"), rng.randf())
		elif clump > 0.03 and rng.randf() < (0.75 if way < 9.0 else 0.22):
			what = 2
			tone = Color("b9a85a").lerp(Color("7f9a48"), rng.randf())
		elif clump < -0.32 and rng.randf() < 0.16:
			what = 4
			tone = Color("9a94a0").lerp(Color("b8ae9f"), rng.randf())
		if what < 0 or (salt and what != 4 and rng.randf() < 0.75):
			continue
		var land := biome(p, rng.randf())
		if land >= 0 and what in [2, 3]:
			tone = tone.lerp(TUFTS[land], 0.6)
		if snow:
			tone = tone.lerp(Color("e8eff8"), 0.55)
		var s := rng.randf_range(0.75, 1.35)
		var key := Vector3i(int((p.x + HALF) / w), int((p.y + HALF) / w), what)
		chunks.get_or_add(key, []).append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.15), s)), Vector3(p.x, h - 0.04, p.y)), tone])


func near_road(p: Vector2, far: float) -> bool:
	var c := cell_of(p)
	return _worn[c.y * (N + 1) + c.x] < far


## Waelder sind geschlossene Flaechen mit klarem Rand: keine Loecher, keine einzelnen Baumreste.
## Lichtungen bleiben nur, wenn sie gross genug sind, um sie als solche zu erkennen.
func _plan_forest() -> void:
	var may := PackedByteArray() # hier darf Wald stehen
	var never := PackedByteArray() # hier auch dann nicht, wenn rundherum Wald ist
	_forest.resize(N * N)
	may.resize(N * N)
	never.resize(N * N)
	for z in N:
		await _breath(0.41 + 0.16 * z / N)
		for x in N:
			var i := z * N + x
			var p := cell_pos(Vector2i(x, z))
			var bare := _road[z * (N + 1) + x] < 5.5 or to_bridge(p) < 8.0 or p.distance_to(start) < 14.0 or _in_field(p) or _peaks.any(func(q: Vector4) -> bool: return p.distance_to(Vector2(q.x, q.y)) < q.z + 1.0) or on_plateau(p, 4.0) or (on_plateau(p, RAMP) and trail_dist(p) < 6.0) or x < 1 or z < 1 or x > N - 2 or z > N - 2
			# Ysmeths Lager liegen auf kleinen Lichtungen mitten im Wald
			bare = bare or level.get("dens", []).any(func(v: Vector2) -> bool: return p.distance_to(v) < 10.0 or p.distance_to(v + Vector2(0, 9)) < 9.0) or level.get("bowls", {}).values().any(func(v: Vector2) -> bool: return p.distance_to(v) < 7.0)
			bare = bare or level.get("camps", []).any(func(v: Vector2) -> bool: return p.distance_to(v) < 14.0 or p.distance_to(v + Vector2(0, 15)) < 13.0) # Lager der Verbuendeten, auch vom Vorspann aus zu sehen
			bare = bare or level.get("glades", []).any(func(g: Vector3) -> bool: return p.distance_to(Vector2(g.x, g.y)) < g.z) or lava_dist(p) < 8.0
			if bare or places.any(func(v: Vector2) -> bool: return p.distance_to(v) < 18.0) or (castle and castle.inside(p)) or (rampart and rampart.dist(p) < 12.0):
				never[i] = 1
				continue
			if height(p.x, p.y) < 0.1 or grid.is_point_solid(Vector2i(x, z)):
				continue
			may[i] = 1
			var wood := not salt and _noise.get_noise_2d(p.x + 300.0, p.y) > 0.2
			if castle == null and not salt and _road[z * (N + 1) + x] > WILD and p.distance_to(start) > 38.0 and absf(p.x - river_x(p.y)) > 13.0 and not places.any(func(v: Vector2) -> bool: return p.distance_to(v) < 40.0):
				# Abseits rahmen dichte Waelder die Wege ein
				wood = wood or _noise.get_noise_2d(p.x * 0.7 + 300.0, p.y * 0.7) > 0.10
			for grove: Vector3 in level["groves"]:
				wood = wood or p.distance_to(Vector2(grove.x, grove.y)) < grove.z * 1.2
			_forest[i] = int(wood)
	# Schmale Luecken schliessen, danach duenne Auslaeufer abschneiden
	_grow(1, 3)
	await _breath(0.58)
	_grow(0, 3)
	await _breath(0.58)
	_grow(0, 2)
	await _breath(0.58)
	_grow(1, 2)
	await _breath(0.58)
	for i in N * N:
		_forest[i] &= may[i]
	_drop_patches(1, GROVE, never)
	_drop_patches(0, GLADE, never)
	_count_woods()


func _count_woods() -> void:
	_woods.resize(N * N)
	_woods.fill(0)
	var count := 0
	for first in N * N:
		if _forest[first] != 1 or _woods[first] > 0:
			continue
		count += 1
		_woods[first] = count
		var patch := PackedInt32Array([first])
		var k := 0
		while k < patch.size():
			var i := patch[k]
			k += 1
			for j: int in [i - 1 if i % N > 0 else -1, i + 1 if i % N < N - 1 else -1, i - N, i + N]:
				if j >= 0 and j < N * N and _forest[j] == 1 and _woods[j] == 0:
					_woods[j] = count
					patch.append(j)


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


var _tree_meshes: Array = [] # je Grafikstufe Tanne, Laubbaum und frei stehender Baum
var _clutter: Clutter # zusaetzlicher Schmuck, erst gebaut, wenn er gebraucht wird
var _leafage := 0
var _shown := 0
var _share := 0.0
var _edge_trees: Array = [] # [Transform3D, Farbe, Baumart] fuer das Land hinter dem Rand
var outland := Outland.new()
var _groves: Array = [] # [MultiMesh, Baumart]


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
	_shade_material.shader = load("res://scripts/tree_shade.gdshader")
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
			if beyond(p) < 0.0:
				map_image.set_pixel(x, z, Color("3f6b3a").lerp(white, frost * 0.5))
			grid.set_point_weight_scale(cell, 1.7)
			# Ein Baum ist rund dreimal so hoch wie ein Soldat, die Kronen beruehren sich
			var deep := true
			for d: Vector2i in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3), Vector2i(2, 2), Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2)]:
				var o := cell + d
				deep = deep and o.x >= 0 and o.y >= 0 and o.x < N and o.y < N and _forest[o.y * N + o.x] == 1
			if x % 2 == 0 and z % 2 == 0 and h > -0.2 and not grid.is_point_solid(cell):
				var q := p + Vector2(rng.randf_range(-0.45, 0.45), rng.randf_range(-0.45, 0.45))
				var s := rng.randf_range(1.3, 1.85) * (1.12 if deep else 1.0) * float(level.get("giant", 1.0))
				var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(1.0, 1.3), s))
				# Jede Landschaft hat ihre eigenen Baeume
				var land := biome(q, rng.randf())
				var kind := 0 if rng.randf() < [0.6, 0.45, 0.88, 0.3, 0.25, 0.3, 0.75][land + 1] else 1
				var key := Vector3i(x / w, z / w, kind)
				chunks.get_or_add(key, []).append([Transform3D(b, Vector3(q.x, height(q.x, q.y) - 0.1, q.y)), land])
	var lone := MeshKit.new()
	lone.cone(Vector3(0, 1.0, 0), 0.26, 0.19, 2.2, 5, Color("6b4d31"))
	lone.add(ball, Transform3D(Basis().scaled(Vector3(1.12, 0.95, 1.02)), Vector3(0, 2.95, 0)), Color(0.9, 0.9, 0.9))
	lone.add(ball, Transform3D(Basis().scaled(Vector3(0.78, 0.8, 0.78)), Vector3(0.3, 4.0, -0.15)), Color.WHITE)
	_tree_meshes = [[fir.build(tree_material), oak.build(tree_material), lone.build(tree_material)]]
	var meshes: Array = _tree_meshes[0]
	for key: Vector3i in chunks:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes[key.z]
		mm.instance_count = chunks[key].size()
		for i in mm.instance_count:
			var spot: Vector3 = chunks[key][i][0].origin
			var land: int = chunks[key][i][1]
			mm.set_instance_transform(i, chunks[key][i][0])
			# Laubbaeume in Gruen, Violett und Gold
			var shade := Color.WHITE
			if key.z == 1:
				var pick := fposmod(sin(spot.x * 0.09) * 2.0 + cos(spot.z * 0.11) + 0.37 * i, 3.0)
				shade = CROWNS[land + 1][0 if pick < 1.6 else (1 if pick < 2.4 else 2)]
				shade = shade.lerp(white, frost)
			elif not snow:
				shade = FIRS[land + 1]
			mm.set_instance_color(i, shade)
			if maxf(absf(spot.x), absf(spot.z)) > HALF - Outland.WOODS:
				_edge_trees.append([chunks[key][i][0], shade, key.z])
		_groves.append([mm, key.z])
		_shaded(mm, key.z)


## Zeigt ein Stueck Wald. Den Schatten wirft immer die schlichte Form, das spart auf Hoch und Ultra viele Dreiecke.
func _shaded(mm: MultiMesh, kind: int) -> MultiMesh:
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var dark: MultiMesh = mm.duplicate()
	dark.mesh = _tree_meshes[0][kind]
	_shades.append([dark, kind])
	var caster := MultiMeshInstance3D.new()
	caster.multimesh = dark
	caster.material_override = _shade_material
	caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(caster)
	return dark


var lean := false: # Sparstufe: leichtere Kronen und weniger Bewuchs, siehe Gfx.ease
	set(value):
		lean = value
		_thin = -9 # beim naechsten Bild neu verteilen


## Baeume der Grafikstufe: 0 = schlicht, 1 = belaubt, 2 = dicht belaubt.
func show_trees(level_of: int) -> void:
	if level_of > 0 and _clutter == null and Looks.now != Looks.BLOCKS:
		_clutter = Clutter.new()
		add_child(_clutter)
		_clutter.setup(self)
		_clutter.wear()
	if _clutter:
		_share = [0.0, 0.55, 1.0][level_of]
		_clutter.show_part(0.0 if Looks.now == Looks.BLOCKS else _share, _sparse(), 1.0 - 0.5 * clampf((_thin - 16) / 16.0, 0.0, 1.0))
	_leaves(level_of)
	_leafage = level_of
	_shown = level_of
	for g: Array in _groves:
		g[0].mesh = _crown(maxi(level_of, 1) if Looks.now == Looks.WILDS else level_of, g[1])


func _leaves(level_of: int) -> Array:
	while _tree_meshes.size() <= level_of:
		var more := _tree_meshes.size()
		_tree_meshes.append([Foliage.fir(tree_material, more, snow), Foliage.oak(tree_material, more), Foliage.oak(tree_material, more, true)])
	return _tree_meshes[level_of]


## Baum im gewaehlten Aussehen
func _crown(level_of: int, kind: int) -> Mesh:
	if Looks.now == Looks.PLAIN:
		return _tree_meshes[level_of][kind]
	if Looks.now == Looks.WILDS:
		if level_of == 0:
			return _tree_meshes[0][kind] # wirft den Schatten
		level_of -= 1
	if Looks.now == Looks.BLOCKS:
		return _tree_meshes[0][kind] # formt sich selbst um, siehe Looks.enroll
	var key := Vector3i(Looks.now, mini(level_of, 1), kind)
	if not _crowns.has(key):
		_crowns[key] = Crowns.make(key, tree_material, snow)
	return _crowns[key]


## Hoehe, auf der man eine Figur stehen sieht. Die Regeln rechnen immer mit height().
func foot(x: float, z: float) -> float:
	var h := height(x, z)
	if _tops.is_empty():
		return h
	var c := cell_of(Vector2(x, z))
	var y := _tops[c.y * N + c.x]
	return y if absf(y - h) < 1.2 else h # auf Bruecken bleibt es dabei


## Kein Steg und kein Belagerungsturm in der Naehe: Dann genuegt sole statt foot.
func plain(p: Vector2, r: float) -> bool:
	if rampart and not rampart.docks.is_empty():
		return false
	for b in bridges:
		if b.at.distance_to(p) < r + Bridge.LONG + Bridge.WIDE:
			return false
	return true


## Wie foot, nur ohne nach Stegen und Belagerungstuermen zu sehen
func sole(x: float, z: float) -> float:
	var h := soil(x, z)
	if _tops.is_empty():
		return h
	var c := cell_of(Vector2(x, z))
	var y := _tops[c.y * N + c.x]
	return y if absf(y - h) < 1.2 else h


## Boden, Baeume und Bewuchs im gewaehlten Aussehen
func wear() -> void:
	var blocky := Looks.now == Looks.BLOCKS
	if Looks.now == Looks.WILDS and tree_material.next_pass == null:
		var ghost := ShaderMaterial.new()
		ghost.shader = load("res://scripts/tree_ghost.gdshader")
		tree_material.next_pass = ghost
	elif Looks.now != Looks.WILDS:
		tree_material.next_pass = null
	if blocky and _tops.is_empty():
		_tops.resize(N * N)
		for z in N:
			for x in N:
				_tops[z * N + x] = Blocks.top(self, x, z)
		for i in _lands.size():
			var mesh := Blocks.land(self, _tops, i % CHUNKS, i / CHUNKS, N / CHUNKS)
			mesh.surface_set_material(0, _lands[i][1].surface_get_material(0))
			_lands[i][0].mesh = mesh
	elif not blocky and not _tops.is_empty():
		_tops.clear()
		for l: Array in _lands:
			l[0].mesh = l[1]
	_dim_trees()
	if _clutter:
		_clutter.wear()
	show_trees(_leafage)
	var small: Array[Mesh] = _sprigs.duplicate()
	if blocky:
		for i in 4:
			small[i] = Blocks.sprig(i, _sprigs[i].surface_get_material(0))
	elif Looks.now == Looks.WILDS:
		small[0] = Crowns.painted(tree_material, 6)
	for i in greens.size():
		greens[i].mesh = small[_green_kinds[i]]


## Form, die den Baumschatten wirft. Auf Sparsam genuegt ein grober Kegel oder Ballen.
func _dim_trees() -> void:
	for s: Array in _shades:
		s[0].mesh = _rough_tree(s[1]) if thrift and Looks.now == Looks.PLAIN else _crown(0, s[1])


var thrift := false: # Stufe Sparsam
	set(value):
		if thrift != value:
			thrift = value
			_dim_trees()
var _rough := {}


func _rough_tree(kind: int) -> Mesh:
	if kind not in _rough:
		var kit := MeshKit.new()
		if kind == 0:
			kit.cone(Vector3(0, 2.55, 0), 1.25, 0.0, 3.5, 4, Color.WHITE)
		else:
			var ball := SphereMesh.new()
			ball.radius = 1.3
			ball.height = 2.3 if kind == 1 else 3.2
			ball.radial_segments = 5
			ball.rings = 1
			kit.add(ball, Transform3D(Basis(), Vector3(0, 2.3 if kind == 1 else 3.3, 0)), Color.WHITE)
		_rough[kind] = kit.build(tree_material)
	return _rough[kind]


## Anteil von Gras und Blumen. Von weit oben sind Halme kleiner als ein Pixel, dann genuegt die Haelfte.
func show_grass(share: float) -> void:
	_grass = share
	for i in greens.size():
		var mm := greens[i]
		mm.visible_instance_count = int(mm.instance_count * lerpf(share, minf(share, 0.6), minf(_thin / 14.0, 1.0)) * _sparse() * _wild(_green_kinds[i]))


## Alter Wald: weniger Halme und Blumen, sonst flirrt es zwischen den groben Bildpunkten
func _wild(kind: int) -> float:
	return 1.0 if Looks.now != Looks.WILDS else (0.22 if kind == 1 else 0.40)


## Den dichten Bewuchs von Ultra sieht man nur aus der Naehe, darum gleicht er sich weiter weg an Hoch an. Das schont den Akku.
## Weit weg sieht man einzelne Blaetter und Halme nicht: dann reichen leichtere Kronen und weniger Bewuchs.
## Die Halme werden beim Rauszoomen in kleinen Schritten weniger, so faellt es nicht auf.
func see_from(dist: float) -> void:
	var step := roundi(clampf((dist - 38.0) / 56.0, 0.0, 1.0) * 32.0)
	if absi(step - _thin) > 1 or (step != _thin and step in [0, 32]):
		_thin = step
		show_grass(_grass)
		if _clutter:
			_clutter.show_part(0.0 if Looks.now == Looks.BLOCKS else _share, _sparse(), 1.0 - 0.5 * clampf((_thin - 16) / 16.0, 0.0, 1.0))
	if _leafage < 1:
		return
	var want := 1
	if _leafage == 2 and not lean and dist <= (34.0 if _shown == 1 else 39.0):
		want = 2
	if want != _shown:
		_shown = want
		for g: Array in _groves:
			g[0].mesh = _crown(want, g[1])


## Anteil der Halme bei der jetzigen Entfernung der Kamera
func _sparse() -> float:
	return (1.0 - 0.62 * minf(_thin / 24.0, 1.0)) * (0.5 if lean else 1.0)


## Leuchtkristalle, Pilze, Ruinen, Riesenbaeume und am Kartenrand schwebende Felsen.
func _build_wonders() -> void:
	var glow := MeshKit.new()
	var solid := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = level["seed"] + 5
	var stone := Color("b4b0bf")
	var crystals := 0
	var ruins := 0
	for i in 2200:
		var p := Vector2(rng.randf_range(12.0 - HALF, HALF - 12.0), rng.randf_range(12.0 - HALF, HALF - 12.0))
		var edge := maxf(absf(p.x), absf(p.y)) > HALF - 30.0
		var wood := in_forest(p)
		if not walkable(p) or (moor and _special(p, 0.0)) or height(p.x, p.y) < 0.2 or road_dist(p) < 8.0 or trail_dist(p) < 6.0 or on_plateau(p, 5.0) or _in_field(p) or p.distance_to(start) < 18.0 or _manned(p):
			continue
		if places.any(func(v: Vector2) -> bool: return p.distance_to(v) < 24.0):
			continue
		if level.has("volcano") and p.distance_to(Vector2(level["volcano"].x, level["volcano"].y)) < level["volcano"].z + 6.0:
			continue
		var at := Vector3(p.x, height(p.x, p.y), p.y)
		if wood:
			if i % 3 == 0:
				_mushroom(glow, solid, at, rng.randf_range(0.7, 1.3))
		elif edge and i % 4 == 0:
			_floating_rock(solid, glow, at + Vector3(0, rng.randf_range(9.0, 14.0), 0), rng.randf_range(1.8, 3.4))
		elif edge and i % 4 == 1:
			_giant_tree(solid, at, rng.randf_range(1.05, 1.4))
			block(p, 1.8)
		elif crystals < 60:
			crystals += 1
			_crystals(glow, at, rng)
			block(p, 1.7)
		elif ruins < 21:
			ruins += 1
			_ruin(solid, at, rng, stone)
			block(p, 2.4)
	_mood(solid, glow)
	for q in _peaks:
		_peak(solid, q)
	for trail: Array in level.get("trails", []):
		var walked := 0.0
		for i in trail.size() - 1:
			var a: Vector2 = trail[i]
			var b: Vector2 = trail[i + 1]
			while walked < a.distance_to(b):
				var p := a.move_toward(b, walked) + (b - a).normalized().orthogonal() * 3.4
				walked += 19.0
				if walkable(p) and height(p.x, p.y) > 0.2 and road_dist(p) > 9.0 and places.all(func(v: Vector2) -> bool: return p.distance_to(v) > 26.0):
					_cairn(solid, Vector3(p.x, height(p.x, p.y), p.y), stone)
			walked -= a.distance_to(b)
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


## Rund um die Terrassendoerfer stehen Berge. Hinten sind sie hoch, vorn niedrig,
## damit sie von der Kamera aus nichts verdecken.
func _plan_peaks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = level["seed"] + 71
	for at: Vector2 in looks:
		if looks[at] != "terrace":
			continue
		var near := 30.0
		if on_plateau(at):
			near = 42.0
		var count := 0
		for i in 700:
			var p := at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(near, near + 34.0)
			var front := p.y > at.y + 8.0
			var r := rng.randf_range(3.0, 4.6) if front else rng.randf_range(4.4, 8.0)
			if count >= 20 or maxf(absf(p.x), absf(p.y)) > HALF - 5.0 or way_dist(p) < r + 6.5 or on_plateau(p, r + 4.0) or p.distance_to(start) < r + 20.0 or absf(p.x - river_x(p.y)) < r + 10.0:
				continue
			if places.any(func(v: Vector2) -> bool: return p.distance_to(v) < 29.0 + r) or fields.any(func(f: Rect2) -> bool: return f.grow(r + 1.0).has_point(p)):
				continue
			if level["troops"].any(func(t: Array) -> bool: return t[1].distance_to(p) < r + 7.0) or _peaks.any(func(q: Vector4) -> bool: return p.distance_to(Vector2(q.x, q.y)) < (q.z + r) * 0.8):
				continue
			count += 1
			_peaks.append(Vector4(p.x, p.y, r, r * (rng.randf_range(0.9, 1.1) if front else rng.randf_range(1.5, 2.1))))
	for q in _peaks:
		var reach := ceili(q.z / CELL)
		for z in range(-reach, reach + 1):
			for x in range(-reach, reach + 1):
				var off := Vector2(x, z) * CELL
				if off.length() < q.z * 0.92:
					block(Vector2(q.x, q.y) + off, CELL * 0.75)


func _peak(kit: MeshKit, q: Vector4) -> void:
	var foot := Vector3(q.x, height(q.x, q.y) - 0.6, q.y)
	var rock := Color("8b7f86")
	var cap := Color("f4f8ff")
	var lean := Vector3(sin(q.x) * 0.16, 0, cos(q.y) * 0.16) * q.z
	var turn := q.x * 0.7
	var put := func(mid: Vector3, r0: float, r1: float, tall: float, sides: int, color: Color) -> void:
		var m := CylinderMesh.new()
		m.bottom_radius = r0
		m.top_radius = r1
		m.height = tall
		m.radial_segments = sides
		m.rings = 0
		kit.add(m, Transform3D(Basis(Vector3.UP, turn), mid + Vector3(0, tall / 2.0, 0)), color)
	put.call(foot, q.z, q.z * 0.62, q.w * 0.42, 7, rock.darkened(0.16))
	put.call(foot + lean * 0.6 + Vector3(0, q.w * 0.42, 0), q.z * 0.62, q.z * 0.27, q.w * 0.32, 7, rock)
	put.call(foot + lean + Vector3(0, q.w * 0.74, 0), q.z * 0.3, 0.0, q.w * 0.32, 7, cap if snow or q.w > 9.0 else rock.lightened(0.16))
	var side := Vector3(cos(turn), 0, sin(turn)) * q.z * 0.62
	put.call(foot + side, q.z * 0.42, 0.0, q.w * 0.5, 6, rock.darkened(0.06))


## Landschaften. Jedes Dorf praegt seine Gegend, an den Raendern mischen sie sich,
## weil Boden, Baeume und Schmuck dort nach Anteilen gewuerfelt werden.
const CROWNS: Array = [ # je Landschaft drei Kronenfarben, zuerst die Wiese
	[Color("6fa04a"), Color("7fb04e"), Color("d9b04e")], [Color("3fb59a"), Color("a87cc4"), Color("6fd0c0")], [Color("6d8a52"), Color("8a9a5a"), Color("b0a060")],
	[Color("7fa83c"), Color("9cbc48"), Color("5f9a4a")], [Color("e0a63a"), Color("d98436"), Color("c9b850")], [Color("8fd04a"), Color("f08fb0"), Color("ffd0dc")],
	[Color("8a4a5c"), Color("6f4a70"), Color("a5653f")]]
const FIRS: Array[Color] = [Color.WHITE, Color(0.8, 1.15, 1.25), Color(0.92, 0.9, 1.0), Color(1.25, 1.1, 0.75), Color(1.9, 1.15, 0.65), Color(1.4, 1.35, 0.75), Color(1.7, 0.72, 1.05)]
const BIOMES: Array[String] = ["tree", "terrace", "lake", "ruin", "mound", "waste"]
const SOIL: Array[Color] = [Color("2fa58c"), Color("9b968c"), Color("4f9f52"), Color("d3b45c"), Color("a6d44c"), Color("7a6272")]
const TUFTS: Array[Color] = [Color("3fc4a4"), Color("a7ab8c"), Color("7fb648"), Color("e0bd55"), Color("bde35a"), Color("8a6a78")]
const FROST: Array[Color] = [Color("b5e6e2"), Color("b9bdc9"), Color("b4d3ea"), Color("ddd0b8"), Color("e6efd2"), Color("aa9cb5")]
var _bio := PackedFloat32Array() # je Feld der Anteil jeder Landschaft, zusammen hoechstens 1


func _plan_biomes() -> void:
	var kinds := BIOMES.size()
	_bio.resize(N * N * kinds)
	if castle:
		return
	var spots: Array = []
	for at in places:
		spots.append([at, BIOMES.find(looks.get(at, "waste"))])
	for z in N:
		for x in N:
			var p := cell_pos(Vector2i(x, z))
			var warp := _noise.get_noise_2d(p.x * 0.9 + 500.0, p.y * 0.9) * 34.0 + _noise.get_noise_2d(p.x * 4.0, p.y * 4.0 + 80.0) * 12.0
			var base := (z * N + x) * kinds
			var sum := 0.0
			for spot: Array in spots:
				var far := p.distance_to(spot[0]) + warp
				if far > 84.0:
					continue
				var pull := 1.0 - smoothstep(34.0, 84.0, far)
				pull *= pull
				_bio[base + spot[1]] += pull
				sum += pull
			if sum > 1.0:
				for k in kinds:
					_bio[base + k] /= sum


## Wuerfelt nach Anteilen eine Landschaft aus, -1 = Wiese.
func biome(p: Vector2, luck: float) -> int:
	var c := cell_of(p)
	var base := (clampi(c.y, 0, N - 1) * N + clampi(c.x, 0, N - 1)) * BIOMES.size()
	for k in BIOMES.size():
		luck -= _bio[base + k]
		if luck < 0.0:
			return k
	return -1


## Faerbt eine Bodenfarbe nach den Anteilen der Landschaften.
func _soil(col: Color, p: Vector2, much: float) -> Color:
	var c := cell_of(p)
	var base := (clampi(c.y, 0, N - 1) * N + clampi(c.x, 0, N - 1)) * BIOMES.size()
	var mix := Color(0, 0, 0)
	var sum := 0.0
	for k in BIOMES.size():
		var w := _bio[base + k]
		if w > 0.0:
			mix += (FROST[k] if snow else SOIL[k]) * w
			sum += w
	if sum <= 0.001:
		return col
	return col.lerp(Color(mix.r / sum, mix.g / sum, mix.b / sum), sum * much)


## Hier steht von Anfang an ein Trupp: keine Pilze oder Steine mitten zwischen den Leuten.
func _manned(p: Vector2) -> bool:
	for list: String in ["friends", "troops"]:
		for t: Array in level.get(list, []):
			if p.distance_squared_to(t[1]) < 49.0:
				return true
	return false


## Schmuck jeder Landschaft. Nah am Dorf dicht, nach aussen lichter. Nur grosse Dinge versperren den Weg.
func _mood(solid: MeshKit, glow: MeshKit) -> void:
	if castle:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = level["seed"] + 17
	var stone := Color("a9a5b2") if not snow else Color("c9ccd8")
	var bark := Color("6b4d31")
	var white := Color("eef4fc")
	var used: Array[Vector2] = []
	for i in 7500:
		if used.size() >= 600:
			break
		var p := Vector2(rng.randf_range(10.0 - HALF, HALF - 10.0), rng.randf_range(10.0 - HALF, HALF - 10.0))
		var kind := biome(p, rng.randf())
		if (salt or moor) and _special(p, 11.0):
			continue
		if kind < 0 or road_dist(p) < 6.5 or lava_dist(p) < 9.0 or trail_dist(p) < 5.0 or _in_field(p) or in_forest(p) or near_cliff(p) or p.distance_to(start) < 15.0 or _manned(p):
			continue
		if places.any(func(v: Vector2) -> bool: return p.distance_to(v) < 25.0) or used.any(func(q: Vector2) -> bool: return p.distance_squared_to(q) < 20.0):
			continue
		var h := height(p.x, p.y)
		var g := Vector3(p.x, h, p.y)
		var big := rng.randf() < 0.3 and way_dist(p) > 9.0
		if h < WATER - 0.1:
			if kind == 2 and h > -1.6:
				used.append(p)
				_lilies(solid, Vector3(p.x, WATER + 0.05, p.y), rng)
			continue
		if h < 0.15 or not walkable(p):
			continue
		used.append(p)
		match BIOMES[kind]:
			"tree":
				if big:
					_mushroom(glow, solid, g, rng.randf_range(1.6, 2.5))
					block(p, 0.9)
				elif rng.randf() < 0.5:
					_mushroom(glow, solid, g, rng.randf_range(0.7, 1.2))
					_mushroom(glow, solid, g + Vector3(1.2, 0, 0.6), rng.randf_range(0.4, 0.7))
				else:
					_fern(solid, g, Color("37b08e") if not snow else Color("b9dfe0"), rng.randf_range(0.9, 1.5))
			"terrace":
				var tall := rng.randf_range(1.6, 3.0) if big else rng.randf_range(0.5, 1.1)
				solid.cone(g + Vector3(0, tall * 0.4, 0), tall * 0.8, tall * 0.42, tall, 6, stone.darkened(0.12))
				solid.cone(g + Vector3(tall * 0.8, tall * 0.12, 0.6), tall * 0.4, tall * 0.2, tall * 0.4, 5, stone)
				if big:
					block(p, 1.2)
			"lake":
				if big:
					_willow(solid, g, Color("5f7f42") if moor else Color("86b84a") if not snow else Color("cfe2e6"), rng.randf_range(1.35, 1.8))
					block(p, 0.8)
				else:
					for k in 6:
						solid.cone(g + Vector3(cos(k * 1.1) * 1.5, 0.9, sin(k * 1.1) * 1.5), 0.13, 0.03, rng.randf_range(1.5, 2.4), 4, Color("8fae4a") if k % 2 else Color("c9b858"))
			"ruin":
				if big and rng.randf() < 0.5:
					_acacia(solid, g, Color("c99a35") if not snow else white, rng.randf_range(1.35, 1.85))
					block(p, 0.8)
				elif big:
					var tall := rng.randf_range(1.5, 5.0)
					solid.cone(g + Vector3(0, 0.25, 0), 1.0, 0.9, 0.6, 7, stone.darkened(0.15))
					solid.cone(g + Vector3(0, tall / 2.0, 0), 0.7, 0.62, tall, 7, stone)
					block(p, 1.0)
				elif rng.randf() < 0.4:
					solid.box(g + Vector3(0, 0.2, 0), Vector3(1.6, 0.6, 0.8), stone.darkened(0.08))
				else:
					_fern(solid, g, Color("cfa444") if not snow else Color("d9cfb8"), rng.randf_range(0.7, 1.1))
			"mound":
				var grass := Color("9ad04a") if not snow else white
				if salt: # Salzhuegel statt gruener Kuppen, keine Blumen
					grass = Color("cfc2b4")
				if salt and not big:
					pass
				elif big:
					var r := rng.randf_range(1.6, 2.8)
					solid.cone(g + Vector3(0, r * 0.22, 0), r, r * 0.55, r * 0.5, 10, grass)
					solid.cone(g + Vector3(0, r * 0.55, 0), r * 0.55, r * 0.12, r * 0.2, 10, grass.lightened(0.1))
				else:
					var petal: Color = [Color("ff8fb8"), Color("ffd45c"), Color("ffffff"), Color("c58bff")][posmod(int(p.x / 11.0) + int(p.y / 13.0), 4)]
					for k in 9:
						var q := g + Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * 0.55 * sqrt(k)
						solid.cone(q + Vector3(0, 0.3, 0), 0.05, 0.04, 0.6, 3, Color("5f9a4f"))
						solid.cone(q + Vector3(0, 0.66, 0), 0.1, 0.27, 0.2, 5, petal if not snow else petal.lerp(white, 0.5))
			"waste":
				if big:
					var tall := rng.randf_range(2.6, 4.2)
					var dead := Color("51404a")
					solid.cone(g + Vector3(0, tall / 2.0, 0), 0.34, 0.12, tall, 5, dead)
					for k in 4:
						var a := k * 1.7 + p.x
						var arm := CylinderMesh.new()
						arm.bottom_radius = 0.13
						arm.top_radius = 0.02
						arm.height = 1.7
						arm.radial_segments = 4
						arm.rings = 0
						var tilt := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.95)
						solid.add(arm, Transform3D(tilt, g + Vector3(0, tall * (0.5 + 0.13 * k), 0) + tilt * Vector3(0, 0.8, 0)), dead.lightened(0.08))
					block(p, 0.7)
				elif rng.randf() < 0.5:
					for k in 5:
						solid.cone(g + Vector3(cos(k * 1.3) * 0.5, 0.4, sin(k * 1.3) * 0.5), 0.16, 0.0, rng.randf_range(0.8, 1.6), 4, Color("5a3f5c"))
				else:
					solid.cone(g + Vector3(0, 0.25, 0), 0.8, 0.45, 0.7, 6, Color("5d5160"))
					glow.cone(g + Vector3(0.7, 0.2, 0.2), 0.16, 0.0, 0.7, 4, Color("c85cff"))


func _fern(kit: MeshKit, g: Vector3, color: Color, s: float) -> void:
	for k in 7:
		var a := k * TAU / 7.0 + g.x
		var out := Vector3(cos(a), 0, sin(a)) * s
		var side := Vector3(-out.z, 0, out.x) * 0.2
		var mid := g + out * 0.55 + Vector3(0, 0.62 * s, 0)
		var c := color.lightened(0.12) if k % 2 else color
		for flip: float in [1.0, -1.0]:
			kit.tri(g - side * 0.4 * flip, mid, g + side * 0.4 * flip, c)
			kit.tri(mid - side * flip, g + out * 1.15 + Vector3(0, 0.25 * s, 0), mid + side * flip, c)


func _lilies(kit: MeshKit, g: Vector3, rng: RandomNumberGenerator) -> void:
	for k in 4:
		var q := g + Vector3(rng.randf_range(-1.6, 1.6), 0.02 * k, rng.randf_range(-1.6, 1.6))
		kit.cone(q, 0.6, 0.6, 0.06, 7, Color("3f9a4c") if not snow else Color("a9cbb8"))
		if k == 0:
			kit.cone(q + Vector3(0, 0.18, 0), 0.1, 0.3, 0.3, 6, Color("ffd0ea"))


## Trauerweide: runde Krone, von der duenne Zweige in weichem Bogen fast bis zum Boden haengen.
func _willow(kit: MeshKit, g: Vector3, leaf: Color, s: float) -> void:
	var bark := Color("7a6248")
	leaf.a = MeshKit.LEAF
	kit.cone(g + Vector3(0, 0.25 * s, 0), 0.50 * s, 0.30 * s, 0.5 * s, 6, bark.darkened(0.1))
	kit.cone(g + Vector3(0, 1.6 * s, 0), 0.30 * s, 0.20 * s, 2.6 * s, 6, bark)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 9
	ball.rings = 4
	for part: Array in [[Vector3(0, 3.25, 0), Vector3(1.35, 0.95, 1.35), 0.05], [Vector3(0.75, 2.95, 0.35), Vector3(0.85, 0.65, 0.85), 0.0], [Vector3(-0.7, 3.0, -0.4), Vector3(0.9, 0.7, 0.9), 0.0]]:
		var tone := leaf.lightened(part[2])
		tone.a = leaf.a
		kit.add(ball, Transform3D(Basis(Vector3.UP, g.x + part[0].x).scaled(part[1] * s), g + part[0] * s), tone)
	for k in 26:
		var a := k * TAU / 26.0 + g.x
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x) * 0.20 * s
		var far := 1.15 + 0.30 * absf(sin(k * 2.7))
		var low := 0.55 + 0.75 * absf(sin(k * 1.9 + g.z))
		var top := g + (out * far * 0.80 + Vector3(0, 3.35, 0)) * s
		var bow := g + (out * (far + 0.32) + Vector3(0, 2.55, 0)) * s
		var tip := g + (out * (far + 0.22) + Vector3(0, low, 0)) * s
		var tone := leaf.darkened(0.06 + 0.14 * (k % 3) / 2.0)
		tone.a = leaf.a
		for flip: float in [1.0, -1.0]:
			var w := side * flip
			kit.tri(top - w * 0.8, bow - w, top + w * 0.8, tone)
			kit.tri(top + w * 0.8, bow - w, bow + w, tone)
			kit.tri(bow - w, tip, bow + w, tone)


func _acacia(kit: MeshKit, g: Vector3, leaf: Color, s: float) -> void:
	kit.cone(g + Vector3(0, 1.5 * s, 0), 0.28 * s, 0.18 * s, 3.0 * s, 5, Color("7a5232"))
	kit.cone(g + Vector3(0, 3.2 * s, 0), 1.9 * s, 1.5 * s, 0.5 * s, 8, leaf)
	kit.cone(g + Vector3(0.9 * s, 3.7 * s, 0.3 * s), 1.1 * s, 0.7 * s, 0.4 * s, 7, leaf.lightened(0.12))


## Aufgeschichtete Steine: das einzige Zeichen fuer einen Schleichweg.
func _cairn(kit: MeshKit, at: Vector3, stone: Color) -> void:
	for i in 4:
		var r := 0.95 - i * 0.2
		kit.cone(at + Vector3(0.09 * (i % 2), 0.25 + i * 0.5, 0.07 * (i % 3)), r, r * 0.82, 0.52, 6, stone.lightened(0.1 * (i % 2)))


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
	# Krone in der Farbe der Landschaft
	var land := biome(Vector2(at.x, at.z), 0.5)
	var leaf: Color = Color("5fae9b") if land < 1 else CROWNS[land + 1][0]
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 1.7
	ball.radial_segments = 8
	ball.rings = 4
	for c: Array in [[Vector3(0, 9.0, 0), 4.0, leaf.lerp(Color("dfe9f5"), frost)], [Vector3(2.4, 7.6, 1.0), 2.6, leaf.darkened(0.12).lerp(Color("dfe9f5"), frost)], [Vector3(-2.2, 7.9, -1.0), 2.7, leaf.lightened(0.14).lerp(Color("dfe9f5"), frost)]]:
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
