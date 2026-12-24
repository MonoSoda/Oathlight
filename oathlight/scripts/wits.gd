class_name Wits
extends RefCounted
## Selbsterhaltung der Horde. Jeder Trupp schaetzt ein, wie die Lage steht:
## Unter Beschuss stuermt er die Schuetzen oder zieht sich aus ihrer Reichweite zurueck.
## Ist er schwer angeschlagen und unterlegen, flieht er zu den Seinen und erholt sich dort.
## Aus einem laufenden Nahkampf kommt niemand mehr weg.

const EVERY := 0.5
## Ab diesem Rest seiner Staerke denkt ein Trupp an Flucht. Untote und Oger kennen keine Angst.
const FEAR := {"goblin": 0.38, "imp": 0.34, "darkelf": 0.42, "orc": 0.24}
## So viel staerker als die Schuetzen und ihre Begleiter muss er sein, um sie anzugreifen.
const DARE := {"goblin": 0.75, "imp": 0.6, "darkelf": 1.0, "orc": 0.45}
const ROUND := 17.0 # so weit zaehlen Freunde und Gegner bei der Einschaetzung
const MOST := 2 # oefter flieht ein Trupp nicht

var battle: Battle
var _t := 0.0


func step(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = EVERY
	for s in battle.squads:
		if s.side != Squad.EVIL or s.dead or s.stats.has("machine"):
			continue
		s.react_t -= EVERY
		s.rest_t -= EVERY
		if s.rout_t > 0.0:
			_run(s)
		elif s.rest_t > 0.0:
			_rest(s)
		elif FEAR.has(s.kind) and not s.within:
			if not _give_up(s):
				_step_back(s)


## Kampfkraft: Was ein Trupp aushaelt und wie hart er zuschlaegt.
static func might(s: Squad) -> float:
	return s.hp * sqrt(s.men * (float(s.stats["atk"]) + float(s.stats["shot"])))


func _sum(at: Vector2, side: int, always: Squad = null) -> float:
	var sum := 0.0
	for b in battle.squads:
		if b.side == side and not b.dead and b.rout_t <= 0.0 and b.kind != "wagon" and (b == always or (b.pos.distance_to(at) < ROUND and (side == Squad.EVIL or b.seen))):
			sum += might(b)
	return sum


## Steckt der Trupp im Nahkampf? Dann kommt er nicht mehr weg.
func _locked(s: Squad) -> bool:
	return battle.squads.any(func(b: Squad) -> bool: return b.side == Squad.GOOD and not b.dead and b.fighting and b.pos.distance_to(s.pos) < Battle.CONTACT + 0.8)


## Schwer angeschlagen und unterlegen: lieber laufen, solange noch niemand im Nahkampf an ihm haengt.
func _give_up(s: Squad) -> bool:
	if s.combat_t <= 0.0 or s.fled >= MOST or s.strength() > FEAR[s.kind] or _locked(s):
		return false
	if _sum(s.pos, Squad.EVIL, s) > _sum(s.pos, Squad.GOOD) * 0.85:
		return false
	var to := _refuge(s)
	if to == Vector2.INF:
		return false
	s.fled += 1
	_leave(s, to, 14.0)
	return true


## Zum naechsten Hordendorf, sonst zu einem Trupp, der nicht kaempft, sonst einfach weg vom Feind.
## INF heisst: Es gibt keinen besseren Ort, der Trupp kaempft weiter.
func _refuge(s: Squad) -> Vector2:
	var best := Vector2.INF
	var score := 120.0
	for y in battle.lairs:
		var d := y.distance_to(s.pos)
		if d < 16.0:
			return Vector2.INF # hier verteidigt er sein Zuhause
		if d < score and battle.nearby(y, 16.0, Squad.GOOD) == 0:
			score = d
			best = y
	for b in battle.squads:
		var d := b.pos.distance_to(s.pos)
		if b != s and b.side == s.side and not b.dead and b.combat_t <= 0.0 and b.rout_t <= 0.0 and d > 20.0 and d < score * 0.7 and battle.nearby(b.pos, 16.0, Squad.GOOD) == 0:
			score = d
			best = b.pos
	if best != Vector2.INF:
		var way := battle.terrain.find_path(s.pos, best, false)
		# Nicht mitten durch den Gegner fliehen
		if not way.is_empty() and battle.nearby(s.pos.move_toward(way[0], 12.0), 7.0, Squad.GOOD) == 0:
			return best
	return _away(s, _foes(s.pos), 34.0)


func _foes(at: Vector2) -> Vector2:
	var mid := Vector2.ZERO
	var n := 0
	for b in battle.squads:
		if b.side == Squad.GOOD and not b.dead and b.pos.distance_to(at) < 24.0:
			mid += b.pos
			n += 1
	return mid / n if n > 0 else at + Vector2.DOWN


## Begehbarer Ort in Gegenrichtung, am liebsten im Wald oder bei Freunden.
func _away(s: Squad, from: Vector2, far: float) -> Vector2:
	var out := (s.pos - from).normalized()
	if out == Vector2.ZERO:
		out = Vector2.UP
	var best := Vector2.INF
	var score := -INF
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		for part: float in [1.0, 0.6]:
			var p := s.pos + out.rotated(turn) * far * part
			if not battle.terrain.open(p) or absf(p.x) > Terrain.HALF - 8.0 or absf(p.y) > Terrain.HALF - 8.0:
				continue
			var way := battle.terrain.find_path(s.pos, p, false)
			if way.is_empty() or way[-1].distance_to(p) > 4.0:
				continue
			var v := p.distance_to(from) + (12.0 if battle.terrain.in_forest(p) else 0.0) - 14.0 * battle.nearby(p, 14.0, Squad.GOOD) + 5.0 * mini(battle.nearby(p, 14.0, Squad.EVIL), 2)
			if v > score:
				score = v
				best = p
	return best


func _leave(s: Squad, to: Vector2, time: float) -> void:
	s.foe = null
	s.chasing = false
	s.fighting = false
	s.rout_t = time
	s.flee_t = time
	s.pace = 1.15
	s.go(to)


func _run(s: Squad) -> void:
	s.rout_t -= EVERY
	if _locked(s):
		# Eingeholt: umdrehen und kaempfen
		s.rout_t = 0.0
		s.flee_t = 0.0
		s.pace = 1.0
		s.path.clear()
		s.home = s.pos
		return
	if s.path.is_empty() or s.rout_t <= 0.0:
		s.rout_t = 0.0
		s.flee_t = 0.0
		s.path.clear()
		s.home = s.pos
		s.pace = 1.0
		s.rest_t = 7.0 if battle.terrain.castle else 24.0


## In Ruhe, vor allem an einem Hordendorf, kommt der Trupp wieder zu Kraeften.
func _rest(s: Squad) -> void:
	if s.combat_t > 0.0 or s.foe:
		s.rest_t = 0.0
		return
	var camp := battle.lairs.any(func(p: Vector2) -> bool: return p.distance_to(s.pos) < 34.0)
	s.heal((4.0 if camp else 1.2) * EVERY)
	if s.health() > 0.9:
		s.rest_t = 0.0


## Schuetzen lassen Nahkaempfer nicht einfach herankommen.
func _step_back(s: Squad) -> void:
	if float(s.stats["range"]) <= 0.0 or s.fighting or s.react_t > 0.0 or s.hold or _locked(s):
		return
	for b in battle.squads:
		if b.side == Squad.GOOD and b.seen and not b.dead and float(b.stats["range"]) <= 0.0 and not b.stats.has("shy") and b.pos.distance_to(s.pos) < 9.5:
			s.react_t = 9.0
			var to := _away(s, b.pos, 15.0)
			if to != Vector2.INF:
				var back := s.home
				_leave(s, to, 3.0)
				s.home = back
			return


## Pfeile treffen den Trupp s, geschossen hat by.
func under_fire(s: Squad, by: Squad) -> void:
	if s.dead or s.side != Squad.EVIL or s.react_t > 0.0 or s.rout_t > 0.0 or s.fighting or s.foe == by or s.stats.has("machine") or s.kind == "sapper":
		return
	if battle.terrain.castle and by.within and not s.within:
		return # die Mauer steht dazwischen, der Sturm auf das Tor geht vor
	s.react_t = 2.5
	var d := s.pos.distance_to(by.pos)
	var ranged: float = s.stats["range"]
	if ranged > 0.0 and d <= ranged and battle.reaches(s, by):
		s.foe = by
		return
	var way := battle.terrain.find_path(s.pos, by.pos, false)
	var far := s.pos.distance_to(way[0]) if not way.is_empty() else INF
	for i in range(1, way.size()):
		far += way[i - 1].distance_to(way[i])
	var there := not way.is_empty() and way[-1].distance_to(by.pos) < Battle.CONTACT
	# Mit jeder Flucht wird er verzweifelter
	var dare: float = DARE.get(s.kind, 0.0) * (1.0 - 0.35 * s.fled)
	var bold := _sum(s.pos, Squad.EVIL, s) >= _sum(by.pos, Squad.GOOD, by) * dare
	if there and far < maxf(75.0, d * 2.2) and bold:
		_charge(s, by)
		for b in battle.squads:
			if b != s and b.side == Squad.EVIL and not b.dead and b.foe == null and not b.hold and b.rout_t <= 0.0 and b.combat_t <= 0.0 and float(b.stats["range"]) <= 0.0 and not b.stats.has("machine") and b.kind != "sapper" and b.pos.distance_to(s.pos) < 14.0:
				_charge(b, by)
		return
	# Nicht zu erreichen oder zu stark: aus der Schussweite
	var to := _away(s, by.pos, maxf(20.0, 44.0 - d))
	if to != Vector2.INF:
		_leave(s, to, 8.0)
		s.react_t = 12.0


func _charge(s: Squad, by: Squad) -> void:
	s.react_t = 4.0
	s.rest_t = 0.0
	s.foe = by
	s.repath_t = 0.0
