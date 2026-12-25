class_name Blueprint
extends Node3D
## Durchsichtiger Vorbau: zeigt, wo etwas entstehen soll. Gruen geht, rot geht nicht.
## Auf Wunsch zeigen Punkte ringsum, wo sonst noch Platz ist.

const YES := Color(0.45, 1.0, 0.55, 0.7)
const NO := Color(1.0, 0.32, 0.26, 0.7)
const STEP := 3.5 # Abstand der Punkte
const ROOM := 26.0 # so weit reichen sie

var _what := ""
var _mat := StandardMaterial3D.new()
var _shape := MeshInstance3D.new()
var _dots := MultiMeshInstance3D.new()


func _init() -> void:
	_mat.vertex_color_use_as_albedo = true
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	_mat.emission_enabled = true
	_shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shape)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.5
	disc.bottom_radius = 0.5
	disc.height = 0.06
	disc.radial_segments = 10
	disc.rings = 0
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disc.material = glow
	_dots.multimesh = MultiMesh.new()
	_dots.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_dots.multimesh.use_colors = true
	_dots.multimesh.mesh = disc
	_dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dots.top_level = true
	add_child(_dots)


func put(what: String, t: Terrain, at: Vector2, yaw: float, ok: bool) -> void:
	if what != _what:
		_what = what
		var kit := TowerLook.watch() if what == "tower" else Machines.engine(what, false)
		_shape.mesh = kit.build(_mat)
	position = Vector3(at.x, t.height(at.x, at.y), at.y)
	_shape.rotation.y = yaw if what != "tower" else 0.0
	var tone := YES if ok else NO
	_mat.albedo_color = tone
	_mat.emission = Color(tone, 1.0) * 0.8


## fits: Funktion, die zu einem Ort sagt, ob dort Platz ist.
func survey(t: Terrain, mid: Vector2, fits: Callable) -> void:
	var spots: Array[Vector2] = []
	var n := int(ROOM / STEP)
	var from := (mid / STEP).round()
	for x in range(-n, n + 1):
		for z in range(-n, n + 1):
			var p := (from + Vector2(x, z)) * STEP
			if p.distance_to(mid) < ROOM and maxf(absf(p.x), absf(p.y)) < Terrain.SIZE / 2.0 - 4.0:
				spots.append(p)
	_dots.multimesh.instance_count = 0
	_dots.multimesh.instance_count = spots.size()
	for i in spots.size():
		var p := spots[i]
		var ok: bool = fits.call(p)
		var fade := 1.0 - 0.75 * p.distance_to(mid) / ROOM
		_dots.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * (1.0 if ok else 0.6)), Vector3(p.x, maxf(t.height(p.x, p.y), Terrain.WATER) + 0.22, p.y)))
		_dots.multimesh.set_instance_color(i, Color(YES if ok else NO, 0.75 * fade))
