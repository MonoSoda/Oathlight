class_name PrologueFilm
extends TitleScene
## Die Vorgeschichte als Film in 3D: drei Orte, jeder mit eigenem Licht. Der Huegel des Eides mit der Kette der
## neun Feuer, der letzte Turm mit dem Tal Hellgrund darunter und das Land, durch das die Horde zieht. Gebaut wird stueckweise,
## waehrend die Szene davor laeuft. Die Bausteine kommen vom Titelbild.

enum { HILL, EDGE, WAR }
const PLACE := [HILL, HILL, EDGE, EDGE, EDGE, WAR, WAR, HILL] # Ort je Szene, Szene 5 springt unterwegs auf den Huegel
const CHAIN := [Vector3(17, -20, 1.5), Vector3(-27, -48, 1.6), Vector3(26, -76, 1.8), Vector3(-20, -108, 2.0), Vector3(46, -128, 2.2), Vector3(-58, -146, 2.5), Vector3(6, -176, 2.7), Vector3(78, -196, 3.0)] # das neunte Feuer brennt auf dem Huegel
const VILLAGE := Vector2(64, -72)
const TOWER := Vector2(5.5, -8.0)
const TELLER := Vector2(-3.4, -4.6) # Stein mit den Strichen
const HERE := Vector2(-0.6, -2.4) # hier steht der Waechter
const VALLEY := Vector2(-3.0, -50.0) # Hellgrund, das Tal unter seinem Turm
const CUT := 0.76 # in Szene 5 springt der Film hier zurueck zur Feuerkette
const TINY := [0.35, 0.6, 1.0, 1.0] # so gross sind die Haufen je Grafikstufe

var done := -1 # letzter fertig gebauter Ort
var hurry := true # noch nichts zu sehen: so schnell wie moeglich bauen
var wind := 0.0 # fuer die Geraeusche
var fire := 0.0
var long := 7.0 # Dauer der laufenden Szene
var _where := HILL
var _lands: Array[Node3D] = []
var _grounds: Array[ShaderMaterial] = []
var _act := _shader("title_body")
var _sky_root := Node3D.new()
var _mood := ""
var _lights: Array = [[], [], []] # Feuer je Ort: {bits, k, lamp, power}
var _cast := {}
var _hearth := {}
var _doused: Array = []
var _walls: Array[Node3D] = [] # Feste um den Turm
var _cold := {}
var _burst: CPUParticles3D
var _snow: Array[CPUParticles3D] = [] # leicht, Sturm


func _init() -> void:
	super()
	_act.set_shader_parameter("film", 1.0)
	add_child(_sky_root)


func make(rich: int) -> void:
	level = rich
	crisp = crisp
	_run += 1
	var run := _run
	for land in 3:
		_root = Node3D.new()
		_root.visible = false
		add_child(_root)
		_where = land
		_woods.clear()
		_spots.clear()
		_plants.clear()
		_rng.seed = 11 + land
		_until = Time.get_ticks_usec() + SLICE
		if not await [_make_hill, _make_edge, _make_war][land].call(run):
			return
		_lands.append(_root)
		done = land


func _pause(run: int) -> bool:
	if not is_inside_tree():
		return false
	if Time.get_ticks_usec() > _until:
		var now := _where
		await get_tree().process_frame
		_where = now # die laufende Szene rechnet zwischendurch mit ihrem eigenen Boden
		_until = Time.get_ticks_usec() + (30000 if hurry else 4500)
	return run == _run and is_inside_tree()


func _set_crisp(on: bool) -> void:
	super(on)
	for m: ShaderMaterial in [_act] + _grounds:
		m.set_shader_parameter("crisp", float(on))


# ---------------------------------------------------------------- Boden

func _h(x: float, z: float) -> float:
	var d := -z
	if _where == HILL:
		var r := Vector2(x, z).length()
		var low := -13.0 + _noise.get_noise_2d(x * 0.8 + 50.0, z * 0.8) * 9.0
		var y := lerpf(_noise.get_noise_2d(x * 2.0, z * 2.0) * 0.5, low, smoothstep(9.0, 40.0, r) * smoothstep(-2.0, 14.0, d))
		y += smoothstep(13.0, 30.0, z) * 3.0
		for b: Vector3 in CHAIN:
			var far := Vector2(x, z).distance_to(Vector2(b.x, b.y))
			y = lerpf(y, -4.0 + b.z * 1.6, smoothstep(15.0 * b.z, 2.4 * b.z, far) * 0.9)
		y += smoothstep(0.6, 1.4, absf(x) / (d + 40.0)) * smoothstep(30.0, 120.0, d) * (20.0 + 44.0 * absf(_noise.get_noise_2d(x * 1.3 + 90.0, z * 1.3)))
		return y + smoothstep(215.0, 320.0, d) * (12.0 + 90.0 * absf(_noise.get_noise_2d(x * 0.9, z * 0.9 + 33.0)))
	if _where == EDGE:
		var rough := _noise.get_noise_2d(x * 2.2, z * 2.2)
		var y := rough * 0.55
		y += smoothstep(-13.0, -34.0, x) * (16.0 + 20.0 * absf(_noise.get_noise_2d(x * 3.0, z * 3.0)))
		y += smoothstep(9.0, 26.0, z) * 5.0
		var floor_y := -11.0 + _noise.get_noise_2d(x * 1.2, z * 1.2) * 1.6 + smoothstep(26.0, 60.0, absf(x + 3.0)) * 16.0
		y = lerpf(y, floor_y, smoothstep(9.0, 21.0, d + _noise.get_noise_2d(x * 3.0, 7.0) * 3.0))
		return y + smoothstep(88.0, 190.0, d) * (16.0 + 90.0 * absf(_noise.get_noise_2d(x * 1.1, z * 1.1 + 10.0)))
	var y := _noise.get_noise_2d(x * 1.2, z * 1.2) * 1.6 * smoothstep(4.0, 16.0, absf(x))
	y += smoothstep(26.0, 60.0, absf(x)) * smoothstep(52.0, 26.0, Vector2(x, z).distance_to(VILLAGE)) * -2.0
	y += smoothstep(0.7, 1.5, absf(x) / (d + 34.0)) * (18.0 + 40.0 * absf(_noise.get_noise_2d(x * 1.4, z * 1.4)))
	return y + smoothstep(190.0, 290.0, d) * (8.0 + 80.0 * absf(_noise.get_noise_2d(x, z)))


func _soil(p: Vector3, flat: float) -> Array:
	var tone := Color("6d9a4a").lerp(Color("a8a050"), 0.5 + 0.9 * _noise.get_noise_2d(p.x * 3.0, p.z * 3.0))
	var way := 9.0
	if _where == HILL:
		way = Vector2(p.x, p.z).length() - 3.0 # festgetreten rund um das Feuer
	elif _where == EDGE:
		tone = Color("e4ecfa")
	else:
		tone = Color("6a7048").lerp(Color("7a6248"), 0.5 + 0.9 * _noise.get_noise_2d(p.x * 3.0, p.z * 3.0))
		way = minf(absf(p.x + 1.5 * sin(p.z * 0.07)) - 5.0, Vector2(p.x, p.z).distance_to(VILLAGE) - 7.0)
	return [tone, way, smoothstep(0.86, 0.6, flat)]


func _field(_x: float, _z: float) -> float:
	return 0.0


func _bed(run: int, x0: float, z0: float, near: float, rows: Array, cols: Array) -> bool:
	var land := _shader("title_land")
	land.set_shader_parameter("road", Vector3(0.62, 0.50, 0.36) if _where != WAR else Vector3(0.40, 0.31, 0.30))
	land.set_shader_parameter("stone", Vector3(0.52, 0.48, 0.58) if _where != EDGE else Vector3(0.42, 0.47, 0.62))
	land.set_shader_parameter("snow", [58.0, -400.0, 60.0][_where])
	land.set_shader_parameter("doom", Vector2(0, -250))
	land.set_shader_parameter("foul", float(_where == WAR))
	_grounds.append(land)
	return await _land(run, land, x0, z0, near, 420.0, rows[level], cols[level], 2.2 if _where == EDGE else 1.35)


# ---------------------------------------------------------------- Orte

func _make_hill(run: int) -> bool:
	if not await _bed(run, 0.0, 34.0, 6.0, [70, 100, 140, 170], [70, 100, 150, 180]):
		return false
	for i in [260, 480, 800, 1300][level] as int:
		if i % 30 == 0 and not await _pause(run):
			return false
		var d := 20.0 + 210.0 * pow(_rng.randf(), 1.3)
		var x := _rng.randf_range(-1.0, 1.0) * (d + 26.0)
		if _noise.get_noise_2d(x * 1.5 + 40.0, d * 1.5) < -0.02 or CHAIN.any(func(b: Vector3) -> bool: return Vector2(b.x, b.y).distance_to(Vector2(x, -d)) < 6.0 * b.z):
			continue
		var y := _h(x, -d)
		if y > 22.0:
			continue
		var fir := _noise.get_noise_2d(x * 0.7 - 200.0, d * 0.7) > -0.05
		_tree("far_fir" if fir else "far_oak", Vector3(x, y, -d), _rng.randf_range(1.2, 1.9), Color.WHITE if fir else Color(["c9803a", "a8883a", "8f9a48"][_rng.randi() % 3]))
	for i in 26: # der Wald im Ruecken
		var x := -34.0 + i * 2.7 + _rng.randf_range(-1.0, 1.0)
		var z := 15.0 + absf(sin(i * 1.7)) * 8.0
		_tree("fir1" if i % 3 else "oak1", Vector3(x, _h(x, z), z), _rng.randf_range(1.3, 1.9), Color.WHITE if i % 3 else Color("c98a3e"))
	for b: Array in [[-9.0, 2.0, 1.2], [8.4, 4.0, 1.0], [-6.8, -7.4, 0.9], [9.5, -6.0, 1.3], [6.9, -8.8, 0.7], [-10.5, -3.6, 0.8]]:
		_plant(Clutter.ROCK, Vector3(b[0], _h(b[0], b[1]), b[1]), b[2], Color("d8d0d0"))
	if not await _carpet(run, 3000, 0.0, 15.0, 3.0, 40.0, [Color("7fa050"), Color("c2a850")], func(x: float, z: float) -> bool: return Vector2(x, z).length() > 5.2 and Vector2(x - 9.0, z + 12.0).length() > 4.5, [Color("fff0c8"), Color("ffcf6a")], 0.9):
		return false
	if not await _grow(run):
		return false
	var kit := MeshKit.new()
	for i in 14: # Feuerstelle und ein Ring alter Steine
		var a := i * TAU / 14.0
		kit.cone(Vector3(sin(a) * 1.45, 0.12, cos(a) * 1.45), 0.34, 0.24, 0.5, 5, STONE.darkened(0.25 + 0.1 * (i % 3)))
	for i in 9: # fuer jedes Feuer ein Stein, vorn bleibt der Blick frei
		var a := PI + (i - 4) * 0.42
		var at := Vector3(sin(a) * 8.3, _h(sin(a) * 8.3, cos(a) * 8.3) - 0.3, cos(a) * 8.3)
		kit.cone(at + Vector3(0, 1.3, 0), 0.62, 0.40, 2.6 + 0.4 * (i % 2), 5, STONE.darkened(0.12 + 0.06 * (i % 3)))
	for i in 5:
		var log := CylinderMesh.new()
		log.top_radius = 0.13
		log.bottom_radius = 0.16
		log.height = 1.9
		log.radial_segments = 6
		log.rings = 0
		kit.add(log, Transform3D(Basis(Vector3.UP, i * TAU / 5.0) * Basis(Vector3.RIGHT, 0.95), Vector3(sin(i * TAU / 5.0) * 0.4, 0.42, cos(i * TAU / 5.0) * 0.4)), Color("4a3222"))
	_add(kit, _built)
	_hearth = _torch(Vector3(0, 0.35, 0), 1.8, 6.0, 5.0, 20)
	for b: Vector3 in CHAIN:
		var at := Vector3(b.x, _h(b.x, b.y), b.y)
		_oath_tower(at, b.z)
	if not await _pause(run):
		return false
	# Der Kreis der Voelker
	var folk := ["captain", "archer", "dwarf", "wolf", "cat", "healer", "guard", "hare", "rider"]
	for i in folk.size():
		var a := PI + (i - 4) * 0.60
		var r := 4.6 if folk[i] != "rider" else 6.0
		_people("eid_%d" % i, folk[i], [[sin(a) * r, cos(a) * r, rad_to_deg(a) + 180.0, 1.0]])
		if not await _pause(run):
			return false
	# Die Abloesung am naechsten Turm
	var b: Vector3 = CHAIN[0]
	_people("alt", "guard", [[b.x - 4.3, b.y + 2.6, -60.0, 1.0]])
	_people("neu", "guard", [[b.x - 7.4, b.y + 3.6, 110.0, 1.0]])
	# Jahre spaeter: Tarin und das Heer am Hang
	_people("tarin", "hero", [[0.0, 2.9, 180.0, 1.12]])
	var army := [["guard-", -5.5, -16.0, 5, 4], ["archer-", 4.0, -15.0, 5, 3], ["dwarf-", 12.0, -20.0, 5, 3], ["wolf-", -14.0, -21.0, 4, 3], ["rider-", 1.0, -26.0, 5, 3], ["guard-", -9.0, -31.0, 7, 4], ["spear-", 11.0, -33.0, 7, 4], ["cat-", -21.0, -31.0, 4, 3]]
	for i in army.size():
		var u: Array = army[i]
		_people("heer_%d" % i, u[0], _rows(Vector2(u[1], u[2]), 180.0, u[3], maxi(2, roundi(u[4] * TINY[level])), 2.4 if u[0] == "rider-" else 1.7))
		if not await _pause(run):
			return false
	var first := _root.get_child_count()
	for i in 6:
		var x := -15.0 + i * 6.0
		var z := -18.0 - 5.0 * (i % 3)
		_flag(Vector3(x, _h(x, z), z), 5.6, Vector2(2.3, 1.3), [Color("2456b8"), Color("c23a3a"), Color("2f9a52")][i % 3])
	_cast["fahnen"] = {"nodes": _root.get_children().slice(first)}
	for i in 4:
		_mist(Vector3([-30.0, 30.0, -10.0, 40.0][i], -8.0 + i * 1.5, -60.0 - i * 40.0), Vector2(160.0 + i * 40.0, 10.0 + i * 3.0), Color(0.80, 0.70, 0.86, 0.34), i, 0.04)
	return true


func _make_edge(run: int) -> bool:
	if not await _bed(run, 0.0, 30.0, 6.0, [70, 100, 140, 170], [60, 90, 130, 150]):
		return false
	for i in 30:
		var x := -11.0 - 26.0 * _rng.randf()
		var z := _rng.randf_range(-12.0, 16.0)
		_tree("fir1", Vector3(x, _h(x, z) - 0.2, z), _rng.randf_range(0.9, 1.6), Color("dce6f4"))
	for i in 9:
		var x := 9.0 + _rng.randf() * 18.0
		var z := _rng.randf_range(5.0, 18.0)
		_tree("fir1", Vector3(x, _h(x, z) - 0.2, z), _rng.randf_range(0.8, 1.4), Color("dce6f4"))
	for i in 40:
		var side := -1.0 if i % 2 else 1.0
		var p := VALLEY + Vector2(side * _rng.randf_range(28.0, 56.0), _rng.randf_range(-34.0, 16.0))
		_tree("far_fir", Vector3(p.x, _h(p.x, p.y) - 0.2, p.y), _rng.randf_range(0.9, 1.5), Color("dce6f4"))
	if not await _grow(run):
		return false
	var kit := MeshKit.new()
	var lit := MeshKit.new()
	var at := Vector3(TOWER.x, _h(TOWER.x, TOWER.y), TOWER.y)
	_oath_tower(at, 1.45, Color("8c92ac"))
	_slab(kit, at + Vector3(0.0, -0.3, 4.35), Vector3(2.4, 3.9, 0.9), 0.0, Color("8c92ac").lightened(0.08))
	_slab(kit, at + Vector3(0.0, -0.3, 4.72), Vector3(1.6, 3.2, 0.3), 0.0, Color("4a3426"))
	for i in 26: # verschneite Brocken
		var p := Vector2(_rng.randf_range(-13.0, 15.0), _rng.randf_range(-13.0, 9.0))
		var big := _rng.randf_range(0.3, 0.9)
		if p.distance_to(HERE) > 3.4 and p.distance_to(TELLER) > 2.4:
			kit.cone(Vector3(p.x, _h(p.x, p.y) + 0.25 * big, p.y), big, big * 0.62, big * 0.9, 5 + i % 3, Color("7c84a0"))
			kit.cone(Vector3(p.x, _h(p.x, p.y) + 0.78 * big, p.y), big * 0.72, big * 0.36, big * 0.26, 5 + i % 3, Color("eef3ff"))
	# Der Stein mit den Wintern: Striche in Fuenferbuendeln
	var stone := Vector3(TELLER.x, _h(TELLER.x, TELLER.y) - 0.2, TELLER.y)
	var turn := 0.42
	var face := Basis(Vector3.UP, turn)
	_slab(kit, stone, Vector3(3.3, 2.7, 0.55), turn, Color("7f869e"))
	_slab(kit, stone + Vector3(0, 2.68, 0), Vector3(3.4, 0.16, 0.65), turn, Color("eef3ff"))
	for row in 4:
		for col in 5:
			if row * 5 + col >= 18: # achtzehn Fuenferbuendel, neunzig Naechte
				break
			var mid := Vector3(-1.28 + col * 0.60, 2.28 - row * 0.52, 0.30)
			for s in 4:
				_mark(lit, stone, face, mid + Vector3(s * 0.10 - 0.15, 0, 0), 0.03 * sin(s * 3.0 + col + row), 0.30)
			_mark(lit, stone, face, mid + Vector3(0, 0, 0.01), 1.05, 0.46)
	for i in 13: # Briefe, die nie jemand abgeholt hat
		var p := HERE + Vector2(-1.6 + 2.6 * fposmod(i * 0.618, 1.0), 0.5 + 1.5 * fposmod(i * 0.381, 1.0))
		_slab(lit, Vector3(p.x, _h(p.x, p.y) + 0.02 + 0.012 * i, p.y), Vector3(0.56, 0.03, 0.38), i * 1.3, Color("c9a868").darkened(0.05 * (i % 4)))
	for i in 9:
		var a := i * TAU / 9.0
		var p := Vector2(1.55, -0.9) + Vector2(sin(a), cos(a)) * 0.85
		kit.cone(Vector3(p.x, _h(p.x, p.y) + 0.1, p.y), 0.25, 0.17, 0.36, 5, Color("6c7288"))
	_add(kit, _built)
	_add(lit, _built)
	_torch(Vector3(1.55, _h(1.55, -0.9) + 0.1, -0.9), 1.35, 7.0, 3.6, 10)
	_people("wacht", "vharoth_frei", [[HERE.x, HERE.y, 20.0, 1.0]])
	_people("dunkel", "vharoth", [[HERE.x, HERE.y, 20.0, 1.0]])
	_keep_parts(at)
	# Hellgrund: Fenster mit Licht, spaeter Feuer, zuletzt nichts mehr
	var town := MeshKit.new()
	for i in 13:
		var p := VALLEY + Vector2(-19.0 + 7.6 * (i % 6) + 2.5 * sin(i * 2.0), -9.0 + 8.0 * (i / 6) + 1.5 * cos(i * 3.0))
		var ground := Vector3(p.x, _h(p.x, p.y) - 0.2, p.y)
		var big := 1.15 + 0.2 * (i % 3)
		_house(town, ground, big, 0.5 * sin(i * 1.7), false, false)
		_torch(ground + Vector3(0.5, 0.5, 1.5) * big, 0.8, 5.0, 0.0, 0)
	for i in 9:
		var p := VALLEY + Vector2(-19.0 + 4.9 * i, -5.0 + 5.0 * (i % 3))
		_torch(Vector3(p.x, _h(p.x, p.y) + 1.8, p.y), 2.6, 8.0, 0.0, 0, "camp")
	_add(town, _built)
	if not await _pause(run):
		return false
	for i in 6: # das Heer vom Eis
		_people("eis_%d" % i, "frost-", _rows(VALLEY + Vector2(-23.0 + i * 9.2, -30.0 - 4.0 * (i % 2)), 0.0, 5, maxi(2, roundi(4 * TINY[level])), 1.6))
		for j in 2:
			var p := VALLEY + Vector2(-25.0 + i * 9.2 + j * 4.0, -29.0 - 4.0 * (i % 2))
			_torch(Vector3(p.x, _h(p.x, p.y) + 2.4, p.y), 0.8, 5.0, 0.0, 0, "horde")
	for i in 4:
		_mist(Vector3([-26.0, 30.0, 0.0, -40.0][i], -6.0 + i * 2.0, -76.0 - i * 22.0), Vector2(120.0 + i * 50.0, 9.0 + i * 4.0), Color(0.62, 0.68, 0.88, 0.40), i + 20.0, 0.05)
	for i in 2: # leichter Schnee und der Sturm
		var flakes := _dust(Vector3(0, 6, 1), Vector3(17, 8, 13), [[40, 80, 140, 200], [90, 200, 420, 620]][i][level], [6.0, 2.4][i], Color("f2f6ff"), 0.085)
		flakes.direction = Vector3(-1, -0.4, 0.1)
		flakes.spread = 14.0
		flakes.initial_velocity_min = [0.6, 4.0][i]
		flakes.initial_velocity_max = [1.6, 8.0][i]
		flakes.gravity = Vector3(-0.2, [-0.4, -1.2][i], 0)
		_snow.append(flakes)
	return true


func _mark(kit: MeshKit, stone: Vector3, face: Basis, at: Vector3, tilt: float, long: float) -> void:
	var rod := BoxMesh.new()
	rod.size = Vector3(0.036, long, 0.03)
	kit.add(rod, Transform3D(face * Basis(Vector3.BACK, tilt), stone + face * at), Color("f0f2ff"))


func _make_war(run: int) -> bool:
	if not await _bed(run, 0.0, 24.0, 5.0, [70, 100, 140, 160], [80, 110, 150, 170]):
		return false
	for i in [120, 200, 300, 420][level] as int:
		var d := 12.0 + 150.0 * _rng.randf()
		var x := _rng.randf_range(-1.0, 1.0) * (d + 20.0)
		if absf(x) < 17.0 or Vector2(x, -d).distance_to(VILLAGE) < 26.0:
			continue
		_tree("far_fir", Vector3(x, _h(x, -d), -d), _rng.randf_range(1.0, 1.8), Color("5a4a72").lerp(Color("3c3450"), _rng.randf()))
	for i in 60:
		var x := _rng.randf_range(-24.0, 24.0)
		var z := _rng.randf_range(-46.0, 8.0)
		if absf(x) > 6.5:
			_plant(Clutter.ROCK if i % 3 == 0 else Clutter.TALL, Vector3(x, _h(x, z), z), _rng.randf_range(0.6, 1.4), Color("8a7a92"))
	if not await _grow(run):
		return false
	_doom(Vector3(0, 2, -205.0), 1.35, 4)
	# Die Horde. Vorn Vharoth.
	_people("vharoth", "vharoth", [[0.0, -22.0, 0.0, 1.15]])
	var horde := [["orc-", -7.5, -31.0, 5, 4], ["goblin-", 0.5, -32.0, 5, 4], ["orc-", 8.5, -31.0, 5, 4], ["ogre-", -4.0, -44.0, 3, 1], ["undead-", 8.0, -45.0, 6, 4], ["goblin-", -13.0, -47.0, 5, 4], ["darkelf-", 0.0, -56.0, 7, 4], ["orc-", -12.0, -63.0, 6, 4], ["orc-", 12.0, -63.0, 6, 4], ["undead-", 0.0, -76.0, 9, 4]]
	for i in horde.size():
		var u: Array = horde[i]
		_people("horde_%d" % i, u[0], _rows(Vector2(u[1], u[2]), 0.0, u[3], maxi(1, roundi(u[4] * TINY[level])), 3.4 if u[0] == "ogre-" else 1.75))
		if not await _pause(run):
			return false
	var first := _root.get_child_count()
	for i in 8:
		var x := (-1.0 if i % 2 else 1.0) * (4.2 + 4.0 * ((i / 2) % 2))
		_flag(Vector3(x, -0.4, -28.0 - i * 5.0), 6.2, Vector2(1.6, 2.6), TROPHIES[i % 4], true, true, 0.0, 0.15)
	_cast["banner"] = {"nodes": _root.get_children().slice(first)}
	for i in 6: # Feuerschalen am Weg
		var x := -11.0 if i % 2 else 11.0
		var z := -12.0 - i * 9.0
		_torch(Vector3(x, _h(x, z), z), 2.0, 8.0, 2.6 if i < 2 else 0.0, 8, "horde")
	# Das brennende Dorf
	var kit := MeshKit.new()
	for i in 9:
		var a := PI + (i + 0.5) * PI / 8.0 # im Halbkreis hinten, vorn wird gekaempft
		var p := VILLAGE + Vector2(cos(a) * 21.0, sin(a) * 12.0 - 1.0) if i < 8 else VILLAGE + Vector2(4, -23)
		var at := Vector3(p.x, _h(p.x, p.y) - 0.2, p.y)
		var big := 1.5 + 0.25 * (i % 3)
		_house(kit, at, big, a * 1.7, i % 4 != 0, i % 4 == 1)
		for j in (5 if level > 1 else 2):
			var at2 := at + Vector3(-1.5 + j * 0.75, 1.9 + 0.8 * (j % 2), 1.0 - 0.9 * (j % 2)) * big
			_torch(at2, (0.85 + 0.5 * fposmod(j * 0.7 + i * 0.31, 1.0)) * big, 6.0 if j == 1 else 0.0, 0.0, 8 if j == 1 and level > 0 else 0, "camp")
		if i % 3 == 0:
			_smoke(at + Vector3(0, 1, -2), Vector2(34, 36), i * 3.7, 0.8)
		if not await _pause(run):
			return false
	_add(kit, _built)
	for i in 4: # Glut im Dorf beleuchtet die Kaempfer
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(VILLAGE.x - 12.0 + i * 8.0, 4.5, VILLAGE.y - 3.0 + 4.0 * (i % 2))
		lamp.light_color = Color("ff8a3a")
		lamp.omni_range = 15.0
		lamp.light_energy = 2.0
		_root.add_child(lamp)
	var fights := [["guard-", "orc-", -9.0, 5.0, 5], ["archer-", "goblin-", 1.0, 1.5, 5], ["dwarf-", "orc-", 8.0, 5.5, 4], ["wolf-", "undead-", 0.0, 8.5, 5]]
	for i in fights.size():
		var u: Array = fights[i]
		var mid := VILLAGE + Vector2(u[2], u[3])
		_people("bund_%d" % i, u[0], _rows(mid + Vector2(-1.5, 0), 90.0, u[4], 2, 1.7))
		_people("feind_%d" % i, u[1], _rows(mid + Vector2(1.5, 0), -90.0, u[4], 2, 1.7))
		if not await _pause(run):
			return false
	var p := _dust(Vector3(VILLAGE.x, 4, VILLAGE.y + 6), Vector3(20, 5, 14), [30, 60, 120, 180][level], 5.0, Color("ffa040"), 0.10)
	p.direction = Vector3(0.6, 1, 0)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.8
	for i in 4:
		_mist(Vector3([-14.0, 16.0, 0.0, -20.0][i], 1.0 + i, -52.0 - i * 26.0), Vector2(70.0 + i * 34.0, 8.0 + i * 4.0), Color(0.42, 0.24, 0.50, 0.55), i + 40.0, 0.05)
	return true


# ---------------------------------------------------------------- Bausteine

## Feuer, das man klein drehen und loeschen kann
func _torch(at: Vector3, big: float, halo: float, glow: float, sparks: int, kind := "oath") -> Dictionary:
	var first := _root.get_child_count()
	_fire(at, big, kind, halo, 0.22, sparks if level > 0 else 0)
	var bits := _root.get_children().slice(first)
	for n: Node in bits:
		_halos.erase(n) # flackert in _burn
	var one := {"bits": bits, "k": 1.0, "lamp": null, "power": 2.4}
	if glow > 0.0:
		var lamp := OmniLight3D.new()
		lamp.position = at + Vector3(0, big * 0.8, 0)
		lamp.light_color = FIRES[kind][3]
		lamp.omni_range = glow * 3.0
		_root.add_child(lamp)
		one["lamp"] = lamp
	_lights[_where].append(one)
	return one


func _burn(one: Dictionary, k: float) -> void:
	one["k"] = k
	if one.has("runes"):
		(one["runes"] as Node3D).visible = k > 0.25
	for n: Node3D in one["bits"]:
		n.visible = k > 0.02
		if n is CPUParticles3D:
			(n as CPUParticles3D).emitting = k > 0.3
		else:
			n.scale = Vector3.ONE * maxf(k, 0.02) * (1.0 + 0.04 * sin(_clock * 11.0 + n.position.x))
	if one["lamp"]:
		(one["lamp"] as OmniLight3D).light_energy = one["power"] * k * (1.0 + 0.10 * sin(_clock * 9.0) + 0.06 * sin(_clock * 23.0))


## Feuerturm mit Schlitzen, die nur leuchten, solange er brennt
func _oath_tower(at: Vector3, s: float, stone := STONE) -> Dictionary:
	var kit := MeshKit.new()
	var lit := MeshKit.new()
	OathTower.build(kit, lit, at, s, stone)
	_add(kit, _built)
	var one := _torch(at + Vector3(0, OathTower.FIRE * s, 0), 2.7 * s, 6.5, 0.0, 0)
	one["runes"] = _add(lit, _bright)
	(one["runes"] as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return one


## Teile der Feste, die um seinen Turm aus dem Boden brechen: x, z zum Turm, Hoehe, Dicke
const WALLS := [[-7.5, 4.5, 9.0, 1.5], [7.5, 4.5, 9.5, 1.6], [-9.5, -2.0, 15.0, 2.1], [9.5, -1.5, 16.0, 2.2], [-6.0, -6.5, 22.0, 2.6], [6.5, -6.5, 25.0, 2.8], [0.0, -9.5, 28.0, 3.0], [-14.0, -6.0, 12.0, 2.0], [14.5, -6.5, 13.0, 2.1], [-3.6, 5.6, 5.0, 0.9], [3.6, 5.6, 5.4, 0.9]]

func _keep_parts(at: Vector3) -> void:
	var skin := _shader("title_built")
	skin.set_shader_parameter("scale", 2.0)
	for i in WALLS.size():
		var w: Array = WALLS[i]
		var kit := MeshKit.new()
		var lit := MeshKit.new()
		var tall: float = w[2]
		var r: float = w[3]
		var dusk := Color("3d3058").lightened(0.04 * (i % 3))
		kit.cone(Vector3(0, tall / 2.0 - 5.0, 0), r * 1.1, r * 0.66, tall + 10.0, 7, dusk)
		kit.cone(Vector3(0, tall, 0), r * 0.70, r * 1.0, r * 0.6, 7, dusk.lightened(0.10))
		kit.cone(Vector3(0, tall + r * 1.7, 0), r * 0.85, 0.0, r * 3.2, 7, Color("241640"))
		for j in 5: # Dornen
			var thorn := CylinderMesh.new()
			thorn.bottom_radius = r * 0.17
			thorn.top_radius = 0.0
			thorn.height = r * 1.7
			thorn.radial_segments = 4
			thorn.rings = 0
			var a := j * 2.4 + i
			var out := Vector3(sin(a), 0, cos(a))
			kit.add(thorn, OathTower.at_basis(Vector3.UP.cross(out).normalized(), (out + Vector3(0, 0.8, 0)).normalized(), out * r * 1.15 + Vector3(0, tall * (0.35 + 0.12 * j), 0)), Color("241640"))
		for j in 3:
			_slab(lit, Vector3(0, tall * (0.35 + 0.22 * j), r * (0.98 - 0.10 * j)), Vector3(r * 0.24, r * 0.8, r * 0.1), 0.0, Color("d870ff"))
		if i in [2, 3, 7, 8]: # Mauer nach vorn
			var side := -1.0 if w[0] < 0.0 else 1.0
			_wall(kit, Vector3(0, -6.0, 0), Vector3(-side * 2.0 if i in [2, 3] else -side * 4.5, -6.0, 6.5 if i in [2, 3] else 4.0), 11.0, 1.2, dusk)
		var node := Node3D.new()
		var old := _root
		old.add_child(node)
		_root = node
		_add(kit, skin)
		_add(lit, _bright).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root = old
		var p := at + Vector3(w[0], 0, w[1])
		p.y = _h(p.x, p.z) - 0.4
		node.position = p
		node.set_meta("home", p.y)
		_walls.append(node)
	_cold = _torch(at + Vector3(0, OathTower.FIRE * 1.45, 0), 4.6, 8.0, 0.0, 0, "horde")
	_lights[EDGE].pop_back()
	_burst = _dust(at + Vector3(0, 1, 1), Vector3(14, 1, 9), [30, 60, 110, 160][level], 1.6, Color("6a5a88"), 0.42)
	_burst.direction = Vector3.UP
	_burst.spread = 40.0
	_burst.initial_velocity_min = 3.0
	_burst.initial_velocity_max = 8.0
	_burst.gravity = Vector3(0, -9, 0)


## Wie weit die Feste schon gewachsen ist, 0 bis 1
func _raise(k: float) -> void:
	for i in _walls.size():
		var t := clampf(k * 2.1 - i * 0.10, 0.0, 1.0)
		var up := 1.0 - pow(1.0 - t, 3.0) + 0.07 * sin(t * PI) # schiesst etwas ueber
		_walls[i].visible = t > 0.0
		_walls[i].position.y = _walls[i].get_meta("home") - (1.0 - up) * (WALLS[i][2] + 11.0)
	_burn(_cold, _ease(0.62, 0.85, k))
	_burst.visible = k > 0.0
	_burst.emitting = k > 0.02 and k < 0.7


static func _rows(mid: Vector2, yaw: float, wide_n: int, deep_n: int, gap: float) -> Array:
	var list := []
	var way := Vector2(sin(deg_to_rad(yaw)), cos(deg_to_rad(yaw)))
	for r in deep_n:
		for c in wide_n:
			var p := mid - way * (r - (deep_n - 1) / 2.0) * gap * 1.15 + way.orthogonal() * (c - (wide_n - 1) / 2.0) * gap
			list.append([p.x + 0.16 * sin(r * 5.0 + c * 3.0), p.y + 0.16 * sin(r * 3.0 + c * 7.0), yaw + 5.0 * sin(c * 4.0 + r), 1.0])
	return list


func _people(id: String, kind: String, list: Array) -> void:
	var star: int = -1 if KGame.classic or list.size() > 1 else Squad.STARS.get(kind, -1)
	var mesh: Mesh
	if kind in Squad.STARS:
		mesh = KGame.build(kind, _body)
		Looks.enroll(mesh, [], true)
	else:
		mesh = _figure(kind if list.size() < 2 else kind.trim_suffix("-") + "-")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_color(i, Color.WHITE)
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = _act
	node.extra_cull_margin = 40.0 # sie laufen
	_root.add_child(node)
	var one := {"mm": mm, "node": node, "list": list, "star": star}
	if kind == "hero":
		var hot := MultiMeshInstance3D.new()
		hot.multimesh = MultiMesh.new()
		hot.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		hot.multimesh.use_custom_data = true
		hot.multimesh.use_colors = true
		hot.multimesh.mesh = Flame.blade()
		hot.multimesh.instance_count = 1
		hot.multimesh.set_instance_color(0, Color.WHITE)
		hot.material_override = _burning("oath", 1)
		hot.extra_cull_margin = 3.0
		hot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(hot)
		one["blade"] = hot
	_cast[id] = one
	_pose(id)


## Stellt eine Gruppe hin: um so viel verschoben, geht 0 bis 1, kaempft 0 bis 1, Geste wie im Spiel
func _pose(id: String, shift := Vector2.ZERO, walk := 0.0, fight := 0.0, gesture := 0, much := 0.0, turn := 0.0) -> void:
	var one: Dictionary = _cast[id]
	var mm: MultiMesh = one["mm"]
	var list: Array = one["list"]
	for i in list.size():
		var f: Array = list[i]
		var x: float = f[0] + shift.x
		var z: float = f[1] + shift.y
		var where := Transform3D(Basis(Vector3.UP, deg_to_rad(f[2] + turn)).scaled(Vector3.ONE * f[3]), Vector3(x, _h(x, z) - 0.04, z))
		var custom := Color(fposmod(i * 2.399 + f[0], 6.0), walk, fight, 0.0)
		if one["star"] >= 0:
			custom = Color(8.0 + gesture + 0.96 * clampf(much, 0.0, 1.0), one["star"] * 2.0 + walk, fight, 0.0)
		mm.set_instance_transform(i, where)
		mm.set_instance_custom_data(i, custom)
		if one.has("blade"):
			one["blade"].multimesh.set_instance_transform(0, where)
			one["blade"].multimesh.set_instance_custom_data(0, custom)


func _see(id: String, on: bool) -> void:
	for n: Node3D in _cast[id].get("nodes", [_cast[id].get("node")]):
		n.visible = on
	if _cast[id].has("blade"):
		_cast[id]["blade"].visible = on


# ---------------------------------------------------------------- Licht

const MOODS := {
	"eid": {"sky": ["e89458", "a8506a", "44346e", "1a1844"], "hi": "ffc890", "lo": "6a4a7c", "orb": "ffdca0", "at": Vector3(-0.42, 0.05, -1), "disc": 0.05, "glare": 0.42, "stars": 0.25, "cover": 0.45,
		"sun": ["ffb078", 0.95], "way": Vector3(-0.6, 0.5, 0.35), "all": ["8c7cc0", 0.50], "fog": ["8a5a68", 0.0032], "rim": 0.7, "own": 0.05, "bloom": 0.28, "rays": 0.10},
	"wache": {"sky": ["4a5a9a", "2a3a7a", "161c4c", "0a0c2a"], "hi": "7a8ad0", "lo": "202a5c", "orb": "e8eeff", "at": Vector3(0.62, 0.42, -1), "disc": 0.05, "glare": 0.35, "stars": 0.9, "moon": 1.0, "cover": 0.35,
		"sun": ["a8bcff", 0.55], "way": Vector3(-0.3, 0.7, 0.6), "all": ["6a7ccc", 0.50], "fog": ["2a3870", 0.0045], "rim": 0.5, "own": 0.04, "bloom": 0.35, "rays": 0.0},
	"rand": {"sky": ["d88a70", "6c6a9c", "2c4078", "121c42"], "hi": "ffd0b0", "lo": "56689c", "orb": "ffe2c0", "at": Vector3(-0.50, 0.04, -1), "disc": 0.045, "glare": 0.55, "stars": 0.4, "cover": 0.40,
		"sun": ["ffb890", 0.42], "way": Vector3(-0.7, 0.5, 0.5), "all": ["7088cc", 0.36], "fog": ["5c6698", 0.0040], "rim": 0.6, "own": 0.04, "bloom": 0.28, "rays": 0.08},
	"sturm": {"sky": ["6c7a96", "55637f", "3c4862", "2a334a"], "hi": "8c9ab4", "lo": "38435c", "orb": "dfe8f8", "at": Vector3(0.4, 0.5, -1), "disc": 0.0, "glare": 0.1, "stars": 0.0, "cover": 0.95,
		"sun": ["c8d4f4", 0.26], "way": Vector3(-0.3, 0.8, 0.6), "all": ["7f90b8", 0.40], "fog": ["66748f", 0.014], "rim": 0.3, "own": 0.0, "bloom": 0.2, "rays": 0.0},
	"verlassen": {"sky": ["26305e", "18204a", "0e1230", "06081a"], "hi": "3a4880", "lo": "10163a", "orb": "c8d4ff", "at": Vector3(0.6, 0.35, -1), "disc": 0.04, "glare": 0.18, "stars": 0.8, "moon": 1.0, "cover": 0.4,
		"sun": ["8aa0f0", 0.34], "way": Vector3(0.7, 0.6, -0.2), "all": ["46568f", 0.34], "fog": ["1c2450", 0.010], "rim": 0.8, "own": 0.0, "bloom": 0.5, "rays": 0.0},
	"finster": {"sky": ["2a2858", "1a1c48", "0e1032", "06071c"], "hi": "343a74", "lo": "10143a", "orb": "c0c8f8", "at": Vector3(-0.7, 0.6, -1), "disc": 0.03, "glare": 0.12, "stars": 0.8, "moon": 1.0, "cover": 0.4,
		"sun": ["7a8ce0", 0.30], "way": Vector3(-0.5, 0.7, 0.2), "all": ["46528c", 0.36], "fog": ["20244e", 0.0038], "rim": 0.4, "own": 0.0, "bloom": 0.45, "rays": 0.0},
	"horde": {"sky": ["c04a5c", "6c2a68", "321848", "160c2a"], "hi": "c86a8a", "lo": "2e1640", "orb": "ff9ab0", "at": Vector3(0.12, 0.04, -1), "disc": 0.0, "glare": 0.5, "stars": 0.1, "cover": 0.8, "omen": Color(0.42, 0.14, 0.60, 0.65),
		"sun": ["ff9a9a", 0.70], "way": Vector3(0.6, 0.6, 0.5), "all": ["80609c", 0.52], "fog": ["5e2c60", 0.0070], "rim": 0.9, "own": 0.08, "bloom": 0.45, "rays": 0.1},
	"brand": {"sky": ["ff7a38", "9a3440", "36203e", "140e24"], "hi": "ff9a5a", "lo": "3a2036", "orb": "ffb070", "at": Vector3(0.4, 0.02, -1), "disc": 0.0, "glare": 0.4, "stars": 0.1, "cover": 0.8, "omen": Color(0.36, 0.14, 0.46, 0.4),
		"sun": ["ffa468", 0.62], "way": Vector3(-0.4, 0.7, 0.6), "all": ["7a5080", 0.50], "fog": ["5c2c34", 0.0070], "rim": 0.8, "own": 0.06, "bloom": 0.32, "rays": 0.06},
	"morgen": {"sky": ["ffc27c", "e08a7c", "6a6cae", "2c3a7c"], "hi": "ffdcb0", "lo": "80608c", "orb": "fff2c0", "at": Vector3(0.05, 0.10, -1), "disc": 0.06, "glare": 0.50, "stars": 0.15, "cover": 0.45,
		"sun": ["ffd0a0", 0.98], "way": Vector3(-0.7, 0.55, -0.35), "all": ["8a90cc", 0.55], "fog": ["c08a80", 0.0030], "rim": 1.0, "own": 0.10, "bloom": 0.28, "rays": 0.18}}


func _light(mood: String) -> void:
	if mood == _mood:
		return
	_mood = mood
	var m: Dictionary = MOODS[mood] if mood in MOODS else Kindling.LIGHTS[mood]
	for n in _sky_root.get_children():
		n.free()
	var building := _root
	_root = _sky_root
	var sky := {"lift": 1.7, "bank": 0.30, "moon": m.get("moon", 0.0), "omen_at": Vector3(0.0, 0.1, -1.0), "omen": m.get("omen", Color(0, 0, 0, 0))}
	for i in 4:
		sky["c%d" % i] = Color(m["sky"][i])
	for key: String in ["hi", "lo", "orb"]:
		sky[key] = Color(m[key])
	for key: String in ["at", "disc", "glare", "stars", "cover"]:
		sky[key] = m[key]
	_air(sky, [Color(m["sun"][0]), m["sun"][1], 0.85], [Color(m["all"][0]), m["all"][1]], [Color(m["fog"][0]), m["fog"][1]], m["way"])
	_sky.set_shader_parameter("omen", sky["omen"]) # mit Deckkraft
	_root = building
	for one: ShaderMaterial in [_body, _act]:
		one.set_shader_parameter("sun", (m["way"] as Vector3).normalized())
		one.set_shader_parameter("rim_tint", _vec(Color(m["sun"][0])))
		one.set_shader_parameter("rim_power", m["rim"])
		one.set_shader_parameter("own_light", Vector3.ONE * m["own"])
	for one: ShaderMaterial in _grounds + [_leaf]:
		one.set_shader_parameter("haze", _dusk(Color(m["fog"][0]), 0.5))
		one.set_shader_parameter("thick", m["fog"][1])
	_leaf.set_shader_parameter("back", Vector3(0.30, 0.22, 0.08) * m["sun"][1])
	show = {"rays": m["rays"], "ray_tint": _vec(Color(m["sun"][0])), "bloom": m["bloom"], "quiet": 0.0, "vivid": 1.06}


# ---------------------------------------------------------------- Film

static func _ease(from: float, to: float, t: float) -> float:
	return smoothstep(from, to, t)


## Kamerafahrt: k laeuft 0 bis 1
func _ride_to(a: Vector3, b: Vector3, to_a: Vector3, to_b: Vector3, fov_a: float, fov_b: float, k: float) -> void:
	k = lerpf(k, smoothstep(0.0, 1.0, k), 0.6)
	eye.position = a.lerp(b, k)
	eye.look_at(to_a.lerp(to_b, k))
	eye.rotate_object_local(Vector3.BACK, 0.004 * sin(_clock * 0.7)) # nie ganz starr
	eye.fov = lerpf(fov_a, fov_b, k) * (1.0 + 0.32 * clampf(1.9 - float(size.x) / size.y, 0.0, 0.9)) # aufgeklappt und hochkant mehr Blickfeld


## Welcher Ort gebraucht wird
func ready_for(step_no: int) -> bool:
	return done >= PLACE[step_no]


## Zeigt Szene step_no zum Zeitpunkt t (Sekunden), part = Anteil an ihrer Laenge
func roll(step_no: int, t: float, part: float, delta: float) -> void:
	long = t / maxf(part, 0.001)
	_clock += delta
	_sky.set_shader_parameter("clock", _clock)
	var building := _where
	var land: int = PLACE[step_no]
	if step_no == 4 and part > CUT:
		land = HILL
	_where = land
	for i in _lands.size():
		_lands[i].visible = i == land
	match step_no:
		0: _oath(t, part)
		1: _relief(t, part)
		2: _last_tower(t, part)
		3: _nobody(t, part)
		4: _darkness(t, part, land)
		5: _horde(t, part)
		6: _burning_village(t, part)
		7: _rise(t)
	_where = building


## Wer auf dem Huegel zu sehen ist: die Voelker von damals oder Tarin und das Heer
func _hill_folk(old: bool, new: bool) -> void:
	for id: String in _cast:
		if id.begins_with("eid_") or id in ["alt", "neu"]:
			_see(id, old)
		elif id.begins_with("heer_") or id in ["tarin", "fahnen"]:
			_see(id, new)


func _oath(t: float, part: float) -> void:
	_light("eid")
	_hill_folk(true, false)
	fire = 0.5
	wind = 0.15
	for i in 9: # einer nach dem anderen hebt die Waffe zum Schwur
		var up := _ease(1.4 + 0.22 * absf(i - 4.0), 2.6 + 0.22 * absf(i - 4.0), t)
		_pose("eid_%d" % i, Vector2.ZERO, 0.0, -0.95 * up)
	_burn(_hearth, 0.55 + 0.45 * _ease(1.6, 3.4, t))
	for i in CHAIN.size(): # die Kette entzuendet sich bis zum Horizont
		var at := 4.6 + i * 0.42
		_burn(_lights[HILL][i + 1], _ease(at, at + 0.5, t) * (1.0 + 0.35 * _ease(at + 0.6, at + 0.2, t)))
	if part < 0.44:
		_ride_to(Vector3(-5.6, 1.5, 8.2), Vector3(1.4, 2.3, 9.4), Vector3(0, 2.0, 0), Vector3(0, 2.2, -1), 40.0, 44.0, part / 0.44)
	else:
		_ride_to(Vector3(0.5, 5.0, 14.0), Vector3(-1.0, 17.0, 17.0), Vector3(0, 1.0, -12), Vector3(3, -1.0, -70), 50.0, 50.0, (part - 0.44) / 0.56)


func _relief(t: float, part: float) -> void:
	_light("wache")
	_hill_folk(true, false)
	fire = 0.35
	wind = 0.2
	for one: Dictionary in _lights[HILL]:
		_burn(one, 1.0)
	var b: Vector3 = CHAIN[0]
	var come := _ease(0.0, 2.2, t)
	_pose("neu", Vector2(-3.2, 1.6) * (1.0 - come), 0.8 if t < 2.0 else 0.0)
	var go := maxf(t - 3.4, 0.0) * 1.1
	_pose("alt", Vector2(-0.55, 0.85) * go, 0.8 if go > 0.0 else 0.0, -0.8 * _ease(2.2, 2.7, t) * _ease(3.4, 3.1, t), 0, 0.0, 0.0 if go <= 0.0 else 25.0)
	var foot := Vector3(b.x - 5.8, _h(b.x - 5.8, b.y + 3.0), b.y + 3.0)
	var top := Vector3(b.x, _h(b.x, b.y) + 12.5, b.y)
	var k := _ease(0.42, 1.0, part)
	_ride_to(foot + Vector3(-1.5, 2.2, 7.6), foot + Vector3(-2.6, 2.6, 8.4), foot + Vector3(1.0, 1.9, 0), top, 42.0, 50.0, k)


## Lichter am Turm und unten im Tal, jeweils 0 bis 1
func _edge_lights(his: float, windows: float, burning: float, army: float) -> void:
	_raise(0.0)
	for i in _lights[EDGE].size():
		var k := his
		if i >= 24:
			k = army
		elif i >= 15: # ein Haus nach dem anderen faengt Feuer
			k = clampf(burning * 9.0 - (i - 15), 0.0, 1.0)
		elif i >= 2: # ein Fenster nach dem anderen wird dunkel
			k = clampf(windows * 13.0 - (i - 2), 0.0, 1.0)
		_burn(_lights[EDGE][i], k)


func _last_tower(t: float, part: float) -> void:
	_light("rand")
	_see("wacht", true)
	_see("dunkel", false)
	fire = 0.3
	wind = 0.4
	_snow[1].visible = false
	_edge_lights(1.0, 1.0, 0.0, 0.0)
	for i in 6:
		_see("eis_%d" % i, false)
	if part < 0.5:
		_pose("wacht", Vector2.ZERO, 0.0, 0.0, 0, 0.0, 150.0) # er schaut ins Tal
		_ride_to(Vector3(-7.0, 9.5, 20.0), Vector3(-4.5, 7.0, 13.5), Vector3(0, 5.0, -12), Vector3(-0.5, 3.0, -14), 52.0, 50.0, part / 0.5)
	else: # ueber seine Schulter: Dort unten brennt Licht. Er winkt hinunter.
		_pose("wacht", Vector2.ZERO, 0.0, 0.0, Squad.CALL, _ease(4.6, 5.3, t) * _ease(6.9, 6.3, t), 150.0)
		_ride_to(Vector3(1.6, 3.6, 3.4), Vector3(0.9, 4.2, 1.4), Vector3(-1.6, 0.2, -16), Vector3(-2.2, -1.4, -20), 44.0, 40.0, (part - 0.5) / 0.5)


func _nobody(t: float, part: float) -> void:
	_light("sturm")
	_see("wacht", true)
	_see("dunkel", false)
	fire = 0.35
	wind = 1.0
	_snow[1].visible = true
	_edge_lights(0.7, _ease(3.0, 0.8, t), _ease(1.0, 4.0, t), 1.0)
	for i in 6: # sie kommen ueber das Eis
		_see("eis_%d" % i, true)
		_pose("eis_%d" % i, Vector2(0, minf(t, 6.0) * 1.9), 0.8 if t < 6.0 else 0.0)
	if part < 0.42:
		_pose("wacht", Vector2.ZERO, 0.0, 0.0, Squad.SHOCK, _ease(0.4, 1.0, t), 160.0)
		_ride_to(Vector3(1.4, 4.0, 1.2), Vector3(0.6, 4.6, -3.2), Vector3(-2.2, -2.0, -22), Vector3(-2.6, -4.6, -26), 42.0, 40.0, part / 0.42)
	elif part < 0.62: # neunzig Naechte
		_pose("wacht", Vector2(30, 30))
		var at := Vector3(TELLER.x, _h(TELLER.x, TELLER.y) + 1.3, TELLER.y)
		_ride_to(at + Vector3(0.1, 0.4, 2.6), at + Vector3(0.3, 0.3, 3.4), at + Vector3(-0.3, 0.2, 0), at + Vector3(0.0, 0.1, 0), 44.0, 44.0, (part - 0.42) / 0.20)
	else: # er steht zwischen dem Feuer und dem Weg hinunter
		_pose("wacht", Vector2.ZERO, 0.0, 0.0, Squad.GRIEF, _ease(_hold_at(0.64), _hold_at(0.78), t), 0.0)
		_ride_to(Vector3(0.5, 2.6, 1.7), Vector3(1.4, 2.9, 4.8), Vector3(-0.6, 2.6, -2.4), Vector3(-0.4, 2.1, -2.4), 38.0, 46.0, (part - 0.62) / 0.38)


## Sekunde zu einem Anteil der laufenden Szene
func _hold_at(part: float) -> float:
	return part * long


func _darkness(t: float, part: float, land: int) -> void:
	fire = 0.0
	wind = 0.6
	if land == EDGE:
		_light("verlassen")
		_snow[1].visible = false
		var out := _ease(0.31, 0.25, part)
		fire = 0.25 * out
		_edge_lights(out, 0.0, 0.0, 0.0)
		for i in 6:
			_see("eis_%d" % i, false)
		var turned := part > 0.32 # als es dunkel ist, steht dort ein anderer
		_see("wacht", not turned)
		_see("dunkel", turned)
		if part < 0.14: # das Tal ohne Lichter
			_pose("wacht", Vector2.ZERO, 0.0, 0.0, Squad.GRIEF, 1.0, 150.0)
			_ride_to(Vector3(1.6, 3.6, 3.4), Vector3(1.3, 3.8, 2.6), Vector3(-1.6, 0.2, -16), Vector3(-1.8, -0.4, -17), 44.0, 43.0, part / 0.14)
			return
		_pose("wacht", Vector2.ZERO, 0.0, 0.0, Squad.GRIEF, _ease(0.28, 0.18, part), 0.0)
		_pose("dunkel", Vector2.ZERO, 0.0, 0.0, Squad.RAGE, _ease(0.44, 0.50, part))
		if part < 0.42:
			_ride_to(Vector3(0.7, 2.5, 2.8), Vector3(0.5, 2.6, 1.2), Vector3(-0.6, 2.5, -2.4), Vector3(-0.6, 2.9, -2.4), 40.0, 36.0, (part - 0.14) / 0.28)
			return
		# Rund um seinen Turm bricht die Feste aus dem Boden
		var k := (part - 0.42) / (CUT - 0.42)
		_raise(k)
		wind = 1.0
		_ride_to(Vector3(-2.2, 2.0, 10.0), Vector3(-5.0, 7.0, 25.0), Vector3(2.0, 6.5, -6.0), Vector3(4.6, 11.5, -9.0), 52.0, 56.0, k)
		if k < 0.8: # der Boden bebt
			eye.position += Vector3(sin(t * 47.0), cos(t * 53.0), 0.0) * 0.07 * (1.0 - k)
		return
	_light("finster")
	_hill_folk(false, false)
	for i in CHAIN.size(): # von hinten nach vorn erlischt die Kette
		var at := CUT + 0.02 + (CHAIN.size() - 1 - i) * 0.018
		_burn(_lights[HILL][i + 1], _ease(at + 0.03, at, part))
	_burn(_hearth, _ease(0.955, 0.92, part))
	fire = 0.2 * _ease(0.955, 0.92, part)
	_ride_to(Vector3(-1.0, 13.0, 19.0), Vector3(0.0, 5.5, 13.5), Vector3(3, -1.0, -70), Vector3(0, 1.4, -10), 50.0, 46.0, (part - CUT) / (1.0 - CUT))


func _horde(t: float, part: float) -> void:
	_light("horde")
	fire = 0.3
	wind = 0.4
	var gone := Vector2(0, t * 1.75)
	_pose("vharoth", gone, 0.62)
	for i in 10:
		_pose("horde_%d" % i, gone, 0.85)
	for n: Node3D in _cast["banner"]["nodes"]:
		if not n.has_meta("home"):
			n.set_meta("home", n.position)
		n.position = (n.get_meta("home") as Vector3) + Vector3(0, 0.05 * absf(sin(t * 9.0 + n.position.z)), gone.y)
	for one: Dictionary in _lights[WAR]:
		_burn(one, 1.0)
	var him := -22.0 + gone.y
	if part < 0.36: # nur Stiefel und Banner im Dunst
		_ride_to(Vector3(4.6, 0.9, him + 8.5), Vector3(3.0, 1.1, him + 7.0), Vector3(-1.0, 1.7, him - 6.0), Vector3(-0.4, 2.0, him - 5.0), 46.0, 44.0, part / 0.36)
	elif part < 0.70: # sein Gesicht
		_ride_to(Vector3(-1.9, 1.7, him + 5.2), Vector3(-1.2, 2.2, him + 3.9), Vector3(0.1, 3.0, him), Vector3(0.0, 3.4, him), 42.0, 38.0, (part - 0.36) / 0.34)
	else: # das ganze Heer
		_ride_to(Vector3(-9.0, 9.0, him + 13.0), Vector3(-6.0, 17.0, him + 17.0), Vector3(0, 2.0, him - 22.0), Vector3(0, 4.0, him - 60.0), 52.0, 52.0, (part - 0.70) / 0.30)


func _burning_village(t: float, part: float) -> void:
	_light("brand")
	fire = 1.0
	wind = 0.3
	for one: Dictionary in _lights[WAR]:
		_burn(one, 1.0)
	for i in 4:
		_pose("bund_%d" % i, Vector2(0.10 * sin(t * 2.0 + i), 0), 0.0, 1.0)
		_pose("feind_%d" % i, Vector2(-0.10 * sin(t * 2.3 + i), 0), 0.0, 1.0)
	var c := Vector3(VILLAGE.x, _h(VILLAGE.x, VILLAGE.y), VILLAGE.y)
	if part < 0.5:
		_ride_to(c + Vector3(-15, 2.4, 14.0), c + Vector3(-5.0, 2.2, 15.0), c + Vector3(-7, 2.0, 3), c + Vector3(1.0, 1.8, 3), 46.0, 46.0, part / 0.5)
	else:
		_ride_to(c + Vector3(9, 4.0, 18.0), c + Vector3(13.0, 13.0, 26.0), c + Vector3(1, 1.5, 2), c + Vector3(-2, 3.0, -12), 48.0, 52.0, (part - 0.5) / 0.5)


func _rise(t: float) -> void:
	_light("morgen")
	_hill_folk(false, true)
	wind = 0.3
	var lit := _ease(4.7, 5.3, t)
	fire = 0.6 * lit
	# Er kommt den Huegel herauf, haelt an der kalten Feuerstelle inne und hebt das Schwert
	var come := 1.0 - minf(t / 2.9, 1.0)
	var still := t > 2.9
	var call_up := _ease(3.9, 4.8, t)
	_pose("tarin", Vector2(0.0, 5.4 * come), 0.0 if still else 0.7, 0.0, Squad.CALL if t > 3.9 else Squad.BOW, call_up if t > 3.9 else 0.75 * _ease(2.9, 3.4, t) * _ease(3.9, 3.5, t))
	_cast["tarin"]["blade"].visible = t > 4.7
	_burn(_hearth, lit * (0.5 if t < 6.3 else 1.0) * (1.0 + 0.5 * _ease(5.9, 5.1, t)))
	for i in CHAIN.size():
		var at := 8.0 + i * 0.35
		_burn(_lights[HILL][i + 1], _ease(at, at + 0.5, t))
	for i in 8: # das Heer hebt die Waffen
		_pose("heer_%d" % i, Vector2.ZERO, 0.0, -0.95 * _ease(6.6 + 0.12 * i, 7.4 + 0.12 * i, t))
	if t < 3.7:
		_ride_to(Vector3(-2.6, 0.7, -3.4), Vector3(-1.7, 1.5, -2.6), Vector3(0, 1.4, 6.5), Vector3(0.0, 2.2, 2.9), 44.0, 42.0, t / 3.7)
	elif t < 6.3:
		_ride_to(Vector3(-2.7, 1.5, 1.5), Vector3(-3.4, 1.0, 1.1), Vector3(0.0, 2.6, 3.0), Vector3(0.1, 3.1, 2.8), 42.0, 48.0, (t - 3.7) / 2.6)
	else:
		_ride_to(Vector3(2.4, 3.8, 8.4), Vector3(0.0, 10.5, 16.5), Vector3(-0.6, 2.0, -8.0), Vector3(0, 10.0, -60.0), 46.0, 54.0, minf((t - 6.3) / 8.0, 1.0))
