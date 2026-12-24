class_name Beacon
extends Node3D
## Eidlicht: ein goldener Ring laeuft von jedem Tor nach draussen.

const REACH := 26.0
const TIME := 1.1
var _rings: Array[MeshInstance3D] = []
var _t := TIME


func setup(gates: Array[Gate]) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.86
	ring.outer_radius = 1.0
	ring.rings = 28
	ring.ring_segments = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffe27a")
	ring.material = mat
	for g in gates:
		var node := MeshInstance3D.new()
		node.mesh = ring
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position = Vector3(g.at.x, Castle.GROUND + 0.8, g.at.y)
		add_child(node)
		_rings.append(node)
	visible = false


func flash() -> void:
	_t = 0.0


func step(delta: float) -> void:
	_t += delta
	visible = _t < TIME
	for r in _rings:
		var q := minf(_t / TIME, 1.0)
		var far := maxf(REACH * q, 0.1)
		r.scale = Vector3(far, 5.0 * (1.0 - q) + 0.2, far)
