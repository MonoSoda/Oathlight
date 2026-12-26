class_name WorldMap
extends SubViewport
## Schwebende Weltscheibe im All. Die neun Wachtuerme liegen auf einer Spirale zur dunklen Feste.

const STEP := 1.02 # Winkel von Turm zu Turm
const RINGS: Array[float] = [37.0, 36.0, 34.5, 32.0, 29.0, 25.0, 20.5, 14.0, 0.0]
const ZONES: Array[int] = [0, 0, 1, 2, 2, 3, 3, 3, 4] # Wiesen, Moor, Schnee, Herbst, Schatten
const REACH := 52

var turn := 0.0 # Blickwinkel, 0 zeigt den ersten Turm
var rise := 0.0 # 0: Blick von der Seite, 1: naeher und schraeg von oben auf die Mitte
## Bei welchem Turm die Kamera steht, mit Nachkommastellen dazwischen. Zum letzten Turm geht es hinauf statt weiter im Kreis.
var at := 0.0:
	set(value):
		at = value
		turn = minf(at, RINGS.size() - 2) * STEP
		rise = smoothstep(0.0, 1.0, at - (RINGS.size() - 2))
var eye := Camera3D.new()
var spots: Array[Vector2] = []
var _heights := PackedFloat32Array()
var _noise := FastNoiseLite.new()
var _paint := StandardMaterial3D.new()
var _wall := ShaderMaterial.new() # gemalte Mauern, Felsen und Kronen
var _tints := {}
var _glow: StandardMaterial3D
var _sky := ShaderMaterial.new()
var _sun := DirectionalLight3D.new()
var _state: Node3D # Tuerme, Feuer und Weg, haengt vom Stand ab
var _fires: Array[Node3D] = []
var _burns: ShaderMaterial = Flame.look("oath").duplicate() # brennt mit der echten Zeit
var _sword := MultiMeshInstance3D.new() # Feuer am Schwert
var _hero := MultiMeshInstance3D.new() # als Schar mit einer Figur, damit der Shader weiss, ob er geht
var _alive := ShaderMaterial.new()
var _walks := false
var _stand := Vector3.ZERO
var _face := 0.0
var cheer := -1.0 # Sekunden seit dem Aufbruch, -1 = keiner
const CHEER := 1.3
var _ring := MeshInstance3D.new()
var _clock := 0.0
var _isles: Array[Node3D] = []
var _clouds: Array[Node3D] = []
var _birds: Array[Node3D] = []
var _env := Environment.new()
var _trees: MeshInstance3D
var _grown: Array = [] # [Baumart, Ort, Groesse, Farbe], daraus entstehen die Baeume fuer den Alten Wald
var _wilds: Array[MultiMeshInstance3D] = []


func _init() -> void:
	own_world_3d = true
	msaa_3d = Viewport.MSAA_DISABLED
	positional_shadow_atlas_size = 0
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	for n: Node in [eye, _sun, _hero, _ring]:
		add_child(n)
	for i in RINGS.size():
		spots.append(Vector2.from_angle(PI / 2.0 - i * STEP) * RINGS[i])
	_noise.seed = 4
	_noise.frequency = 0.035
	_paint.vertex_color_use_as_albedo = true
	_paint.vertex_color_is_srgb = true
	_paint.roughness = 1.0
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glow = _paint.duplicate()
	_wall.shader = load("res://scripts/world_paint.gdshader")
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


## Baut die Welt beim ersten Oeffnen.
func is_built() -> bool:
	return not _heights.is_empty()


func build() -> void:
	if not _heights.is_empty():
		return
	_heights.resize((2 * REACH + 1) * (2 * REACH + 1))
	for z in 2 * REACH + 1:
		for x in 2 * REACH + 1:
			_heights[z * (2 * REACH + 1) + x] = _raise(x - REACH, z - REACH)
	var solid := MeshKit.new()
	var falls := MeshKit.new()
	var trees := MeshKit.new()
	_ground()
	_rock(solid, falls)
	_plants(solid, trees)
	add_child(_node(solid, _wall))
	add_child(_node(falls, _flow(Vector3.DOWN, 9.0, 0.7, 0.3)))
	_trees = _node(trees, _wall)
	add_child(_trees)
	_sky_life()
	_alive.shader = load("res://scripts/world_hero.gdshader")
	_hero.material_override = _alive
	var one := MultiMesh.new()
	one.transform_format = MultiMesh.TRANSFORM_3D
	one.use_colors = true
	one.use_custom_data = true
	one.mesh = Squad.figure("hero")
	one.instance_count = 1
	one.set_instance_transform(0, Transform3D())
	one.set_instance_color(0, Color.WHITE)
	_hero.multimesh = one
	_hero.scale = Vector3.ONE * 3.0
	_sword.material_override = Flame.look("oath", 3)
	_sword.multimesh = one.duplicate()
	_sword.multimesh.mesh = Flame.blade(true)
	_sword.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hero.add_child(_sword)
	var torus := TorusMesh.new()
	torus.inner_radius = 3.0
	torus.outer_radius = 3.5
	torus.rings = 24
	torus.ring_segments = 3
	var gold := StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.albedo_color = Color("ffd45c")
	torus.material = gold
	_ring.mesh = torus
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light()


## Hoehe des Bodens an einer Stelle
func height(p: Vector2) -> float:
	var x := clampi(roundi(p.x) + REACH, 0, 2 * REACH)
	var z := clampi(roundi(p.y) + REACH, 0, 2 * REACH)
	return _heights[z * (2 * REACH + 1) + x]


func _place(p: Vector2) -> Vector3:
	return Vector3(p.x, height(p), p.y)


func _nearest(p: Vector2) -> int:
	var best := 0
	for i in spots.size():
		if spots[i].distance_squared_to(p) < spots[best].distance_squared_to(p):
			best = i
	return best


func _raise(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var edge := p.length() / 47.0 + _noise.get_noise_2d(x, z) * 0.128
	var y := lerpf(1.2 + _noise.get_noise_2d(x * 1.4 + 50.0, z * 1.4) * 1.6, -3.0, smoothstep(0.86, 1.0, edge))
	y += 13.0 * smoothstep(33.0, 4.0, p.length())
	var s := spots[_nearest(p)]
	return lerpf(1.2 + 13.0 * smoothstep(33.0, 4.0, s.length()), y, smoothstep(3.0, 6.0, s.distance_to(p)))


func _zone(x: float, z: float) -> int:
	return ZONES[_nearest(Vector2(x + _noise.get_noise_2d(x * 2.0, z * 2.0 + 30.0) * 8.0, z + _noise.get_noise_2d(x * 2.0 + 90.0, z * 2.0) * 8.0))]


func _flow(way: Vector3, speed: float, stripe: float, shine: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/flow.gdshader")
	m.set_shader_parameter("way", way)
	m.set_shader_parameter("speed", speed)
	m.set_shader_parameter("stripe", stripe)
	m.set_shader_parameter("shine", shine)
	return m


## Wolken, Voegel und das Wetter der einzelnen Laender
func _sky_life() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var mist := _wall.duplicate() as ShaderMaterial
	mist.set_shader_parameter("haze", 1.0)
	for i in 7:
		var kit := MeshKit.new()
		for k in 5:
			var r := rng.randf_range(1.6, 3.0) * (1.0 - 0.14 * absf(k - 2))
			var at := Vector3((k - 2) * 2.3, r * 0.28, rng.randf_range(-0.9, 0.9))
			_shell(kit, at, [[-r * 0.35, r * 0.6, Color.WHITE], [0.0, r, Color.WHITE], [r * 0.4, r * 0.84, Color.WHITE], [r * 0.78, 0.05, Color.WHITE]], 10, 0.06, 6.0, rng)
		var cloud := _node(kit, mist)
		cloud.scale = Vector3.ONE * 0.62
		cloud.set_meta("way", Vector3(rng.randf_range(58, 70), rng.randf_range(1, 8), i * TAU / 7.0))
		add_child(cloud)
		_clouds.append(cloud)
	for i in 6:
		var bird := TitleScene.bird(_glow)
		bird.scale = Vector3.ONE * 0.8
		add_child(bird)
		_birds.append(bird)
	for w: Array in [[2, "d8ff9a", 26, 0.22, Vector3(0.3, 0.1, 0.0), 3.0], [3, "ffffff", 90, 0.26, Vector3(0.5, -2.4, 0.2), 8.0], [4, "ffffff", 90, 0.26, Vector3(0.5, -2.4, 0.2), 8.0], [5, "e6923c", 34, 0.34, Vector3(1.0, -0.9, 0.3), 6.0], [6, "e6b53c", 34, 0.34, Vector3(1.0, -0.9, 0.3), 6.0], [8, "d08aff", 40, 0.28, Vector3(0.0, 1.5, 0.0), 4.0]]:
		var p := TitleScene.dust(_place(spots[w[0]]) + Vector3(0, w[5], 0), Vector3(8, 3.5, 8), w[2], 4.0, Color(w[1]), w[3])
		p.direction = w[4].normalized()
		p.spread = 16.0
		p.initial_velocity_min = w[4].length() * 0.7
		p.initial_velocity_max = w[4].length() * 1.3
		add_child(p)


## Licht und Baeume im gewaehlten Aussehen. Boden, Fels, Wasser und Himmel wechseln in ihren Shadern.
func dress() -> void:
	var wild := Looks.now == Looks.WILDS
	_env.ambient_light_color = Color("9d9aa6") if wild else Color("aab4e8")
	_env.ambient_light_energy = 0.75 if wild else 0.55
	_sun.light_color = Color("ffdcae") if wild else Color("ffe6bf")
	_sun.light_energy = 1.0 if wild else 0.8
	_trees.visible = not wild
	if wild and _wilds.is_empty():
		_plant_wilds()
	for w in _wilds:
		w.visible = wild


## Dieselben Baeume wie in den Kapiteln, je Art ein Netz mit vielen Kopien
func _plant_wilds() -> void:
	var leaf := ShaderMaterial.new()
	leaf.shader = load("res://scripts/title_leaf.gdshader")
	leaf.set_shader_parameter("thick", 0.0)
	leaf.set_shader_parameter("back", Vector3.ZERO)
	leaf.set_shader_parameter("power", 0.6)
	for kind in 2:
		var some := _grown.filter(func(g: Array) -> bool: return g[0] == kind)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = Crowns.make(Vector3i(Looks.WILDS, 0, kind), leaf, false)
		mm.instance_count = some.size()
		for i in some.size():
			var g: Array = some[i]
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.4).scaled(Vector3.ONE * float(g[2]) * 0.74), g[1]))
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, Color(g[3], 0.0))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		add_child(node)
		_wilds.append(node)


func _node(kit: MeshKit, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = kit.build(mat)
	return n


## Netz mit weichen Hoehen, die Farbe malt der Shader aus zwei kleinen Karten
func _ground() -> void:
	const TONES: Array[Color] = [Color("6aa650"), Color("4f7f62"), Color("bccaea"), Color("b08a48"), Color("4b3a70")]
	const TWIN: Array[Color] = [Color("7db356"), Color("688f58"), Color("aabce2"), Color("9c944a"), Color("5a447c")]
	var n := 2 * REACH + 1
	var tones := Image.create_empty(n * 2, n * 2, false, Image.FORMAT_RGB8)
	var kinds := Image.create_empty(n * 2, n * 2, false, Image.FORMAT_RGBA8)
	var depths := Image.create_empty(n, n, false, Image.FORMAT_RF)
	var line := PackedVector2Array()
	for i in spots.size() - 1:
		for k in 13:
			line.append(road(i, k / 12.0))
	for z in n * 2:
		for x in n * 2:
			var p := Vector2(x + 0.5, z + 0.5) / 2.0 - Vector2.ONE * n / 2.0
			if p.length() > 51.0:
				continue
			var zone := _zone(p.x, p.y)
			tones.set_pixel(x, z, TONES[zone].lerp(TWIN[zone], clampf(_noise.get_noise_2d(p.x * 5.0, p.y * 5.0) + 0.5, 0, 1)))
			var off := 1.0
			for i in line.size() - 1:
				if line[i].distance_squared_to(p) < 160.0:
					off = minf(off, Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1]).distance_to(p) / 10.0)
			kinds.set_pixel(x, z, Color(1.0 if zone in [0, 1, 3] else 0.0, 1.0 if zone == 2 else 0.0, 1.0 if zone == 4 else 0.0, off))
	for z in n:
		for x in n:
			depths.set_pixel(x, z, Color(_heights[z * n + x], 0, 0))
	var look := ShaderMaterial.new()
	look.shader = load("res://scripts/world_ground.gdshader")
	look.set_shader_parameter("tones", ImageTexture.create_from_image(tones))
	look.set_shader_parameter("kinds", ImageTexture.create_from_image(kinds))
	_tints["depths"] = ImageTexture.create_from_image(depths)
	var pts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	for z in n:
		for x in n:
			var q := Vector2(x - REACH, z - REACH)
			pts.append(_place(q))
			norms.append(Vector3(height(q - Vector2(1, 0)) - height(q + Vector2(1, 0)), 2.0, height(q - Vector2(0, 1)) - height(q + Vector2(0, 1))).normalized())
			if x < n - 1 and z < n - 1 and q.length() < 48.5:
				var i := z * n + x
				idx.append_array([i, i + 1, i + n + 1, i, i + n + 1, i + n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, look)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)


## Unregelmaessiger runder Koerper aus Ringen: [Hoehe, Radius, Farbe]
func _shell(kit: MeshKit, at: Vector3, rings: Array, sides: int, rough: float, what: float, rng: RandomNumberGenerator) -> void:
	var rows := []
	var spin := rng.randf() * TAU
	for ring: Array in rings:
		var row := PackedVector3Array()
		for i in sides:
			var a := spin + i * TAU / sides
			var wide: float = ring[1] * (1.0 + rng.randf_range(-rough, rough))
			row.append(at + Vector3(cos(a) * wide, ring[0] + rng.randf_range(-rough, rough) * ring[1] * 0.5, sin(a) * wide))
		rows.append(row)
	for k in rows.size() - 1:
		for i in sides:
			var j := (i + 1) % sides
			for t: Array in [[rows[k][i], rows[k][j], rows[k + 1][j]], [rows[k][i], rows[k + 1][j], rows[k + 1][i]]]:
				var mid: Vector3 = (t[0] + t[1] + t[2]) / 3.0
				var out := (mid - at) * Vector3(1, 0, 1)
				var turned: bool = (t[2] - t[0]).cross(t[1] - t[0]).dot(out) < 0.0
				var from := kit._v.size()
				kit.tri(t[0], t[2] if turned else t[1], t[1] if turned else t[2], rings[k + 1][2])
				for v in range(from, kit._v.size()):
					kit._uv[v] = Vector2(what, kit._v[v].y - at.y)


## Laubkrone aus einer grossen und zwei kleinen Kugeln
func _crown(kit: MeshKit, at: Vector3, r: float, leaf: Color, rng: RandomNumberGenerator, what := 3.0) -> void:
	for b in 3:
		var small := r * (1.0 if b == 0 else 0.68)
		var o := at + (Vector3.ZERO if b == 0 else Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.35, 0.15), rng.randf_range(-0.7, 0.7)) * r)
		var from := kit._v.size()
		_shell(kit, o, [[-small * 0.8, small * 0.45, leaf], [-small * 0.2, small, leaf], [small * 0.45, small * 0.82, leaf.lightened(0.08)], [small * 0.95, 0.02, leaf.lightened(0.14)]], 7, 0.1, what, rng)
		for v in range(from, kit._v.size()):
			kit._uv[v].y = kit._v[v].y - at.y + 1.3


## Bauteil eines Hauses oder Turms mit Muster
func _piece(kit: MeshKit, center: Vector3, low: float, high: float, tall: float, sides: int, c: Color, what: float, foot: float) -> void:
	var from := kit._v.size()
	kit.cone(center, low, high, tall, sides, c)
	for v in range(from, kit._v.size()):
		kit._uv[v] = Vector2(what, kit._v[v].y - foot)


## Wasser, Fels darunter, Wasserfaelle und kleine Inseln ringsum
func _rock(kit: MeshKit, falls: MeshKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var sea := MeshKit.new()
	sea.cone(Vector3(0, -0.8, 0), 51, 51.5, 1.0, 56, Color("2a70b4"))
	var wet := ShaderMaterial.new()
	wet.shader = load("res://scripts/world_sea.gdshader")
	wet.set_shader_parameter("depths", _tints["depths"])
	add_child(_node(sea, wet))
	_shell(kit, Vector3.ZERO, [[-39.5, 0.5, Color("40346a")], [-31.0, 11.0, Color("463a70")], [-23.0, 21.0, Color("4e4078")], [-15.0, 33.0, Color("5a4a82")], [-8.0, 44.0, Color("66588c")], [-1.5, 51.2, Color("7c6c9c")]], 40, 0.05, 2.0, rng)
	for i in 34:
		var d := Vector2.from_angle(i * TAU / 34.0 + rng.randf_range(-0.07, 0.07)) * rng.randf_range(34, 48)
		var tone := Color("7a6a9c").lerp(Color("4a3c72"), rng.randf())
		var deep := rng.randf_range(8, 18)
		var wide := rng.randf_range(3.0, 6.0)
		_shell(kit, Vector3(d.x, -9.0 - (48.0 - d.length()) * 0.6 - deep / 2.0, d.y), [[0.0, 0.05, tone], [deep * 0.5, wide * 0.55, tone], [deep, wide, tone.lightened(0.08)]], 7, 0.2, 2.0, rng)
	for i in 11:
		var side := Basis(Vector3.UP, -i * TAU / 11.0 - 0.3)
		for k in 3:
			var tall := rng.randf_range(8, 17)
			falls.cone(side * Vector3(51.4, -tall / 2.0, (k - 1) * 1.5), 0.25, 0.8, tall, 5, [Color("a8e4ff"), Color("d8f6ff"), Color("7cc8f4")][k])
	for i in 9:
		var d := Vector2.from_angle(i * TAU / 9.0 + 0.5) * rng.randf_range(62, 76)
		var o := Vector3(d.x, rng.randf_range(-12, 7), d.y)
		var big := rng.randf_range(2.6, 5.0)
		var isle := MeshKit.new()
		var glow := MeshKit.new()
		_shell(isle, o, [[-big * 1.8, 0.1, Color("5a4c80")], [-big * 0.9, big * 0.55, Color("6a5a8c")], [0.0, big, Color("7c6c9c")]], 9, 0.16, 2.0, rng)
		_shell(isle, o, [[-0.1, big * 1.02, Color("8a7a6a")], [0.5, big * 0.96, [Color("7cc257"), Color("e6eefb"), Color("d8a448")][i % 3]], [0.75, 0.05, [Color("8ccc60"), Color("f2f7ff"), Color("e0b254")][i % 3]]], 9, 0.06, 3.0, rng)
		for k in 4:
			var root := o + Vector3(rng.randf_range(-0.5, 0.5) * big, 0.5, rng.randf_range(-0.5, 0.5) * big)
			_piece(isle, root + Vector3(0, 0.4, 0), 0.2, 0.16, 1.0, 5, Color("6a4a34"), 0.0, root.y)
			_crown(isle, root + Vector3(0, 1.5, 0), 0.85, [Color("4fa34f"), Color("9cc4d4"), Color("e08a34")][i % 3], rng)
		if i % 2 == 0:
			glow.cone(o + Vector3(0, 3.4, 0), 0.5, 0.0, 3.2, 5, Color("c99cff"))
		var node := _node(isle, _wall)
		if i % 2 == 0:
			node.add_child(_node(glow, _glow))
		add_child(node)
		_isles.append(node)


func _plants(kit: MeshKit, trees: MeshKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var taken: Array[Vector3] = [] # Fuss der Berge und Haeuser: x, z, Radius
	for i in 8:
		# Kleine Siedlung neben jedem Turm
		for k in 7:
			var a := spots[i].angle() + (k - 3) * 0.75
			var p := spots[i] + Vector2.from_angle(a) * rng.randf_range(4.2, 5.4)
			if absi(k - 3) < 1 or _way_near(p) < 2.0 or height(p) < 0.6:
				continue
			_hut(kit, _place(p), ZONES[i], rng)
			taken.append(Vector3(p.x, p.y, 1.8))
	for turn_ in 2:
		for i in 2600 if turn_ == 0 else [900, 1500, 2600, 2600][Gfx.stored()]: # Baeume je Grafikstufe
			var p := Vector2(rng.randf_range(-REACH, REACH), rng.randf_range(-REACH, REACH))
			if p.length() > 47.0 or height(p) < 0.7 or _way_near(p) < 1.7:
				continue
			var free := spots[_nearest(p)].distance_to(p)
			if free < 4.6:
				continue
			var zone := _zone(p.x, p.y)
			var n := _noise.get_noise_2d(p.x * 3.0 + 200.0, p.y * 3.0)
			var at := _place(p)
			var peak := (n > 0.33 or (zone == 4 and n > 0.22)) and free > 8.5 and _way_near(p) > 4.0
			if turn_ == 0:
				if not peak or taken.any(func(t: Vector3) -> bool: return Vector2(t.x, t.y).distance_to(p) < t.z * 0.75 + 1.4):
					continue
				var tall := rng.randf_range(3.6, 7.4)
				var rock: Color = [Color("8b8f9c"), Color("78867e"), Color("8c9cc4"), Color("9c7c62"), Color("46336a")][zone]
				var top := Color("f4f8ff") if zone != 4 else Color("7a4aa8")
				_shell(kit, at - Vector3(0, 0.5, 0), [[0.0, tall * 0.60, rock], [tall * 0.30, tall * 0.42, rock], [tall * 0.60, tall * 0.23, rock.lightened(0.06)], [tall * 0.80, tall * 0.12, top if tall > 4.6 else rock], [tall, 0.03, top]], 8, 0.24, 2.0, rng)
				taken.append(Vector3(p.x, p.y, tall * 0.55))
				continue
			if n > 0.16 or i % 5 > 2 or taken.any(func(t: Vector3) -> bool: return Vector2(t.x, t.y).distance_to(p) < t.z + 0.3):
				continue
			var s := rng.randf_range(0.75, 1.2)
			_piece(trees, at + Vector3(0, 0.4 * s, 0), 0.24 * s, 0.16 * s, 1.1 * s, 5, Color("6a4a34") if zone != 4 else Color("33264a"), 0.0, at.y)
			if zone == 2 or (zone in [0, 1] and n < -0.12):
				var fir: Color = [Color("2f8458"), Color("33695a"), Color("4c8a86")][zone]
				_grown.append([0, at, s, Color("e6eefa") if zone == 2 else Color.WHITE])
				for k in 3:
					var y := (0.55 + k * 0.72) * s
					var w := (1.05 - k * 0.27) * s
					_shell(trees, at, [[y, w, fir], [y + 0.62 * s, w * 0.52, fir.lightened(0.05 * k)], [y + 1.15 * s, 0.03, Color("eef5ff") if zone == 2 else fir.lightened(0.10)]], 7, 0.10, 4.0, rng)
			elif zone == 4:
				if i % 3 == 0:
					_shell(kit, at, [[0.0, 0.34 * s, Color("8a4fd0")], [1.3 * s, 0.42 * s, Color("a86af0")], [2.3 * s, 0.02, Color("e0b4ff")]], 5, 0.12, 0.0, rng)
				else:
					_grown.append([1, at, s, Color("6f4192")])
					_crown(trees, at + Vector3(0, 1.45 * s, 0), 0.72 * s, Color("6f4192"), rng)
			else:
				var leaf: Color = [Color("4fa34f"), Color("5a8f52"), Color.WHITE, [Color("e58a30"), Color("cf5a2a"), Color("ecbb40")][i % 3]][zone]
				if zone == 0 and i % 11 == 0:
					leaf = Color("e79ab8")
				_grown.append([1, at, s, leaf])
				_crown(trees, at + Vector3(0, 1.6 * s, 0), 0.92 * s, leaf, rng)


## Huette in der Bauart des Landes
func _hut(kit: MeshKit, at: Vector3, zone: int, rng: RandomNumberGenerator) -> void:
	var s := rng.randf_range(1.05, 1.3)
	var wall: Color = [Color("e6d3a8"), Color("a98d68"), Color("a7aec4"), Color("d9b98a"), Color("5a4a78")][zone]
	var roof: Color = [Color("c65b34"), Color("5f8a4a"), Color("6f8fd0"), Color("8d4a2c"), Color("3a2560")][zone]
	_piece(kit, at + Vector3(0, 0.45 * s, 0), 0.82 * s, 0.78 * s, 1.1 * s, 6, wall, 1.0, at.y)
	_piece(kit, at + Vector3(0, 1.5 * s, 0), 1.18 * s, 0.06, 1.15 * s, 6, roof, 5.0, at.y)


## Abstand zum gemalten Weg, der leicht geschwungen laeuft
func _way_near(p: Vector2) -> float:
	var best := INF
	for i in spots.size() - 1:
		for k in 8:
			best = minf(best, Geometry2D.get_closest_point_to_segment(p, road(i, k / 8.0), road(i, (k + 1) / 8.0)).distance_to(p))
	return best


func _way_off(p: Vector2) -> float:
	var best := INF
	for i in spots.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, spots[i], spots[i + 1]).distance_to(p))
	return best


## Weg von Turm i zum naechsten, k von 0 bis 1
func road(i: int, k: float) -> Vector2:
	var a := spots[i]
	var b := spots[mini(i + 1, spots.size() - 1)]
	return a.lerp(b, k) + (b - a).normalized().orthogonal() * sin(PI * k) * (2.6 if i % 2 else -2.6)


## Tuerme und Weg neu setzen. lit: Feuer brennt, ready: Mission spielbar
func show_state(lit: Array[bool], ready: Array[bool]) -> void:
	if _state:
		_state.free()
	_state = Node3D.new()
	add_child(_state)
	_fires.clear()
	var kit := MeshKit.new()
	var bright := MeshKit.new()
	for i in spots.size() - 1:
		var n := int(spots[i].distance_to(spots[i + 1]) / 1.9)
		for k in range(2, n - 1):
			var q := road(i, float(k) / n)
			(bright if lit[i] else kit).cone(Vector3(q.x, maxf(height(q), -0.2) + 0.22, q.y), 0.42, 0.34, 0.3, 6, Color("ffd45c") if lit[i] else Color("f4ead0"))
	for i in spots.size():
		var b := _place(spots[i])
		var flame: MeshInstance3D = null
		if i == spots.size() - 1:
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			var dark := Color("4a3a70")
			_piece(kit, b + Vector3(0, 0.6, 0), 5.2, 4.7, 1.8, 10, dark.darkened(0.15), 1.0, b.y)
			for k in 10:
				var o := Vector2.from_angle(k * TAU / 10.0) * 4.7
				_shell(kit, b + Vector3(o.x, 1.2, o.y), [[0.0, 0.42, dark], [1.7, 0.02, Color("8a5ac0")]], 5, 0.1, 0.0, rng)
			_oath(kit, bright, b, 0.92, dark.lightened(0.10), Color("8a5ac0"), Color("f07bff"))
			var cold := Flame.fire(Vector3.ZERO, 2.6, 4.2, "horde")
			cold.position = b + Vector3(0, OathTower.FIRE * 0.92, 0)
			_state.add_child(cold)
			for t: Array in [[-3.1, 6.4, 1.2, 0.6], [3.1, 6.9, 1.2, 0.6], [0, 5.2, 1.1, 3.2]]:
				var o := b + Vector3(t[0], 0, t[3])
				_piece(kit, o + Vector3(0, t[1] / 2.0, 0), t[2], t[2] * 0.72, t[1], 8, dark, 1.0, b.y)
				_piece(kit, o + Vector3(0, t[1], 0), t[2] * 0.72, t[2] * 1.05, 0.7, 8, dark.lightened(0.1), 1.0, b.y)
				_piece(kit, o + Vector3(0, t[1] + 1.8, 0), t[2] * 1.1, 0.03, 3.0, 8, Color("a8356f"), 5.0, b.y)
				bright.box(o + Vector3(0, t[1] * 0.72, t[2] * 0.84), Vector3(0.45, 1.0, 0.25), Color("f07bff"))
		else:
			var stone := Color("f2e4c4") if ready[i] else Color("9794b0")
			_piece(kit, b + Vector3(0, 0.3, 0), 2.4, 2.15, 0.8, 12, stone.darkened(0.22), 1.0, b.y)
			_oath(kit, bright if lit[i] else null, b, 0.55, stone, Color("d9a63c") if ready[i] else stone.darkened(0.3), Color("ffd45c"))
			if ready[i]:
				# Wimpel des Lichts rundum, damit er von jeder Seite zu sehen ist
				for k in 4:
					var side := Basis(Vector3.UP, k * PI / 2.0 + i * STEP)
					kit.box(b + side * Vector3(0, 4.0, 1.16), Vector3(0.7, 1.5, 0.1), Color("2f6ad8"))
					kit.box(b + side * Vector3(0, 4.1, 1.22), Vector3(0.28, 0.42, 0.1), Color("ffd45c"))
			flame = Flame.fire(Vector3.ZERO, 2.9, 4.6, "oath")
			flame.material_override = _burns
			flame.position = b + Vector3(0, OathTower.FIRE * 0.55, 0)
			flame.visible = lit[i]
			_state.add_child(flame)
		_fires.append(flame)
	_state.add_child(_node(kit, _wall))
	_state.add_child(_node(bright, _glow))


## Feuerturm mit dem Muster dieser Karte
func _oath(kit: MeshKit, glow: MeshKit, at: Vector3, s: float, stone: Color, gold: Color, shine: Color) -> void:
	var from := kit._v.size()
	OathTower.build(kit, glow, at, s, stone, gold, shine, 0.0)
	for v in range(from, kit._v.size()):
		var c := kit._c[v]
		kit._uv[v] = Vector2(1.0 if absf(c.r - gold.r) + absf(c.b - gold.b) > 0.05 else 0.0, kit._v[v].y - at.y)


## Flamme eines Turms: 0 aus, 1 volle Groesse
func burn(i: int, size: float) -> void:
	if _fires[i]:
		_fires[i].visible = size > 0.0
		_fires[i].set_meta("size", size)


func mark(i: int) -> void:
	_ring.position = _place(spots[i]) + Vector3(0, 0.35, 0)


## Hauptmann neben Turm i oder unterwegs zum naechsten
func hero(i: int, k := 0.0) -> void:
	var beside := func(s: Vector2) -> Vector2:
		var out := s.normalized() if s.length() > 1.0 else spots[-2].normalized() # auf der Seite, von der der Weg kommt
		return s + out * (2.6 if s.length() > 1.0 else 4.6) - out.orthogonal() * 3.0
	var a: Vector2 = beside.call(spots[i])
	var b: Vector2 = beside.call(spots[mini(i + 1, spots.size() - 1)])
	var mid := road(i, k)
	var p := a.lerp(mid, smoothstep(0.0, 0.15, k)).lerp(b, smoothstep(0.85, 1.0, k))
	_walks = k > 0.0 and k < 1.0
	_stand = _place(p)
	_hero.position = _stand
	var way := b - a if k > 0.0 and k < 1.0 else a
	_face = atan2(way.x, way.y)
	_hero.rotation.y = _face


## Aufbruch: Der Hauptmann springt an den Turm, wendet sich zum Spieler und reisst das lodernde Schwert hoch.
func rally(i: int) -> void:
	hero(i)
	cheer = 0.0


## Haltung des Hauptmanns: y = geht, z = hebt das Schwert, alle sieben Sekunden einmal, w = Flamme lodert
func pose() -> Color:
	if cheer >= 0.0:
		var high := smoothstep(0.15, 0.4, cheer)
		return Color(0, 0, high * 1.5, high)
	var t := fposmod(_clock, 7.0)
	var up := smoothstep(3.6, 4.2, t) * (1.0 - smoothstep(5.4, 6.2, t))
	return Color(0, 1, 0, 0) if _walks else Color(0, 0, up, 0)


func step(delta: float) -> void:
	_clock += delta
	for i in _fires.size():
		if _fires[i] and _fires[i].visible:
			var big: float = _fires[i].get_meta("size", 1.0)
			_fires[i].scale = Vector3(big, big, big)
	for i in _isles.size():
		_isles[i].position.y = sin(_clock * 0.6 + i * 1.9) * 1.1
	for c in _clouds:
		var way: Vector3 = c.get_meta("way")
		var a := way.z + _clock * 0.035 * (30.0 / way.x)
		c.position = Vector3(sin(a) * way.x, way.y, cos(a) * way.x)
		c.rotation.y = a
	for i in _birds.size():
		# Ein kleiner Schwarm kreist ueber der Scheibe
		var a := _clock * 0.22 - i * 0.075
		var r := 30.0 + 9.0 * sin(_clock * 0.11) + 1.6 * (i % 3)
		_birds[i].position = Vector3(sin(a) * r, 17.0 + sin(_clock * 0.5 + i) * 1.2, cos(a) * r)
		_birds[i].rotation.y = a + PI / 2.0
		TitleScene.flap(_birds[i], _clock * 6.0 + i * 1.7)
	if cheer >= 0.0:
		cheer += delta
		# Zwei Spruenge, der zweite kleiner
		var hop := absf(sin(clampf(cheer / 0.42, 0.0, 2.0) * PI)) * (1.5 if cheer < 0.42 else 0.6)
		_hero.position = _stand + Vector3(0, hop, 0)
		_hero.rotation.y = lerp_angle(_face, turn, smoothstep(0.0, 0.25, cheer))
	elif not _walks:
		# Schaut sich um
		_hero.rotation.y = _face + 0.38 * sin(_clock * 0.55) * smoothstep(0.2, 0.7, absf(sin(_clock * 0.275)))
	if _hero.multimesh:
		_alive.set_shader_parameter("clock", _clock)
		_hero.multimesh.set_instance_custom_data(0, pose())
		_sword.multimesh.set_instance_custom_data(0, pose())
		(_sword.material_override as ShaderMaterial).set_shader_parameter("clock", _clock)
	_ring.scale = Vector3.ONE * (1.0 + 0.06 * sin(_clock * 4.0))
	var place := Basis(Vector3.UP, turn)
	eye.basis = place * Basis.from_euler(Vector3(deg_to_rad(lerpf(-33.4, -56.0, rise)), 0, 0))
	eye.position = place * Vector3(5, 59.5, 97).lerp(Vector3(3, 77, 43), rise)
	var aspect := float(size.x) / size.y
	eye.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(13.0)) * clampf(2.3 / aspect, 1.0, 1.55)))
	_sun.rotation.y = deg_to_rad(-38.0) + turn
	_sky.set_shader_parameter("turn", turn)
	_sky.set_shader_parameter("aspect", aspect)
	_sky.set_shader_parameter("clock", _clock)


## Stelle eines Turms im Bild, 0 bis 1
func seen(i: int) -> Vector2:
	return eye.unproject_position(_place(spots[i]) + Vector3(0, 3.0, 0)) / Vector2(size)


## Liegt der Turm auf der zugewandten Seite?
func in_front(i: int) -> bool:
	return spots[i].length() < 1.0 or spots[i].normalized().dot(Vector2(sin(turn), cos(turn))) > -0.35


func _light() -> void:
	var env := _env
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	_sky.shader = load("res://scripts/galaxy.gdshader")
	env.sky.sky_material = _sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_sun.rotation_degrees = Vector3(-46, -38, 0)
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 220.0
	eye.far = 700.0
	eye.make_current()
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var edge := ShaderMaterial.new()
	edge.shader = load("res://scripts/map_edge.gdshader")
	edge.render_priority = -100
	quad.material = edge
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.position.z = -2.0
	node.extra_cull_margin = 2000.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eye.add_child(node)
