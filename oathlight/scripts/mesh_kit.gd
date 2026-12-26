class_name MeshKit
extends RefCounted
## Setzt Low-Poly-Modelle aus einfachen Grundkoerpern zusammen.
## UV.x steuert das Schwingen von Armen und Beinen, UV.y die Hoehe des Gelenks.

const LEAF := 0.4 # Deckkraft als Kennzeichen: Laub statt Dach, siehe paint.gdshader

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _starts := PackedInt32Array() # wo jedes Bauteil beginnt
var _notes := {} # Beginn eines Bauteils -> seine Form, siehe Blocks


func add(prim: PrimitiveMesh, at: Transform3D, color: Color, limb := Vector2.ZERO) -> void:
	_starts.append(_v.size())
	var arr := prim.get_mesh_arrays()
	var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for i in range(0, idx.size(), 3):
		tri(at * pts[idx[i]], at * pts[idx[i + 1]], at * pts[idx[i + 2]], color, limb)
	var note := Blocks.note(prim, _starts[-1], _v.size() - _starts[-1], at)
	if not note.is_empty():
		_notes[_starts[-1]] = note


## Einzelnes Dreieck als eigenes Bauteil, etwa eine Zeltbahn.
func panel(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	_starts.append(_v.size())
	tri(a, b, c, color)


func parts() -> int:
	return _starts.size()


func bounds() -> AABB:
	var box := AABB(_v[0], Vector3.ZERO)
	for p in _v:
		box = box.expand(p)
	return box


## Ordnet die Bauteile so, wie man sie aufbauen wuerde: von unten nach oben.
func upward() -> void:
	var order := []
	for i in _starts.size():
		var end := _starts[i + 1] if i + 1 < _starts.size() else _v.size()
		var low := INF
		for k in range(_starts[i], end):
			low = minf(low, _v[k].y)
		if end > _starts[i]:
			order.append([maxf(low, 0.0) + i * 0.0001, _starts[i], end])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var notes := _notes
	_notes = {}
	_starts.clear()
	for o: Array in order:
		if notes.has(o[1]):
			_notes[v.size()] = [v.size()] + notes[o[1]].slice(1)
		_starts.append(v.size())
		v.append_array(_v.slice(o[1], o[2]))
		n.append_array(_n.slice(o[1], o[2]))
		c.append_array(_c.slice(o[1], o[2]))
		uv.append_array(_uv.slice(o[1], o[2]))
	_v = v
	_n = n
	_c = c
	_uv = uv


func tri(a: Vector3, b: Vector3, c: Vector3, color: Color, limb := Vector2.ZERO) -> void:
	var normal := (c - a).cross(b - a)
	if normal.length_squared() < 0.0000001:
		return
	normal = normal.normalized()
	for p: Vector3 in [a, b, c]:
		_v.append(p)
		_n.append(normal)
		_c.append(color)
		_uv.append(limb)


func box(center: Vector3, size: Vector3, color: Color, limb := Vector2.ZERO) -> void:
	var m := BoxMesh.new()
	m.size = size
	add(m, Transform3D(Basis(), center), color, limb)


func cone(center: Vector3, r_bottom: float, r_top: float, height: float, sides: int, color: Color) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = r_bottom
	m.top_radius = r_top
	m.height = height
	m.radial_segments = sides
	m.rings = 0
	add(m, Transform3D(Basis(), center), color)


## from und to waehlen Bauteile aus, wenn erst ein Teil steht.
func build(material: Material, size := Vector3.ONE, from := 0, to := -1) -> ArrayMesh:
	if size != Vector3.ONE:
		for i in _v.size():
			_v[i] *= size
			_n[i] = (_n[i] / size).normalized()
			_uv[i].y *= size.y
		for note: Array in _notes.values():
			note[4] = Transform3D(Basis.from_scale(size), Vector3.ZERO) * note[4]
	var a := 0 if from == 0 else _starts[from]
	var b := _v.size() if to < 0 or to >= _starts.size() else _starts[to]
	var mesh := ArrayMesh.new()
	if b <= a:
		return mesh
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v.slice(a, b)
	arr[Mesh.ARRAY_NORMAL] = _n.slice(a, b)
	arr[Mesh.ARRAY_COLOR] = _c.slice(a, b)
	arr[Mesh.ARRAY_TEX_UV] = _uv.slice(a, b)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, material)
	var parts := []
	for from_v: int in _notes:
		if from_v >= a and from_v < b:
			parts.append([from_v - a] + _notes[from_v].slice(1))
	Looks.enroll(mesh, parts)
	return mesh


static var _paint: ShaderMaterial


static func paint_material() -> ShaderMaterial:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = load("res://scripts/paint.gdshader")
	return _paint
