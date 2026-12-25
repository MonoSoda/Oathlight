class_name Shots
extends Node3D
## Fliegende Felsen und Bolzen. Felsen haben hohen Bogen und wirbeln beim Einschlag Staub auf.

var terrain: Terrain
var _flying: Array[Dictionary] = []


## land wird beim Einschlag mit dem Ort aufgerufen. foe: Ziel, dem ein Bolzen folgt.
func launch(from: Vector3, to: Vector2, stone: bool, land: Callable, foe: Squad = null, big := 1.0, loud := true) -> void:
	if loud:
		Sound.play("katapult" if stone else "armbrust", Vector2(from.x, from.z))
	var kit := MeshKit.new()
	if stone:
		kit.cone(Vector3(0, -0.4, 0), 0.6, 0.95, 0.9, 7, Color("83868f"))
		kit.cone(Vector3(0, 0.3, 0), 0.95, 0.3, 0.6, 7, Color("999ca6"))
	else:
		kit.box(Vector3.ZERO, Vector3(0.24, 0.24, 3.6), Machines.BONE)
		kit.box(Vector3(0, 0, -1.8), Vector3(0.5, 0.5, 0.6), Machines.IRON)
	var node := MeshInstance3D.new()
	node.mesh = kit.build(MeshKit.paint_material())
	node.position = from
	node.scale = Vector3.ONE * big
	add_child(node)
	_flying.append({"node": node, "a": from, "b": to, "t": 0.0, "time": flight(Vector2(from.x, from.z).distance_to(to), stone), "stone": stone, "land": land, "foe": foe, "big": big})


## Das zuletzt geworfene Geschoss sieht anders aus, etwa ein Fass vom Tor.
func disguise(kit: MeshKit, of: Object) -> void:
	_flying[-1]["node"].mesh = kit.build(MeshKit.paint_material())
	_flying[-1]["of"] = of


func rolling(of: Object) -> bool:
	return _flying.any(func(f: Dictionary) -> bool: return f.get("of") == of)


static func flight(far: float, stone: bool) -> float:
	return 1.0 + far / 45.0 if stone else 0.25 + far / 80.0


func clear() -> void:
	for f in _flying:
		f["node"].queue_free()
	_flying.clear()


func step(delta: float) -> void:
	var keep: Array[Dictionary] = []
	for f in _flying:
		f["t"] += delta
		var node: MeshInstance3D = f["node"]
		if f.has("dust"):
			node.scale = Vector3.ONE * (0.5 + f["t"] * 2.4) * f["big"]
			node.position.y -= delta * 1.6
			if f["t"] < 0.7:
				keep.append(f)
			else:
				node.queue_free()
			continue
		var foe: Variant = f["foe"]
		if foe != null and is_instance_valid(foe) and not foe.dead:
			f["b"] = foe.pos
		var q := clampf(f["t"] / f["time"], 0.0, 1.0)
		var to := Vector3(f["b"].x, terrain.height(f["b"].x, f["b"].y) + 0.8, f["b"].y)
		var here := (f["a"] as Vector3).lerp(to, q) + Vector3.UP * sin(q * PI) * (12.0 if f["stone"] else 1.5)
		if not f["stone"] and here.distance_to(node.position) > 0.01:
			node.basis = Basis.looking_at(here - node.position)
		node.position = here
		if q < 1.0:
			keep.append(f)
			continue
		(f["land"] as Callable).call(f["b"])
		if not f["stone"]:
			node.queue_free()
			continue
		var puff := MeshKit.new()
		for i in 6:
			puff.cone(Vector3(sin(i * 1.05), 0.2, cos(i * 1.05)) * 1.5, 0.9, 0.3, 1.0, 6, Color("c8b48c") if i % 2 else Color("9a8a70"))
		node.mesh = puff.build(MeshKit.paint_material())
		f["dust"] = true
		f["t"] = 0.0
		keep.append(f)
	_flying = keep
