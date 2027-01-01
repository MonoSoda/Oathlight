class_name Sight
extends Node
## Was der Spieler gerade sieht: helle Kreise um eigene Trupps, Doerfer und Spaehtiere.
## Alles andere bleibt abgedunkelt. Doerfer bleiben dort sichtbar, aber dunkel.

const N := 100
const CELL := Terrain.SIZE / N
const EVERY := 0.25
const INTRO := 18.0 # so lange zeigt zu Beginn ein Rand, wo die Doerfer liegen
const POST := 34.0 # Sicht eines eigenen Dorfes

var shown: Array[Vector3] = [] # Orte, die eine Kamerafahrt zeigt: x, z, Reichweite
var tex := ImageTexture.new() # aktueller Stand, auch fuer die Uebersichtskarte
var _old := ImageTexture.new()
var _bytes := PackedByteArray()
var _last := PackedByteArray()
var _t := 0.0
var _heights := PackedFloat32Array() # Hoehe je Feld
var _rim := PackedByteArray() # Feld liegt an einer Kante und ist auch von unten zu sehen


func _init() -> void:
	_bytes.resize(N * N)
	_last.resize(N * N)
	var img := Image.create_from_data(N, N, false, Image.FORMAT_L8, _bytes)
	tex.set_image(img)
	_old.set_image(img)


func _ready() -> void:
	RenderingServer.global_shader_parameter_set("sight_a", _old)
	RenderingServer.global_shader_parameter_set("sight_b", tex)


func reset(battle: Battle, mission: Mission) -> void:
	_survey(mission.terrain)
	_look(battle, mission)
	_last = _bytes.duplicate()
	_old.update(Image.create_from_data(N, N, false, Image.FORMAT_L8, _last))
	_t = 0.0


func step(delta: float, battle: Battle, mission: Mission) -> void:
	_t += delta
	if _t >= EVERY:
		_t = 0.0
		_last = _bytes.duplicate()
		_old.update(Image.create_from_data(N, N, false, Image.FORMAT_L8, _last))
		_look(battle, mission)
	RenderingServer.global_shader_parameter_set("sight_mix", _t / EVERY)


## Helligkeit an einem Ort, 0 bis 1.
func at(p: Vector2) -> float:
	var c := Vector2i(((p + Vector2.ONE * Terrain.HALF) / CELL).floor()).clamp(Vector2i.ZERO, Vector2i(N - 1, N - 1))
	return _bytes[c.y * N + c.x] / 255.0


## Anhoehen bleiben von unten dunkel, bis auf ihren Rand.
func _survey(terrain: Terrain) -> void:
	_heights.resize(N * N)
	_rim.resize(N * N)
	_rim.fill(0)
	for z in N:
		for x in N:
			var p := (Vector2(x, z) + Vector2(0.5, 0.5)) * CELL - Vector2.ONE * Terrain.HALF
			_heights[z * N + x] = terrain.height(p.x, p.y)
	for z in range(1, N - 1):
		for x in range(1, N - 1):
			var h := _heights[z * N + x]
			for d: int in [-N - 1, -N, -N + 1, -1, 1, N - 1, N, N + 1]:
				if _heights[z * N + x + d] < h - 1.5:
					_rim[z * N + x] = 1
					break


static func intro(clock: float) -> float:
	return clampf((INTRO - clock) / 3.0, 0.0, 1.0)


func _look(battle: Battle, mission: Mission) -> void:
	_bytes.fill(190 if battle.flare else 0) # der Blitz erhellt die ganze Ebene
	var eyes: Array[Vector4] = [] # Ort, Reichweite, Hoehe
	for s in battle.squads:
		if s.side == Squad.GOOD and not s.dead:
			eyes.append(Vector4(s.pos.x, s.pos.y, Battle.GLIMPSE if s.vigil and not s.has_meta("plight") else battle.view(s), battle.ground(s)))
	for c in battle.critters:
		if c.state != Critter.HOME:
			eyes.append(Vector4(c.pos.x, c.pos.y, battle.eyes(c), INF))
	for o in battle.outposts:
		eyes.append(Vector4(o.at.x, o.at.y, POST, o.position.y + Outpost.LIFT))
	if is_instance_valid(battle.muse) and not battle.muse.dead and battle.muse.skill_t > 0.0:
		eyes.append(Vector4(battle.muse.pos.x, battle.muse.pos.y, Squad.LEAD, INF))
	for f in battle.fires:
		if f.lit:
			eyes.append(Vector4(f.at.x, f.at.y, Brazier.LIGHT, INF))
	for v in mission.villages:
		if v.side == Squad.GOOD:
			eyes.append(Vector4(v.at.x, v.at.y, v.light(), INF))
	if mission.terrain.castle:
		eyes.append(Vector4(0, 0, 72, INF)) # in der eigenen Burg bleibt nichts verborgen
		for g: Array in Castle.GATES:
			eyes.append(Vector4(g[0].x, g[0].y, Castle.EYES, INF))
	for e in eyes:
		_shine(Vector2(e.x, e.y), e.z, e.w + Battle.RISE)
	var show := intro(mission.clock) if shown.is_empty() else 0.0
	for s in shown:
		_shine(Vector2(s.x, s.y), s.z, INF)
	for v in mission.villages:
		var near := v.side == Squad.GOOD or eyes.any(func(e: Vector4) -> bool: return v.at.distance_to(Vector2(e.x, e.y)) < e.z + 4.0)
		v.show_ring(show if v.side != Squad.GOOD else 0.0)
		if near or show > 0.0:
			v.look() # Fahne zeigt den zuletzt gesehenen Besitzer
		v.near = near
	tex.update(Image.create_from_data(N, N, false, Image.FORMAT_L8, _bytes))


func _shine(p: Vector2, r: float, top: float) -> void:
	var mid := (p + Vector2.ONE * Terrain.HALF) / CELL - Vector2(0.5, 0.5)
	var reach := r / CELL + 1.0
	for z in range(maxi(0, int(mid.y - reach)), mini(N, int(mid.y + reach) + 2)):
		for x in range(maxi(0, int(mid.x - reach)), mini(N, int(mid.x + reach) + 2)):
			var d := Vector2(x, z).distance_to(mid) * CELL
			if _heights[z * N + x] > top and _rim[z * N + x] == 0:
				continue
			var l := int(255.0 * clampf((r + 2.0 - d) / 7.0, 0.0, 1.0))
			if l > _bytes[z * N + x]:
				_bytes[z * N + x] = l
