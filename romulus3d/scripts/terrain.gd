class_name Terrain
extends Node3D
## Gelaende mit Fluss, Furt, Weg und Waeldern. Liefert Hoehen und Wege.

const SIZE := 128.0
const N := 80
const CELL := SIZE / N
const HALF := SIZE / 2.0
const WATER := -0.7
const DEEP := -1.25

var heights := PackedFloat32Array()
var grid := AStarGrid2D.new()
var tree_material := ShaderMaterial.new()
var _forest := PackedByteArray()
var _noise := FastNoiseLite.new()


func _ready() -> void:
	_noise.seed = 15
	_noise.frequency = 0.03
	heights.resize((N + 1) * (N + 1))
	for z in N + 1:
		for x in N + 1:
			heights[z * (N + 1) + x] = _shape(x * CELL - HALF, z * CELL - HALF)
	grid.region = Rect2i(0, 0, N, N)
	grid.cell_size = Vector2(CELL, CELL)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for z in N:
		for x in N:
			var p := cell_pos(Vector2i(x, z))
			var slope := absf(height(p.x + 0.8, p.y) - height(p.x - 0.8, p.y)) + absf(height(p.x, p.y + 0.8) - height(p.x, p.y - 0.8))
			var border := x < 2 or z < 2 or x > N - 3 or z > N - 3
			if border or height(p.x, p.y) < DEEP or slope > 2.6:
				grid.set_point_solid(Vector2i(x, z))
	_build_ground()
	_build_water()
	_build_trees()


static func river_x(z: float) -> float:
	return 14.0 + sin(z * 0.07) * 7.0


static func path_z(x: float) -> float:
	return 6.0 + sin(x * 0.055) * 9.0


func _shape(x: float, z: float) -> float:
	var h := 0.6 + _noise.get_noise_2d(x, z) * 2.0
	for hill: Vector4 in [Vector4(-22, -22, 13, 6.5), Vector4(38, -26, 12, 5.0), Vector4(40, 38, 15, 6.0), Vector4(-42, 36, 12, 4.5)]:
		var d := Vector2(x - hill.x, z - hill.y).length() / hill.z
		h += hill.w * exp(-d * d * 1.6)
	var to_path := absf(z - path_z(x))
	h = lerpf(minf(h, 1.0), h, smoothstep(1.5, 8.0, to_path))
	var to_river := absf(x - river_x(z))
	var bed := lerpf(-1.0, -2.6, smoothstep(3.0, 6.0, to_path))
	return lerpf(bed, h, smoothstep(2.0, 8.0, to_river))


func height(x: float, z: float) -> float:
	var gx := clampf((x + HALF) / CELL, 0.0, N - 0.001)
	var gz := clampf((z + HALF) / CELL, 0.0, N - 0.001)
	var ix := int(gx)
	var iz := int(gz)
	var fx := gx - ix
	var fz := gz - iz
	var i := iz * (N + 1) + ix
	var a := heights[i]
	var c := heights[i + N + 2]
	if fx >= fz:
		var b := heights[i + 1]
		return a + (b - a) * fx + (c - b) * fz
	var d := heights[i + N + 1]
	return a + (d - a) * fz + (c - d) * fx


func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(((p + Vector2(HALF, HALF)) / CELL).floor()).clamp(Vector2i.ZERO, Vector2i(N - 1, N - 1))


func cell_pos(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * CELL - Vector2(HALF, HALF)


## Wald ist begehbar, bremst und verbirgt Trupps.
func in_forest(p: Vector2) -> bool:
	var c := cell_of(p)
	return _forest[c.y * N + c.x] == 1


func walkable(p: Vector2) -> bool:
	return not grid.is_point_solid(cell_of(p))


## Weg von a nach b. Ist b unerreichbar, geht es so nah wie moeglich heran.
func find_path(a: Vector2, b: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	if walkable(b) and _clear(a, b):
		out.append(b)
		return out
	var cells := grid.get_id_path(cell_of(a), cell_of(b), true)
	if cells.is_empty():
		return out
	var pts := PackedVector2Array()
	for c in cells:
		pts.append(cell_pos(c))
	if cells[-1] == cell_of(b) and walkable(b):
		pts[-1] = b
	var from := a
	var i := 0
	while i < pts.size():
		var k := i
		while k + 1 < pts.size() and _clear(from, pts[k + 1]):
			k += 1
		out.append(pts[k])
		from = pts[k]
		i = k + 1
	return out


func _clear(a: Vector2, b: Vector2) -> bool:
	var side := (b - a).normalized().orthogonal() * 1.2
	# Fuehrt der Weg nur an einem Wald vorbei, nicht mitten hindurch abkuerzen
	var skirt := not in_forest(a) and not in_forest(b)
	var steps := maxi(1, int(a.distance_to(b) / 0.8))
	for i in range(1, steps + 1):
		var p := a.lerp(b, float(i) / steps)
		if not walkable(p) or not walkable(p + side) or not walkable(p - side):
			return false
		if skirt and in_forest(p):
			return false
	return true


## Trifft einen Sichtstrahl mit dem Gelaende. Vector3.INF, wenn er daneben geht.
func hit(origin: Vector3, dir: Vector3) -> Vector3:
	var prev := 0.0
	var t := 0.0
	while t < 260.0:
		var p := origin + dir * t
		if p.y < 12.0 and p.y < height(p.x, p.z):
			for i in 10:
				var mid := (prev + t) / 2.0
				var q := origin + dir * mid
				if q.y < height(q.x, q.z):
					t = mid
				else:
					prev = mid
			p = origin + dir * t
			return p if absf(p.x) < HALF and absf(p.z) < HALF else Vector3.INF
		prev = t
		t += 0.6
	return Vector3.INF


func _build_ground() -> void:
	var kit := MeshKit.new()
	for z in N:
		for x in N:
			var a := _corner(x, z)
			var b := _corner(x + 1, z)
			var c := _corner(x + 1, z + 1)
			var d := _corner(x, z + 1)
			kit.tri(a, b, c, _tint(a, b, c))
			kit.tri(a, c, d, _tint(a, c, d))
	var m := MeshInstance3D.new()
	m.mesh = kit.build(MeshKit.paint_material())
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _corner(x: int, z: int) -> Vector3:
	return Vector3(x * CELL - HALF, heights[z * (N + 1) + x], z * CELL - HALF)


func _tint(a: Vector3, b: Vector3, c: Vector3) -> Color:
	var p := (a + b + c) / 3.0
	var up := (c - a).cross(b - a).normalized().y
	var speck := fposmod(sin(p.x * 12.9 + p.z * 78.2) * 43758.5, 1.0)
	var col := Color("7f9a45").lerp(Color("a3ad55"), clampf(_noise.get_noise_2d(p.x * 2.0, p.z * 2.0) + 0.4, 0.0, 1.0))
	col = col.lerp(Color("b9b56a"), clampf((p.y - 2.5) / 5.0, 0.0, 0.7))
	if up < 0.7:
		col = Color("8d8468")
	if absf(p.z - path_z(p.x)) < 1.7:
		col = Color("c2a873")
	if p.y < -0.3:
		col = Color("bda878") if p.y > -1.3 else Color("6d7a5c")
	return col.darkened(speck * 0.09)


func _build_water() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(SIZE, SIZE)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.47, 0.56, 0.78)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.25
	plane.material = mat
	var m := MeshInstance3D.new()
	m.mesh = plane
	m.position.y = WATER
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _build_trees() -> void:
	var fir := MeshKit.new()
	fir.cone(Vector3(0, 0.5, 0), 0.22, 0.16, 1.0, 5, Color("6b4d31"))
	fir.cone(Vector3(0, 2.0, 0), 1.25, 0.0, 2.4, 6, Color("3f6b3a"))
	fir.cone(Vector3(0, 3.3, 0), 0.9, 0.0, 2.0, 6, Color("4f7d40"))
	var oak := MeshKit.new()
	oak.cone(Vector3(0, 0.7, 0), 0.26, 0.2, 1.4, 5, Color("6b4d31"))
	var ball := SphereMesh.new()
	ball.radius = 1.25
	ball.height = 2.2
	ball.radial_segments = 6
	ball.rings = 3
	oak.add(ball, Transform3D(Basis(), Vector3(0, 2.3, 0)), Color("6f8f3c"))
	_forest.resize(N * N)
	tree_material.shader = load("res://scripts/tree.gdshader")
	var spots: Array[Array] = [[], []]
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for z in range(1, N - 1):
		for x in range(1, N - 1):
			var p := cell_pos(Vector2i(x, z))
			var h := height(p.x, p.y)
			if h < 0.1 or absf(p.y - path_z(p.x)) < 5.0 or p.distance_to(Vector2(2, 7)) < 9.0 or grid.is_point_solid(Vector2i(x, z)):
				continue
			var wood := _noise.get_noise_2d(p.x + 300.0, p.y) > 0.2
			for grove: Vector3 in [Vector3(-14, 12, 8), Vector3(-17, -13, 8)]:
				wood = wood or p.distance_to(Vector2(grove.x, grove.y)) < grove.z
			if not wood:
				continue
			_forest[z * N + x] = 1
			grid.set_point_weight_scale(Vector2i(x, z), 1.7)
			if rng.randf() < 0.5:
				var q := p + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))
				var s := rng.randf_range(0.8, 1.25)
				var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.2), s))
				spots[0 if rng.randf() < 0.6 else 1].append(Transform3D(b, Vector3(q.x, height(q.x, q.y) - 0.1, q.y)))
	var kits: Array[MeshKit] = [fir, oak]
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = kits[k].build(tree_material)
		mm.instance_count = spots[k].size()
		for i in spots[k].size():
			mm.set_instance_transform(i, spots[k][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		add_child(node)