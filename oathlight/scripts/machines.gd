class_name Machines
extends RefCounted
## Modelle fuer Belagerungsgeraet, Schanzgoblins und Fallen. Vorn ist +Z.

const WOOD := Color("8a5a30")
const DARK := Color("5b3d22")
const IRON := Color("4b4f5e")
const BONE := Color("ede3c8")
const HIDE := Color("6d4a5c")
const PLUM := Color("8a3568")
const BLUE := Color("2f69b3")
const GOLD := Color("e0b85a")


static func wheel(kit: MeshKit, at: Vector3, r: float, hub: Color) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = 0.28
	m.radial_segments = 10
	m.rings = 0
	kit.add(m, Transform3D(Basis(Vector3.BACK, PI / 2.0), at), DARK)
	kit.box(at + Vector3(signf(at.x) * 0.1, 0, 0), Vector3(0.3, 0.4, 0.4), hub)


## Stellt eine fertige Figur dazu, Arme und Beine bewegen sich weiter.
static func crew(kit: MeshKit, kind: String, at: Vector3) -> void:
	var arr := KGame.build(kind).surface_get_arrays(0)
	var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] else PackedInt32Array(range(pts.size()))
	for i in order:
		kit._v.append(pts[i] + at)
		kit._n.append(arr[Mesh.ARRAY_NORMAL][i])
		kit._c.append(arr[Mesh.ARRAY_COLOR][i])
		# Weit ausholende Arme wuerden um die Mitte des Geraets kreisen, deshalb laufen nur die Beine
		var limb: Vector2 = arr[Mesh.ARRAY_TEX_UV][i]
		kit._uv.append(limb if absf(limb.x) < 1.5 and absf(at.z) < 0.1 else Vector2.ZERO)


## Rammbock: Horde mit Fellen, Knochen und Stierschaedel, der Bund mit blauem Dach und Goldkeil.
static func ram(horde: bool) -> MeshKit:
	var k := MeshKit.new()
	for x: float in [-1.0, 1.0]:
		k.box(Vector3(x, 0.95, 0), Vector3(0.36, 0.4, 5.4), DARK if horde else WOOD)
		for z: float in [-1.8, 1.8]:
			wheel(k, Vector3(x * 1.35, 0.75, z), 0.75, BONE if horde else GOLD)
			k.box(Vector3(x, 1.9, z), Vector3(0.28, 2.0, 0.28), DARK)
	var log := CylinderMesh.new()
	log.top_radius = 0.5
	log.bottom_radius = 0.5
	log.height = 6.4
	log.radial_segments = 8
	log.rings = 0
	k.add(log, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 1.6, 0.9)), WOOD)
	for z: float in [0.2, 2.9, 3.6]:
		k.box(Vector3(0, 1.6, z), Vector3(1.1, 1.1, 0.26), IRON if horde else GOLD)
	var roof := PrismMesh.new()
	roof.size = Vector3(3.6, 1.7, 1.5)
	for i in 3:
		var tone := ([HIDE, PLUM, HIDE.darkened(0.25)][i] if horde else [BLUE, Color("3f7cc8"), BLUE][i]) as Color
		k.add(roof, Transform3D(Basis(), Vector3(0, 3.6 + (0.12 if i == 1 else 0.0), -1.5 + i * 1.5)), tone)
	if horde:
		# Schaedel mit weiten Hoernern und glimmenden Augen
		k.box(Vector3(0, 1.7, 4.4), Vector3(1.4, 1.3, 1.0), BONE)
		k.box(Vector3(0, 1.3, 5.1), Vector3(0.9, 0.8, 0.8), BONE.darkened(0.15))
		for x: float in [-1.0, 1.0]:
			k.box(Vector3(x * 0.4, 1.85, 4.94), Vector3(0.34, 0.3, 0.1), Color("ff7a24"))
			var horn := CylinderMesh.new()
			horn.bottom_radius = 0.3
			horn.top_radius = 0.0
			horn.height = 1.9
			horn.radial_segments = 6
			horn.rings = 0
			k.add(horn, Transform3D(Basis(Vector3.BACK, -x * 1.05), Vector3(x * 1.4, 2.35, 4.4)), BONE)
			for z: float in [-1.8, 0.0, 1.8]:
				k.cone(Vector3(0, 4.7, z), 0.16, 0.0, 0.9, 4, BONE)
	else:
		k.cone(Vector3(0, 1.6, 4.3), 0.7, 0.7, 1.0, 6, IRON)
		var wedge := CylinderMesh.new()
		wedge.bottom_radius = 0.85
		wedge.top_radius = 0.0
		wedge.height = 1.5
		wedge.radial_segments = 6
		wedge.rings = 0
		k.add(wedge, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 1.6, 5.2)), GOLD)
		k.box(Vector3(0, 4.55, 0), Vector3(0.24, 0.24, 4.7), GOLD)
	for x: float in [-2.2, 2.2]:
		crew(k, "goblin" if horde else "engineer", Vector3(x, 0, 0.0))
		crew(k, "goblin" if horde else "engineer", Vector3(x, 0, -1.7))
	return k


## Katapult. arm bekommt den Wurfarm, bei Trupps schwingt er als "Waffenarm" im Shader.
static func catapult(k: MeshKit, arm: MeshKit, horde: bool, limb := Vector2.ZERO) -> void:
	for x: float in [-1.1, 1.1]:
		k.box(Vector3(x, 0.75, -0.3), Vector3(0.36, 0.4, 5.0), DARK if horde else WOOD)
		k.box(Vector3(x, 1.8, 0.4), Vector3(0.34, 2.2, 0.4), DARK)
		for z: float in [-2.1, 1.4]:
			wheel(k, Vector3(x * 1.35, 0.8, z), 0.75, BONE if horde else GOLD)
	for z: float in [-2.4, -0.4, 1.8]:
		k.box(Vector3(0, 0.75, z), Vector3(2.4, 0.3, 0.36), DARK)
	k.box(Vector3(0, 2.9, 0.4), Vector3(2.8, 0.42, 0.42), IRON)
	k.box(Vector3(0, 2.2, 0.85), Vector3(1.5, 1.1, 0.12), PLUM if horde else BLUE)
	k.box(Vector3(0, 2.2, 0.94), Vector3(0.55, 0.55, 0.1), BONE if horde else GOLD)
	if horde:
		for x: float in [-1.3, 1.3]:
			k.cone(Vector3(x, 3.6, 0.4), 0.2, 0.0, 1.2, 4, BONE)
	arm.box(Vector3(0, 1.5, -2.0), Vector3(0.38, 0.38, 4.6), Color("a97a48"), limb)
	arm.box(Vector3(0, 1.65, -4.2), Vector3(1.5, 0.4, 1.5), IRON, limb)
	arm.box(Vector3(0, 2.15, -4.2), Vector3(1.0, 0.9, 1.0), Color("6a5a74") if horde else Color("999ca6"), limb)


static func sapper() -> MeshKit:
	var k := MeshKit.new()
	crew(k, "goblin", Vector3.ZERO)
	var top := 0.0
	for i in k._v.size():
		top = maxf(top, k._v[i].y)
		if k._c[i].b > k._c[i].g:
			k._c[i] = Color("d8742a").darkened(0.5 * (1.0 - k._c[i].v)) # orange Schuerzen statt violettem Tuch
	# Balkenbuendel auf dem Ruecken
	for i in 3:
		var beam := BoxMesh.new()
		beam.size = Vector3(1.5, 0.16, 0.16)
		k.add(beam, Transform3D(Basis(Vector3.BACK, 0.5), Vector3(0, top * 0.58 + i * 0.15, -0.36 - 0.09 * (i % 2))), WOOD if i % 2 else Color("a97a48"))
	return k


static func trap(what: String) -> MeshKit:
	var k := MeshKit.new()
	match what:
		"spikes":
			for row in 3:
				for i in 5:
					var p := Vector3((i - 2) * 2.2 + (0.55 if row % 2 else -0.55), 0.0, (row - 1) * 2.7)
					for lean: float in [-0.75, 0.75]:
						var spike := CylinderMesh.new()
						spike.bottom_radius = 0.3
						spike.top_radius = 0.0
						spike.height = 3.4
						spike.radial_segments = 5
						spike.rings = 0
						k.add(spike, Transform3D(Basis(Vector3.BACK, lean), p + Vector3(0, 1.0, 0)), Color("f2d08c") if lean > 0.0 else Color("c98f50"))
					k.box(p + Vector3(0, 0.9, 0), Vector3(0.5, 0.5, 0.5), DARK)
				k.box(Vector3(0, 0.35, (row - 1) * 2.7), Vector3(11.6, 0.3, 0.3), DARK)
		"barricade":
			for i in 5:
				var x := (i - 2) * 2.3
				for lean: float in [-0.6, 0.6]:
					var log := BoxMesh.new()
					log.size = Vector3(0.36, 3.2, 0.36)
					k.add(log, Transform3D(Basis(Vector3.RIGHT, lean), Vector3(x, 1.0, 0)), WOOD if lean > 0.0 else DARK)
			for y: float in [0.7, 1.55]:
				k.box(Vector3(0, y, 0.45), Vector3(11.4, 0.42, 0.3), Color("a97a48") if y < 1.0 else WOOD)
			for x: float in [-3.4, 3.4]:
				k.box(Vector3(x, 1.2, 0.7), Vector3(1.2, 1.3, 0.14), BLUE)
				k.box(Vector3(x, 1.2, 0.8), Vector3(0.4, 0.4, 0.1), GOLD)
		"pit":
			k.cone(Vector3(0, 0.1, 0), 3.2, 3.0, 0.14, 10, Color("6b5434"))
			for i in 9:
				var twig := BoxMesh.new()
				twig.size = Vector3(0.2, 0.14, 5.4 - absf(i - 4.0) * 0.7)
				k.add(twig, Transform3D(Basis(Vector3.UP, 0.1 * sin(i * 3.0) + (PI / 2.0 if i % 2 else 0.0)), Vector3(0 if i % 2 else (i - 4) * 0.62, 0.22, (i - 4) * 0.62 if i % 2 else 0)), Color("7d8a3a") if i % 3 else WOOD)
			for i in 4:
				k.cone(Vector3(sin(i * 1.57 + 0.8), 0.0, cos(i * 1.57 + 0.8)) * 3.3 + Vector3(0, 0.9, 0), 0.16, 0.12, 1.8, 4, GOLD)
				k.box(Vector3(sin(i * 1.57 + 0.8), 0.0, cos(i * 1.57 + 0.8)) * 3.3 + Vector3(0.45, 1.5, 0), Vector3(0.9, 0.6, 0.12), BLUE)
		"hole":
			k.cone(Vector3(0, 0.08, 0), 3.3, 3.1, 0.12, 10, Color("6b5434"))
			k.cone(Vector3(0, 0.16, 0), 2.7, 2.6, 0.06, 10, Color("1d1420"))
			for i in 5:
				k.cone(Vector3(sin(i * 1.26) * 1.3, 0.5, cos(i * 1.26) * 1.3), 0.18, 0.0, 0.9, 4, Color("a97a48"))
	return k
