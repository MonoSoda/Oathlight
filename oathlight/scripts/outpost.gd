class_name Outpost
extends Node3D
## Schuetzenturm der Pioniere: haelt die Umgebung im Blick und schuetzt Trupps daneben vor Pfeilen.
## Ein Trupp Bogenschuetzen kann hinauf. Brennt der Turm nieder, muss er fliehen.

const COVER := 12.0 # so weit reicht der Schutz vor Pfeilen
const MOST := 3
const LIFT := 5.7 # Hoehe der Plattform
const HP := 240.0

var at := Vector2.ZERO
var strength := 1.0 # 1 heil, 0 niedergebrannt
var crew: Squad # Schuetzen auf der Plattform
var _fire: MeshInstance3D
var _t := 0.0


func setup(t: Terrain, p: Vector2) -> void:
	at = p
	position = Vector3(p.x, t.height(p.x, p.y), p.y)
	var kit := MeshKit.new()
	var wood := Color("9a6c3c")
	var dark := Color("5b4028")
	for x: float in [-2.1, 2.1]:
		for z: float in [-2.1, 2.1]:
			kit.box(Vector3(x, 2.6, z), Vector3(0.42, 6.2, 0.42), dark)
	for y: float in [1.5, 3.8]:
		for d: float in [-2.1, 2.1]:
			kit.box(Vector3(0, y, d), Vector3(4.4, 0.26, 0.2), wood)
			kit.box(Vector3(d, y, 0), Vector3(0.2, 0.26, 4.4), wood)
	kit.box(Vector3(0, LIFT - 0.15, 0), Vector3(5.4, 0.3, 5.4), wood)
	for d: float in [-2.6, 2.6]:
		kit.box(Vector3(0, LIFT + 0.3, d), Vector3(5.4, 0.7, 0.2), Color("b98850"))
		kit.box(Vector3(d, LIFT + 0.3, 0), Vector3(0.2, 0.7, 5.4), Color("b98850"))
		for i in 4:
			var e := -2.1 + i * 1.4
			kit.box(Vector3(e, LIFT + 0.8, d), Vector3(0.6, 0.4, 0.2), wood)
			kit.box(Vector3(d, LIFT + 0.8, e), Vector3(0.2, 0.4, 0.6), wood)
	for y in 8:
		kit.box(Vector3(0, 0.4 + y * 0.65, 2.5), Vector3(1.1, 0.12, 0.12), Color("c79a62"))
	for x: float in [-0.55, 0.55]:
		kit.box(Vector3(x, 2.7, 2.5), Vector3(0.14, 5.6, 0.14), dark)
	kit.box(Vector3(-2.5, LIFT + 2.0, -2.5), Vector3(0.2, 4.0, 0.2), dark)
	kit.box(Vector3(-1.6, LIFT + 3.3, -2.5), Vector3(1.7, 1.1, 0.08), Color("2f69b3"))
	kit.box(Vector3(-1.6, LIFT + 3.3, -2.5), Vector3(1.7, 0.25, 0.1), Color("ffd45c"))
	for i in 18:
		# Pfahlkranz als Deckung, vorn offen
		var q := Vector2.from_angle(i * TAU / 22.0 + 2.1) * 4.6
		kit.cone(Vector3(q.x, 0.6, q.y), 0.26, 0.0, 1.9, 5, wood if i % 2 else dark)
	var node := MeshInstance3D.new()
	node.mesh = kit.build(MeshKit.paint_material())
	add_child(node)
	var flame := MeshKit.new()
	for i in 12:
		# Rund um das Geruest, nach oben kleiner
		var q := Vector2.from_angle(i * 2.4) * 2.7
		var tall := 2.6 - 0.1 * i
		var foot := Vector3(q.x, 1.0 + 0.4 * i, q.y)
		flame.cone(foot, 0.75, 0.0, tall, 5, Color("ff8a2a"))
		flame.cone(foot + Vector3(q.x, -0.7, q.y) * 0.14, 0.42, 0.0, tall * 0.55, 5, Color("ffd45c"))
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	glow.vertex_color_is_srgb = true
	_fire = MeshInstance3D.new()
	_fire.mesh = flame.build(glow)
	_fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fire.visible = false
	add_child(_fire)


func step(delta: float) -> void:
	_t += delta
	_fire.visible = strength < 0.7
	var size := clampf(1.3 - strength, 0.5, 1.2)
	_fire.scale = Vector3(size, size * (1.0 + 0.12 * sin(_t * 9.0)), size)


## Nur Schuetzen passen hinauf, und nur ein Trupp.
func fits(s: Squad) -> bool:
	return crew == null and s.kind == "archer" and not s.ally


func climb(s: Squad) -> void:
	crew = s
	s.post = self
	s.goal = null
	s.path.clear()
	s.marching = false
	s.chasing = false
	s.foe = null
	s.pos = at
	s.home = at
	s.wake()
