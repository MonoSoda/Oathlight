class_name Weather
extends Node3D
## Wetter einer Mission: einzelne Nebelbaenke, Schnee mit Fussspuren und ab und zu eine Boee.
## Die Boeen sind nur fuers Auge und Ohr, sie veraendern keine Werte.
## Die Regeln stehen in Battle (Sicht) und Squad (Tempo), hier entsteht das Bild.

const PRINTS := 4000
const LAST := 20.0 # so lange bleibt eine Spur sichtbar
const STRIDE := 2.0
const FEET := 5 # so viele Soldaten je Trupp hinterlassen Abdruecke

var terrain: Terrain
var clock := 0.0
var prints := 0 # insgesamt gesetzte Abdruecke
var _mm := MultiMesh.new()
var _ink := ShaderMaterial.new()
var _last := {} # Trupp -> Ort der letzten Abdruecke
var _flakes: CPUParticles3D
var howl := 0.0 # eisige Boee im Endkampf
const GUST_SPEED := 17.0
const GUST_WAY := 175.0 # Meter, die eine Boee zieht, die Kamera liegt in der Mitte
var gust := 0.0 # Staerke gerade, 0 bis 1
var gusts := 0
var _gust_t := 7.0 # Sekunden bis zur naechsten Boee
var _gust_far := -1.0 # zurueckgelegter Weg, unter 0 = windstill
var _gust_power := 0.0
var _gust_dir := Vector2.RIGHT
var _gust_from := 0.0
var _eye := Vector3.ZERO
var _leaves: CPUParticles3D
var _motes: CPUParticles3D # Ultra: Pollen in der Sonne, nachts Gluehwuermchen
var _luck := RandomNumberGenerator.new() # eigener Zufall, damit das Spiel gleich ablaeuft


func setup(t: Terrain) -> void:
	terrain = t
	for bank: Vector3 in t.level.get("fog", []):
		_bank(bank)
	_luck.randomize()
	_make_leaves()
	_still()
	if t.snow:
		_make_prints()
		_make_flakes()
	elif t.ash:
		_make_flakes(true)
	elif t.rain:
		_make_rain()


func clear() -> void:
	prints = 0
	_last.clear()
	_still()
	if terrain.snow:
		_mm.visible_instance_count = 0


## Drei weiche Schichten, die dem Boden folgen, damit nirgends eine harte Kante entsteht.
func _bank(bank: Vector3) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/fog.gdshader")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 14
	for layer in 3:
		for z in n:
			for x in n:
				for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
					var uv := (Vector2(x, z) + c) / n
					var p := Vector2(bank.x, bank.y) + (uv * 2.0 - Vector2.ONE) * bank.z * 1.15
					st.set_uv(uv)
					st.set_uv2(Vector2(layer, 0))
					st.add_vertex(Vector3(p.x, maxf(terrain.height(p.x, p.y), Terrain.WATER) + 0.7 + layer * 1.1, p.y))
	st.set_material(mat)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _make_prints() -> void:
	_ink.shader = load("res://scripts/print.gdshader")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for foot: Vector2 in [Vector2(-0.17, -0.3), Vector2(0.17, 0.3)]:
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			st.add_vertex(Vector3(foot.x + c.x * 0.13, 0, foot.y + c.y * 0.24))
	st.set_material(_ink)
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = st.commit()
	_mm.instance_count = PRINTS
	_mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = _mm
	node.custom_aabb = AABB(Vector3(-Terrain.HALF, -4, -Terrain.HALF), Vector3(Terrain.SIZE, 40, Terrain.SIZE))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _make_flakes(ash := false) -> void:
	var flake := QuadMesh.new()
	flake.size = Vector2(0.16, 0.16)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color.WHITE
	if ash:
		mat.albedo_color = Color("b9a6a8")
		flake.size = Vector2(0.13, 0.13)
	flake.material = mat
	_flakes = CPUParticles3D.new()
	_flakes.mesh = flake
	_flakes.amount = 150 if ash else 220
	_flakes.lifetime = 7.0
	_flakes.preprocess = 7.0
	_flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_flakes.emission_box_extents = Vector3(38, 1, 30)
	_flakes.direction = Vector3(0.25, -1, 0.1)
	_flakes.spread = 12.0
	_flakes.gravity = Vector3.ZERO
	_flakes.initial_velocity_min = 2.4
	_flakes.initial_velocity_max = 3.6
	_flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flakes)


func _make_rain() -> void:
	var drop := QuadMesh.new()
	drop.size = Vector2(0.05, 1.3)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.albedo_color = Color(0.8, 0.9, 1.0, 0.42)
	drop.material = mat
	_flakes = CPUParticles3D.new()
	_flakes.mesh = drop
	_flakes.amount = 460 if terrain.salt else 300
	_flakes.lifetime = 0.9
	_flakes.preprocess = 0.9
	_flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_flakes.emission_box_extents = Vector3(36, 2, 28)
	_flakes.direction = Vector3(0.12, -1, 0)
	_flakes.spread = 1.0
	_flakes.gravity = Vector3.ZERO
	_flakes.initial_velocity_min = 24.0
	_flakes.initial_velocity_max = 28.0
	_flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flakes)


func _exit_tree() -> void:
	_still()


func _still() -> void:
	_gust_far = -1.0
	_gust_t = _luck.randf_range(5.0, 11.0)
	gust = 0.0
	if _leaves:
		_leaves.emitting = false
	_tell()


func _tell() -> void:
	RenderingServer.global_shader_parameter_set("gust", Vector4(_gust_dir.x, _gust_dir.y, _gust_from + maxf(_gust_far, 0.0), gust))


## Laub, das eine Boee mitreisst, im Schnee aufgewirbelte Flocken
func _make_leaves() -> void:
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.24, 0.24) if terrain.snow or terrain.salt else Vector2(0.56, 0.34)
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	leaf.material = mat
	_leaves = CPUParticles3D.new()
	_leaves.mesh = leaf
	_leaves.amount = 90 if terrain.snow else 60
	_leaves.lifetime = 3.6
	_leaves.lifetime_randomness = 0.4
	_leaves.emitting = false
	_leaves.local_coords = false
	_leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_leaves.emission_box_extents = Vector3(24, 2.4, 24)
	_leaves.spread = 14.0
	_leaves.gravity = Vector3(0, -0.5, 0)
	_leaves.initial_velocity_min = 8.0
	_leaves.initial_velocity_max = 14.0
	_leaves.particle_flag_rotate_y = true
	_leaves.angle_max = 360.0
	_leaves.angular_velocity_min = -420.0
	_leaves.angular_velocity_max = 420.0
	var ends := Curve.new()
	for p: Vector2 in [Vector2(0, 0), Vector2(0.12, 1), Vector2(0.8, 1), Vector2(1, 0)]:
		ends.add_point(p)
	_leaves.scale_amount_curve = ends
	var tones := Gradient.new()
	tones.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	tones.offsets = PackedFloat32Array([0.0, 0.4, 0.7, 0.88])
	tones.colors = PackedColorArray([Color("f4f8ff"), Color("dbe8fa"), Color("f4f8ff"), Color("c9daf2")] if terrain.snow else [Color("7fae3c"), Color("c9b23e"), Color("d98a3a"), Color("e7a3c4")])
	_leaves.color_initial_ramp = tones
	_leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_leaves)


func set_motes(on: bool) -> void:
	if on and _motes == null and not terrain.rain:
		var dot := QuadMesh.new()
		dot.size = Vector2(0.13, 0.13)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.albedo_color = Color("fff3c0") if not terrain.snow else Color.WHITE
		dot.material = mat
		_motes = CPUParticles3D.new()
		_motes.mesh = dot
		_motes.amount = 90
		_motes.lifetime = 7.0
		_motes.preprocess = 7.0
		_motes.local_coords = false
		_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_motes.emission_box_extents = Vector3(30, 2.2, 24)
		_motes.direction = Vector3(1, 0.3, 0.3)
		_motes.spread = 80.0
		_motes.gravity = Vector3.ZERO
		_motes.initial_velocity_min = 0.3
		_motes.initial_velocity_max = 1.1
		var ends := Curve.new()
		for p: Vector2 in [Vector2(0, 0), Vector2(0.25, 1), Vector2(0.45, 0.3), Vector2(0.65, 1), Vector2(1, 0)]:
			ends.add_point(p)
		_motes.scale_amount_curve = ends
		_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_motes)
	if _motes:
		_motes.visible = on
		_motes.emitting = on


func _blow(delta: float) -> void:
	if howl > 0.0 and _gust_far < 0.0:
		_gust_t = 0.0 # im Schneesturm folgt Boe auf Boe
	if _gust_far < 0.0:
		_gust_t -= delta
		if _gust_t > 0.0:
			return
		# Meist aus Westen, nie zweimal genau gleich
		_gust_dir = Vector2.from_angle(_luck.randf_range(-0.55, 0.55))
		_gust_power = _luck.randf_range(0.55, 1.0)
		_gust_from = Vector2(_eye.x, _eye.z).dot(_gust_dir) - GUST_WAY * 0.42
		_gust_far = 0.0
		gusts += 1
		_leaves.direction = Vector3(_gust_dir.x, 0.12, _gust_dir.y)
	_gust_far += delta * GUST_SPEED
	var part := _gust_far / GUST_WAY
	gust = _gust_power * smoothstep(0.0, 0.12, part) * smoothstep(1.0, 0.86, part)
	# Das Laub fliegt mit der Front durchs Bild
	var near := absf(part - 0.45) < 0.2
	_leaves.emitting = near
	if near:
		var mid := Vector2(_eye.x, _eye.z) - _gust_dir * 14.0
		_leaves.position = Vector3(mid.x, terrain.height(mid.x, mid.y) + 4.0, mid.y)
	if part >= 1.0:
		_gust_far = -1.0
		_gust_t = _luck.randf_range(12.0, 30.0)
		gust = 0.0
	_tell()


## Schneefall und Laub halten in der Pause an und folgen sonst der Kamera.
func follow(at: Vector3, running: bool) -> void:
	_eye = at
	_leaves.speed_scale = 1.0 if running else 0.0
	if _motes:
		_motes.position = at + Vector3(0, 2.6, 0)
		_motes.speed_scale = 1.0 if running else 0.0
	if _flakes:
		_flakes.position = at + Vector3(0, 20, 0)
		_flakes.speed_scale = 1.0 if running else 0.0
		_flakes.gravity = Vector3(_gust_dir.x, 0, _gust_dir.y) * gust * (4.0 if terrain.snow else 14.0)
		if howl > 0.0:
			_flakes.gravity = Vector3(_gust_dir.x, -0.1, _gust_dir.y) * 26.0
			_flakes.speed_scale *= 1.6


func step(delta: float, squads: Array[Squad]) -> void:
	clock += delta
	_blow(delta)
	if not terrain.snow:
		return
	var eyes := PackedVector3Array()
	for s in squads:
		if s.dead:
			continue
		if s.side == Squad.GOOD and eyes.size() < 16:
			eyes.append(Vector3(s.pos.x, s.pos.y, 1.0))
		if s not in _last:
			_last[s] = s.pos
		var way: Vector2 = s.pos - _last[s]
		if way.length() < STRIDE:
			continue
		_last[s] = s.pos
		_stamp(s, atan2(way.x, way.y))
	for s: Variant in _last.keys():
		if not is_instance_valid(s) or s.dead:
			_last.erase(s)
	eyes.resize(16)
	_ink.set_shader_parameter("eyes", eyes)
	_ink.set_shader_parameter("clock", clock)


## Keine Abdruecke im Wald und auf Wegen: Eine Spur verraet den Wald, aber nicht den genauen Platz.
func _stamp(s: Squad, yaw: float) -> void:
	for i in mini(FEET, s.men):
		var p := s._men[i * s.men / mini(FEET, s.men)]
		if terrain.in_forest(p) or terrain.on_road(p):
			continue
		var up := Vector3(terrain.height(p.x - 0.5, p.y) - terrain.height(p.x + 0.5, p.y), 1.0, terrain.height(p.x, p.y - 0.5) - terrain.height(p.x, p.y + 0.5)).normalized()
		var ahead := Vector3(sin(yaw), 0, cos(yaw))
		var right := up.cross(ahead).normalized()
		var at := prints % PRINTS
		_mm.set_instance_transform(at, Transform3D(Basis(right, up, right.cross(up)), Vector3(p.x, terrain.height(p.x, p.y) + 0.06, p.y)))
		_mm.set_instance_custom_data(at, Color(clock, 1.0 if s.side == Squad.EVIL else 0.0, 0, 0))
		prints += 1
	_mm.visible_instance_count = mini(prints, PRINTS)
