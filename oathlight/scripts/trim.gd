class_name Trim
extends RefCounted
## Kleine Zutaten fuer die Truppen: Schnallen, Nieten, Taschen und Steine. Gestalt, Farben und Umriss bleiben gleich.
## Jede Zutat sitzt auf der Oberflaeche: Von vorn (1) oder hinten (-1) wird bei x, y die vorderste Flaeche gesucht.
## Sie uebernimmt deren Gelenkwerte und bewegt sich deshalb mit Armen und Beinen mit.
## Fein gebaute Truppen (KGame.FINE) haben ihre Zutaten schon im eigenen Netz, die Eintraege hier gelten dann nur fuer die klassischen.

const GOLD := Color("ffcf4a")
const IRON := Color("8d95a6")
const DARK := Color("33283a")
const HIDE := Color("7a4a26")
const BONE := Color("f2ead0")

const PARTS := {
	"guard": [[1, -0.10, 1.40, "rivet", 0.05, GOLD], [1, 0.27, 1.47, "rivet", 0.05, GOLD], [1, 0.63, 1.40, "rivet", 0.05, GOLD], [1, 0.63, 1.02, "rivet", 0.05, GOLD], [1, -0.10, 1.0, "rivet", 0.05, GOLD], [1, 0.08, 0.66, "rivet", 0.05, GOLD], [1, 0.52, 0.66, "rivet", 0.05, GOLD], [1, 0.27, 1.12, "gem", 0.09, Color("fff3c4")],
		[1, -0.14, 0.24, "band", 0.2, IRON], [1, 0.14, 0.24, "band", 0.2, IRON], [-1, 0.0, 1.0, "band", 0.42, HIDE], [-1, -0.14, 0.86, "pouch", 0.17, HIDE], [-1, 0.0, 1.35, "gem", 0.1, GOLD]],
	"archer": [[1, 0.0, 1.12, "buckle", 0.15, GOLD], [1, 0.0, 1.42, "gem", 0.08, Color("8dffc8")], [1, 0.16, 1.0, "pouch", 0.13, HIDE], [1, -0.1, 0.36, "band", 0.16, GOLD], [1, 0.1, 0.36, "band", 0.16, GOLD], [-1, 0.0, 0.75, "gem", 0.14, GOLD], [-1, 0.0, 1.35, "gem", 0.09, Color("8dffc8")]],
	"dwarf": [[1, 0.02, 0.42, "buckle", 0.17, GOLD], [1, -0.18, 0.5, "pouch", 0.14, HIDE], [1, -0.4, 1.05, "rivet", 0.05, IRON], [1, 0.4, 1.05, "rivet", 0.05, IRON], [1, 0.0, 1.38, "gem", 0.07, Color("ff6a4a")], [1, -0.17, 0.14, "band", 0.2, GOLD], [1, 0.17, 0.14, "band", 0.2, GOLD], [-1, 0.0, 0.9, "gem", 0.14, GOLD], [-1, 0.0, 0.62, "band", 0.5, DARK]],
	"captain": [[1, 0.0, 1.5, "buckle", 0.22, GOLD], [1, -0.32, 2.2, "rivet", 0.06, IRON], [1, 0.32, 2.2, "rivet", 0.06, IRON], [1, 0.0, 2.6, "gem", 0.1, Color("6fb0ff")], [1, -0.2, 1.05, "gem", 0.09, GOLD], [1, 0.0, 1.05, "gem", 0.09, GOLD], [1, 0.2, 1.05, "gem", 0.09, GOLD], [-1, 0.0, 1.5, "gem", 0.3, GOLD], [-1, -0.35, 0.36, "gem", 0.1, BONE], [-1, 0.35, 0.36, "gem", 0.1, BONE], [-1, 0.0, 0.36, "gem", 0.1, BONE]],
	"healer": [[1, 0.0, 0.97, "buckle", 0.13, GOLD], [1, 0.0, 1.35, "gem", 0.09, Color("8dffe0")], [1, 0.14, 0.86, "pouch", 0.13, HIDE], [1, -0.16, 0.3, "rivet", 0.04, GOLD], [1, 0.0, 0.3, "rivet", 0.04, GOLD], [1, 0.16, 0.3, "rivet", 0.04, GOLD], [-1, 0.0, 1.3, "gem", 0.13, GOLD]],
	"engineer": [[1, 0.0, 0.95, "buckle", 0.14, GOLD], [1, -0.15, 0.82, "pouch", 0.14, DARK], [1, 0.16, 0.82, "pouch", 0.14, DARK], [1, 0.0, 1.45, "rivet", 0.04, GOLD], [1, -0.12, 0.34, "band", 0.18, IRON], [1, 0.12, 0.34, "band", 0.18, IRON]],
	"rider": [[-1, 0.0, 1.95, "gem", 0.12, GOLD], [-1, 0.0, 1.2, "gem", 0.16, GOLD], [-1, 0.0, 1.0, "rivet", 0.05, GOLD]],
	"wolf": [[1, 0.0, 0.92, "buckle", 0.17, IRON], [1, -0.18, 0.9, "rivet", 0.05, IRON], [1, 0.18, 0.9, "rivet", 0.05, IRON], [1, 0.0, 1.35, "gem", 0.08, BONE], [-1, 0.0, 0.92, "band", 0.4, DARK]],
	"cat": [[1, 0.0, 0.86, "buckle", 0.13, GOLD], [1, 0.0, 1.2, "gem", 0.08, Color("a0fff0")], [1, 0.14, 0.76, "pouch", 0.12, HIDE], [-1, 0.0, 1.0, "gem", 0.12, Color("48ebd8")]],
	"hare": [[1, 0.0, 0.9, "buckle", 0.13, GOLD], [1, -0.13, 0.8, "pouch", 0.12, HIDE], [1, 0.0, 1.15, "gem", 0.07, BONE], [-1, 0.0, 0.9, "band", 0.3, HIDE]],
	"goblin": [[1, 0.0, 0.66, "buckle", 0.14, IRON], [1, -0.1, 0.95, "rivet", 0.045, IRON], [1, 0.12, 0.95, "rivet", 0.045, IRON], [1, -0.62, 1.1, "rivet", 0.06, IRON], [1, 0.13, 0.55, "pouch", 0.12, HIDE], [-1, 0.0, 0.9, "gem", 0.1, BONE], [-1, 0.0, 0.66, "band", 0.3, DARK]],
	"orc": [[1, 0.0, 1.0, "skull", 0.17, BONE], [1, -0.25, 1.02, "rivet", 0.05, IRON], [1, 0.25, 1.02, "rivet", 0.05, IRON], [1, -0.2, 0.42, "rivet", 0.05, IRON], [1, 0.0, 0.42, "rivet", 0.05, IRON], [1, 0.2, 0.42, "rivet", 0.05, IRON], [1, -0.5, 1.72, "rivet", 0.06, IRON], [1, 0.5, 1.72, "rivet", 0.06, IRON], [-1, 0.0, 1.45, "band", 0.7, DARK], [-1, 0.0, 1.0, "rivet", 0.08, IRON]],
	"darkelf": [[1, 0.0, 1.1, "gem", 0.12, Color("ff8af0")], [1, 0.0, 1.45, "gem", 0.08, Color("ff8af0")], [1, -0.14, 0.62, "rivet", 0.045, IRON], [1, 0.14, 0.62, "rivet", 0.045, IRON], [-1, 0.0, 0.9, "gem", 0.16, Color("c070ff")], [-1, 0.0, 1.35, "gem", 0.09, IRON]],
	"undead": [[1, 0.0, 0.95, "buckle", 0.14, IRON], [1, -0.27, 1.5, "rivet", 0.045, IRON], [1, 0.27, 1.5, "rivet", 0.045, IRON], [-1, 0.0, 1.3, "band", 0.2, Color("7e29b7")]],
	"imp": [[1, 0.0, 0.62, "band", 0.26, DARK], [1, 0.0, 0.62, "gem", 0.07, GOLD]],
	"ogre": [[1, -0.5, 1.45, "rivet", 0.09, IRON], [1, 0.5, 1.45, "rivet", 0.09, IRON], [1, -0.8, 1.45, "rivet", 0.09, IRON], [1, 0.8, 1.45, "rivet", 0.09, IRON], [1, 0.3, 2.45, "buckle", 0.26, IRON], [1, -0.6, 0.75, "rivet", 0.08, BONE], [1, 0.0, 0.75, "rivet", 0.08, BONE], [1, 0.6, 0.75, "rivet", 0.08, BONE]],
}


static func dress(base: ArrayMesh, kind: String, mat: Material) -> ArrayMesh:
	if not PARTS.has(kind) or KGame.varied(kind):
		return base
	var arr := base.surface_get_arrays(0)
	var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] else PackedInt32Array(range(pts.size()))
	var limbs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var kit := MeshKit.new()
	for part: Array in PARTS[kind]:
		var side: float = part[0]
		var best := Vector3(0, -9, -INF)
		var out := Vector3.ZERO
		var limb := Vector2.ZERO
		for i in range(0, order.size(), 3):
			var a := pts[order[i]]
			var b := pts[order[i + 1]]
			var c := pts[order[i + 2]]
			var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(part[1] * side, part[2], 6.0 * side), Vector3(0, 0, -side), a, b, c)
			if hit != null and hit.z * side > best.z * side or (hit != null and best.y < -8.0):
				best = hit
				out = (b - a).cross(c - a).normalized()
				out = out if out.z * side > 0.0 else -out
				limb = limbs[order[i]]
		if best.y < -8.0:
			continue
		var turn := Basis(Quaternion(Vector3.UP, out)) if absf(out.y) < 0.99 else Basis()
		# Eigene Achsen: vorn = out, oben moeglichst senkrecht
		var x := Vector3.UP.cross(out).normalized()
		var flat := Basis(x, out.cross(x).normalized(), out)
		_put(kit, part[3], best, turn, flat, part[4], part[5], limb)
	var more := kit.build(mat).surface_get_arrays(0)
	var sum := []
	sum.resize(Mesh.ARRAY_MAX)
	for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]:
		var part: Variant = arr[slot].duplicate()
		part.clear()
		for i in order:
			part.append(arr[slot][i])
		part.append_array(more[slot])
		sum[slot] = part
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sum)
	mesh.surface_set_material(0, mat)
	return mesh


static func _put(kit: MeshKit, what: String, at: Vector3, turn: Basis, flat: Basis, s: float, color: Color, limb: Vector2) -> void:
	var box := func(q: Vector3, size: Vector3, c: Color) -> void:
		var m := BoxMesh.new()
		m.size = size * s
		kit.add(m, Transform3D(flat, at + flat * (q * s)), c, limb)
	var knob := func(r0: float, r1: float, tall: float, sides: int, c: Color) -> void:
		var m := CylinderMesh.new()
		m.bottom_radius = r0 * s
		m.top_radius = r1 * s
		m.height = tall * s
		m.radial_segments = sides
		m.rings = 0
		kit.add(m, Transform3D(turn, at + turn * Vector3(0, tall * s * 0.4, 0)), c, limb)
	match what:
		"rivet":
			knob.call(0.8, 0.4, 0.6, 5, color)
		"gem":
			knob.call(0.6, 0.6, 0.25, 6, color.darkened(0.35))
			knob.call(0.42, 0.1, 0.9, 6, color)
		"buckle":
			box.call(Vector3.ZERO, Vector3(1.0, 0.85, 0.3), color)
			box.call(Vector3(0, 0, 0.1), Vector3(0.55, 0.42, 0.24), DARK)
			box.call(Vector3(0, 0, 0.16), Vector3(0.14, 0.6, 0.2), color.lightened(0.3))
		"pouch":
			box.call(Vector3(0, -0.1, 0.1), Vector3(1.0, 1.0, 0.55), color)
			box.call(Vector3(0, 0.25, 0.16), Vector3(1.08, 0.4, 0.55), color.darkened(0.3))
			box.call(Vector3(0, 0.08, 0.42), Vector3(0.2, 0.2, 0.14), GOLD)
		"band":
			box.call(Vector3.ZERO, Vector3(1.0, 0.36, 0.16), color)
			box.call(Vector3(0, 0.0, 0.06), Vector3(1.0, 0.1, 0.16), color.lightened(0.25))
		"skull":
			box.call(Vector3(0, 0.1, 0.1), Vector3(1.1, 0.85, 0.5), color)
			box.call(Vector3(0, -0.4, 0.1), Vector3(0.65, 0.4, 0.45), color.darkened(0.12))
			for x: float in [-0.26, 0.26]:
				box.call(Vector3(x, 0.08, 0.3), Vector3(0.28, 0.3, 0.2), DARK)
