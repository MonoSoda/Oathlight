class_name Ford
extends Node3D
## Furt: die einzige Stelle, an der man durch den Fluss kommt. Trittsteine saeumen den Weg,
## Pfaehle mit hellen Tuechern zeigen ihn schon von weitem. Der Kies liegt im Wassershader.

const WIDE := 5.3 # halbe Breite, daneben ist es tief

var at := Vector2.ZERO
var along := Vector2.RIGHT # Richtung des Weges


func setup(t: Terrain, spot: Vector4) -> void:
	at = Vector2(spot.x, spot.y)
	along = Vector2(spot.z, spot.w)
	var side := along.orthogonal()
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(at.x * 7.0 + at.y)
	var stone := Color("8f8a80")
	for way: float in [-1.0, 1.0]:
		for i in 11:
			var p := at + along * ((i - 5) * 2.1 + rng.randf_range(-0.5, 0.5)) + side * way * (WIDE + rng.randf_range(-0.3, 0.7))
			if t.height(p.x, p.y) > Terrain.WATER + 0.3:
				continue
			var r := rng.randf_range(0.55, 1.05)
			var tone := stone.darkened(rng.randf() * 0.25)
			k.cone(Vector3(p.x, Terrain.WATER - 0.1, p.y), r * 1.1, r * 0.95, 0.6, 7, tone.darkened(0.25))
			k.cone(Vector3(p.x, Terrain.WATER + 0.34, p.y), r * 0.95, r * 0.55, 0.34, 7, tone)
		for end: float in [-1.0, 1.0]:
			# Vom Wasser aus bis zum ersten trockenen Platz
			var p := at + side * way * (WIDE + 0.3)
			for i in 40:
				p += along * end * 0.5
				if t.height(p.x, p.y) > Terrain.WATER + 0.25:
					break
			var y := t.height(p.x, p.y)
			var wood := Color("6b4a2c")
			k.box(Vector3(p.x, y + 1.7, p.y), Vector3(0.34, 3.8, 0.34), wood)
			k.box(Vector3(p.x, y + 3.65, p.y), Vector3(0.5, 0.22, 0.5), wood.lightened(0.2))
			var cloth := Color("f0e2b8")
			for q in 3:
				k.box(Vector3(p.x + 0.5 + q * 0.42, y + 3.1 - q * 0.14, p.y), Vector3(0.44, 0.95 - q * 0.22, 0.08), cloth.darkened(0.08 * q))
	var node := MeshInstance3D.new()
	node.mesh = k.build(MeshKit.paint_material())
	add_child(node)
