class_name Outland
extends Node3D
## Land hinter dem Kartenrand: Boden, Fluesse und Waelder laufen gespiegelt weiter und versinken im Dunst.
## Betreten kann man es nicht.

const FAR := 56.0 # so weit reicht der Boden
const WOODS := 27.0 # so weit stehen Baeume
const STEPS: Array[float] = [-1.6, 0.0, 4.0, 9.0, 15.0, 22.0, 30.0, 42.0, FAR]
const EVEN := 21 # Felder je Seite

var _t: Terrain


## Punkt hinter dem Rand, gespiegelt auf die Karte
static func fold(p: Vector2) -> Vector2:
	return Vector2(signf(p.x) * (Terrain.HALF - absf(Terrain.HALF - absf(p.x))), signf(p.y) * (Terrain.HALF - absf(Terrain.HALF - absf(p.y))))


func build(t: Terrain, ground: Material) -> void:
	_t = t
	for side in 4:
		_strip(side, ground)
	_veil()


## Ein Streifen je Seite, an den Enden bis in die Ecken verlaengert
func _strip(side: int, ground: Material) -> void:
	var kit := MeshKit.new()
	var along: Array[float] = []
	for i in range(STEPS.size() - 1, 0, -1):
		along.append(-Terrain.HALF - STEPS[i])
	for i in EVEN * 4 + 1:
		along.append(-Terrain.HALF + i * Terrain.SIZE / (EVEN * 4))
	for i in range(2, STEPS.size()):
		along.append(Terrain.HALF + STEPS[i])
	if side % 2:
		along = along.filter(func(u: float) -> bool: return absf(u) <= Terrain.HALF) # die Ecken gehoeren Nord und Sued
	var turn := side * PI / 2.0
	for i in along.size() - 1:
		for k in STEPS.size() - 1:
			var q: Array[Vector3] = []
			for c: Vector2 in [Vector2(along[i], STEPS[k]), Vector2(along[i + 1], STEPS[k]), Vector2(along[i + 1], STEPS[k + 1]), Vector2(along[i], STEPS[k + 1])]:
				var p := Vector2(c.x, Terrain.HALF + c.y).rotated(turn)
				var h := _t.height(fold(p).x, fold(p).y) + _t.wall(p) - _t.wall(fold(p))
				q.append(Vector3(p.x, h - (0.06 if c.y < 0.0 else 0.0), p.y))
			var mid := fold(Vector2(q[0].x + q[2].x, q[0].z + q[2].z) / 2.0)
			var tone := _t._tint(Vector3(mid.x, q[0].y, mid.y), Vector3(mid.x + 1.0, q[0].y, mid.y), Vector3(mid.x + 1.0, q[0].y, mid.y + 1.0), false)
			kit.tri(q[0], q[1], q[2], tone)
			kit.tri(q[0], q[2], q[3], tone)
	var node := MeshInstance3D.new()
	node.mesh = kit.build(ground)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Dunst: beginnt kurz hinter dem Rand und wird zur Farbe des Hintergrunds
func _veil() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [[5.0, 0.0], [13.0, 0.45], [25.0, 0.88], [42.0, 1.0], [700.0, 1.0]]
	for r in rings.size() - 1:
		for side in 4:
			var turn := side * PI / 2.0
			var a: float = Terrain.HALF + rings[r][0]
			var b: float = Terrain.HALF + rings[r + 1][0]
			var pts := [[Vector2(-a, a), rings[r][1]], [Vector2(a, a), rings[r][1]], [Vector2(b, b), rings[r + 1][1]], [Vector2(-b, b), rings[r + 1][1]]]
			for k: int in [0, 1, 2, 0, 2, 3]:
				var p: Vector2 = pts[k][0].rotated(turn)
				tool.set_color(Color(1, 1, 1, pts[k][1]))
				tool.add_vertex(Vector3(p.x, 0.0, p.y))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/outland.gdshader")
	mat.render_priority = 90
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Waelder am Rand spiegeln sich nach draussen. trees: [Transform3D, Farbe, Baumart]
func plant(trees: Array, meshes: Array) -> Array:
	var heaps := {}
	for tree: Array in trees:
		var o: Vector3 = tree[0].origin
		for axis in 2:
			if Terrain.HALF - absf(o[axis * 2]) > WOODS:
				continue
			var spot := o
			spot[axis * 2] = signf(o[axis * 2]) * (Terrain.SIZE - absf(o[axis * 2]))
			spot.y += _t.wall(Vector2(spot.x, spot.z)) - _t.wall(Vector2(o.x, o.z))
			if _t.beyond(Vector2(spot.x, spot.z)) < 12.0:
				continue # hier steht der Saum
			var key := Vector3i(axis * 2 + int(o[axis * 2] > 0.0), int((o[2 - axis * 2] + Terrain.HALF) / Terrain.SIZE * 4.0), tree[2])
			heaps.get_or_add(key, []).append([Transform3D(tree[0].basis, spot), tree[1]])
	_seam(trees, heaps)
	var out := []
	for key: Vector3i in heaps:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = meshes[key.z]
		mm.instance_count = heaps[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, heaps[key][i][0])
			mm.set_instance_color(i, heaps[key][i][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		out.append([mm, key.z])
	return out


## Dichter Baumsaum oben auf dem Felswall, aus den Baeumen vom Rand der Karte
func _seam(trees: Array, heaps: Dictionary) -> void:
	if trees.size() < 60:
		return # Salz und Asche bleiben kahl
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var all := Terrain.SIZE * 4.0
	for row in 2:
		var far := 0.0
		while far < all:
			far += rng.randf_range(3.0, 4.6)
			var side := int(far / Terrain.SIZE) % 4
			var u := fposmod(far, Terrain.SIZE) - Terrain.HALF
			var p := Vector2(u, Terrain.HALF + 8.0).rotated(side * PI / 2.0)
			# von aussen nach innen bis zur Kante, so folgt der Saum den runden Ecken
			var to := -p.normalized() if absf(u) > Terrain.RIM - Terrain.ROUND else Vector2(0, -1).rotated(side * PI / 2.0)
			var stop := 4.6 + row * 3.9 + rng.randf_range(-0.5, 0.5)
			while _t.beyond(p) > stop:
				p += to * 0.7
			if _t.wall(p) < 2.0:
				continue # Fluss, Lava oder Strasse
			var like: Array = trees[rng.randi() % trees.size()]
			var turned: Basis = (like[0].basis as Basis).rotated(Vector3.UP, rng.randf() * TAU) * (0.8 if p.y > Terrain.RIM * 0.7 else 1.0)
			var flat := fold(p)
			var h := _t.height(flat.x, flat.y) - _t.wall(flat) + _t.wall(p) - 0.2
			var axis := 0 if absf(p.x) > absf(p.y) else 2
			var spot := Vector3(p.x, h, p.y)
			var key := Vector3i(axis + int(spot[axis] > 0.0), clampi(int((spot[2 - axis] + Terrain.HALF) / Terrain.SIZE * 4.0), 0, 3), like[2])
			heaps.get_or_add(key, []).append([Transform3D(turned, spot), like[1]])
