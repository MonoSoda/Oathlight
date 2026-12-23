extends Node3D
## Testszene: ein roemischer Trupp, den man antippt und uebers Gelaende schickt.

const START := Vector2(-14, 4)
const MAX_SQUADS := 81

var terrain := Terrain.new()
var cam := CameraRig.new()
var hud := Hud.new()
var sun := DirectionalLight3D.new()
var squads: Array[Squad] = []
var chosen: Squad
var _marker := MeshInstance3D.new()
var _marker_t := 0.0


func _ready() -> void:
	_light()
	add_child(terrain)
	cam.terrain = terrain
	add_child(cam)
	cam.make_current()
	add_child(hud)
	_make_marker()
	cam.tapped.connect(_on_tap)
	hud.more_squads.connect(_more)
	hud.reset.connect(_reset)
	hud.shadows.connect(func(on: bool) -> void: sun.shadow_enabled = on)
	_reset()
	if "--test" in OS.get_cmdline_user_args():
		add_child(load("res://scripts/selftest.gd").new())


func _light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("a9bfc4")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b8c8dc")
	env.ambient_light_energy = 0.38
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun.rotation_degrees = Vector3(-48, -38, 0)
	sun.light_color = Color("fff0d2")
	sun.light_energy = 0.82
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 95.0
	add_child(sun)


func _make_marker() -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 1.0
	ring.outer_radius = 1.3
	ring.rings = 20
	ring.ring_segments = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffd45c")
	mat.no_depth_test = true
	ring.material = mat
	_marker.mesh = ring
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.visible = false
	add_child(_marker)


func _spawn(at: Vector2) -> Squad:
	var s := Squad.new()
	add_child(s)
	s.setup(terrain, at, randf() * TAU if squads.size() else PI / 2.0)
	squads.append(s)
	return s


func _reset() -> void:
	for s in squads:
		s.queue_free()
	squads.clear()
	chosen = null
	_spawn(START)
	hud.hint.text = "Tippe den Trupp an, um ihn auszuwählen."


## Belastungstest: Trupps, die ohne Pause umhermarschieren.
func _more() -> void:
	for i in 10:
		if squads.size() >= MAX_SQUADS:
			hud.hint.text = "Mehr als %d Trupps gibt es im Test nicht." % MAX_SQUADS
			return
		var p := Vector2(randf_range(-50, 50), randf_range(-50, 50))
		while not terrain.walkable(p):
			p = Vector2(randf_range(-50, 50), randf_range(-50, 50))
		_spawn(p).roaming = true


func _on_tap(at: Vector2) -> void:
	# Trupps in Bildschirmnaehe des Fingers haben Vorrang vor dem Boden
	var best: Squad = null
	var reach := 48.0
	for s in squads:
		if s.roaming:
			continue
		for m in s._men:
			var d := cam.unproject_position(Vector3(m.x, terrain.height(m.x, m.y) + 0.9, m.y)).distance_to(at)
			if d < reach:
				reach = d
				best = s
	if best and best != chosen:
		if chosen:
			chosen.selected = false
		chosen = best
		chosen.selected = true
		hud.hint.text = "Tippe auf den Boden, um den Trupp loszuschicken."
		return
	if best:
		chosen.selected = false
		chosen = null
		hud.hint.text = "Tippe den Trupp an, um ihn auszuwählen."
		return
	if chosen == null:
		return
	var p := terrain.hit(cam.project_ray_origin(at), cam.project_ray_normal(at))
	if p == Vector3.INF:
		return
	if chosen.order(Vector2(p.x, p.z)):
		var end := chosen.path[-1]
		_marker.position = Vector3(end.x, terrain.height(end.x, end.y) + 0.2, end.y)
		_marker_t = 0.8
		hud.hint.text = "" if end.distance_to(Vector2(p.x, p.z)) < 2.0 else "Dort kommt der Trupp nicht hin. Er geht so nah wie möglich heran."


func _process(delta: float) -> void:
	hud.tick(delta, squads.size())
	_marker_t -= delta
	_marker.visible = _marker_t > 0.0
	_marker.scale = Vector3.ONE * (0.6 + maxf(_marker_t, 0.0))