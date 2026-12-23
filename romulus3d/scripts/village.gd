class_name Village
extends Node3D
## Ein Dorf mit Zaun, Toren, Haeusern und Bewohnern, aus denen Truppen ausgehoben werden.

const NONE := -1
const MAX_FOLK := 72.0
const GROWTH := 0.42 # neue Bewohner je Sekunde
const COLORS := {NONE: Color("e9e2cc"), Squad.ROME: Color("ab3427"), Squad.GAUL: Color("4c7a4a")}
const FENCE := 14.6
const FENCE_FORT := 20.5

var title := ""
var at := Vector2.ZERO
var side := NONE: set = _set_side
var folk := 40.0
var progress := 0.0 # Einnahme von 0 bis 1
var taker := NONE
var main := false # um dieses Dorf dreht sich die Mission
var _cloth := StandardMaterial3D.new()
var _t: Terrain


func setup(t: Terrain, text: String, data: Dictionary) -> void:
	_t = t
	title = text
	at = data["at"]
	main = data.get("main", false)
	position = Vector3(at.x, t.height(at.x, at.y), at.y)
	var fort: bool = data.get("fort", false)
	var kit := MeshKit.new()
	var flags := MeshKit.new()
	_fence(kit, flags, FENCE_FORT if fort else FENCE, fort)
	_houses(kit, 14.0 if fort else 9.8, fort)
	_square(kit)
	kit.box(Vector3(0, 3.5, 0), Vector3(0.16, 7.0, 0.16), Color("6b4d31"))
	flags.box(Vector3(1.25, 6.1, 0), Vector3(2.4, 1.5, 0.08), Color.WHITE)
	var node := MeshInstance3D.new()
	node.mesh = kit.build(MeshKit.paint_material())
	add_child(node)
	var cloth := MeshInstance3D.new()
	cloth.mesh = flags.build(_cloth)
	add_child(cloth)


func _set_side(to: int) -> void:
	side = to
	_cloth.albedo_color = COLORS[to]


## Ort auf dem Boden, vom Dorfplatz aus gemessen.
func _on_ground(p: Vector2) -> Vector3:
	return Vector3(p.x - at.x, _t.height(p.x, p.y) - position.y, p.y - at.y)


## Zaun aus spitzen Pfaehlen und Querbalken. Wo Wege kreuzen, stehen Tore mit Fahnen.
func _fence(kit: MeshKit, flags: MeshKit, r: float, fort: bool) -> void:
	var wood := Color("7a5836")
	var dark := Color("5b4028")
	var n := int(r * TAU / (0.95 if fort else 1.35))
	var tall := 3.2 if fort else 1.9
	var open: Array[bool] = []
	for i in n:
		open.append(_t.road_dist(at + Vector2.from_angle(i * TAU / n) * r) < 4.6)
	for i in n:
		var p := at + Vector2.from_angle(i * TAU / n) * r
		var next := (i + 1) % n
		if open[i]:
			continue
		var g := _on_ground(p)
		var gate := open[next] or open[(i + n - 1) % n]
		if gate:
			# Torpfosten in der Farbe des Besitzers
			kit.box(g + Vector3(0, tall * 0.9, 0), Vector3(0.6, tall * 1.8 + 0.4, 0.6), dark)
			kit.cone(g + Vector3(0, tall * 1.8 + 0.6, 0), 0.55, 0.0, 0.8, 4, wood)
			flags.box(g + Vector3(0, tall * 1.25, 0), Vector3(0.75, 1.3, 0.75), Color.WHITE)
		else:
			kit.cone(g + Vector3(0, tall / 2.0 - 0.2, 0), 0.26 if not fort else 0.45, 0.2 if not fort else 0.36, tall, 5, wood if i % 2 else dark)
			kit.cone(g + Vector3(0, tall - 0.05, 0), 0.2 if not fort else 0.36, 0.0, 0.5, 5, Color("c9a26a"))
		_t.block(p, 1.3)
		if not open[next]:
			var q := _on_ground(at + Vector2.from_angle(next * TAU / n) * r)
			for y: float in [0.45, 0.75]:
				var a := g + Vector3(0, tall * y, 0)
				var b := q + Vector3(0, tall * y, 0)
				var bar := BoxMesh.new()
				bar.size = Vector3(0.14, 0.2, a.distance_to(b))
				kit.add(bar, Transform3D(Basis.looking_at(b - a), (a + b) / 2.0), wood)


func _houses(kit: MeshKit, ring: float, fort: bool) -> void:
	var clay := [Color("d8c69a"), Color("c7ab7c"), Color("e2d4b0")]
	var straw := [Color("b98f43"), Color("a57a3a"), Color("8f6f42")]
	var wood := Color("6b4d31")
	var count := 9 if fort else 7
	for i in count:
		var p := at + Vector2.from_angle(i * TAU / count + 0.4) * ring
		if _t.road_dist(p) < 4.4:
			continue
		var c := _on_ground(p)
		var turn := Basis(Vector3.UP, atan2(-c.x, -c.z)) # Tuer zum Dorfplatz
		var wall: Color = clay[i % 3]
		var roof: Color = straw[(i + 1) % 3]
		if i % 3 == 0:
			# Langhaus
			var body := BoxMesh.new()
			body.size = Vector3(5.2, 1.9, 3.2)
			kit.add(body, Transform3D(turn, c + Vector3(0, 0.85, 0)), wall)
			var top := PrismMesh.new()
			top.size = Vector3(4.4, 2.1, 6.0)
			kit.add(top, Transform3D(turn * Basis(Vector3.UP, PI / 2.0), c + Vector3(0, 2.8, 0)), roof)
			var beam := BoxMesh.new()
			beam.size = Vector3(6.3, 0.22, 0.22)
			kit.add(beam, Transform3D(turn, c + Vector3(0, 3.85, 0)), wood)
		else:
			var s := 0.85 + 0.2 * (i % 2)
			kit.cone(c + Vector3(0, 0.8, 0), 1.9 * s, 1.8 * s, 1.9, 9, wall)
			kit.cone(c + Vector3(0, 2.6, 0), 2.7 * s, 0.5, 2.0, 9, roof)
			kit.cone(c + Vector3(0, 3.8, 0), 0.6, 0.0, 0.7, 6, wood)
		var door := BoxMesh.new()
		door.size = Vector3(0.9, 1.4, 0.7)
		kit.add(door, Transform3D(turn, c + turn * Vector3(0, 0.65, 1.5)), wood)
		_t.block(p, 2.5)


## Brunnen, Heu und Holzstapel am Dorfplatz.
func _square(kit: MeshKit) -> void:
	var stone := Color("a8a498")
	var w := Vector3(3.4, 0, 3.0)
	kit.cone(w + Vector3(0, 0.45, 0), 1.0, 0.95, 0.95, 8, stone)
	kit.cone(w + Vector3(0, 0.94, 0), 0.7, 0.7, 0.06, 8, Color("3f6f80"))
	for x: float in [-0.9, 0.9]:
		kit.box(w + Vector3(x, 1.2, 0), Vector3(0.14, 2.2, 0.14), Color("6b4d31"))
	kit.cone(w + Vector3(0, 2.6, 0), 1.5, 0.0, 0.9, 4, Color("8f6f42"))
	for h: Vector3 in [Vector3(-3.8, 0, 3.4), Vector3(-4.9, 0, 2.2)]:
		kit.cone(h + Vector3(0, 0.55, 0), 0.8, 0.45, 1.2, 7, Color("d9b552"))
