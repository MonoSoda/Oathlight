class_name Clutter
extends Node3D
## Zusaetzlicher Schmuck auf der Karte fuer die Grafikstufen Hoch und Ultra: dichte Wiesen, Farne, Buesche,
## Kiesel, Baumstaemme, Pilzringe. Nichts davon versperrt den Weg oder verdeckt Trupps.

const TRIES := 60000
const PARTS := 6 # Karte in 6 x 6 Stuecke, damit nur Sichtbares gezeichnet wird
enum { GRASS, FERN, BUSH, PEBBLES, LOG, TOADS, DAISY, KINDS }

var _all: Array[MultiMesh] = []


func setup(t: Terrain) -> void:
	var blade := ShaderMaterial.new()
	blade.shader = load("res://scripts/grass.gdshader")
	var solid := MeshKit.paint_material()
	var leaf := t.tree_material
	var meshes: Array[Mesh] = [_grass(blade), _fern(blade), Foliage.bush(leaf), _pebbles(solid), _log(solid), _toads(solid), _daisies(blade)]
	var rng := RandomNumberGenerator.new()
	rng.seed = t.level["seed"] + 333
	var half := Terrain.SIZE / 2.0
	var chunks := {}
	for i in TRIES:
		var p := Vector2(rng.randf_range(4.0 - half, half - 4.0), rng.randf_range(4.0 - half, half - 4.0))
		var h := t.height(p.x, p.y)
		if h < -0.15 or t.is_cliff(p) or t.near_road(p, 3.8) or t._in_field(p) or (t.castle and t.castle.inside(p)):
			continue
		if t.places.any(func(v: Vector2) -> bool: return p.distance_to(v) < 15.0):
			continue
		var land := t.biome(p, rng.randf())
		var wood := t.in_forest(p)
		var meadow := t._noise.get_noise_2d(p.x * 1.7 + 300.0, p.y * 1.7)
		var brink := not wood and t.in_forest(p + Vector2.from_angle(rng.randf() * TAU) * 4.0)
		var luck := rng.randf()
		var kind := GRASS
		if wood:
			if luck > 0.35:
				continue # unter den Kronen sieht man kaum etwas
			kind = FERN
		elif brink and luck < 0.55:
			kind = FERN if luck < 0.26 else (BUSH if luck < 0.42 else (TOADS if luck < 0.48 else LOG if luck < 0.51 else GRASS))
		elif luck < 0.05:
			kind = PEBBLES
		elif luck < 0.062:
			kind = BUSH
		elif not t.snow and meadow > 0.1 and luck < 0.35:
			kind = DAISY
		elif meadow < -0.12 and luck < 0.7:
			continue
		if t.snow and kind in [DAISY, TOADS]:
			kind = PEBBLES
		if kind == LOG and t.near_road(p, 6.0):
			continue
		var tone := Color("4f8f45").lerp(Color("93b852"), rng.randf())
		if land >= 0:
			tone = tone.lerp(Terrain.TUFTS[land], 0.7)
		match kind:
			FERN:
				tone = tone.darkened(0.12)
			BUSH:
				tone = Terrain.CROWNS[land + 1][rng.randi() % 3].lerp(tone, 0.4)
			PEBBLES, LOG, TOADS:
				tone = Color.WHITE.darkened(rng.randf() * 0.15)
			DAISY:
				tone = [Color("fff6ea"), Color("ffd45c"), Color("cf9bff"), Color("ff9ab0"), Color("8fb8ff")][posmod(int(meadow * 30.0) + int(p.x / 11.0) + int(p.y / 17.0), 5)]
		if t.snow and kind not in [LOG]:
			tone = tone.lerp(Color("dce8f5"), 0.65)
		var s := rng.randf_range(0.8, 1.35)
		var key := Vector3i(int((p.x + half) / Terrain.SIZE * PARTS), int((p.y + half) / Terrain.SIZE * PARTS), kind)
		chunks.get_or_add(key, []).append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.85, 1.15), s)), Vector3(p.x, h - 0.03, p.y)), tone])
	for key: Vector3i in chunks:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes[key.z]
		mm.instance_count = chunks[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, chunks[key][i][0])
			mm.set_instance_color(i, chunks[key][i][1])
		_all.append(mm)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		if key.z not in [BUSH, LOG]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func show_part(share: float) -> void:
	visible = share > 0.0
	for mm in _all:
		mm.visible_instance_count = int(mm.instance_count * share)


static func _grass(mat: Material) -> Mesh:
	var kit := MeshKit.new()
	for i in 11:
		var a := i * 2.39996
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(out.z, 0, -out.x) * 0.04
		var foot := out * 0.42 * sqrt(i / 11.0)
		var tip := foot + out * 0.13 + Vector3(0, 0.24 + 0.07 * (i % 4), 0)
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
