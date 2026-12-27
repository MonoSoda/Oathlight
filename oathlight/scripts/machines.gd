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


## Rundes Teil, etwa ein Tierkoerper.
static func _blob(kit: MeshKit, at: Vector3, size: Vector3, tone: Color, tilt := Basis()) -> void:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = 10
	m.rings = 5
	kit.add(m, Transform3D(tilt * Basis().scaled(size), at), tone)


## Stange von a nach b, zur Spitze hin duenner.
static func _rod(kit: MeshKit, a: Vector3, b: Vector3, thick: float, tip: float, tone: Color, sides := 5) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = thick
	m.top_radius = tip
	m.height = a.distance_to(b)
	m.radial_segments = sides
	m.rings = 0
	var up := (b - a).normalized()
	var turn := Basis(Quaternion(Vector3.UP, up)) if up.dot(Vector3.UP) > -0.999 else Basis(Vector3.RIGHT, PI)
	kit.add(m, Transform3D(turn, (a + b) / 2.0), tone)


## Speichenrad mit Eisenreifen.
static func _spoked(kit: MeshKit, at: Vector3, r: float) -> void:
	const PARTS := 14
	var out := signf(at.x) * 0.1
	for i in PARTS:
		var a := i * TAU / PARTS
		var wide := TAU * r / PARTS * 1.04
		var turn := Basis(Vector3.RIGHT, -a)
		for ring: Array in [[r - 0.10, 0.20, 0.20, WOOD.darkened(0.08 * (i % 2))], [r + 0.03, 0.07, 0.25, IRON]]:
			var m := BoxMesh.new()
			m.size = Vector3(ring[2], ring[1], wide)
			kit.add(m, Transform3D(turn, at + turn * Vector3(0, ring[0], 0)), ring[3])
	for i in 8:
		var a := i * TAU / 8.0
		_rod(kit, at, at + Vector3(0, cos(a), sin(a)) * (r - 0.12), 0.07, 0.05, WOOD.lightened(0.08), 4)
	_rod(kit, at - Vector3(out, 0, 0), at + Vector3(out * 2.0, 0, 0), 0.20, 0.15, GOLD, 7)


static func _ox(kit: MeshKit, at: Vector3, coat: Color, step_: float) -> void:
	var pale := coat.lerp(Color("f0dcc0"), 0.6)
	_blob(kit, at + Vector3(0, 1.22, -0.25), Vector3(0.50, 0.52, 0.95), coat)
	_blob(kit, at + Vector3(0, 1.38, 0.45), Vector3(0.46, 0.55, 0.55), coat.darkened(0.06))
	_blob(kit, at + Vector3(0, 1.42, 1.12), Vector3(0.30, 0.32, 0.42), coat, Basis(Vector3.RIGHT, 0.25))
	_blob(kit, at + Vector3(0, 1.28, 1.46), Vector3(0.22, 0.20, 0.22), pale)
	kit.box(at + Vector3(0, 1.36, 1.67), Vector3(0.24, 0.12, 0.04), Color("4a332c"))
	for x: float in [-1.0, 1.0]:
		kit.box(at + Vector3(x * 0.25, 1.52, 1.30), Vector3(0.07, 0.10, 0.10), Color("2b211f"))
		_rod(kit, at + Vector3(x * 0.20, 1.62, 1.02), at + Vector3(x * 0.52, 1.72, 1.08), 0.085, 0.07, BONE)
		_rod(kit, at + Vector3(x * 0.52, 1.72, 1.08), at + Vector3(x * 0.60, 2.06, 1.22), 0.07, 0.01, BONE)
		_rod(kit, at + Vector3(x * 0.24, 1.52, 0.98), at + Vector3(x * 0.50, 1.42, 0.92), 0.09, 0.03, coat.darkened(0.15), 4)
		for z: float in [-0.85, 0.50]:
			var fore := 0.16 * step_ * x * signf(z)
			var hip := at + Vector3(x * 0.27, 1.0, z)
			var knee := hip + Vector3(0, -0.52, fore)
			_rod(kit, hip, knee, 0.17, 0.11, coat.darkened(0.08))
			_rod(kit, knee, knee + Vector3(0, -0.36, -fore * 0.4), 0.10, 0.09, pale)
			kit.box(knee + Vector3(0, -0.40, -fore * 0.4 + 0.03), Vector3(0.22, 0.14, 0.26), Color("3b2d2a"))
	_rod(kit, at + Vector3(0, 1.5, -1.12), at + Vector3(0.08, 0.75, -1.28), 0.05, 0.03, coat.darkened(0.2), 4)
	_blob(kit, at + Vector3(0.08, 0.68, -1.28), Vector3(0.09, 0.15, 0.09), coat.darkened(0.45))
	# Blaue Decke mit Goldsaum
	_blob(kit, at + Vector3(0, 1.26, -0.30), Vector3(0.54, 0.54, 0.52), BLUE)
	_blob(kit, at + Vector3(0, 1.24, -0.30), Vector3(0.545, 0.50, 0.58), GOLD)


## Kristallwagen des Bundes: Zwergenkarren mit Speichenraedern, zwei Ochsen und einem Kutscher.
static func wagon() -> MeshKit:
	var k := MeshKit.new()
	# Kasten: unten schmaler als oben, Bretter und Eisenbaender
	k.box(Vector3(0, 0.95, -0.9), Vector3(1.55, 0.18, 3.3), DARK)
	for x: float in [-1.0, 1.0]:
		for i in 3:
			var plank := BoxMesh.new()
			plank.size = Vector3(0.12, 0.30, 3.4)
			k.add(plank, Transform3D(Basis(Vector3.BACK, -x * 0.20), Vector3(x * (0.80 + i * 0.065), 1.16 + i * 0.30, -0.9)), WOOD.lightened(0.05 * (i % 2)))
		for z: float in [-2.45, -0.9, 0.65]:
			_rod(k, Vector3(x * 0.83, 0.92, z), Vector3(x * 1.05, 2.02, z), 0.08, 0.08, IRON, 4)
			_blob(k, Vector3(x * 1.06, 2.08, z), Vector3(0.13, 0.13, 0.13), GOLD)
		k.box(Vector3(x * 1.0, 1.92, -0.9), Vector3(0.18, 0.10, 3.5), GOLD)
		# Blaues Tuch haengt ueber die Bordwand
		for z: float in [-1.68, -0.12]:
			k.box(Vector3(x * 1.09, 1.50, z), Vector3(0.05, 0.75, 0.95), BLUE)
			k.box(Vector3(x * 1.11, 1.16, z), Vector3(0.05, 0.10, 0.95), GOLD)
			var gem := BoxMesh.new()
			gem.size = Vector3(0.06, 0.26, 0.26)
			k.add(gem, Transform3D(Basis(Vector3.RIGHT, PI / 4.0), Vector3(x * 1.12, 1.56, z)), Color("ffe08a"))
		_spoked(k, Vector3(x * 1.26, 0.80, -1.85), 0.80)
		_spoked(k, Vector3(x * 1.26, 0.62, 0.25), 0.62)
	for z: float in [-2.55, 0.75]:
		k.box(Vector3(0, 1.45, z), Vector3(1.85, 0.95, 0.13), WOOD.darkened(0.06))
		k.box(Vector3(0, 1.45, z + 0.08 * signf(z)), Vector3(1.9, 0.14, 0.06), IRON)
	for z: float in [-1.85, 0.25]:
		_rod(k, Vector3(-1.3, 0.80 if z < 0.0 else 0.62, z), Vector3(1.3, 0.80 if z < 0.0 else 0.62, z), 0.10, 0.10, IRON)
	# Stroh, darin die Kristalle: ein grosser in der Mitte, kleinere lehnen sich nach aussen
	_blob(k, Vector3(0, 1.62, -0.9), Vector3(0.90, 0.42, 1.55), Color("d9b45a"))
	for c: Array in [[0.0, -0.9, 0.42, 2.0, 0.0, 0.0], [-0.42, -1.75, 0.27, 1.25, -0.35, -0.35], [0.45, -1.6, 0.30, 1.45, 0.30, -0.25], [0.42, -0.15, 0.28, 1.2, 0.35, 0.30], [-0.45, -0.25, 0.30, 1.4, -0.30, 0.25], [0.0, -2.15, 0.20, 0.8, 0.05, -0.45], [-0.62, -1.0, 0.18, 0.75, -0.55, 0.0], [0.62, -0.9, 0.18, 0.7, 0.55, 0.0]]:
		var foot := Vector3(c[0], 1.6, c[1])
		var up := Vector3(c[4], 1.0, c[5]).normalized()
		var tone: Color = [Color("63dcf0"), Color("8fb4ff"), Color("a7f3ff")][int(absf(c[1] * 10.0)) % 3]
		_rod(k, foot, foot + up * c[3] * 0.72, c[2] * 0.8, c[2], tone, 6)
		_rod(k, foot + up * c[3] * 0.72, foot + up * c[3], c[2], 0.02, tone.lightened(0.35), 6)
	# Laterne am Heck und Wimpel
	_rod(k, Vector3(0.8, 1.9, -2.6), Vector3(0.8, 3.3, -2.75), 0.06, 0.05, DARK, 4)
	k.box(Vector3(0.8, 3.0, -3.0), Vector3(0.28, 0.36, 0.28), Color("ffd45c"))
	k.cone(Vector3(0.8, 3.27, -3.0), 0.26, 0.04, 0.2, 5, IRON)
	_rod(k, Vector3(0.8, 3.3, -2.72), Vector3(0.8, 3.3, -3.02), 0.04, 0.04, IRON, 4)
	# Bock, Kutscher, Deichsel und Joch
	k.box(Vector3(0, 1.30, 1.02), Vector3(1.5, 0.14, 0.62), WOOD.lightened(0.1))
	crew(k, "dwarf", Vector3(0, 1.18, 1.02))
	_rod(k, Vector3(0, 0.80, 0.6), Vector3(0, 1.10, 3.9), 0.09, 0.07, DARK)
	for x: float in [-0.68, 0.68]:
		_ox(k, Vector3(x, 0, 3.0), Color("a5764a") if x < 0.0 else Color("8a5b3c"), 1.0 if x < 0.0 else -1.0)
	_rod(k, Vector3(-1.15, 1.92, 3.52), Vector3(1.15, 1.92, 3.52), 0.10, 0.10, WOOD, 6)
	for x: float in [-1.15, 1.15]:
		_blob(k, Vector3(x, 1.92, 3.52), Vector3(0.14, 0.14, 0.14), GOLD)
	return k


## Rammbock: Horde mit Fellen, Knochen und Stierschaedel, der Bund mit blauem Dach und Goldkeil.
static func ram(horde: bool, manned := true) -> MeshKit:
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
	for x: float in ([-2.2, 2.2] if manned else []):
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


## Geraet ohne Mannschaft, fuer die Baustelle.
static func engine(what: String, horde: bool) -> MeshKit:
	if what == "ram":
		return ram(horde, false)
	if what == "belfry":
		return SiegeTower.build(false)
	var k := MeshKit.new()
	catapult(k, k, horde)
	return k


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
	return k
