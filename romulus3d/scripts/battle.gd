class_name Battle
extends Node3D
## Kampfregeln: Sicht, Verstecke, Nahkampf, Pfeile und das Verhalten der Gallier.

signal ended(won: bool, reason: String)

const CONTACT := 4.6
const SIGHT := 30.0
const SPOT_HIDDEN := 7.5 # so nah muss man an einen versteckten Trupp heran
const PACE := 0.8
const ARROWS := 160
const BODIES := 160

var terrain: Terrain
var squads: Array[Squad] = []
var wait := 20.0 # Sekunden, bis die Kolonne losmarschiert
var over := false
var goal := Vector2.ZERO
var ambushes := 0

var _look_t := 0.0
var _arrows: Array[Dictionary] = []
var _arrow_mm := MultiMesh.new()
var _bodies: Array[Dictionary] = []
var _body_mm := MultiMesh.new()


func setup(t: Terrain) -> void:
	terrain = t
	goal = Vector2(11, Terrain.path_z(11))
	var stick := BoxMesh.new()
	stick.size = Vector3(0.06, 0.06, 1.0)
	var pale := StandardMaterial3D.new()
	pale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pale.albedo_color = Color("f4ead0")
	stick.material = pale
	_make_multi(_arrow_mm, stick, ARROWS)
	var k := MeshKit.new()
	k.box(Vector3(0, 0.16, 0), Vector3(0.52, 0.26, 0.95), Color.WHITE)
	k.box(Vector3(0, 0.16, 0.65), Vector3(0.26, 0.24, 0.27), Color("d3a077"))
	k.box(Vector3(0.13, 0.1, -0.8), Vector3(0.17, 0.17, 0.7), Color("b08a68"))
	k.box(Vector3(-0.16, 0.1, -0.78), Vector3(0.17, 0.17, 0.7), Color("b08a68"))
	_body_mm.use_colors = true
	_make_multi(_body_mm, k.build(MeshKit.paint_material()), BODIES)


func _make_multi(mm: MultiMesh, mesh: Mesh, amount: int) -> void:
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = amount
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.custom_aabb = AABB(Vector3(-64, -4, -64), Vector3(128, 40, 128))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func add(s: Squad) -> void:
	squads.append(s)
	if s.side == Squad.GAUL:
		s.pace = 0.6
		for x: float in [-30.0, -20.0, -10.0, 0.0, 11.0]:
			if x > s.pos.x + 4.0:
				s.route.append(Vector2(x, Terrain.path_z(x)))


func clear() -> void:
	squads.clear()
	_arrows.clear()
	_bodies.clear()
	_arrow_mm.visible_instance_count = 0
	_body_mm.visible_instance_count = 0
	wait = 20.0
	over = false
	ambushes = 0
	_look_t = 0.0


func count(side: int) -> int:
	var n := 0
	for s in squads:
		n += s.men if s.side == side else 0
	return n


func step(delta: float) -> void:
	if squads.is_empty():
		return
	wait -= delta
	_look_t -= delta
	if _look_t <= 0.0:
		_look_t = 0.2
		_look()
	for s in squads:
		if not s.dead:
			_think(s, delta)
	_separate(delta)
	_fly(delta)
	_bury()
	if over:
		return
	if count(Squad.GAUL) == 0:
		_end(true, "Sieg! Die Kolonne ist geschlagen.")
	elif count(Squad.ROME) == 0:
		_end(false, "Niederlage. Deine Truppen sind gefallen.")
	else:
		for s in squads:
			if s.side == Squad.GAUL and s.pos.distance_to(goal) < 3.0:
				_end(false, "Niederlage. Die Gallier haben die Furt erreicht.")
				return


func _end(won: bool, text: String) -> void:
	over = true
	ended.emit(won, text)


func _look() -> void:
	for s in squads:
		s.hidden = terrain.in_forest(s.pos) and s.combat_t <= 0.0
		s.seen = false
	for a in squads:
		for b in squads:
			if a.side != b.side and not b.seen:
				b.seen = a.pos.distance_to(b.pos) < (SPOT_HIDDEN if b.hidden else SIGHT)
	for s in squads:
		s.visible = s.side == Squad.ROME or s.seen


func _think(s: Squad, delta: float) -> void:
	s.combat_t -= delta
	s.flee_t -= delta
	s.ambush_t -= delta
	s.shaken_t -= delta
	s.repath_t -= delta
	s.hidden_t = 2.5 if s.hidden else s.hidden_t - delta
	s.fighting = false
	var ranged: float = s.stats["range"]
	var near: Squad = null
	var nd := INF
	for b in squads:
		if b.side != s.side and b.seen and not b.dead:
			var d := s.pos.distance_to(b.pos)
			if d < nd:
				nd = d
				near = b
	if s.foe and (s.foe.dead or not s.foe.seen):
		s.foe = null
	var t := s.foe
	if near and s.flee_t <= 0.0:
		var reach := 11.0
		if s.marching:
			reach = CONTACT
		elif s.hold:
			reach = 5.5
		elif s.side == Squad.GAUL:
			reach = 22.0
		elif ranged > 0.0:
			reach = ranged
		if t == null and nd < reach:
			t = near
		elif nd < CONTACT:
			t = near
	if t == null:
		if s.chasing:
			s.chasing = false
			s.path.clear()
			if s.side == Squad.ROME and s.pos.distance_to(s.home) > 1.5:
				s.order(s.home)
		if s.side == Squad.GAUL and wait <= 0.0 and s.path.is_empty() and not s.route.is_empty():
			if s.pos.distance_to(s.route[0]) < 2.5 and s.route.size() > 1:
				s.route.remove_at(0)
			s.path = terrain.find_path(s.pos, s.route[0])
			s.pace = 0.6
		return
	var d := s.pos.distance_to(t.pos)
	s.pace = 1.0
	s.chasing = true
	if d <= CONTACT:
		s.path.clear()
		s.marching = false
		s.fighting = true
		s.face(t.pos, delta)
		_surprise(s, t)
		_wound(t, s.men * float(s.stats["atk"]) * PACE * _factor(s, t) * delta)
		s.combat_t = 3.0
	elif ranged > 0.0 and d <= ranged:
		s.path.clear()
		s.face(t.pos, delta)
		s.volley_t -= delta
		if s.volley_t <= 0.0:
			s.volley_t = 2.2
			_surprise(s, t)
			_shoot(s, t)
			s.combat_t = 2.5
	elif s.repath_t <= 0.0:
		s.repath_t = 0.5
		s.path = terrain.find_path(s.pos, t.pos)


## Wer aus dem Versteck zuschlaegt, trifft sechs Sekunden lang viel haerter,
## und der ueberrumpelte Trupp wehrt sich in dieser Zeit kaum.
func _surprise(s: Squad, t: Squad) -> void:
	if s.hidden_t > 0.0:
		s.hidden_t = 0.0
		s.hidden = false
		s.ambush_t = 6.0
		t.shaken_t = 6.0
		ambushes += 1


func _factor(a: Squad, b: Squad) -> float:
	var f := 2.5 if a.ambush_t > 0.0 else 1.0
	if a.shaken_t > 0.0:
		f *= 0.35
	var from := atan2(a.pos.x - b.pos.x, a.pos.y - b.pos.y)
	if absf(angle_difference(b.yaw, from)) > 1.9:
		f *= 1.5
	if terrain.height(a.pos.x, a.pos.y) > terrain.height(b.pos.x, b.pos.y) + 1.5:
		f *= 1.2
	return f


func _wound(t: Squad, damage: float) -> void:
	for p in t.hurt(damage):
		if _bodies.size() >= BODIES:
			_bodies.pop_front()
		_bodies.append({"p": p, "yaw": randf() * TAU, "t": 0.0, "side": t.side})


func _shoot(s: Squad, t: Squad) -> void:
	var f := 2.0 if s.ambush_t > 0.0 else 1.0
	if terrain.in_forest(t.pos):
		f *= 0.5
	var time := 0.5 + s.pos.distance_to(t.pos) / 28.0
	for i in ceili(s.men / 2.0):
		if _arrows.size() >= ARROWS:
			return
		var a := s._men[randi_range(0, s.men - 1)]
		var b := t._men[randi_range(0, t.men - 1)] if t.men > 0 else t.pos
		_arrows.append({
			"a": Vector3(a.x, terrain.height(a.x, a.y) + 1.5, a.y), "b": Vector3(b.x, terrain.height(b.x, b.y) + 0.8, b.y),
			"t": -randf() * 0.3, "time": time, "foe": t, "dmg": 2.0 * float(s.stats["shot"]) * 2.2 * PACE * f,
		})


func _fly(delta: float) -> void:
	var keep: Array[Dictionary] = []
	for w in _arrows:
		w["t"] += delta
		if w["t"] < w["time"]:
			keep.append(w)
		elif is_instance_valid(w["foe"]) and not w["foe"].dead:
			_wound(w["foe"], w["dmg"])
	_arrows = keep
	_arrow_mm.visible_instance_count = keep.size()
	for i in keep.size():
		var w := keep[i]
		var q := clampf(w["t"] / w["time"], 0.0, 1.0)
		var at := _arc(w, q)
		var to := _arc(w, q + 0.03) - at
		_arrow_mm.set_instance_transform(i, Transform3D(Basis.looking_at(to if to.length() > 0.001 else Vector3.FORWARD, Vector3.RIGHT), at))
	_body_mm.visible_instance_count = _bodies.size()
	for i in _bodies.size():
		var b := _bodies[i]
		if b["t"] >= 1.0 and _bodies.size() < BODIES:
			continue
		b["t"] = minf(b["t"] + delta * 2.5, 1.0)
		var p: Vector2 = b["p"]
		var tilt := Basis(Vector3.UP, b["yaw"]) * Basis(Vector3.RIGHT, -(1.0 - b["t"]) * PI / 2.0)
		_body_mm.set_instance_transform(i, Transform3D(tilt, Vector3(p.x, terrain.height(p.x, p.y), p.y)))
		_body_mm.set_instance_color(i, Color("8e2f25") if b["side"] == Squad.ROME else Color("4c6a48"))


func _arc(w: Dictionary, q: float) -> Vector3:
	var a: Vector3 = w["a"]
	var b: Vector3 = w["b"]
	return a.lerp(b, q) + Vector3.UP * sin(q * PI) * a.distance_to(b) * 0.22


func _separate(delta: float) -> void:
	for i in squads.size():
		for j in range(i + 1, squads.size()):
			var a := squads[i]
			var b := squads[j]
			var gap := 5.0 if a.side == b.side else 3.6
			var d := b.pos - a.pos
			if d.length() >= gap or a.marching or b.marching:
				continue
			var push := (d.normalized() if d.length() > 0.01 else Vector2.RIGHT) * (gap - d.length()) * delta * 1.5
			if terrain.walkable(a.pos - push):
				a.pos -= push
				a.wake()
			if terrain.walkable(b.pos + push):
				b.pos += push
				b.wake()


func _bury() -> void:
	var fallen := squads.filter(func(s: Squad) -> bool: return s.dead)
	if fallen.is_empty():
		return
	squads = squads.filter(func(s: Squad) -> bool: return not s.dead)
	for s in squads:
		if s.foe and s.foe.dead:
			s.foe = null