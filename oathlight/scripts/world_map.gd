class_name WorldMap
extends SubViewport
## Schwebende Weltscheibe im All. Die neun Wachtuerme liegen auf einer Spirale zur dunklen Feste.

const STEP := 1.02 # Winkel von Turm zu Turm
const RINGS: Array[float] = [37.0, 36.0, 34.5, 32.0, 29.0, 25.0, 20.5, 14.0, 0.0]
const ZONES: Array[int] = [0, 0, 1, 2, 2, 3, 3, 3, 4] # Wiesen, Moor, Schnee, Herbst, Schatten
const REACH := 52

var turn := 0.0 # Blickwinkel, 0 zeigt den ersten Turm
var eye := Camera3D.new()
var spots: Array[Vector2] = []
var _heights := PackedFloat32Array()
var _noise := FastNoiseLite.new()
var _paint := StandardMaterial3D.new()
var _glow: StandardMaterial3D
var _sky := ShaderMaterial.new()
var _sun := DirectionalLight3D.new()
var _state: Node3D # Tuerme, Feuer und Weg, haengt vom Stand ab
var _fires: Array[Node3D] = []
var _hero := MeshInstance3D.new()
var _ring := MeshInstance3D.new()
var _clock := 0.0
var _isles: Array[Node3D] = []
var _clouds: Array[Node3D] = []
var _birds: Array[Node3D] = []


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
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


## Baut die Welt beim ersten Oeffnen.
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
	_ground(solid)
	_rock(solid, falls)
	_plants(solid, trees)
	add_child(_node(solid, _paint))
	add_child(_node(falls, _flow(Vector3.DOWN, 9.0, 0.7, 0.3)))
	add_child(_node(trees, TitleScene.leaves(0.05)))
	_sky_life()
	_hero.mesh = Squad._hero(KGame.build("captain"), _paint)
	_hero.scale = Vector3.ONE * 1.8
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
	var mist := _paint.duplicate() as StandardMaterial3D
	mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist.cull_mode = BaseMaterial3D.CULL_BACK
	mist.albedo_color.a = 0.72 # Tuerme bleiben dahinter erkennbar
	for i in 7:
		var kit := MeshKit.new()
		for k in 5:
			var r := rng.randf_range(1.6, 3.0) * (1.0 - 0.14 * absf(k - 2))
			var at := Vector3((k - 2) * 2.3, r * 0.28, rng.randf_range(-0.9, 0.9))
			kit.cone(at, r, r * 0.92, r * 0.5, 7, Color("dfe6fb"))
			kit.cone(at + Vector3(0, r * 0.5, 0), r * 0.92, r * 0.35, r * 0.55, 7, Color("ffffff"))
		var cloud := _node(kit, mist)
		cloud.scale = Vector3.ONE * 0.8
		cloud.set_meta("way", Vector3(rng.randf_range(32, 52), rng.randf_range(14, 19), i * TAU / 7.0))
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


func _node(kit: MeshKit, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = kit.build(mat)
	return n


func _ground(kit: MeshKit) -> void:
	const TONES := [[Color("6fae52"), Color("86bd58")], [Color("5b8a68"), Color("6b9a62")], [Color("bccaea"), Color("a9badf")], [Color("b89a4a"), Color("a3a04c")], [Color("4b3a66"), Color("574372")]]
	for z in range(-REACH, REACH):
		for x in range(-REACH, REACH):
			if Vector2(x, z).length() > 48.5:
				continue
			var a := Vector3(x, height(Vector2(x, z)), z)
			var b := Vector3(x + 1, height(Vector2(x + 1, z)), z)
			var c := Vector3(x + 1, height(Vector2(x + 1, z + 1)), z + 1)
			var d := Vector3(x, height(Vector2(x, z + 1)), z + 1)
			if maxf(maxf(a.y, b.y), maxf(c.y, d.y)) < -0.6:
				continue # liegt unter Wasser
			var zone := _zone(x, z)
			var tone: Color = TONES[zone][0].lerp(TONES[zone][1], clampf(_noise.get_noise_2d(x * 5.0, z * 5.0) + 0.5, 0, 1))
			for t: Array in [[a, b, c], [a, c, d]]:
				var sand: bool = (t[0].y + t[1].y + t[2].y) / 3.0 < 0.35
				kit.tri(t[0], t[1], t[2], (Color("e6cf94") if zone != 4 else Color("6a5878")) if sand else tone)


## Wasser, Fels darunter, Wasserfaelle und kleine Inseln ringsum
func _rock(kit: MeshKit, falls: MeshKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var sea := MeshKit.new()
	sea.cone(Vector3(0, -0.8, 0), 51, 51.5, 1.0, 56, Color("2a70b4"))
	add_child(_node(sea, _flow(Vector3(1, 0, 0.4), 0.9, 0.9, 0.12)))
	kit.cone(Vector3(0, -6.3, 0), 40, 51, 10.0, 30, Color("6a5a86"))
	kit.cone(Vector3(0, -17.0, 0), 20, 40, 12.0, 22, Color("54467a"))
	kit.cone(Vector3(0, -31.0, 0), 0.5, 20, 17.0, 14, Color("40346a"))
	for i in 34:
		var d := Vector2.from_angle(i * TAU / 34.0 + rng.randf_range(-0.07, 0.07)) * rng.randf_range(34, 48)
		kit.cone(Vector3(d.x, -9.0 - (48.0 - d.length()) * 0.6, d.y), 0.0, rng.randf_range(3.0, 6.0), rng.randf_range(8, 18), 6, Color("7a6a9c").lerp(Color("4a3c72"), rng.randf()))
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
		isle.cone(o + Vector3(0, -big * 0.9, 0), 0.2, big, big * 1.8, 8, Color("6a5a8c"))
		isle.cone(o + Vector3(0, 0.2, 0), big * 1.02, big * 0.95, 0.7, 8, [Color("7cc257"), Color("e6eefb"), Color("d8a448")][i % 3])
		for k in 4:
			isle.cone(o + Vector3(rng.randf_range(-0.5, 0.5) * big, 1.7, rng.randf_range(-0.5, 0.5) * big), 0.9, 0.0, 2.6, 6, [Color("2f8a5c"), Color("7fb8b4"), Color("e08a34")][i % 3])
		if i % 2 == 0:
			glow.cone(o + Vector3(0, 3.4, 0), 0.5, 0.0, 3.2, 5, Color("c99cff"))
		var node := _node(isle, _paint)
		if i % 2 == 0:
			node.add_child(_node(glow, _glow))
		add_child(node)
		_isles.append(node)


func _plants(kit: MeshKit, trees: MeshKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 1400:
		var p := Vector2(rng.randf_range(-REACH, REACH), rng.randf_range(-REACH, REACH))
		if p.length() > 47.0 or height(p) < 0.6:
			continue
		var free := spots[_nearest(p)].distance_to(p)
		if free < 5.5 or _way_off(p) < 1.8:
			continue
		var zone := _zone(p.x, p.y)
		var n := _noise.get_noise_2d(p.x * 3.0 + 200.0, p.y * 3.0)
		var at := _place(p)
		if (n > 0.34 or (zone == 4 and n > 0.24)) and free > 9.0:
			var tall := rng.randf_range(3.5, 7.0)
			kit.cone(at + Vector3(0, tall / 2.0 - 0.3, 0), tall * 0.55, 0.0, tall, 6, [Color("8d94a8"), Color("7c8a84"), Color("9aa6c6"), Color("9a7f6a"), Color("3c2c56")][zone])
			if zone != 4:
				kit.cone(at + Vector3(0, tall * 0.84 - 0.3, 0), tall * 0.19, 0.0, tall * 0.36, 6, Color("f4f8ff"))
		elif n < 0.12:
			var s := rng.randf_range(0.8, 1.25)
			var leaf: Color = [Color("2f8a5c"), Color("3a6f5a"), Color("5c9a96"), [Color("e08a34"), Color("d2602c"), Color("e6b53c")][i % 3], Color("6a3f86")][zone]
			var from := trees._v.size()
			trees.cone(at + Vector3(0, 0.4, 0), 0.2, 0.2, 0.8, 4, Color("5a4030"))
			trees.cone(at + Vector3(0, 1.5 * s, 0), 0.95 * s, 0.0, 2.2 * s, 6, leaf)
			if zone == 2:
				trees.cone(at + Vector3(0, 1.95 * s, 0), 0.6 * s, 0.0, 1.3 * s, 6, Color("f0f6ff"))
			TitleScene.bend(trees, from, at.y)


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
			(bright if lit[i] else kit).cone(Vector3(q.x, maxf(height(q), -0.2) + 0.22, q.y), 0.55, 0.45, 0.3, 6, Color("ffd45c") if lit[i] else Color("f4ead0"))
	for i in spots.size():
		var b := _place(spots[i])
		var flame: MeshInstance3D = null
		if i == spots.size() - 1:
			for t: Array in [[0, 8, 1.7], [-3, 5.4, 1.2], [3, 5.8, 1.2]]:
				kit.cone(b + Vector3(t[0], t[1] / 2.0, 0), t[2], t[2] * 0.7, t[1], 6, Color("2c1d46"))
				kit.cone(b + Vector3(t[0], t[1] + 1.3, 0), t[2] * 1.05, 0.0, 2.8, 6, Color("c0408a"))
				bright.box(b + Vector3(t[0], t[1] * 0.7, t[2] * 0.85), Vector3(0.5, 1.1, 0.3), Color("f07bff"))
		else:
			var stone := Color("f0e2c0") if ready[i] else Color("8f8ca6")
			kit.cone(b + Vector3(0, 0.3, 0), 2.3, 2.1, 0.7, 10, stone.darkened(0.25))
			kit.cone(b + Vector3(0, 2.7, 0), 1.35, 1.0, 4.6, 8, stone)
			kit.cone(b + Vector3(0, 5.2, 0), 1.05, 1.5, 0.7, 8, stone.darkened(0.15))
			var one := MeshKit.new()
			one.cone(Vector3(0, 1.5, 0), 1.2, 0.0, 3.4, 7, Color("ff8a2a"))
			one.cone(Vector3(0.1, 1.1, 0.5), 0.75, 0.0, 2.2, 7, Color("ffe88a"))
			flame = _node(one, _glow)
			flame.position = b + Vector3(0, 5.5, 0)
			flame.visible = lit[i]
			_state.add_child(flame)
		_fires.append(flame)
	_state.add_child(_node(kit, _paint))
	_state.add_child(_node(bright, _glow))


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
		var out := s.normalized() if s.length() > 1.0 else Vector2.from_angle(PI / 2.0 - (spots.size() - 1) * STEP)
		return s + out * 2.6 - out.orthogonal() * 3.0
	var a: Vector2 = beside.call(spots[i])
	var b: Vector2 = beside.call(spots[mini(i + 1, spots.size() - 1)])
	var mid := road(i, k)
	var p := a.lerp(mid, smoothstep(0.0, 0.15, k)).lerp(b, smoothstep(0.85, 1.0, k))
	_hero.position = _place(p) + Vector3(0, absf(sin(_clock * 11.0)) * 0.5 if k > 0.0 and k < 1.0 else 0.0, 0)
	var way := b - a if k > 0.0 and k < 1.0 else a
	_hero.rotation.y = atan2(way.x, way.y)


func step(delta: float) -> void:
	_clock += delta
	for i in _fires.size():
		if _fires[i] and _fires[i].visible:
			var beat := 1.0 + 0.12 * sin(_clock * 9.0 + i * 2.0) + 0.06 * sin(_clock * 23.0 + i)
			var big: float = _fires[i].get_meta("size", 1.0)
			_fires[i].scale = Vector3(big, big * beat, big)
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
	_ring.scale = Vector3.ONE * (1.0 + 0.06 * sin(_clock * 4.0))
	var place := Basis(Vector3.UP, turn)
	eye.basis = place * Basis.from_euler(Vector3(deg_to_rad(-33.4), 0, 0))
	eye.position = place * Vector3(5, 59.5, 97)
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
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	_sky.shader = load("res://scripts/galaxy.gdshader")
	env.sky.sky_material = _sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("aab4e8")
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_sun.rotation_degrees = Vector3(-46, -38, 0)
	_sun.light_color = Color("ffe6bf")
	_sun.light_energy = 0.8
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
