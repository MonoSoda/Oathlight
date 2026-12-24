class_name TitleScene
extends SubViewport
## Lebendiges Titelbild: das Lager auf dem Huegel, je nach Stand des Feldzugs.
## Wird in kleinen Stuecken aufgebaut, damit das Menue dabei bedienbar bleibt.

signal built

const LANDS := [["6fae52", "93c052"], ["a3a84a", "c9a244"], ["e4ecfa", "c6d4ee"], ["4f7a6c", "5c6f86"], ["5a4a5c", "6e4a50"], ["6fb656", "a2d05a"]]
const WOODS := [["2f8a5c", "44a066", "6fb04a"], ["e08a34", "d2602c", "e6b53c"], ["7fb0b4", "a9cdd6", "dfeaf8"], ["2c5f6e", "3b5290", "6a4aa0"], ["4a3450", "6a3444", "33263e"], ["3a9a60", "5cb45c", "f0a0c8"]]
const SKIES := [
	{"c0": Vector3(1.0, 0.84, 0.56), "c1": Vector3(0.74, 0.82, 0.84), "c2": Vector3(0.36, 0.62, 0.86), "c3": Vector3(0.16, 0.38, 0.74), "hi": Vector3(1.0, 0.95, 0.86), "lo": Vector3(0.86, 0.90, 1.0), "orb": Vector3(1.0, 0.94, 0.62), "stars": 0.0, "at": Vector3(-0.34, 0.25, -1.0)},
	{},
	{"c0": Vector3(0.92, 0.78, 0.84), "c1": Vector3(0.62, 0.66, 0.88), "c2": Vector3(0.32, 0.42, 0.74), "c3": Vector3(0.14, 0.20, 0.50), "hi": Vector3(0.95, 0.92, 1.0), "lo": Vector3(0.52, 0.58, 0.82), "orb": Vector3(0.96, 0.97, 1.0), "stars": 0.5},
	{"c0": Vector3(0.40, 0.30, 0.66), "c1": Vector3(0.24, 0.20, 0.54), "c2": Vector3(0.10, 0.11, 0.38), "c3": Vector3(0.04, 0.05, 0.20), "hi": Vector3(0.44, 0.36, 0.70), "lo": Vector3(0.16, 0.14, 0.40), "orb": Vector3(0.80, 0.90, 1.0), "aurora": 0.9, "at": Vector3(0.66, 0.25, -1.0)},
	{"c0": Vector3(1.0, 0.34, 0.16), "c1": Vector3(0.66, 0.10, 0.16), "c2": Vector3(0.26, 0.04, 0.14), "c3": Vector3(0.07, 0.02, 0.08), "hi": Vector3(0.95, 0.30, 0.16), "lo": Vector3(0.16, 0.04, 0.10), "orb": Vector3(0.05, 0.01, 0.04), "at": Vector3(-0.30, 0.25, -1.0), "rim": 1.0},
	{"c0": Vector3(1.0, 0.90, 0.62), "c1": Vector3(1.0, 0.76, 0.66), "c2": Vector3(0.50, 0.74, 0.94), "c3": Vector3(0.26, 0.54, 0.90), "hi": Vector3(1.0, 0.97, 0.88), "lo": Vector3(1.0, 0.84, 0.80), "orb": Vector3(1.0, 0.96, 0.70), "stars": 0.0, "at": Vector3(0.06, 0.20, -1.0)}]
const TONES := [["ffe2ae", 0.9, "9ab4e6", 0.45, "b8c4dc"], ["ffbd85", 1.1, "a99be0", 0.6, "7a4c86"], ["d8dcff", 0.62, "98a6e6", 0.52, "98a4d0"], ["8fa4ff", 0.55, "6a72d0", 0.55, "30307a"], ["ff6a48", 0.85, "80509a", 0.5, "5c1830"], ["ffe6b0", 0.8, "a4bcf0", 0.38, "e8d4c4"]]
const SLICE := 14000 # so viele Mikrosekunden je Bild wird gebaut

var stage := -1 # fertig aufgebauter Stand
var eye := Camera3D.new()
var _run := 0 # ein neuer Aufbau bricht den alten ab
var _until := 0
var _clock := 0.0
var _root: Node3D
var _flames: Array[Node3D] = []
var _halos: Array[MeshInstance3D] = []
var _folk: Array[Node3D] = []
var _birds: Array[Node3D] = []
var _lamp: OmniLight3D
var _sky := ShaderMaterial.new()
var _paint := StandardMaterial3D.new()
var _glow: StandardMaterial3D
var _noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	own_world_3d = true
	msaa_3d = Viewport.MSAA_DISABLED
	positional_shadow_atlas_size = 0
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(eye)
	eye.far = 900.0
	eye.make_current()
	_noise.seed = 9
	_noise.frequency = 0.022
	_paint.vertex_color_use_as_albedo = true
	_paint.vertex_color_is_srgb = true
	_paint.roughness = 1.0
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_glow = _paint.duplicate()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.disable_fog = true
	_sky.shader = load("res://scripts/title_sky.gdshader")
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var edge := ShaderMaterial.new()
	edge.shader = load("res://scripts/title_edge.gdshader")
	edge.render_priority = -100
	quad.material = edge
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.position.z = -2.0
	node.extra_cull_margin = 2000.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eye.add_child(node)


func _river(z: float) -> float:
	return 6.0 + 16.0 * sin(z * 0.035 + 0.6) * smoothstep(-20.0, -60.0, z)


func _h(x: float, z: float) -> float:
	var far := smoothstep(-14.0, -46.0, z)
	var y := lerpf(0.0, -17.0, far) + _noise.get_noise_2d(x, z) * lerpf(0.8, 9.0, far)
	# Der Huegel im Vordergrund faellt links ab
	y -= smoothstep(0.0, 34.0, -x) * 7.0 * (1.0 - far)
	y += smoothstep(48.0, 130.0, absf(x - 6.0)) * 30.0 * far * (0.75 + absf(_noise.get_noise_2d(x * 2.0 + 90.0, z * 2.0)) * 1.1)
	y += smoothstep(-190.0, -260.0, z) * 22.0 * (0.4 + absf(_noise.get_noise_2d(x * 1.6, z)) * 2.4)
	return lerpf(y, -21.0, far * smoothstep(12.0, 4.0, absf(x - _river(z))) * smoothstep(-215.0, -190.0, z))


func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, _h(x, z), z)


## Wartet ein Bild ab, sobald das Zeitstueck verbraucht ist. Liefert false, wenn ein neuer Aufbau laeuft.
func _pause(run: int) -> bool:
	if not is_inside_tree():
		return false
	if Time.get_ticks_usec() > _until:
		await get_tree().process_frame
		_until = Time.get_ticks_usec() + SLICE
	return run == _run and is_inside_tree()


## Baut den Stand auf und meldet sich mit "built".
func show_stage(g: int) -> void:
	if g == stage:
		built.emit()
		return
	_run += 1
	var run := _run
	stage = -1
	if _root:
		_root.queue_free()
	_root = Node3D.new()
	add_child(_root)
	for list: Array in [_flames, _halos, _folk, _birds]:
		list.clear()
	_rng.seed = 5
	_until = Time.get_ticks_usec() + SLICE
	_light(g)
	if not (await _land(g, run) and await _woods(g, run) and await _towers(g, run) and await _camp(g, run)):
		return
	_weather(g)
	_flock(g)
	_clock = 0.0
	stage = g
	step(0.0)
	built.emit()


func _add(kit: MeshKit, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = kit.build(mat)
	_root.add_child(n)
	return n


func _flow(way: Vector3, speed: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/flow.gdshader")
	m.set_shader_parameter("way", way)
	m.set_shader_parameter("speed", speed)
	return m


## Die seit "from" dazugekommenen Punkte bewegen sich im Wind.
static func bend(kit: MeshKit, from: int, foot: float) -> void:
	for i in range(from, kit._v.size()):
		kit._uv[i].y = maxf(kit._v[i].y - foot, 0.0)


## thin: ohne dunklen Rand, sonst wird Gras zu schwarzen Strichen
static func leaves(power: float, thin := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/wind.gdshader")
	if thin:
		m.shader = Shader.new()
		m.shader.code = load("res://scripts/wind.gdshader").code.replace("	ROUGHNESS = 1.0;", "	ROUGHNESS = 1.0;\n	ALPHA = 1.0;")
	m.set_shader_parameter("power", power)
	return m


func _land(g: int, run: int) -> bool:
	var kit := MeshKit.new()
	var st := 3.2
	for iz in range(-92, 5):
		for ix in range(-62, 63):
			var a := _ground(ix * st, iz * st)
			var b := _ground((ix + 1) * st, iz * st)
			var c := _ground((ix + 1) * st, (iz + 1) * st)
			var d := _ground(ix * st, (iz + 1) * st)
			for t: Array in [[a, b, c], [a, c, d]]:
				var n: Vector3 = (t[2] - t[0]).cross(t[1] - t[0]).normalized()
				var tone := Color(LANDS[g][0]).lerp(Color(LANDS[g][1]), _rng.randf())
				# Weicher Uebergang zum Fels, eine harte Grenze ergab ein Karomuster am Hang
				var grain := _rng.randf() if absf(n.y) < 0.72 else 0.5
				tone = tone.lerp(Color("6d6590").lerp(Color("554c78"), grain), smoothstep(0.70, 0.42, absf(n.y)))
				if (t[0].y + t[1].y + t[2].y) / 3.0 > 14.0:
					tone = Color("e9e2f2")
				if t[0].z < -150.0 and g != 5:
					tone = tone.lerp(Color("4a3560"), smoothstep(-150.0, -215.0, t[0].z) * 0.85)
				kit.tri(t[0], t[1], t[2], tone)
		if not await _pause(run):
			return false
	_add(kit, _paint)
	var water := MeshKit.new()
	for iz in range(-66, -8):
		var z := iz * st
		var a := Vector3(_river(z) - 6, -18.6, z)
		var b := Vector3(_river(z) + 6, -18.6, z)
		var c := Vector3(_river(z + st) + 6, -18.6, z + st)
		var d := Vector3(_river(z + st) - 6, -18.6, z + st)
		var k := smoothstep(-160.0, -30.0, z)
		water.tri(a, b, c, Color("f0a07c").lerp(Color("7f8fd0"), k))
		water.tri(a, c, d, Color("e8987c").lerp(Color("6f86cc"), k))
	_add(water, _flow(Vector3(0, 0, 1), 5.0))
	return true


func _woods(g: int, run: int) -> bool:
	var kit := MeshKit.new()
	for i in 1500:
		if not await _pause(run):
			return false
		var x := _rng.randf_range(-110, 120)
		var z := _rng.randf_range(-190, -34)
		if absf(x - _river(z)) < 15.0 or _noise.get_noise_2d(x * 1.7 + 40.0, z * 1.7) < 0.06 or _h(x, z) > 9.0:
			continue
		var s := _rng.randf_range(0.8, 1.5)
		var p := _ground(x, z)
		_rng.randi() # haelt die Verteilung gleich wie im gemalten Bild
		var col := Color(WOODS[g][_rng.randi() % 3])
		if g != 5:
			col = col.lerp(Color("44305c"), smoothstep(-120.0, -200.0, z))
		var from := kit._v.size()
		kit.cone(p + Vector3(0, 1.0 * s, 0), 0.3, 0.3, 2.0 * s, 5, Color("54392c"))
		kit.cone(p + Vector3(0, 3.0 * s, 0), 1.9 * s, 0.0, 3.6 * s, 6, col)
		kit.cone(p + Vector3(0, 4.8 * s, 0), 1.35 * s, 0.0, 2.8 * s, 6, col.lightened(0.07))
		bend(kit, from, p.y)
	_add(kit, leaves(0.045))
	return true


func _flame(at: Vector3, big: float, halo: float, tint: Color) -> void:
	var k := MeshKit.new()
	k.cone(Vector3(0, 0.9, 0) * big, 0.6 * big, 0.0, 1.8 * big, 7, Color("ff8a2a"))
	k.cone(Vector3(0.08, 0.58, 0.26) * big, 0.38 * big, 0.0, 1.16 * big, 7, Color("ffe07a"))
	var n := _add(k, _glow)
	n.position = at
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flames.append(n)
	_halos.append(_halo(at + Vector3(0, big * 0.9, 0.4 * big), halo, tint))
	var sparks := _dust(at + Vector3(0, big, 0), Vector3.ONE * 0.25 * big, 14 if big < 2.0 else 10, 1.8, Color("ffc060"), 0.05 + 0.035 * big)
	sparks.direction = Vector3.UP
	sparks.spread = 22.0
	sparks.gravity = Vector3(0.3, 0.5, 0.0) * big
	sparks.initial_velocity_min = 0.6 * big
	sparks.initial_velocity_max = 1.5 * big


func _towers(g: int, run: int) -> bool:
	var kit := MeshKit.new()
	var bright := MeshKit.new()
	var spots := [Vector2(-22, -62), Vector2(30, -84), Vector2(-14, -112), Vector2(28, -140), Vector2(0, -168)]
	for i in spots.size():
		var b := _ground(spots[i].x, spots[i].y)
		var stone := Color("d6c8a8").lerp(Color("6b5a80"), i / 6.0)
		kit.cone(b + Vector3(0, 6, 0), 3.0, 2.1, 14.0, 8, stone)
		kit.cone(b + Vector3(0, 13.6, 0), 3.2, 3.2, 1.4, 8, stone.darkened(0.2))
		for k in 6:
			var e := Vector2.from_angle(k * TAU / 6.0) * 2.8
			kit.box(b + Vector3(e.x, 14.9, e.y), Vector3(1.0, 1.4, 1.0), stone)
		if i < mini(g + 1, 5):
			_flame(b + Vector3(0, 14.3, 0), 3.66, 24.0, Color(1.0, 0.55, 0.18, 0.42))
	# Dunkle Feste, waechst mit jedem Stand und ist nach dem Sieg wieder hell
	var f := Vector3(12, _h(12, -214) + 2.0, -214)
	var big: float = [0.8, 1.0, 1.25, 1.5, 2.1, 1.25][g]
	var dusk := Color("2a1b42") if g != 5 else Color("a89a90")
	for t: Array in [[0, 40, 7.5], [-13, 27, 5.0], [13, 29, 5.0], [-23, 17, 4.0], [23, 18, 4.0]]:
		var x: float = t[0] * big
		var tall: float = t[1] * big
		var wide: float = t[2] * big
		kit.cone(f + Vector3(x, tall / 2.0, 0), wide, wide * 0.62, tall, 6, dusk)
		kit.cone(f + Vector3(x, tall + 5.0, 0), wide * 0.95, 0.0, 12.0 * big, 6, Color("1f1334") if g != 5 else Color("4a74c8"))
		bright.box(f + Vector3(x, tall * 0.72, wide * 0.9), Vector3(1.1, 2.8, 0.4) * big, Color("e27bff") if g != 5 else Color("ffd45c"))
	kit.box(f + Vector3(0, 5, 0), Vector3(50, 13, 6) * big, dusk)
	_halos.append(_halo(f + Vector3(0, 30, 6), 90.0 * big, Color(0.6, 0.2, 0.85, 0.22) if g < 4 else (Color(1.0, 0.1, 0.2, 0.30) if g == 4 else Color(1.0, 0.8, 0.4, 0.2))))
	var grass := MeshKit.new()
	for i in 260:
		var p := _ground(_rng.randf_range(-24, 26), _rng.randf_range(-13, 8))
		var from := grass._v.size()
		for k in 3:
			grass.cone(p + Vector3(k * 0.13 - 0.13, 0.22, _rng.randf() * 0.1), 0.06, 0.0, _rng.randf_range(0.4, 0.8), 3, Color(LANDS[g][0]).darkened(_rng.randf_range(0.15, 0.4)))
		bend(grass, from, p.y)
		for n in range(from, grass._n.size()):
			grass._n[n] = Vector3.UP # hell wie die Wiese, nicht im eigenen Schatten
		if i % 9 == 0 and g not in [2, 4]:
			bright.box(p + Vector3(0.3, 0.45, 0), Vector3(0.14, 0.14, 0.14), [Color("ffe07a"), Color("ff9ac8"), Color("b9a2ff")][i % 3])
		if not await _pause(run):
			return false
	_add(kit, _paint)
	_add(bright, _glow)
	_add(grass, leaves(0.13, true))
	return true


## Lagerfeuer, Gefaehrten und die erbeuteten Banner
func _camp(g: int, run: int) -> bool:
	var camp := _ground(5.6, -1.9)
	var logs := MeshKit.new()
	for k in 5:
		logs.box(camp + Vector3(cos(k * 1.26) * 0.35, 0.12, sin(k * 1.26) * 0.35), Vector3(0.5, 0.2, 0.2), Color("5a3a2a"))
	_add(logs, _paint)
	_flame(camp + Vector3(0, 0.1, 0), 0.72, 6.0, Color(1.0, 0.55, 0.18, 0.4))
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color("ff9a45")
	_lamp.omni_range = 8.0
	_lamp.position = camp + Vector3(0, 1.3, 0.2)
	_root.add_child(_lamp)
	var folk: Array = [["captain", 5.2, -3.6, 172], ["guard", 8.0, -3.0, 160], ["hare", 2.9, -1.0, 170]]
	if g >= 1:
		folk.append_array([["guard", 9.9, -4.0, 168], ["archer", 3.0, -4.6, 195], ["healer", 1.3, -1.6, 165]])
	if g >= 2:
		folk.append_array([["dwarf", 8.6, -0.8, 150], ["dwarf", 10.4, -1.6, 160], ["archer", 1.4, -5.2, 190], ["guard", 11.8, -5.0, 170]])
	if g >= 3:
		folk.append_array([["wolf", -0.6, -3.4, 165], ["wolf", -2.0, -4.8, 175], ["rider", 11.6, -8.6, 200], ["engineer", -0.4, -0.8, 170], ["archer", -0.2, -6.2, 190]])
	if g >= 4:
		for r in 2:
			for c in 7:
				folk.append(["guard", -9.6 + c * 1.35, -9.2 - r * 1.7, 180])
		for c in 4:
			folk.append(["rider", 2.4 + c * 2.3, -11.6, 184])
	var shapes := {}
	for f: Array in folk:
		if f[0] not in shapes:
			shapes[f[0]] = Squad._hero(KGame.build("captain"), _paint) if f[0] == "captain" else KGame.build(f[0], _paint)
		var n := MeshInstance3D.new()
		n.mesh = shapes[f[0]]
		n.position = _ground(f[1], f[2]) - Vector3(0, 0.05, 0)
		n.rotation_degrees.y = f[3]
		n.set_meta("yaw", n.rotation.y)
		_root.add_child(n)
		_folk.append(n)
		if not await _pause(run):
			return false
	var poles := MeshKit.new()
	for i in mini(g, 4):
		var p := _ground(-8.4 + i * 1.7, -4.4 + 0.5 * (i % 2))
		var hue: Color = [Color("c23a3a"), Color("d08a2a"), Color("3f8fc0"), Color("7b2fb0")][i]
		poles.box(p + Vector3(0, 1.7, 0), Vector3(0.14, 3.6, 0.14), Color("4a3428"))
		poles.box(p + Vector3(0, 3.3, 0), Vector3(1.3, 0.12, 0.12), Color("4a3428"))
		var cloth := MeshKit.new() # haengt am Querholz und schwingt
		cloth.box(Vector3(0, -0.75, 0.02), Vector3(1.05, 1.4, 0.07), hue)
		cloth.tri(Vector3(-0.52, -1.44, 0.05), Vector3(-0.2, -2.0, 0.05), Vector3(0.05, -1.44, 0.05), hue)
		cloth.tri(Vector3(0.05, -1.44, 0.05), Vector3(0.38, -1.85, 0.05), Vector3(0.52, -1.44, 0.05), hue)
		cloth.box(Vector3(0, -0.55, 0.07), Vector3(0.5, 0.42, 0.06), Color("f4ead0"))
		cloth.box(Vector3(0, -0.88, 0.07), Vector3(0.28, 0.26, 0.06), Color("f4ead0"))
		for q: float in [-0.12, 0.12]:
			cloth.box(Vector3(q, -0.56, 0.11), Vector3(0.12, 0.14, 0.04), Color("20142c"))
		var n := _add(cloth, _paint)
		n.position = p + Vector3(0, 3.3, 0)
		n.set_meta("cloth", true)
		_folk.append(n)
	if g > 0:
		_add(poles, _paint)
	return true


static func _dot(color: Color, size: float) -> Mesh:
	var m := BoxMesh.new()
	m.size = Vector3.ONE * size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.disable_fog = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA # bekommt so keinen dunklen Rand
	m.material = mat
	return m


## Schwebende Teilchen in einem Kasten
static func dust(at: Vector3, room: Vector3, amount: int, life: float, color: Color, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = at
	p.mesh = _dot(color, size)
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = room
	p.gravity = Vector3.ZERO
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 0.0))
	fade.add_point(Vector2(0.15, 1.0))
	fade.add_point(Vector2(0.75, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = fade
	return p


func _dust(at: Vector3, room: Vector3, amount: int, life: float, color: Color, size: float) -> CPUParticles3D:
	var p := dust(at, room, amount, life, color, size)
	_root.add_child(p)
	return p


## Jede Stufe hat ihr eigenes Wetter: Bluetenstaub, Laub, Schnee, Gluehwuermchen, Glut, Blueten.
func _weather(g: int) -> void:
	var p := _dust(Vector3(1, 5, -7), Vector3(22, 7, 12), [40, 46, 170, 46, 90, 70][g], [9.0, 8.0, 8.0, 6.0, 6.0, 9.0][g],
		Color(["fff3b8", "e6923c", "ffffff", "c8ff9a", "ff7a3a", "ffb8dc"][g]), [0.05, 0.13, 0.08, 0.08, 0.07, 0.11][g])
	p.spread = 30.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.7
	p.direction = Vector3(1, [0.2, -0.6, -1.0, 0.2, 1.0, -0.5][g], 0)
	p.gravity = Vector3([0.05, 0.25, 0.12, 0.0, 0.1, 0.18][g], [0.0, -0.22, -0.2, 0.02, 0.2, -0.16][g], 0)


static func bird(mat: Material) -> Node3D:
	var out := Node3D.new()
	for s: float in [-1.0, 1.0]:
		var k := MeshKit.new()
		k.tri(Vector3(0, 0, -0.35), Vector3(0, 0, 0.35), Vector3(s * 1.5, 0.1, 0.1), Color("3a3350"))
		var wing := MeshInstance3D.new()
		wing.mesh = k.build(mat)
		wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(wing)
	return out


static func flap(one: Node3D, beat: float) -> void:
	for w in 2:
		one.get_child(w).rotation.z = (1.0 if w else -1.0) * (0.15 + 0.55 * sin(beat))


## Voegel ziehen ueber das Tal, in der Nacht und vor dem Endkampf keine.
func _flock(g: int) -> void:
	if g in [3, 4]:
		return
	for i in 7:
		var one := bird(_glow)
		one.set_meta("at", Vector3(-i * 3.4 - 2.0 * (i % 2), 13.0 + 1.6 * sin(i * 2.1), -58.0 - 3.0 * (i % 3)))
		_root.add_child(one)
		_birds.append(one)


func _light(g: int) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky.sky_material = _sky
	for n in ["c0", "c1", "c2", "c3", "hi", "lo", "orb", "at", "stars", "aurora", "rim"]:
		_sky.set_shader_parameter(n, SKIES[g].get(n))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(TONES[g][2])
	env.ambient_light_energy = TONES[g][3]
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_light_color = Color(TONES[g][4])
	env.fog_density = 0.0021
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	_root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-24, 62, 0)
	sun.light_color = Color(TONES[g][0])
	sun.light_energy = TONES[g][1]
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	_root.add_child(sun)


func _halo(p: Vector3, wide: float, color: Color) -> MeshInstance3D:
	var g := Gradient.new()
	g.set_color(0, color)
	g.set_color(1, Color(color, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = t
	m.disable_fog = true
	var q := QuadMesh.new()
	q.size = Vector2(wide, wide)
	q.material = m
	var n := MeshInstance3D.new()
	n.mesh = q
	n.position = p
	_root.add_child(n)
	return n


func step(delta: float) -> void:
	if stage < 0:
		return
	_clock += delta
	var t := _clock
	_sky.set_shader_parameter("clock", t)
	# Ruhige Kamerafahrt, die genau im gemalten Bild beginnt
	var slow := smoothstep(0.0, 6.0, t)
	var x := sin(t * 0.13) * 2.6 * slow
	var push := (0.5 - 0.5 * cos(t * 0.09)) * 2.4
	eye.position = Vector3(0.6 + x, 5.2 + sin(t * 0.17) * 0.35 * slow - push * 0.12, 12.0 - push)
	eye.look_at(Vector3(0.6 + x * 0.35, 4.4 - push * 0.1, -20))
	eye.fov = 46.0
	if float(size.x) / size.y < 1.8:
		eye.fov = 64.0
		eye.position += Vector3(-2.2, 0.6, 1.5)
		eye.rotation_degrees.x += 1.0
	for i in _flames.size():
		var beat := 1.0 + 0.16 * sin(t * 9.0 + i * 2.0) + 0.09 * sin(t * 21.0 + i * 1.3)
		_flames[i].scale = Vector3(1.0 + 0.07 * sin(t * 13.0 + i), beat, 1.0)
		_flames[i].rotation.z = 0.10 * sin(t * 5.3 + i * 1.7)
	for i in _halos.size():
		_halos[i].scale = Vector3.ONE * (1.0 + 0.06 * sin(t * 6.0 + i * 2.1) + 0.04 * sin(t * 17.0 + i))
	_lamp.light_energy = 1.0 + 0.16 * sin(t * 9.0) + 0.11 * sin(t * 23.0)
	for i in _folk.size():
		var n := _folk[i]
		if n.has_meta("cloth"):
			n.rotation.x = 0.13 * sin(t * 1.5 + i) + 0.05 * sin(t * 3.7 + i)
		else:
			# Alle atmen, manche sehen sich ein wenig um
			n.scale.y = 1.0 + 0.014 * sin(t * 1.9 + i * 1.4)
			n.rotation.y = n.get_meta("yaw") + 0.07 * sin(t * 0.5 + i * 2.3) * slow
	for i in _birds.size():
		var b := _birds[i]
		var at: Vector3 = b.get_meta("at")
		b.position = at + Vector3(fposmod(t * 5.5 + 30.0, 170.0) - 70.0, sin(t * 0.7 + i) * 0.8, 0)
		b.rotation.y = PI / 2.0
		flap(b, t * 7.0 + i * 1.9)
