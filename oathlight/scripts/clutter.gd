class_name Clutter
extends Node3D
## Zusaetzlicher Bewuchs fuer die Grafikstufen Hoch und Ultra. Erst kommen Gruppen, die zusammengehoeren
## (Felsen mit Farn, Blumenfelder, Heide, Schilf, Geroell), dann ein Teppich aus Gras dazwischen.
## Alles bleibt niedriger als ein Soldat, versperrt nichts und ist kein Versteck.

const STEP := 6.6 # Abstand der Gruppen
const CARPET := 108000
const PARTS := 8 # Karte in 8 x 8 Stuecke, damit nur Sichtbares gezeichnet wird
enum { GRASS, TALL, FERN, BUSH, PEBBLES, ROCK, LOG, STUMP, TOADS, DAISY, HEATHER, REED, SLAB, THORN }
const SOLID := [PEBBLES, ROCK, LOG, STUMP, TOADS, SLAB]
const SHADY := [BUSH, ROCK, LOG, STUMP, SLAB]
## Je Landschaft (zuerst die Wiese) welche Gruppen wie oft: Felsgarten, Buschwerk, Blumenfeld, Hohes Gras, Heide, Totholz, Truemmer, Dornen
const MIX: Array = [[1, 3, 5, 5, 1, 1, 0, 0], [1, 4, 1, 3, 1, 4, 0, 0], [7, 2, 1, 2, 4, 0, 0, 0], [1, 4, 3, 6, 0, 1, 0, 0], [3, 1, 2, 5, 1, 0, 4, 0], [1, 2, 8, 3, 2, 0, 0, 0], [4, 0, 0, 2, 2, 2, 1, 5]]

## Alter Wald: gemalte Bilder statt Netze (Sorte in crowns.gd, Anteil). Was hier fehlt, bleibt dort weg.
const PAINTED := {BUSH: [3, 1.0], REED: [4, 0.22], FERN: [5, 0.16], TALL: [4, 0.035], THORN: [3, 0.3], ROCK: [-1, 1.0], LOG: [-1, 1.0], STUMP: [-1, 1.0], SLAB: [-1, 1.0], TOADS: [-1, 0.7], PEBBLES: [-1, 0.5]}

var _all: Array[MultiMesh] = []
var _kinds := PackedInt32Array()
var _meshes: Array[Mesh] = []
var _firm: Array[bool] = [] # dazu: Stein, Holz oder Busch
var _t: Terrain
var _rng := RandomNumberGenerator.new()
var _chunks := {}


func setup(t: Terrain) -> void:
	_t = t
	_rng.seed = t.level["seed"] + 333
	var half := Terrain.SIZE / 2.0
	var count := int((Terrain.SIZE - 8.0) / STEP)
	for z in count:
		for x in count:
			_group(Vector2(x + _rng.randf(), z + _rng.randf()) * STEP + Vector2.ONE * (4.0 - half))
	for i in CARPET:
		var p := Vector2(_rng.randf_range(4.0 - half, half - 4.0), _rng.randf_range(4.0 - half, half - 4.0))
		if t.in_forest(p):
			if i % 4 == 0:
				_put(FERN, p, 1.0)
			continue
		# Mal dicht, mal kurz gefressen
		var thick := t._noise.get_noise_2d(p.x * 1.4 + 700.0, p.y * 1.4)
		if thick < -0.22 and _rng.randf() < 0.6:
			continue
		_put(TALL if thick > 0.24 and _rng.randf() < 0.4 else GRASS, p, 1.0)
	_build()


## Darf hier etwas wachsen? Wege, Felder, Doerfer, Burg und Steilhaenge bleiben frei.
func _free(p: Vector2, h: float, kind: int) -> bool:
	if absf(p.x) > Terrain.HALF - 3.0 or absf(p.y) > Terrain.HALF - 3.0:
		return false
	if h < (-1.0 if kind == REED else -0.12) or _t.is_cliff(p) or _t._in_field(p):
		return false
	if _t.near_road(p, 3.7 if kind in [GRASS, PEBBLES, DAISY] else 4.9) or (_t.castle and (_t.castle.bare(p) or kind not in [GRASS, TALL, DAISY, FERN, BUSH] and _t.castle.inside(p))):
		return false
	for v in _t.places:
		if p.distance_squared_to(v) < (225.0 if kind in [GRASS, DAISY, PEBBLES] else 324.0):
			return false
	return true


func _put(kind: int, p: Vector2, s: float, hue := Color.WHITE) -> void:
	var h := _t.height(p.x, p.y)
	if not _free(p, h, kind):
		return
	if _t.snow and kind in [DAISY, TOADS, HEATHER]:
		kind = GRASS
	var land := _t.biome(p, _rng.randf())
	var tone := hue
	if kind in SOLID:
		tone = Color.WHITE.darkened(_rng.randf() * 0.18)
	elif hue == Color.WHITE:
		tone = Color("4f8f45").lerp(Color("8db350"), _rng.randf())
		if land >= 0:
			tone = tone.lerp(Terrain.TUFTS[land], 0.65)
		if kind == BUSH:
			tone = Terrain.CROWNS[land + 1][_rng.randi() % 3].lerp(tone, 0.45)
		elif kind == TALL:
			tone = tone.lerp(Color("d8c765"), 0.28)
		elif kind == REED:
			tone = Color("7fa548").lerp(Color("b5b058"), _rng.randf())
		elif kind == THORN:
			tone = Color("6a4560").lerp(Color("8a5a4a"), _rng.randf())
		elif kind == FERN:
			tone = tone.darkened(0.1)
	if _t.snow and kind not in [LOG, STUMP]:
		tone = tone.lerp(Color("dce8f5"), 0.4 if kind in SOLID else 0.62)
	var size := s * _rng.randf_range(0.8, 1.25)
	var key := Vector3i(int((p.x + Terrain.HALF) / Terrain.SIZE * PARTS), int((p.y + Terrain.HALF) / Terrain.SIZE * PARTS), kind)
	_chunks.get_or_add(key, []).append([Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(size, size * _rng.randf_range(0.88, 1.15), size)), Vector3(p.x, h - 0.03, p.y)), tone])


## Locker um die Mitte gestreut, innen dichter
func _around(kind: int, mid: Vector2, many: int, far: float, s := 1.0, hue := Color.WHITE) -> void:
	for i in many:
		_put(kind, mid + Vector2.from_angle(_rng.randf() * TAU) * far * pow(_rng.randf(), 0.7), s, hue)


func _group(p: Vector2) -> void:
	if _t.in_forest(p):
		return
	var h := _t.height(p.x, p.y)
	if h < 0.12:
		# Ufer: Schilf in dichten Buendeln, davor Steine
		if h > -0.95:
			_around(REED, p, 12, 2.6)
			_around(PEBBLES, p, 4, 3.4)
		return
	if _t.near_cliff(p):
		if _rng.randf() < 0.45:
			_put(ROCK, p, 1.1)
			_around(ROCK, p, 1, 2.4, 0.6)
		_around(PEBBLES, p, 6, 3.4)
		_around(FERN, p, 6, 3.0)
		_around(BUSH, p, 3, 3.0, 0.9)
		_around(TALL, p, 7, 3.6)
		return
	if _t.in_forest(p + Vector2(4.5, 0)) or _t.in_forest(p - Vector2(4.5, 0)) or _t.in_forest(p + Vector2(0, 4.5)) or _t.in_forest(p - Vector2(0, 4.5)):
		# Waldsaum: niedrig, damit der Rand des Verstecks klar bleibt
		_around(FERN, p, 12, 3.4, 1.25)
		_around(BUSH, p, 2, 3.0, 0.8)
		_around(TOADS, p, 2, 3.0)
		if _rng.randf() < 0.35:
			_put(STUMP if _rng.randf() < 0.6 else LOG, p, 1.0)
		return
	if _t.near_road(p, 8.0) and _rng.randf() < 0.6:
		# Wegrand: Gestruepp und hohes Gras saeumen den Sand
		_around(BUSH, p, 3, 2.6, 1.1)
		_around(TALL, p, 16, 3.4, 1.2)
		_around(PEBBLES, p, 3, 3.4)
		return
	var land := _t.biome(p, _rng.randf())
	var luck := _rng.randi_range(1, 16)
	var what := 0
	for part: int in MIX[land + 1]:
		luck -= part
		if luck <= 0:
			break
		what += 1
	match what:
		0: # Felsgarten
			_put(ROCK, p, 1.5)
			_around(ROCK, p, 2, 2.2, 0.7)
			_around(PEBBLES, p, 5, 3.0)
			_around(FERN, p, 6, 2.6)
			_around(TALL, p, 9, 3.2)
		1: # Buschwerk
			_around(BUSH, p, 4, 2.4, 1.7)
			_around(BUSH, p, 6, 3.8, 1.0)
			_around(FERN, p, 5, 3.2)
			_around(TALL, p, 7, 3.6)
		2: # Blumenfeld in einer Farbe mit Tupfern
			var hues: Array[Color] = [Color("fff6ea"), Color("ffd45c"), Color("cf9bff"), Color("ff8fae"), Color("8fb8ff"), Color("ff7a5c")]
			var pick := posmod(int(p.x / 26.0) + int(p.y / 31.0) * 2 + _t.level["seed"], hues.size())
			_around(DAISY, p, 46, 4.6, 1.6, hues[pick])
			_around(DAISY, p, 6, 4.8, 1.0, hues[(pick + 1) % hues.size()])
			_around(GRASS, p, 8, 4.4)
		3: # Hohes Gras
			_around(TALL, p, 36, 4.6, 1.35)
			_around(BUSH, p, 1, 3.0, 0.8)
		4: # Heide
			_around(HEATHER, p, 34, 4.2, 1.35, Color("b06ac0") if land != 1 else Color("7f9ae0"))
			_around(ROCK, p, 1, 2.0, 0.7)
			_around(GRASS, p, 5, 4.0)
		5: # Totholz
			_put(LOG, p, 1.15)
			_put(STUMP, p + Vector2(1.7, 0.9), 1.0)
			_around(TOADS, p, 5, 2.0, 1.2)
			_around(FERN, p, 8, 3.0)
		6: # Truemmer
			_around(SLAB, p, 4, 2.8)
			_around(PEBBLES, p, 6, 3.4)
			_around(TALL, p, 9, 3.4)
		_: # Dornen
			_around(THORN, p, 9, 3.0, 1.1)
			_around(PEBBLES, p, 5, 3.2)


func _build() -> void:
	var blade := ShaderMaterial.new()
	blade.shader = load("res://scripts/grass.gdshader")
	var solid := MeshKit.paint_material()
	var meshes: Array[Mesh] = [_grass(blade), _tall(blade), _fern(blade), Foliage.bush(_t.tree_material), _pebbles(solid), _rock(solid), _log(solid), _stump(solid), _toads(solid), _daisies(blade), _heather(blade), _reed(blade), _slab(solid), _thorn(blade)]
	_meshes = meshes
	for key: Vector3i in _chunks:
		var list: Array = _chunks[key]
		# Gemischt, damit auf "Hoch" ueberall gleichmaessig weniger steht
		for i in range(list.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i)
			var hold: Array = list[i]
			list[i] = list[j]
			list[j] = hold
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes[key.z]
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i][0])
			mm.set_instance_color(i, list[i][1])
		_all.append(mm)
		_kinds.append(key.z)
		_firm.append(key.z in SOLID or key.z == BUSH)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		if key.z not in SHADY:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	_chunks.clear()


## thin: Anteil der Halme von weit oben. firm: dasselbe fuer Steine, Holz und Buesche, erst ganz weit draussen.
func show_part(share: float, thin := 1.0, firm := 1.0) -> void:
	visible = share > 0.0
	var wild := Looks.now == Looks.WILDS
	for i in _all.size():
		var part := share * (firm if _firm[i] else thin)
		if wild:
			part = PAINTED[_kinds[i]][1] * share * firm if _kinds[i] in PAINTED else 0.0
		_all[i].visible_instance_count = int(_all[i].instance_count * part)


## Netze im gewaehlten Aussehen
func wear() -> void:
	var meshes := _meshes.duplicate()
	if Looks.now == Looks.WILDS:
		for kind: int in PAINTED:
			if PAINTED[kind][0] >= 0:
				meshes[kind] = Crowns.painted(_t.tree_material, PAINTED[kind][0])
	for i in _all.size():
		_all[i].mesh = meshes[_kinds[i]]


static func _grass(mat: Material) -> Mesh:
	var kit := MeshKit.new()
	for i in 11:
		var a := i * 2.39996
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(out.z, 0, -out.x) * 0.04
		var foot := out * 0.62 * sqrt(i / 11.0)
		var tip := foot + out * 0.15 + Vector3(0, 0.26 + 0.07 * (i % 4), 0)
		kit.tri(foot - side, tip, foot + side, Color.WHITE.darkened(0.28 * float(i % 3) / 2.0))
	return kit.build(mat)


static func _fern(mat: Material) -> Mesh:
	var kit := MeshKit.new()
	for i in 6:
		var a := i * TAU / 6.0
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(out.z, 0, -out.x)
		var last := out * 0.05
		for j in 3:
			var f := (j + 1) / 3.0
			var next := out * (0.05 + 0.62 * f) + Vector3(0, sin(f * 2.3) * 0.42, 0)
			var wide := 0.15 * (1.15 - f)
			var c := Color.WHITE.darkened(0.3 * (1.0 - f))
			kit.tri(last - side * wide, next, last + side * wide, c)
			last = last.lerp(next, 0.8)
	return kit.build(mat)


static func _pebbles(mat: Material) -> Mesh:
	var kit := MeshKit.new()
	for i in 5:
		var a := i * 2.4
		kit.cone(Vector3(cos(a), 0, sin(a)) * 0.5 * float(i) / 5.0 + Vector3(0, 0.05, 0), 0.10 + 0.05 * (i % 3), 0.05, 0.14, 5, Color("a8a4b0").darkened(0.12 * (i % 3)))
	return kit.build(mat)


static func _log(mat: Material) -> Mesh:
	var kit := MeshKit.new()
	var m := CylinderMesh.new()
	m.bottom_radius = 0.2
	m.top_radius = 0.17
	m.height = 1.9
	m.radial_segments = 7
	m.rings = 0
	kit.add(m, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, 0.17, 0)), Color("7a5836"))
	m = CylinderMesh.new()
	m.bottom_radius = 0.13
	m.top_radius = 0.13
	m.height = 1.94
	m.radial_segments = 7
	m.rings = 0
	kit.add(m, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, 0.18, 0)), Color("d9b77e"))
	kit.box(Vector3(0.2, 0.34, 0), Vector3(0.7, 0.05, 0.22), Color("6c9a48"))
	return kit.build(mat)


static func _toads(mat: Material) -> Mesh:
	var kit := MeshKit.new()
	for i in 4:
		var a := i * 1.9
		var at := Vector3(cos(a), 0, sin(a)) * (0.12 + 0.1 * i)
		var tall := 0.14 + 0.05 * (i % 3)
		kit.cone(at + Vector3(0, tall / 2.0, 0), 0.035, 0.03, tall, 5, Color("f2e6cc"))
		kit.cone(at + Vector3(0, tall + 0.05, 0), 0.13, 0.03, 0.11, 7, Color("d9503c") if i % 2 == 0 else Color("e0a24a"))
	return kit.build(mat)


static func _daisies(mat: Material) -> Mesh:
	var kit := MeshKit.new()
	for i in 6:
		var a := i * 2.39996
		var at := Vector3(sin(a), 0, cos(a)) * 0.5 * sqrt(i / 6.0)
		var top := at + Vector3(0, 0.2 + 0.05 * (i % 3), 0)
		kit.tri(at - Vector3(0.02, 0, 0), top, at + Vector3(0.02, 0, 0), Color(0.35, 0.55, 0.3))
		for q in 4:
			var b := q * TAU / 4.0 + a
			kit.tri(top, top + Vector3(sin(b - 0.5), 0.35, cos(b - 0.5)) * 0.1, top + Vector3(sin(b + 0.5), 0.35, cos(b + 0.5)) * 0.1, Color.WHITE)
	return kit.build(mat)


## Hohes Gras mit hellen Aehren
static func _tall(mat: Material) -> Mesh:
	var kit := MeshKit.new()
	for i in 13:
		var a := i * 2.39996
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(out.z, 0, -out.x) * 0.045
		var foot := out * 0.5 * sqrt(i / 13.0)
		var tip := foot + out * 0.24 + Vector3(0, 0.62 + 0.09 * (i % 4), 0)
		kit.tri(foot - side, tip, foot + side, Color.WHITE.darkened(0.32 * float(i % 3) / 2.0))
		if i % 3 == 0:
			kit.tri(tip - side * 0.9 - Vector3(0, 0.1, 0), tip + Vector3(0, 0.14, 0), tip + side * 0.9 - Vector3(0, 0.1, 0), Color(1.0, 0.95, 0.8))
	return kit.build(mat)


## Moosige Felsen, hoechstens huefthoch
static func _rock(mat: Material) -> Mesh:
	var kit := MeshKit.new()
	var grey := Color("a09b98")
	for q: Array in [[Vector3(0, 0, 0), 0.72, 0.85, 7], [Vector3(0.78, 0, 0.25), 0.42, 0.48, 6], [Vector3(-0.35, 0, 0.72), 0.34, 0.34, 5]]:
		var r: float = q[1]
		var tall: float = q[2]
		kit.cone(q[0] + Vector3(0, tall * 0.3, 0), r, r * 0.86, tall * 0.6, q[3], grey.darkened(0.12))
		kit.cone(q[0] + Vector3(0, tall * 0.75, 0), r * 0.86, r * 0.42, tall * 0.3, q[3], grey)
	return kit.build(mat)


static func _stump(mat: Material) -> Mesh:
	var kit := MeshKit.new()
	kit.cone(Vector3(0, 0.05, 0), 0.52, 0.34, 0.16, 7, Color("5f4329"))
	kit.cone(Vector3(0, 0.28, 0), 0.34, 0.3, 0.46, 7, Color("75532f"))
	kit.cone(Vector3(0, 0.52, 0), 0.26, 0.26, 0.03, 7, Color("dcb981"))
	return kit.build(mat)


static func _heather(mat: Material) -> Mesh:
	var kit := MeshKit.new()
	for i in 14:
		var a := i * 2.39996
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(out.z, 0, -out.x) * 0.06
		var foot := out * 0.55 * sqrt(i / 14.0)
		var tip := foot + out * 0.1 + Vector3(0, 0.34 + 0.07 * (i % 3), 0)
		kit.tri(foot - side * 0.5, tip, foot + side * 0.5, Color(0.42, 0.62, 0.36))
		kit.tri(foot.lerp(tip, 0.45) - side, tip + Vector3(0, 0.07, 0), foot.lerp(tip, 0.45) + side, Color.WHITE.darkened(0.14 * (i % 3)))
	return kit.build(mat)


static func _reed(mat: Material) -> Mesh:
	var kit := MeshKit.new()
	for i in 9:
		var a := i * 2.39996
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(out.z, 0, -out.x) * 0.045
		var foot := out * 0.4 * sqrt(i / 9.0) - Vector3(0, 0.2, 0)
		var tip := foot + out * 0.16 + Vector3(0, 1.25 + 0.14 * (i % 4), 0)
		kit.tri(foot - side, tip, foot + side, Color.WHITE.darkened(0.25 * float(i % 3) / 2.0))
		if i % 3 == 1: # Rohrkolben
			for turn in 2:
				var w := (side if turn == 0 else out * 0.045) * 1.1
				var low := tip - Vector3(0, 0.34, 0)
				kit.tri(low - w, tip - w, tip + w, Color("6b4a2c"))
				kit.tri(low - w, tip + w, low + w, Color("6b4a2c"))
	return kit.build(mat)


static func _slab(mat: Material) -> Mesh:
	var kit := MeshKit.new()
	var grey := Color("b3aebb")
	kit.add(_brick(Vector3(1.1, 0.3, 0.7)), Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0, 0.13, 0)), grey)
	kit.add(_brick(Vector3(0.6, 0.34, 0.5)), Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, 0.3), Vector3(0.8, 0.14, 0.4)), grey.darkened(0.12))
	return kit.build(mat)


static func _brick(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func _thorn(mat: Material) -> Mesh:
	var kit := MeshKit.new()
	for i in 10:
		var a := i * 2.39996
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(out.z, 0, -out.x) * 0.05
		var bend := out * 0.45 + Vector3(0, 0.5 + 0.06 * (i % 3), 0)
		kit.tri(-side, bend, side, Color.WHITE.darkened(0.25))
		kit.tri(bend - side * 0.6, bend + out * 0.42 - Vector3(0, 0.22, 0), bend + side * 0.6, Color.WHITE)
		kit.tri(bend * 0.7, bend * 0.7 + Vector3(0, 0.2, 0) + side, bend * 0.8, Color.WHITE)
	return kit.build(mat)
