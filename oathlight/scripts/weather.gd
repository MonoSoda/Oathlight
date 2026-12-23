class_name Weather
extends Node3D
## Wetter einer Mission: einzelne Nebelbaenke und Schnee mit Fussspuren.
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


func setup(t: Terrain) -> void:
	terrain = t
	for bank: Vector3 in t.level.get("fog", []):
		_bank(bank)
	if t.snow:
		_make_prints()
		_make_flakes()
	elif t.rain:
		_make_rain()


func clear() -> void:
	prints = 0
	_last.clear()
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


func _make_flakes() -> void:
	var flake := QuadMesh.new()
	flake.size = Vector2(0.16, 0.16)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color.WHITE
	flake.material = mat
	_flakes = CPUParticles3D.new()
	_flakes.mesh = flake
	_flakes.amount = 220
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
	_flakes.amount = 300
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


## Schneefall haelt in der Pause an und folgt sonst der Kamera.
func follow(at: Vector3, running: bool) -> void:
	if _flakes:
		_flakes.position = at + Vector3(0, 20, 0)
		_flakes.speed_scale = 1.0 if running else 0.0


func step(delta: float, squads: Array[Squad]) -> void:
	clock += delta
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
