class_name Lurk
extends Node3D
## Hinterhalte: Trupps der Horde warten still im Wald, bis genug eigene Trupps auf dem Weg davor stehen.
## Vorher fliegen Voegel auf. Spaeher, Fuchs oder wer ganz nah herankommt, deckt sie auf: Dann sind sie sichtbar
## und der Ueberraschungsschlag faellt weg.

enum {STILL, WARNED, OUT, FOUND}

const WARN := 46.0 # so nah am Versteck fliegen die Voegel auf
const SCOUT := 27.0 # so weit wittert ein Spaeher Verstecke
const BUMP := 8.0 # so nah faellt jeder ueber sie
const LINGER := 14.0 # so lange darf ein einzelner Trupp davor stehen

var mission: Mission
var traps: Array = [] # je Hinterhalt: Stufe, Mitte des Weges, Umkreis, noetige Trupps, Verweilzeit
var told := false
var _flock: Array = [] # [Knoten, Alter, Richtung, Takt]


func setup(of: Mission) -> void:
	mission = of


func start() -> void:
	traps.clear()
	told = false
	for f: Array in _flock:
		f[0].queue_free()
	_flock.clear()
	for l: Dictionary in mission.level.get("lurk", []):
		for g: Array in l["troops"]:
			var at := thicket(g[1])
			var s: Squad = mission.spawn.call(g[0], at, atan2(l["at"].x - at.x, l["at"].y - at.y))
			s.home = at
			s.truce = Squad.PEACE
			s.set_meta("lurk", traps.size())
		traps.append({"stage": STILL, "at": l["at"], "far": l["far"], "need": l["need"], "t": 0.0})


## Dichter Wald moeglichst nah an diesem Ort
func thicket(p: Vector2) -> Vector2:
	var t := mission.terrain
	for i in 400:
		var q := p + Vector2.from_angle(i * 2.4) * sqrt(i) * 1.3
		if t.in_forest(q) and t.walkable(q) and t.linked(q, t.start) and [Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)].all(func(d: Vector2) -> bool: return t.in_forest(q + d)) and not mission.battle.squads.any(func(s: Squad) -> bool: return s.pos.distance_to(q) < 6.0):
			return q
	return p


func crew(i: int) -> Array:
	return mission.battle.squads.filter(func(s: Squad) -> bool: return not s.dead and s.side == Squad.EVIL and s.has_meta("lurk") and s.get_meta("lurk") == i)


func step(delta: float) -> void:
	_fly(delta)
	for i in traps.size():
		var trap: Dictionary = traps[i]
		if trap["stage"] == OUT:
			continue
		var band := crew(i)
		if band.is_empty():
			trap["stage"] = OUT
			continue
		if trap["stage"] == FOUND:
			for s: Squad in band:
				# Aufgedeckt bleiben sie zu sehen, bis der Kampf beginnt
				if s.home.distance_to(s.pos) < 4.0 and s.foe == null:
					s.spotted_t = 1.0
					s.hidden_t = 0.0
					s.combat_t = maxf(s.combat_t, 0.3)
			continue
		var near := mission.battle.squads.filter(func(s: Squad) -> bool: return s.side == Squad.GOOD and not s.dead and s.inside == null and s.kind != "wagon")
		if trap["stage"] == STILL and near.any(func(s: Squad) -> bool: return s.pos.distance_to(band[0].pos) < WARN):
			trap["stage"] = WARNED
			for s: Squad in band:
				_startle(s.pos)
			if not told:
				told = true
				mission.news.emit(tr("Vögel fliegen auf! Da wartet jemand im Wald. Schick einen Späher voraus."))
		if band.any(func(b: Squad) -> bool: return b.seen or near.any(func(s: Squad) -> bool: return s.pos.distance_to(b.pos) < (SCOUT if s.kind == "hare" else BUMP))):
			trap["stage"] = FOUND
			for s: Squad in band:
				s.truce = Squad.NONE
			mission.news.emit(tr("Hinterhalt entdeckt! Jetzt könnt ihr sie überraschen."))
			Sound.play("belohnung")
			continue
		var inside := near.filter(func(s: Squad) -> bool: return s.kind != "hare" and s.pos.distance_to(trap["at"]) < trap["far"])
		trap["t"] = trap["t"] + delta if not inside.is_empty() else 0.0
		if inside.size() >= trap["need"] or trap["t"] > LINGER:
			_spring(trap, band, inside)


func _spring(trap: Dictionary, band: Array, prey: Array) -> void:
	trap["stage"] = OUT
	for s: Squad in band:
		var best: Squad = null
		for p: Squad in prey:
			# am liebsten auf die Schuetzen
			if best == null or _worth(s, p) < _worth(s, best):
				best = p
		s.truce = Squad.NONE
		s.charge_on(best.pos)
		s.hidden_t = 9.0 # der erste Schlag aus dem Wald sitzt
	Sound.play("horde_ruf", band[0].pos, 1.4)
	mission.news.emit(tr("Hinterhalt! Die Horde bricht aus dem Wald!"))


func _worth(s: Squad, p: Squad) -> float:
	return s.pos.distance_to(p.pos) * (0.5 if float(p.stats["range"]) > 0.0 else 1.0)


## Ein Schwarm steigt aus den Kronen auf.
func _startle(p: Vector2) -> void:
	var t := mission.terrain
	for i in 7:
		var bird := Node3D.new()
		for side: float in [-1.0, 1.0]:
			var wing := MeshInstance3D.new()
			wing.mesh = _wing()
			wing.scale.x = side
			wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bird.add_child(wing)
		var q := p + Vector2.from_angle(i * 2.4) * sqrt(i) * 1.6
		bird.position = Vector3(q.x, t.height(q.x, q.y) + 5.0, q.y)
		bird.visible = false
		add_child(bird)
		_flock.append([bird, -0.12 * i, Vector2.from_angle(i * 0.5 - 2.6), i * 0.7])
	Sound.play("aufflug", p)


static var _feather: ArrayMesh


static func _wing() -> ArrayMesh:
	if _feather == null:
		var kit := SurfaceTool.new()
		kit.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v: Vector3 in [Vector3(0, 0, -0.55), Vector3(1.15, 0, 0.1), Vector3(0, 0, 0.5)]:
			kit.add_vertex(v)
		_feather = kit.commit()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color("f4ecd8")
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_feather.surface_set_material(0, mat)
	return _feather


func _fly(delta: float) -> void:
	if _flock.is_empty():
		return
	for f: Array in _flock:
		f[1] += delta
		var bird: Node3D = f[0]
		bird.visible = f[1] > 0.0
		if f[1] <= 0.0:
			continue
		var way: Vector2 = f[2]
		bird.position += Vector3(way.x * 7.0, 5.5 - f[1] * 0.9, way.y * 7.0) * delta
		bird.rotation.y = atan2(-way.x, -way.y)
		var flap := sin(f[1] * 17.0 + f[3]) * 0.75
		bird.get_child(0).rotation.z = -flap
		bird.get_child(1).rotation.z = flap
		bird.scale = Vector3.ONE * minf(1.0, (4.5 - f[1]) * 1.5)
	for f: Array in _flock:
		if f[1] >= 4.4:
			f[0].queue_free()
	_flock = _flock.filter(func(f: Array) -> bool: return f[1] < 4.4)
