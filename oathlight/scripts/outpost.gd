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
var _node := MeshInstance3D.new()
var _shut: Mesh
var _open: Mesh # vordere Dachbahnen zurueckgeschlagen, damit man die Besatzung sieht
var _t := 0.0


func setup(t: Terrain, p: Vector2) -> void:
	at = p
	position = Vector3(p.x, t.height(p.x, p.y), p.y)
	_shut = TowerLook.watch().build(MeshKit.paint_material())
	_open = TowerLook.watch(true).build(MeshKit.paint_material())
	_node.mesh = _shut
	add_child(_node)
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
	_node.mesh = _open if crew else _shut
	_fire.visible = strength < 0.7
	var size := clampf(1.3 - strength, 0.5, 1.2)
	_fire.scale = Vector3(size, size * (1.0 + 0.12 * sin(_t * 9.0)), size)


## Nur Schuetzen passen hinauf, und nur ein Trupp.
func fits(s: Squad) -> bool:
	return crew == null and s.kind in ["archer", "hunter"] and not s.ally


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
