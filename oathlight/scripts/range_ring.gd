class_name RangeRing
extends MeshInstance3D
## Gestrichelte Linie um ausgewaehlte Schuetzen: So weit reichen ihre Pfeile.
## Ueberlappen sich mehrere Kreise, bleibt nur der gemeinsame Rand.

const STEPS := 180
const WIDTH := 0.4

var battle: Battle
var _wide := {} # Trupp -> gezeigter Radius, waechst sanft beim Hinknien
var _rims := {} # Trupp -> Rand: Ort, Radius und Boden, fuer die er gerechnet ist, dann Weite und Hoehe je Richtung
var _drawn := [] # was die gezeigte Linie zeigt
var _mesh := ArrayMesh.new()
var _wait := 0.0
var _ways := PackedVector2Array()


func _init() -> void:
	mesh = _mesh
	for i in STEPS + 1:
		_ways.append(Vector2.from_angle(i * TAU / STEPS))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 80, 800))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("8fdcff")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = true
	material_override = mat


## Rand eines Trupps: bergab weiter, genau wie im Kampf. Neu gerechnet wird er erst nach einem Meter Weg.
func _rim(s: Squad) -> Array:
	var r: float = _wide[s]
	var up := battle.ground(s)
	var old: Array = _rims.get(s, [])
	if not old.is_empty() and old[0].distance_squared_to(s.pos) < (1.0 if s.marching or not s.path.is_empty() else 0.01) and old[1] == r and absf(old[2] - up) < 0.3:
		return old
	var far := r * battle.downhill(s)
	var reach := PackedFloat32Array()
	var tall := PackedFloat32Array()
	reach.resize(STEPS + 1)
	tall.resize(STEPS + 1)
	for i in STEPS:
		var p := s.pos + _ways[i] * far
		var deep := up > battle.terrain.height(p.x, p.y) + Battle.UP
		if not deep:
			p = s.pos + _ways[i] * r
		reach[i] = far if deep else r
		tall[i] = maxf(battle.terrain.height(p.x, p.y), Terrain.WATER) + 0.35
	reach[STEPS] = reach[0]
	tall[STEPS] = tall[0]
	_rims[s] = [s.pos, r, up, reach, tall]
	return _rims[s]


func show_for(list: Array[Squad], delta: float) -> void:
	_wait -= delta
	var bows := list.filter(func(s: Squad) -> bool: return not s.dead and s.side == Squad.GOOD and float(s.stats["range"]) > 0.0)
	visible = not bows.is_empty()
	for s: Variant in _wide.keys():
		if not is_instance_valid(s) or s not in bows:
			_wide.erase(s)
			_rims.erase(s)
	if bows.is_empty() or _wait > 0.0:
		return
	_wait = 0.05
	(material_override as StandardMaterial3D).albedo_color = Looks.aged(Color("8fdcff"))
	var now := [Looks.now]
	for s: Squad in bows:
		var want := battle.range_of(s)
		_wide[s] = move_toward(_wide.get(s, want), want, 1.0)
		now.append_array([s.get_instance_id(), s.pos, _wide[s], _rim(s)[2]])
	if now == _drawn:
		return # niemand hat sich bewegt
	_drawn = now
	var thick := 0.22 if Looks.now == Looks.WILDS else WIDTH
	var pts := PackedVector3Array()
	for s: Squad in bows:
		var reach: PackedFloat32Array = _rims[s][3]
		var tall: PackedFloat32Array = _rims[s][4]
		# Nur Nachbarn, deren Kreis diesen Rand ueberhaupt erreicht
		var mids := PackedVector2Array()
		var hides := PackedFloat32Array()
		var most: float = _wide[s] * battle.downhill(s)
		for o: Squad in bows:
			var r: float = _wide[o] - 0.3
			if o != s and r > 0.0 and o.pos.distance_to(s.pos) < most + r:
				mids.append(o.pos)
				hides.append(r * r)
		var last := 0 # wer den letzten Punkt verdeckt hat, verdeckt meist auch den naechsten
		for i in STEPS:
			if i % 3 == 2: # zwei Teile Strich, ein Teil Luecke
				continue
			var a := s.pos + _ways[i] * reach[i]
			if absf(reach[i] - reach[i + 1]) > 3.0:
				continue
			var inside := false
			for n in mids.size():
				var k := (last + n) % mids.size()
				if a.distance_squared_to(mids[k]) < hides[k]:
					last = k
					inside = true
					break
			if inside:
				continue
			var b := s.pos + _ways[i + 1] * reach[i + 1]
			var a2 := a + _ways[i] * thick
			var b2 := b + _ways[i + 1] * thick
			var p := Vector3(a.x, tall[i], a.y)
			var q := Vector3(b2.x, tall[i + 1], b2.y)
			pts.append_array([p, Vector3(b.x, tall[i + 1], b.y), q, p, q, Vector3(a2.x, tall[i], a2.y)])
	_mesh.clear_surfaces()
	if pts.is_empty():
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
