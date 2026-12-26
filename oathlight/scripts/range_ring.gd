class_name RangeRing
extends MeshInstance3D
## Gestrichelte Linie um ausgewaehlte Schuetzen: So weit reichen ihre Pfeile.
## Ueberlappen sich mehrere Kreise, bleibt nur der gemeinsame Rand.

const STEPS := 180
const WIDTH := 0.4

var battle: Battle
var _wide := {} # Trupp -> gezeigter Radius, waechst sanft beim Hinknien
var _mesh := ImmediateMesh.new()
var _wait := 0.0


func _init() -> void:
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 80, 800))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("8fdcff")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = true
	material_override = mat


## Reichweite in eine Richtung: bergab weiter, genau wie im Kampf.
func reach(s: Squad, ahead: Vector2, r: float) -> float:
	var far := r * battle.downhill(s)
	var p := s.pos + ahead * far
	return far if battle.ground(s) > battle.terrain.height(p.x, p.y) + Battle.UP else r


func show_for(list: Array[Squad], delta: float) -> void:
	_wait -= delta
	var bows := list.filter(func(s: Squad) -> bool: return not s.dead and s.side == Squad.GOOD and float(s.stats["range"]) > 0.0)
	visible = not bows.is_empty()
	for s: Variant in _wide.keys():
		if not is_instance_valid(s) or s not in bows:
			_wide.erase(s)
	if bows.is_empty() or _wait > 0.0:
		return
	_wait = 0.05
	(material_override as StandardMaterial3D).albedo_color = Looks.aged(Color("8fdcff"))
	_mesh.clear_surfaces()
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var some := false
	for s: Squad in bows:
		var want := battle.range_of(s)
		_wide[s] = move_toward(_wide.get(s, want), want, 1.0)
		for i in range(0, STEPS, 3):
			for k in 2: # zwei Teile Strich, ein Teil Luecke
				var a := _edge(s, i + k)
				var b := _edge(s, i + k + 1)
				if absf(a.distance_to(s.pos) - b.distance_to(s.pos)) > 3.0 or bows.any(func(o: Squad) -> bool: return o != s and a.distance_to(o.pos) < _wide.get(o, 0.0) - 0.3):
					continue
				var side := (a - s.pos).normalized() * (0.22 if Looks.now == Looks.WILDS else WIDTH)
				var side_b := (b - s.pos).normalized() * (0.22 if Looks.now == Looks.WILDS else WIDTH)
				for p: Vector2 in [a, b, b + side_b, a, b + side_b, a + side]:
					_mesh.surface_add_vertex(Vector3(p.x, maxf(battle.terrain.height(p.x, p.y), Terrain.WATER) + 0.35, p.y))
				some = true
	if not some:
		for i in 3:
			_mesh.surface_add_vertex(Vector3.ZERO)
	_mesh.surface_end()


func _edge(s: Squad, i: int) -> Vector2:
	var ahead := Vector2.from_angle(i * TAU / STEPS)
	return s.pos + ahead * reach(s, ahead, _wide[s])
