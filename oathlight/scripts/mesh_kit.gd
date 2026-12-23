class_name MeshKit
extends RefCounted
## Setzt Low-Poly-Modelle aus einfachen Grundkoerpern zusammen.
## UV.x steuert das Schwingen von Armen und Beinen, UV.y die Hoehe des Gelenks.

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()


func add(prim: PrimitiveMesh, at: Transform3D, color: Color, limb := Vector2.ZERO) -> void:
	var arr := prim.get_mesh_arrays()
	var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for i in range(0, idx.size(), 3):
		tri(at * pts[idx[i]], at * pts[idx[i + 1]], at * pts[idx[i + 2]], color, limb)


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


func build(material: Material, size := Vector3.ONE) -> ArrayMesh:
	if size != Vector3.ONE:
		for i in _v.size():
			_v[i] *= size
			_n[i] = (_n[i] / size).normalized()
			_uv[i].y *= size.y
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_NORMAL] = _n
	arr[Mesh.ARRAY_COLOR] = _c
	arr[Mesh.ARRAY_TEX_UV] = _uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, material)
	return mesh


static func paint_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.1
	return m