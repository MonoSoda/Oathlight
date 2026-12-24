class_name Sight
extends Node
## Was der Spieler gerade sieht: helle Kreise um eigene Trupps, Doerfer und Spaehtiere.
## Alles andere bleibt abgedunkelt. Doerfer bleiben dort sichtbar, aber dunkel.

const N := 84
const CELL := Terrain.SIZE / N
const EVERY := 0.25
const INTRO := 18.0 # so lange leuchten zu Beginn alle Doerfer auf
const POST := 34.0 # Sicht eines eigenen Dorfes

var tex := ImageTexture.new() # aktueller Stand, auch fuer die Uebersichtskarte
var _old := ImageTexture.new()
var _bytes := PackedByteArray()
var _last := PackedByteArray()
var _t := 0.0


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


static func intro(clock: float) -> float:
	return clampf((INTRO - clock) / 3.0, 0.0, 1.0)


func _look(battle: Battle, mission: Mission) -> void:
	_bytes.fill(0)
	var eyes: Array[Vector3] = [] # Ort und Reichweite
	for s in battle.squads:
		if s.side == Squad.GOOD and not s.dead:
			eyes.append(Vector3(s.pos.x, s.pos.y, battle.view(s)))
	for c in battle.critters:
		if c.state != Critter.HOME:
			eyes.append(Vector3(c.pos.x, c.pos.y, Critter.KINDS[c.kind]["sight"]))
	for o in battle.outposts:
		eyes.append(Vector3(o.at.x, o.at.y, POST))
	for v in mission.villages:
		if v.side == Squad.GOOD:
			eyes.append(Vector3(v.at.x, v.at.y, POST))
	if mission.terrain.castle:
		eyes.append(Vector3(0, 0, 72)) # in der eigenen Burg bleibt nichts verborgen
		for g: Array in Castle.GATES:
			eyes.append(Vector3(g[0].x, g[0].y, Castle.EYES))
	for e in eyes:
		_shine(Vector2(e.x, e.y), e.z, 1.0)
	var show := intro(mission.clock)
	for v in mission.villages:
		var near := v.side == Squad.GOOD or eyes.any(func(e: Vector3) -> bool: return v.at.distance_to(Vector2(e.x, e.y)) < e.z + 4.0)
		v.show_ring(show if v.side != Squad.GOOD else 0.0)
		if near or show > 0.0:
			v.look() # Fahne zeigt den zuletzt gesehenen Besitzer
		v.near = near
		if show > 0.0 and not near:
			_shine(v.at, 24.0, show * 0.75)
	tex.update(Image.create_from_data(N, N, false, Image.FORMAT_L8, _bytes))


func _shine(p: Vector2, r: float, power: float) -> void:
	var mid := (p + Vector2.ONE * Terrain.HALF) / CELL - Vector2(0.5, 0.5)
	var reach := r / CELL + 1.0
	for z in range(maxi(0, int(mid.y - reach)), mini(N, int(mid.y + reach) + 2)):
		for x in range(maxi(0, int(mid.x - reach)), mini(N, int(mid.x + reach) + 2)):
			var d := Vector2(x, z).distance_to(mid) * CELL
			var l := int(255.0 * power * clampf((r + 2.0 - d) / 7.0, 0.0, 1.0))
			if l > _bytes[z * N + x]:
				_bytes[z * N + x] = l
