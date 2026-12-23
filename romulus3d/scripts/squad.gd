class_name Squad
extends Node3D
## Ein Trupp. Befehle und Wege gelten fuer den ganzen Trupp,
## die Soldaten folgen nur ihrem Platz in der Formation.

const MEN := 24
const COLS := 8
const GAP := 1.25
const SPEED := 4.2
const FLOATS := 20 # 12 Lage, 4 Farbe, 4 Schrittdaten

static var _mesh: ArrayMesh
static var _banner_mesh: ArrayMesh
static var _disc: Mesh

var terrain: Terrain
var pos := Vector2.ZERO
var yaw := 0.0
var path := PackedVector2Array()
var selected := false: set = _set_selected
var roaming := false

var _men := PackedVector2Array()
var _yaws := PackedFloat32Array()
var _walk := PackedFloat32Array()
var _phase := PackedFloat32Array()
var _buf := PackedFloat32Array()
var _disc_buf := PackedFloat32Array()
var _mm := MultiMesh.new()
var _discs := MultiMesh.new()
var _disc_node := MultiMeshInstance3D.new()
var _banner := MeshInstance3D.new()
var _settled := false


func setup(t: Terrain, at: Vector2, facing: float) -> void:
	terrain = t
	pos = at
	yaw = facing
	if _mesh == null:
		_make_meshes()
	_men.resize(MEN)
	_yaws.resize(MEN)
	_walk.resize(MEN)
	_phase.resize(MEN)
	for i in MEN:
		_men[i] = _slot(i)
		_yaws[i] = yaw
		_phase[i] = randf() * 0.9 + (i % 2) * 0.3
	_buf.resize(MEN * FLOATS)
	_disc_buf.resize(MEN * 12)
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	# Farbe ausdruecklich auf Weiss: sonst multipliziert der Kompatibilitaets-Renderer Zufallswerte
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = _mesh
	_mm.instance_count = MEN
	_discs.transform_format = MultiMesh.TRANSFORM_3D
	_discs.mesh = _disc
	_discs.instance_count = MEN
	var body := MultiMeshInstance3D.new()
	body.multimesh = _mm
	body.custom_aabb = AABB(Vector3(-14, -6, -14), Vector3(28, 14, 28))
	add_child(body)
	_disc_node.multimesh = _discs
	_disc_node.custom_aabb = body.custom_aabb
	_disc_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_disc_node.visible = false
	add_child(_disc_node)
	_banner.mesh = _banner_mesh
	add_child(_banner)
	_place(0.0)


func order(target: Vector2) -> bool:
	path = terrain.find_path(pos, target)
	_settled = false
	return not path.is_empty()


func _set_selected(on: bool) -> void:
	selected = on
	_disc_node.visible = on


func _slot(i: int) -> Vector2:
	var row := i / COLS
	var side := (i % COLS - (COLS - 1) / 2.0) * GAP
	var back := (row - (MEN / COLS - 1) / 2.0) * GAP * 1.15
	var fwd := Vector2(sin(yaw), cos(yaw))
	return pos + Vector2(fwd.y, -fwd.x) * side - fwd * back


func _process(delta: float) -> void:
	if not path.is_empty():
		var to := path[0] - pos
		var step := SPEED * delta
		if terrain.height(pos.x, pos.y) < Terrain.WATER:
			step *= 0.6
		var want := atan2(to.x, to.y)
		if to.length() > 0.5:
			yaw = rotate_toward(yaw, want, 2.6 * delta)
		# In engen Kurven langsamer, damit die Reihen zusammenbleiben
		step *= clampf(1.15 - absf(angle_difference(yaw, want)) * 0.6, 0.25, 1.0)
		if to.length() <= step:
			pos = path[0]
			path.remove_at(0)
		else:
			pos += to.normalized() * step
		_settled = false
	elif roaming:
		order(Vector2(randf_range(-55, 55), randf_range(-55, 55)))
	if not _settled:
		_place(delta)


func _place(delta: float) -> void:
	var ground := terrain.height(pos.x, pos.y)
	position = Vector3(pos.x, ground, pos.y)
	var busy := not path.is_empty()
	for i in MEN:
		var p := _men[i]
		var to := _slot(i) - p
		var d := to.length()
		var speed := 0.0
		if d > 0.03:
			var move := minf(d, minf(SPEED * 1.7, d * 5.0 + 0.4) * delta)
			p += to / d * move
			_men[i] = p
			speed = clampf(move / maxf(delta, 0.0001) / SPEED, 0.0, 1.0)
		var want := atan2(to.x, to.y) if d > 0.9 else yaw
		_yaws[i] = rotate_toward(_yaws[i], want, 6.0 * delta)
		_walk[i] = move_toward(_walk[i], speed, 5.0 * delta)
		if d > 0.03 or _walk[i] > 0.0 or absf(angle_difference(_yaws[i], yaw)) > 0.01:
			busy = true
		var h := terrain.height(p.x, p.y) - ground
		var s := sin(_yaws[i])
		var c := cos(_yaws[i])
		var o := i * FLOATS
		_buf[o] = c
		_buf[o + 2] = s
		_buf[o + 3] = p.x - pos.x
		_buf[o + 5] = 1.0
		_buf[o + 7] = h
		_buf[o + 8] = -s
		_buf[o + 10] = c
		_buf[o + 11] = p.y - pos.y
		for k in 4:
			_buf[o + 12 + k] = 1.0
		_buf[o + 16] = _phase[i]
		_buf[o + 17] = _walk[i]
		o = i * 12
		_disc_buf[o] = 1.0
		_disc_buf[o + 3] = p.x - pos.x
		_disc_buf[o + 5] = 1.0
		_disc_buf[o + 7] = h + 0.12
		_disc_buf[o + 10] = 1.0
		_disc_buf[o + 11] = p.y - pos.y
	_mm.buffer = _buf
	_discs.buffer = _disc_buf
	var lead := _men[COLS / 2] + Vector2(sin(yaw), cos(yaw)) * 1.1
	_banner.position = Vector3(lead.x - pos.x, terrain.height(lead.x, lead.y) - ground, lead.y - pos.y)
	_banner.rotation.y = yaw
	_settled = not busy


static func _make_meshes() -> void:
	var skin := Color("d3a077")
	var red := Color("ab3427")
	var steel := Color("a9afb0")
	var brass := Color("d6ae55")
	var wood := Color("7a5a38")
	var k := MeshKit.new()
	for side: float in [-1.0, 1.0]:
		k.box(Vector3(side * 0.13, 0.45, 0), Vector3(0.17, 0.75, 0.19), skin, Vector2(side, 0.85))
		k.box(Vector3(side * 0.13, 0.07, 0.04), Vector3(0.19, 0.14, 0.32), Color("5a3d27"), Vector2(side, 0.85))
	k.box(Vector3(0, 0.88, 0), Vector3(0.52, 0.34, 0.36), red)
	k.box(Vector3(0, 1.26, 0), Vector3(0.56, 0.48, 0.38), steel)
	k.box(Vector3(0, 1.08, 0), Vector3(0.58, 0.08, 0.4), Color("5a3d27"))
	k.box(Vector3(0, 1.65, 0.01), Vector3(0.27, 0.28, 0.27), skin)
	k.box(Vector3(0, 1.8, 0), Vector3(0.35, 0.18, 0.36), brass)
	k.box(Vector3(0, 1.66, -0.19), Vector3(0.36, 0.12, 0.1), brass)
	# Rechter Arm mit Wurfspeer
	k.box(Vector3(-0.37, 1.2, 0.05), Vector3(0.15, 0.5, 0.18), skin)
	k.box(Vector3(-0.42, 1.15, 0.2), Vector3(0.05, 2.0, 0.05), wood)
	k.box(Vector3(-0.42, 2.35, 0.2), Vector3(0.035, 0.5, 0.035), steel)
	# Schild
	k.box(Vector3(0.24, 1.02, 0.34), Vector3(0.7, 1.08, 0.07), brass)
	k.box(Vector3(0.24, 1.02, 0.36), Vector3(0.62, 1.0, 0.08), red)
	k.box(Vector3(0.24, 1.02, 0.41), Vector3(0.08, 0.9, 0.03), brass)
	k.box(Vector3(0.24, 1.02, 0.43), Vector3(0.22, 0.22, 0.08), brass)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/soldier.gdshader")
	_mesh = k.build(mat)

	var b := MeshKit.new()
	b.box(Vector3(0, 1.7, 0), Vector3(0.08, 3.4, 0.08), wood)
	b.box(Vector3(0, 3.2, 0), Vector3(1.1, 0.07, 0.07), wood)
	b.box(Vector3(0, 2.7, 0.03), Vector3(0.95, 0.9, 0.05), red)
	b.box(Vector3(0, 2.32, 0.03), Vector3(0.97, 0.12, 0.07), brass)
	b.box(Vector3(0, 2.75, 0.03), Vector3(0.3, 0.3, 0.08), brass)
	b.cone(Vector3(0, 3.55, 0), 0.13, 0.0, 0.35, 4, brass)
	_banner_mesh = b.build(MeshKit.paint_material())

	var ring := TorusMesh.new()
	ring.inner_radius = 0.4
	ring.outer_radius = 0.54
	ring.rings = 12
	ring.ring_segments = 3
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("ffd45c")
	ring.material = glow
	_disc = ring